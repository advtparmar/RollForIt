import SwiftUI
import Observation

/// Drives the die animation for both roll styles.
///
/// Core algorithm (adapted from physics-based dice software — teal / dice-box):
/// **decouple fairness from motion.** The result is already chosen by a fair
/// RNG in `RollResult`; this engine only *performs* it. We never let the
/// animation decide the number — we "paint" the predetermined value onto the
/// face the die settles on, so there are no cocked/invalid rolls.
///
/// The motion itself is a 2D "rigid-body-lite" model: an initial angular
/// velocity `ω₀` (from a tap impulse or the Digital Crown) that decays under
/// friction `ω(t) = ω₀·e^(−k·t)`. The die's face swaps every fixed slice of
/// rotation, so the number-flip cadence — and the haptic ticks tied to it —
/// naturally slow as the die slows. It ends with a small spring settle.
@Observable
final class DieRoller {
    /// The number currently shown on the die face.
    var displayedFace: Int = 20
    /// Continuous rotation of the die shape, in degrees.
    var rotation: Double = 0
    var isRolling: Bool = false
    /// True from the moment the true value is painted onto the settled face.
    /// Views use it to dim the unused die of an advantage/disadvantage pair.
    var hasLanded: Bool = false
    /// Nat 20 celebration / nat 1 "cracked die" states (PLAN.md §1.3 extras).
    var glow: Bool = false
    var cracked: Bool = false

    // MARK: - Physics parameters

    /// Damping coefficient for `ω(t) = ω₀·e^(−k·t)`. Tuned so a default
    /// impulse settles in ~1.7 s.
    @ObservationIgnored private let k: Double = 2.3
    /// Angular velocity (deg/s) below which the die is considered stopped.
    @ObservationIgnored private let omegaMin: Double = 40
    /// Rotation between face swaps, in degrees.
    @ObservationIgnored private let stepDegrees: Double = 50
    /// Clamp on the number of face swaps so vigorous spins stay watch-friendly.
    @ObservationIgnored private let maxSwaps: Int = 26

    /// Default tap impulse and the crown-driven range (deg/s).
    static let defaultImpulse: Double = 2400
    static let minImpulse: Double = 2000
    static let maxImpulse: Double = 4400

    /// How long the landed die stays on screen before `onSettled` fires (and
    /// the result sheet slides up over it). Cinematic holds long enough to
    /// register the number and any glow/crack; Quick keeps only a token beat
    /// so "just tell me" stays fast (PLAN.md §1.3).
    @ObservationIgnored private let cinematicHold: Double = 0.9
    @ObservationIgnored private let quickHold: Double = 0.3

    @ObservationIgnored private var scheduled: [DispatchWorkItem] = []

    // MARK: - Public API

    /// Perform a normal single-die roll. `impulse` (deg/s) only matters in
    /// cinematic mode — higher spin = a longer, faster tumble.
    func roll(result: RollResult,
              style: RollStyle,
              impulse: Double = defaultImpulse,
              onSettled: @escaping () -> Void) {
        roll(landingOn: result.usedRoll, asUsedDieFor: result,
             style: style, impulse: impulse, onSettled: onSettled)
    }

    /// Roll one die of an advantage/disadvantage pair (or a single die, via
    /// the convenience above). The die tumbles and lands showing `value`.
    ///
    /// Pass the `RollResult` in `asUsedDieFor` only for the die that counts:
    /// that one plays the haptic ticks + result haptic, glows/cracks on
    /// nat 20/1, and fires `onSettled`. Pass `nil` for the unused die — it
    /// tumbles silently and just lands on its value.
    func roll(landingOn value: Int,
              asUsedDieFor result: RollResult?,
              style: RollStyle,
              impulse: Double = defaultImpulse,
              clockwise: Bool = true,
              onSettled: (() -> Void)? = nil) {
        guard !isRolling else { return }
        cancelPending()
        isRolling = true
        hasLanded = false
        glow = false
        cracked = false

        switch style {
        case .quick:
            rollQuick(value: value, result: result, onSettled: onSettled)
        case .cinematic:
            rollCinematic(value: value, result: result, impulse: impulse,
                          clockwise: clockwise, onSettled: onSettled)
        }
    }

    /// Preview spin from crown movement while idle (before committing a roll).
    /// The second die of a pair previews with `ticks: false` so the crown
    /// doesn't double-buzz.
    func previewSpin(ticks: Bool = true) {
        guard !isRolling else { return }
        displayedFace = Int.random(in: 1...20)
        if ticks { Haptics.tick() }
    }

    func reset() {
        cancelPending()
        isRolling = false
        hasLanded = false
        glow = false
        cracked = false
    }

    // MARK: - Quick

    private func rollQuick(value: Int, result: RollResult?, onSettled: (() -> Void)?) {
        let swaps = 7
        let interval = 0.06
        for i in 0..<swaps {
            schedule(after: Double(i) * interval) { [weak self] in
                guard let self else { return }
                let isLast = (i == swaps - 1)
                withAnimation(.easeInOut(duration: 0.05)) {
                    self.displayedFace = isLast ? value : Int.random(in: 1...20)
                }
                if result != nil { Haptics.tick() }
            }
        }
        schedule(after: Double(swaps) * interval + 0.05) { [weak self] in
            guard let self else { return }
            self.settle(value: value, result: result, hold: self.quickHold, onSettled: onSettled)
        }
    }

    // MARK: - Cinematic

    private func rollCinematic(value: Int, result: RollResult?, impulse omega0: Double,
                               clockwise: Bool, onSettled: (() -> Void)?) {
        let plan = Plan(omega0: omega0, k: k, omegaMin: omegaMin,
                        stepDegrees: stepDegrees, maxSwaps: maxSwaps)

        // Visual rotation: spin to a multiple of 360° so the die (and its
        // number) rests upright. Land just short, then spring in to settle.
        // The unused die of a pair spins counter-clockwise so the two don't
        // tumble in lockstep.
        let direction: Double = clockwise ? 1 : -1
        let restAngle = (plan.totalRotation / 360).rounded() * 360 * direction
        let approach = restAngle - 12 * direction

        withAnimation(.easeOut(duration: plan.duration)) {
            rotation = approach
        }

        // Discrete face swaps + haptic ticks, timed by the decay model so the
        // cadence slows with the die. All faces are random — the true value is
        // only painted once the die has visibly stopped (in `settle`), so the
        // result can't be read off a still-tumbling die.
        for t in plan.swapTimes {
            schedule(after: t) { [weak self] in
                guard let self else { return }
                withAnimation(.easeInOut(duration: 0.04)) {
                    self.displayedFace = Int.random(in: 1...20)
                }
                if result != nil { Haptics.tick() }
            }
        }

        // Spring settle into the upright slot.
        schedule(after: plan.duration) { [weak self] in
            withAnimation(.spring(response: 0.4, dampingFraction: 0.45)) {
                self?.rotation = restAngle
            }
        }

        // Paint the result once the spring has visibly come to rest.
        schedule(after: plan.duration + 0.5) { [weak self] in
            guard let self else { return }
            self.settle(value: value, result: result, hold: self.cinematicHold, onSettled: onSettled)
        }
    }

    /// The die has stopped: paint its value onto the settled face and — for
    /// the used die only — fire the result haptic and any glow/crack, then
    /// hold before handing control back (so the result sheet doesn't cover
    /// the landed die immediately).
    private func settle(value: Int, result: RollResult?, hold: Double, onSettled: (() -> Void)?) {
        displayedFace = value
        hasLanded = true
        if let result {
            withAnimation(.easeOut(duration: 0.25)) {
                glow = result.isNat20
                cracked = result.isNat1
            }
            Haptics.forResult(result)
        }
        schedule(after: hold) { [weak self] in
            self?.isRolling = false
            onSettled?()
        }
    }

    // MARK: - Scheduling

    private func schedule(after delay: Double, _ block: @escaping () -> Void) {
        let work = DispatchWorkItem(block: block)
        scheduled.append(work)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func cancelPending() {
        scheduled.forEach { $0.cancel() }
        scheduled.removeAll()
    }

    // MARK: - Motion model

    /// A precomputed tumble: total rotation, duration, and the times at which
    /// the face swaps (which also fire haptic ticks).
    private struct Plan {
        let totalRotation: Double
        let duration: Double
        let swapTimes: [Double]

        init(omega0: Double, k: Double, omegaMin: Double, stepDegrees: Double, maxSwaps: Int) {
            // θ(t) = (ω₀/k)(1 − e^(−k·t)); asymptotic total rotation θ∞ = ω₀/k.
            let thetaInfinity = omega0 / k
            self.totalRotation = thetaInfinity

            // Stop when ω decays to ωmin: T = (1/k)·ln(ω₀/ωmin).
            self.duration = (1.0 / k) * log(omega0 / omegaMin)

            // Face swaps at every `stepDegrees` of accumulated rotation.
            // θ = i·step  ⇒  t_i = −(1/k)·ln(1 − i·step/θ∞).
            var times: [Double] = []
            var i = 1
            while Double(i) * stepDegrees < thetaInfinity && i <= maxSwaps {
                let frac = Double(i) * stepDegrees / thetaInfinity
                let t = -(1.0 / k) * log(1 - frac)
                if t >= duration { break }
                times.append(t)
                i += 1
            }
            // Guarantee at least one swap near the end so even the weakest
            // flick visibly changes the face.
            times.append(max(duration - 0.05, times.last ?? 0))
            self.swapTimes = times
        }
    }
}

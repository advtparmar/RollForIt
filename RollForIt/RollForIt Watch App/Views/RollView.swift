import SwiftUI

/// The roll screen: pick a DC and mode, then spin the Digital Crown or tap to
/// roll a d20 (PLAN.md §1.2, §1.3, §1.4). Quick vs Cinematic is chosen in
/// Settings and can be toggled with a long-press.
struct RollView: View {
    let decision: Decision
    @Environment(AppStore.self) private var store
    @AppStorage("rollStyle") private var style: RollStyle = .cinematic

    @State private var difficulty: Difficulty
    @State private var mode: RollMode = .normal
    // Advantage/disadvantage shows two dice: `roller` drives the left die
    // (dice[0]) and also the single die in normal mode; `secondRoller` drives
    // the right die (dice[1]). Whichever holds the *used* value gets the
    // haptics/glow and the settled callback; `usedIndex` says which that is
    // so the other die can be dimmed once it lands.
    @State private var roller = DieRoller()
    @State private var secondRoller = DieRoller()
    @State private var usedIndex: Int?

    // Digital Crown → impulse. We track step velocity to map "spin harder =
    // roll harder" (PLAN.md §1.3).
    @State private var crownValue: Double = 0
    @State private var lastCrownStep: Int = 0
    @State private var lastCrownTime: Date = .distantPast
    @State private var crownVelocity: Double = 0   // steps / second

    @State private var styleToast: String?
    @State private var presented: PresentedResult?

    init(decision: Decision) {
        self.decision = decision
        _difficulty = State(initialValue: Difficulty.nearest(to: decision.defaultDC))
    }

    private var modifier: Int { store.character.modifier(decision.ability) }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                header
                die
                controls
                Button(action: rollTapped) {
                    Text(isRolling ? "Rolling…" : "Roll")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isRolling)
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle(decision.name)
        .navigationBarTitleDisplayMode(.inline)
        .focusable(!isRolling)
        .digitalCrownRotation(
            $crownValue,
            from: 0, through: 100_000, by: 1,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: crownValue) { _, newValue in handleCrown(newValue) }
        .overlay(alignment: .top) { styleToastView }
        .sheet(item: $presented) { item in
            ResultView(result: item.result, decision: decision)
        }
        .onDisappear {
            roller.reset()
            secondRoller.reset()
        }
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(spacing: 2) {
            Label(decision.ability.title, systemImage: decision.ability.symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Modifier \(signed(modifier))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var isRolling: Bool { roller.isRolling || secondRoller.isRolling }

    @ViewBuilder
    private var die: some View {
        Group {
            if style == .cinematic {
                if mode == .normal {
                    CinematicDieView(
                        face: roller.displayedFace,
                        rotation: roller.rotation,
                        glow: roller.glow,
                        cracked: roller.cracked
                    )
                    .frame(height: 116)
                } else {
                    // Two dice side by side (PLAN.md §5.3). The die that
                    // doesn't count fades once it lands: under advantage the
                    // lower die dims, under disadvantage the higher one.
                    HStack(spacing: 10) {
                        pairDie(roller, dimmed: usedIndex == 1)
                        pairDie(secondRoller, dimmed: usedIndex == 0)
                    }
                    .frame(height: 88)
                }
            } else {
                QuickDieFace(face: roller.displayedFace)
                    .frame(height: 96)
            }
        }
        // Long-press to switch roll style on the fly (PLAN.md §1.3).
        .onLongPressGesture(minimumDuration: 0.4) { toggleStyle() }
    }

    private func pairDie(_ die: DieRoller, dimmed: Bool) -> some View {
        CinematicDieView(
            face: die.displayedFace,
            rotation: die.rotation,
            glow: die.glow,
            cracked: die.cracked,
            size: 76
        )
        .opacity(dimmed && die.hasLanded ? 0.35 : 1.0)
        .scaleEffect(dimmed && die.hasLanded ? 0.85 : 1.0)
        .animation(.easeOut(duration: 0.25), value: die.hasLanded)
    }

    private var controls: some View {
        VStack(spacing: 6) {
            Picker("Difficulty", selection: $difficulty) {
                ForEach(Difficulty.allCases) { d in Text(d.fullLabel).tag(d) }
            }
            .pickerStyle(.navigationLink)
            .disabled(isRolling)

            Picker("Mode", selection: $mode) {
                ForEach(RollMode.allCases) { m in
                    Label(m.label, systemImage: m.symbol).tag(m)
                }
            }
            .pickerStyle(.navigationLink)
            .disabled(isRolling)
        }
    }

    @ViewBuilder
    private var styleToastView: some View {
        if let styleToast {
            Text(styleToast)
                .font(.caption2.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    // MARK: - Actions

    private func rollTapped() {
        let impulse = impulseFromCrown()
        performRoll(impulse: impulse)
    }

    private func performRoll(impulse: Double) {
        guard !isRolling else { return }
        let result = RollResult.roll(modifier: modifier, dc: difficulty.rawValue, mode: mode)
        // Record only once the die has settled and been seen — backing out
        // mid-tumble must not log a roll (or charge XP/compliance) for a
        // result that was never shown.
        let finish = {
            store.record(result, for: decision)
            presented = PresentedResult(result: result)
        }

        if style == .cinematic && result.dice.count == 2 {
            // Two dice: each lands on its own raw value; only the used one
            // carries the haptics, glow/crack, and the settled callback. (On
            // a tie both dice show the used value — treating the left as used
            // is then purely cosmetic.) The unused die gets a slightly weaker,
            // counter-rotating tumble so the pair doesn't move in lockstep.
            let used = result.dice.firstIndex(of: result.usedRoll) ?? 0
            usedIndex = used
            roller.roll(landingOn: result.dice[0],
                        asUsedDieFor: used == 0 ? result : nil,
                        style: style, impulse: impulse,
                        onSettled: used == 0 ? finish : nil)
            secondRoller.roll(landingOn: result.dice[1],
                              asUsedDieFor: used == 1 ? result : nil,
                              style: style, impulse: impulse * 0.86,
                              clockwise: false,
                              onSettled: used == 1 ? finish : nil)
        } else {
            usedIndex = nil
            roller.roll(result: result, style: style, impulse: impulse, onSettled: finish)
        }
    }

    private func toggleStyle() {
        guard !isRolling else { return }
        style = style.toggled
        Haptics.play(.click)
        withAnimation { styleToast = style.label }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation { if styleToast == style.label { styleToast = nil } }
        }
    }

    // MARK: - Digital Crown

    private func handleCrown(_ newValue: Double) {
        guard !isRolling else { return }
        let step = Int(newValue)
        guard step != lastCrownStep else { return }

        let now = Date()
        let dt = now.timeIntervalSince(lastCrownTime)
        if dt > 0 && dt < 0.5 {
            let instantaneous = Double(abs(step - lastCrownStep)) / dt
            // Smooth so a flick doesn't spike wildly.
            crownVelocity = crownVelocity * 0.6 + instantaneous * 0.4
        } else {
            crownVelocity = 0
        }
        lastCrownStep = step
        lastCrownTime = now

        // A fast flick rolls directly (PLAN.md §1.4 — spin the crown to roll).
        if crownVelocity > 22 {
            performRoll(impulse: impulseFromCrown())
        } else {
            roller.previewSpin()
            if style == .cinematic && mode != .normal {
                secondRoller.previewSpin(ticks: false)
            }
        }
    }

    /// Map crown step-velocity to an angular impulse for the tumble.
    private func impulseFromCrown() -> Double {
        guard crownVelocity > 4 else { return DieRoller.defaultImpulse }
        let scaled = DieRoller.minImpulse + crownVelocity * 45
        return min(DieRoller.maxImpulse, max(DieRoller.minImpulse, scaled))
    }

    private func signed(_ n: Int) -> String { n >= 0 ? "+\(n)" : "\(n)" }
}

/// The plain number face used in Quick mode.
private struct QuickDieFace: View {
    let face: Int
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.tint.opacity(0.18))
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.tint, lineWidth: 2)
            Text("\(face)")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 8)
    }
}

/// Identifiable wrapper so a `RollResult` can drive `.sheet(item:)`.
private struct PresentedResult: Identifiable {
    let id = UUID()
    let result: RollResult
}

#Preview {
    NavigationStack {
        RollView(decision: Decision.starters[0])
            .environment(AppStore())
    }
}

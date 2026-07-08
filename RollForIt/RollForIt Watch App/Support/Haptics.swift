import WatchKit

/// Thin wrapper around WatchKit haptics (PLAN.md §Tech choices).
enum Haptics {
    static func play(_ type: WKHapticType) {
        WKInterfaceDevice.current().play(type)
    }

    /// A crown "detent" tick used while spinning the die.
    static func tick() { play(.click) }

    /// Fire the appropriate haptic for a finished roll.
    static func forResult(_ result: RollResult) {
        if result.isNat20 {
            play(.success)
        } else if result.isNat1 {
            play(.failure)
        } else if result.isSuccess {
            play(.notification)
        } else {
            play(.retry)
        }
    }
}

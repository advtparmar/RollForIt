import Foundation

/// How much ceremony the roll gets (PLAN.md §1.3).
enum RollStyle: String, CaseIterable, Identifiable {
    /// Number-shuffle only; answer in under a second.
    case quick
    /// A d20 tumbles, spins, and settles on its face.
    case cinematic

    var id: String { rawValue }

    var label: String {
        switch self {
        case .quick:     return "Quick"
        case .cinematic: return "Cinematic"
        }
    }

    var symbol: String {
        switch self {
        case .quick:     return "bolt"
        case .cinematic: return "dice"
        }
    }

    var blurb: String {
        switch self {
        case .quick:     return "Just the number, fast"
        case .cinematic: return "Watch the die tumble"
        }
    }

    var toggled: RollStyle { self == .quick ? .cinematic : .quick }
}

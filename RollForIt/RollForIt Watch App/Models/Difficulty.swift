import Foundation

/// The Difficulty Class you roll against. Straight from 5e (PLAN.md §1.2).
enum Difficulty: Int, CaseIterable, Identifiable {
    case easy   = 10
    case medium = 15
    case hard   = 20

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .easy:   return "Easy"
        case .medium: return "Medium"
        case .hard:   return "Hard"
        }
    }

    /// "Easy · DC 10"
    var fullLabel: String { "\(label) · DC \(rawValue)" }

    /// Nearest preset for an arbitrary DC value (used when replaying history).
    static func nearest(to dc: Int) -> Difficulty {
        allCases.min(by: { abs($0.rawValue - dc) < abs($1.rawValue - dc) }) ?? .medium
    }
}

/// Advantage / disadvantage — roll 2d20 and take highest / lowest (PLAN.md §1.2).
enum RollMode: String, CaseIterable, Identifiable {
    case disadvantage
    case normal
    case advantage

    var id: String { rawValue }

    var label: String {
        switch self {
        case .disadvantage: return "Disadv."
        case .normal:       return "Normal"
        case .advantage:    return "Advant."
        }
    }

    var symbol: String {
        switch self {
        case .disadvantage: return "arrow.down.circle"
        case .normal:       return "circle"
        case .advantage:    return "arrow.up.circle"
        }
    }
}

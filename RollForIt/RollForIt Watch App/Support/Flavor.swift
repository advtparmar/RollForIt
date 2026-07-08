import Foundation

/// Flavor-text pools for result screens (PLAN.md §1.2 / §5).
enum Flavor {
    static let nat20 = [
        "Do it, and do it with style.",
        "The dice bless you. Go.",
        "A perfect roll. No excuses left."
    ]

    static let nat1 = [
        "The dice have spoken. Sit down.",
        "Catastrophe. Maybe next time.",
        "Even the gods facepalmed."
    ]

    static let success = [
        "The dice are with you. Go.",
        "Fate says yes.",
        "You've earned this one."
    ]

    static let failure = [
        "Not today. The dice say no.",
        "Fate says wait.",
        "Hold the line — you fell short."
    ]

    static func line(for result: RollResult) -> String {
        let pool: [String]
        if result.isNat20 { pool = nat20 }
        else if result.isNat1 { pool = nat1 }
        else if result.isSuccess { pool = success }
        else { pool = failure }
        return pool.randomElement() ?? ""
    }
}

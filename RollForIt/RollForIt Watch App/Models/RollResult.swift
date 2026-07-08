import Foundation

/// The outcome of a single d20 check against a DC.
struct RollResult: Equatable {
    /// The raw d20 dice rolled (1 for normal, 2 for advantage/disadvantage).
    let dice: [Int]
    /// The die actually used after applying advantage/disadvantage.
    let usedRoll: Int
    let modifier: Int
    let dc: Int
    let mode: RollMode

    var total: Int { usedRoll + modifier }
    var isSuccess: Bool { total >= dc }
    var isNat20: Bool { usedRoll == 20 }
    var isNat1: Bool { usedRoll == 1 }

    /// "17 + 2 = 19" style summary.
    var mathText: String {
        let sign = modifier >= 0 ? "+ \(modifier)" : "- \(abs(modifier))"
        return "\(usedRoll) \(sign) = \(total)"
    }

    /// Roll a d20 check. Advantage rolls 2d20 keep highest; disadvantage keeps lowest.
    static func roll(modifier: Int, dc: Int, mode: RollMode) -> RollResult {
        func d20() -> Int { Int.random(in: 1...20) }
        let dice: [Int]
        let used: Int
        switch mode {
        case .normal:
            let a = d20()
            dice = [a]
            used = a
        case .advantage:
            let a = d20(), b = d20()
            dice = [a, b]
            used = max(a, b)
        case .disadvantage:
            let a = d20(), b = d20()
            dice = [a, b]
            used = min(a, b)
        }
        return RollResult(dice: dice, usedRoll: used, modifier: modifier, dc: dc, mode: mode)
    }
}

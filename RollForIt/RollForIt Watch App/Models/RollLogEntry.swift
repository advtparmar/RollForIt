import Foundation

/// A journal entry for one roll (PLAN.md §1.4 / §4 — history & compliance).
struct RollLogEntry: Identifiable, Codable, Equatable {
    var id: UUID
    var decisionName: String
    var abilityTitle: String
    var usedRoll: Int
    var modifier: Int
    var dc: Int
    var total: Int
    var success: Bool
    var isNat20: Bool
    var isNat1: Bool
    var timestamp: Date
    /// Did the user obey the dice? Nil until they answer the follow-up.
    var obeyed: Bool?

    init(from result: RollResult, decision: Decision, at date: Date = Date()) {
        self.id = UUID()
        self.decisionName = decision.name
        self.abilityTitle = decision.ability.title
        self.usedRoll = result.usedRoll
        self.modifier = result.modifier
        self.dc = result.dc
        self.total = result.total
        self.success = result.isSuccess
        self.isNat20 = result.isNat20
        self.isNat1 = result.isNat1
        self.timestamp = date
        self.obeyed = nil
    }
}

import Foundation

/// A preset decision the user can roll on, e.g. "Run more?".
struct Decision: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var ability: Ability
    var defaultDC: Int

    init(id: UUID = UUID(),
         name: String,
         ability: Ability,
         defaultDC: Int = Difficulty.medium.rawValue) {
        self.id = id
        self.name = name
        self.ability = ability
        self.defaultDC = defaultDC
    }

    /// Starter presets shown on first launch (PLAN.md §1.3 / §3).
    static let starters: [Decision] = [
        Decision(name: "Run more?",        ability: .stamina,   defaultDC: Difficulty.medium.rawValue),
        Decision(name: "Skip dessert?",    ability: .willpower, defaultDC: Difficulty.hard.rawValue),
        Decision(name: "Send that text?",  ability: .charm,     defaultDC: Difficulty.easy.rawValue),
        Decision(name: "Start the task?",  ability: .wisdom,    defaultDC: Difficulty.medium.rawValue),
        Decision(name: "One more episode?", ability: .willpower, defaultDC: Difficulty.easy.rawValue)
    ]
}

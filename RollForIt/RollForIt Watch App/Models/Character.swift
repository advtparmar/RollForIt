import Foundation

/// The player's character sheet: a name, four ability scores, and earned XP.
struct Character: Codable, Equatable {
    var name: String
    /// Ability scores, 1...20. Standard 5e range.
    var scores: [Ability: Int]
    var xp: Int

    init(name: String = "Adventurer",
         scores: [Ability: Int]? = nil,
         xp: Int = 0) {
        self.name = name
        self.scores = scores ?? Dictionary(uniqueKeysWithValues: Ability.allCases.map { ($0, 10) })
        self.xp = xp
    }

    /// Raw ability score, defaulting to the 5e average of 10.
    func score(_ ability: Ability) -> Int {
        scores[ability] ?? 10
    }

    /// Standard 5e ability modifier: floor((score - 10) / 2).
    /// Swift integer division truncates toward zero, so we floor explicitly
    /// to get the correct negative modifiers (e.g. score 7 -> -2, not -1).
    func modifier(_ ability: Ability) -> Int {
        Int(floor(Double(score(ability) - 10) / 2.0))
    }

    /// Modifier formatted with an explicit sign, e.g. "+3" or "-1".
    func modifierText(_ ability: Ability) -> String {
        let m = modifier(ability)
        return m >= 0 ? "+\(m)" : "\(m)"
    }

    // MARK: - Leveling

    /// Simple XP table: a new level every 100 XP. Level 1 at 0 XP.
    var level: Int { 1 + xp / 100 }

    /// XP into the current level (0...99).
    var xpIntoLevel: Int { xp % 100 }

    /// XP needed to reach the next level.
    var xpForNextLevel: Int { 100 - xpIntoLevel }
}

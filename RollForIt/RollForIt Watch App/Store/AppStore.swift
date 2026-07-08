import Foundation
import Observation

/// The single source of truth for the app: character, presets, and history.
/// Persists everything as JSON in the app's Documents directory (PLAN.md §2 —
/// "plain JSON in app storage for v1"). Simpler and more robust than SwiftData
/// for a first build.
@Observable
final class AppStore {
    var character: Character
    var decisions: [Decision]
    var history: [RollLogEntry]

    /// A level-up the UI should present (set when XP crosses a threshold).
    var pendingLevelUps: Int = 0

    @ObservationIgnored private let fileURL: URL

    // MARK: - Init / load

    init(filename: String = "rollforit_state.json") {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.fileURL = dir.appendingPathComponent(filename)

        if let data = try? Data(contentsOf: fileURL),
           let state = try? JSONDecoder().decode(PersistedState.self, from: data) {
            self.character = state.character
            self.decisions = state.decisions
            self.history = state.history
        } else {
            // First launch — seed with defaults.
            self.character = Character()
            self.decisions = Decision.starters
            self.history = []
        }
    }

    // MARK: - Mutations

    /// Record a completed roll and award XP. Returns the saved entry so the
    /// UI can offer an "obeyed?" follow-up.
    @discardableResult
    func record(_ result: RollResult, for decision: Decision) -> RollLogEntry {
        let entry = RollLogEntry(from: result, decision: decision)
        history.insert(entry, at: 0)
        save()
        return entry
    }

    /// Mark whether the user obeyed the dice and grant XP accordingly
    /// (PLAN.md §4 — +10 per obeyed roll, +25 for nat 20s).
    func setObeyed(_ obeyed: Bool, for entryID: RollLogEntry.ID) {
        guard let idx = history.firstIndex(where: { $0.id == entryID }) else { return }
        // Only award XP the first time an entry is answered.
        let alreadyAnswered = history[idx].obeyed != nil
        history[idx].obeyed = obeyed

        if obeyed && !alreadyAnswered {
            var gain = 10
            if history[idx].isNat20 { gain += 15 }
            awardXP(gain)
        }
        save()
    }

    func updateCharacter(_ newValue: Character) {
        character = newValue
        save()
    }

    func setScore(_ ability: Ability, to value: Int) {
        character.scores[ability] = min(20, max(1, value))
        save()
    }

    func applyLevelUp(to ability: Ability) {
        guard pendingLevelUps > 0 else { return }
        character.scores[ability] = min(20, character.score(ability) + 1)
        pendingLevelUps -= 1
        save()
    }

    // MARK: - Decisions CRUD

    func addDecision(_ decision: Decision) {
        decisions.append(decision)
        save()
    }

    func updateDecision(_ decision: Decision) {
        guard let idx = decisions.firstIndex(where: { $0.id == decision.id }) else { return }
        decisions[idx] = decision
        save()
    }

    func deleteDecision(at offsets: IndexSet) {
        decisions.remove(atOffsets: offsets)
        save()
    }

    // MARK: - Derived stats

    /// Fraction of answered rolls the user obeyed, 0...1. Nil if none answered.
    var complianceRate: Double? {
        let answered = history.filter { $0.obeyed != nil }
        guard !answered.isEmpty else { return nil }
        let obeyed = answered.filter { $0.obeyed == true }.count
        return Double(obeyed) / Double(answered.count)
    }

    // MARK: - XP

    private func awardXP(_ amount: Int) {
        let before = character.level
        character.xp += amount
        let after = character.level
        if after > before { pendingLevelUps += (after - before) }
    }

    // MARK: - Persistence

    private func save() {
        let state = PersistedState(character: character, decisions: decisions, history: history)
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    private struct PersistedState: Codable {
        var character: Character
        var decisions: [Decision]
        var history: [RollLogEntry]
    }
}

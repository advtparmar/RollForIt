import SwiftUI

/// View + edit the character sheet: name, four ability scores, XP/level
/// (PLAN.md §2). Scores are crown-scrollable steppers — friendly on a watch.
struct CharacterSheetView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        List {
            Section {
                LabeledContent("Name") {
                    TextField("Name", text: Binding(
                        get: { store.character.name },
                        set: { store.character.name = $0; store.updateCharacter(store.character) }
                    ))
                    .multilineTextAlignment(.trailing)
                }
            }

            Section("Level \(store.character.level)") {
                ProgressView(value: Double(store.character.xpIntoLevel), total: 100) {
                    Text("\(store.character.xp) XP")
                        .font(.caption2)
                } currentValueLabel: {
                    Text("\(store.character.xpForNextLevel) to next")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Abilities") {
                ForEach(Ability.allCases) { ability in
                    AbilityStepper(ability: ability)
                }
            }
        }
        .navigationTitle("Character")
    }
}

private struct AbilityStepper: View {
    @Environment(AppStore.self) private var store
    let ability: Ability

    private var score: Int { store.character.score(ability) }
    private var modifier: Int { store.character.modifier(ability) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(ability.title, systemImage: ability.symbol)
                    .font(.footnote)
                Spacer()
                Text("\(score)")
                    .font(.headline.monospacedDigit())
                Text(modifier >= 0 ? "(+\(modifier))" : "(\(modifier))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Stepper(
                value: Binding(
                    get: { score },
                    set: { store.setScore(ability, to: $0) }
                ),
                in: 1...20
            ) {
                Text(ability.blurb)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack {
        CharacterSheetView()
            .environment(AppStore())
    }
}

import SwiftUI

/// Shown when the character gains a level: pick a stat to add +1 (PLAN.md §4).
struct LevelUpOverlay: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.black.opacity(0.85))
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 8) {
                    Text("LEVEL \(store.character.level)!")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.yellow)
                    Text("Add +1 to an ability")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ForEach(Ability.allCases) { ability in
                        Button {
                            withAnimation { store.applyLevelUp(to: ability) }
                        } label: {
                            HStack {
                                Label(ability.title, systemImage: ability.symbol)
                                Spacer()
                                Text("\(store.character.score(ability)) → \(min(20, store.character.score(ability) + 1))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(8)
            }
        }
    }
}

#Preview {
    LevelUpOverlay()
        .environment(AppStore())
}

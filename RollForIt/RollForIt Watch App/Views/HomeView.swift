import SwiftUI

/// The home screen: a list of preset decisions plus entry points to the
/// character sheet and history (PLAN.md §3 — the product loop).
struct HomeView: View {
    @Environment(AppStore.self) private var store
    @State private var editingDecision: Decision?
    @State private var showingNewDecision = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.decisions) { decision in
                        NavigationLink(value: decision) {
                            DecisionRow(decision: decision)
                        }
                    }
                    .onDelete(perform: store.deleteDecision)

                    Button {
                        showingNewDecision = true
                    } label: {
                        Label("New decision", systemImage: "plus.circle")
                    }
                } header: {
                    Text("Roll on…")
                }

                Section {
                    NavigationLink {
                        CharacterSheetView()
                    } label: {
                        Label("Character", systemImage: "person.text.rectangle")
                    }
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Label("History", systemImage: "scroll")
                    }
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
            }
            .navigationTitle("Roll For It")
            .navigationDestination(for: Decision.self) { decision in
                RollView(decision: decision)
            }
            .sheet(isPresented: $showingNewDecision) {
                DecisionEditView(mode: .create)
            }
            .overlay {
                if store.pendingLevelUps > 0 {
                    LevelUpOverlay()
                }
            }
        }
    }
}

private struct DecisionRow: View {
    let decision: Decision

    var body: some View {
        HStack {
            Image(systemName: decision.ability.symbol)
                .foregroundStyle(.tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(decision.name)
                    .font(.body)
                Text("\(decision.ability.title) · DC \(decision.defaultDC)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    HomeView()
        .environment(AppStore())
}

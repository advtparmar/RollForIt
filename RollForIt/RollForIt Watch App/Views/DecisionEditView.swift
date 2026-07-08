import SwiftUI

/// Create or edit a preset decision (PLAN.md §3 — CRUD for presets).
struct DecisionEditView: View {
    enum Mode: Equatable {
        case create
        case edit(Decision)
    }

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let mode: Mode

    @State private var name: String
    @State private var ability: Ability
    @State private var difficulty: Difficulty

    private var editingID: UUID?

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .create:
            _name = State(initialValue: "")
            _ability = State(initialValue: .stamina)
            _difficulty = State(initialValue: .medium)
            editingID = nil
        case .edit(let d):
            _name = State(initialValue: d.name)
            _ability = State(initialValue: d.ability)
            _difficulty = State(initialValue: Difficulty.nearest(to: d.defaultDC))
            editingID = d.id
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Name") {
                    TextField("e.g. Run more?", text: $name)
                }
                Section("Ability") {
                    Picker("Ability", selection: $ability) {
                        ForEach(Ability.allCases) { a in
                            Label(a.title, systemImage: a.symbol).tag(a)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                Section("Default difficulty") {
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(Difficulty.allCases) { d in
                            Text(d.fullLabel).tag(d)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
            }
            .navigationTitle(editingID == nil ? "New" : "Edit")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        if let id = editingID {
            store.updateDecision(Decision(id: id, name: trimmed, ability: ability, defaultDC: difficulty.rawValue))
        } else {
            store.addDecision(Decision(name: trimmed, ability: ability, defaultDC: difficulty.rawValue))
        }
        dismiss()
    }
}

#Preview {
    DecisionEditView(mode: .create)
        .environment(AppStore())
}

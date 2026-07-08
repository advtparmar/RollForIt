import SwiftUI

/// App settings. For v1 this is just the roll-style choice (PLAN.md §1.3, §5).
struct SettingsView: View {
    @AppStorage("rollStyle") private var style: RollStyle = .cinematic

    var body: some View {
        List {
            Section {
                Picker("Roll style", selection: $style) {
                    ForEach(RollStyle.allCases) { s in
                        Label(s.label, systemImage: s.symbol).tag(s)
                    }
                }
                .pickerStyle(.inline)
            } header: {
                Text("Roll style")
            } footer: {
                Text(style.blurb + ". Long-press the die on the roll screen to switch on the fly.")
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack { SettingsView() }
}

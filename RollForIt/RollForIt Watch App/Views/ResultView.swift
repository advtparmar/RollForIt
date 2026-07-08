import SwiftUI

/// The result screen: success/failure verdict, the math, flavor text, and the
/// "did you obey?" follow-up (PLAN.md §3, §4).
struct ResultView: View {
    let result: RollResult
    let decision: Decision

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var entryID: RollLogEntry.ID?
    @State private var flavor: String = ""
    @State private var answered = false

    private var accent: Color {
        if result.isNat20 { return .yellow }
        if result.isNat1 { return .red }
        return result.isSuccess ? .green : .orange
    }

    private var verdict: String {
        if result.isNat20 { return "NAT 20!" }
        if result.isNat1 { return "NAT 1" }
        return result.isSuccess ? "SUCCESS" : "FAILURE"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text(verdict)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(accent)

                Text(result.mathText)
                    .font(.title3.monospacedDigit())
                Text("vs DC \(result.dc)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if result.mode != .normal {
                    Text("\(result.mode.label) · rolled \(result.dice.map(String.init).joined(separator: " / "))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Text(flavor)
                    .font(.footnote)
                    .italic()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                Divider()

                obeySection
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 8)
        }
        .navigationTitle(decision.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if flavor.isEmpty { flavor = Flavor.line(for: result) }
            // Record is done by RollView; grab the most recent matching entry.
            if entryID == nil { entryID = store.history.first?.id }
        }
    }

    @ViewBuilder
    private var obeySection: some View {
        if answered {
            Label("Logged", systemImage: "checkmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(.green)
            Button("Done") { dismiss() }
                .buttonStyle(.bordered)
        } else {
            Text("Did you obey the dice?")
                .font(.footnote)
            HStack {
                Button {
                    answer(true)
                } label: {
                    Label("Obeyed", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)

                Button {
                    answer(false)
                } label: {
                    Label("Vetoed", systemImage: "hand.raised")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            // In-fiction framing for a veto (PLAN.md §1.5).
            Text("A veto is always allowed — you resist the will of the dice.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func answer(_ obeyed: Bool) {
        if let id = entryID {
            store.setObeyed(obeyed, for: id)
        }
        withAnimation { answered = true }
    }
}

#Preview {
    NavigationStack {
        ResultView(
            result: RollResult(dice: [17], usedRoll: 17, modifier: 2, dc: 15, mode: .normal),
            decision: Decision.starters[0]
        )
        .environment(AppStore())
    }
}

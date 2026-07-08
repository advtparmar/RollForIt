import SwiftUI

/// The roll journal with a "fate compliance" percentage at the top
/// (PLAN.md §1.4, §4).
struct HistoryView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            if let rate = store.complianceRate {
                Section {
                    HStack {
                        Text("Fate compliance")
                            .font(.footnote)
                        Spacer()
                        Text("\(Int((rate * 100).rounded()))%")
                            .font(.headline)
                            .foregroundStyle(.tint)
                    }
                }
            }

            if store.history.isEmpty {
                ContentUnavailableView(
                    "No rolls yet",
                    systemImage: "scroll",
                    description: Text("Your rolls will appear here.")
                )
            } else {
                Section("Recent") {
                    ForEach(store.history) { entry in
                        HistoryRow(entry: entry)
                    }
                }
            }
        }
        .navigationTitle("History")
    }
}

private struct HistoryRow: View {
    let entry: RollLogEntry

    private var verdictColor: Color {
        if entry.isNat20 { return .yellow }
        if entry.isNat1 { return .red }
        return entry.success ? .green : .orange
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(entry.decisionName)
                    .font(.footnote)
                    .lineLimit(1)
                Spacer()
                Image(systemName: entry.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(verdictColor)
            }
            HStack(spacing: 4) {
                Text("\(entry.total) vs DC \(entry.dc)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                obeyedBadge
                Text(entry.timestamp, format: .dateTime.month().day())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 1)
    }

    @ViewBuilder
    private var obeyedBadge: some View {
        switch entry.obeyed {
        case .some(true):
            Image(systemName: "checkmark.seal.fill")
                .font(.caption2)
                .foregroundStyle(.green)
        case .some(false):
            Image(systemName: "hand.raised.fill")
                .font(.caption2)
                .foregroundStyle(.secondary)
        case .none:
            EmptyView()
        }
    }
}

#Preview {
    NavigationStack {
        HistoryView()
            .environment(AppStore())
    }
}

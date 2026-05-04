import Combine
import SwiftUI

struct ActionLogView: View {
    @ObservedObject var store = SharedStore.shared
    @State private var showingClearConfirmation = false
    private let refreshTimer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            // Header with Clear Log button
            HStack {
                Text("Action Log")
                    .font(.title2)
                    .bold()

                Spacer()

                Button(action: { store.reloadActionLog() }) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }

                Button(action: { showingClearConfirmation = true }) {
                    Label("Clear Log", systemImage: "trash")
                }
                .disabled(store.actionLog.isEmpty)
            }
            .padding()

            // Log entries list
            if store.actionLog.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("No log entries yet")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    Text("Classification results will appear here")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(store.actionLog) { entry in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(formatDate(entry.timestamp))
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Spacer()

                                if entry.isDryRun {
                                    Image(systemName: "eye.fill")
                                        .foregroundColor(.orange)
                                } else if entry.actionTaken.contains("Moved") {
                                    Image(systemName: "arrow.right.circle.fill")
                                        .foregroundColor(.blue)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundColor(.gray)
                                }
                            }

                            Text("Subject: \(entry.emailSubject)")
                                .font(.body)
                                .lineLimit(2)

                            if let ruleSnippet = entry.matchedRuleSnippet {
                                Text("Rule: \(ruleSnippet)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .italic()
                            }

                            if let reasoning = entry.reasoning {
                                Text(reasoning)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Text("Action: \(entry.isDryRun ? "[DRY RUN] " : "")\(entry.actionTaken)")
                                .font(.caption)
                                .foregroundColor(.primary)
                                .padding(.vertical, 4)
                                .padding(.horizontal, 8)
                                .background(
                                    entry.isDryRun
                                        ? Color.orange.opacity(0.1)
                                        : entry.actionTaken.contains("Moved")
                                            ? Color.blue.opacity(0.1)
                                            : Color.gray.opacity(0.1)
                                )
                                .cornerRadius(4)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
            }
        }
        .onAppear { store.reloadActionLog() }
        .onReceive(refreshTimer) { _ in store.reloadActionLog() }
        .alert("Clear Action Log", isPresented: $showingClearConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                store.clearLog()
            }
        } message: {
            Text("Are you sure you want to clear all log entries? This action cannot be undone.")
        }
    }

    // MARK: - Helpers

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    ActionLogView()
}

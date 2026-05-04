import Foundation
import SwiftUI
import Combine

struct LogEntry: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let emailSubject: String
    let matchedRuleSnippet: String?
    let actionTaken: String
    let reasoning: String?
    let isDryRun: Bool

    init(id: UUID = UUID(), timestamp: Date = Date(), emailSubject: String, matchedRuleSnippet: String?, actionTaken: String, reasoning: String? = nil, isDryRun: Bool = false) {
        self.id = id
        self.timestamp = timestamp
        self.emailSubject = emailSubject
        self.matchedRuleSnippet = matchedRuleSnippet
        self.actionTaken = actionTaken
        self.reasoning = reasoning
        self.isDryRun = isDryRun
    }
}

class SharedStore: ObservableObject {
    static let shared = SharedStore()

    private let defaults: UserDefaults
    private let maxLogEntries = 100

    // Keys for UserDefaults
    private let rulesKey = "rules"
    private let actionLogKey = "actionLog"
    private let ollamaBaseURLKey = "ollamaBaseURL"
    private let ollamaModelKey = "ollamaModel"
    private let dryRunEnabledKey = "dryRunEnabled"

    @Published var rules: [String] {
        didSet { saveRules() }
    }

    @Published var actionLog: [LogEntry] {
        didSet { saveActionLog() }
    }

    @Published var ollamaBaseURL: String {
        didSet { defaults.set(ollamaBaseURL, forKey: ollamaBaseURLKey) }
    }

    @Published var ollamaModel: String {
        didSet { defaults.set(ollamaModel, forKey: ollamaModelKey) }
    }

    @Published var dryRunEnabled: Bool {
        didSet { defaults.set(dryRunEnabled, forKey: dryRunEnabledKey) }
    }

    private init() {
        guard let defaults = UserDefaults(suiteName: "group.com.thgeorgiou.mailfilterwithollama") else {
            fatalError("Failed to initialize UserDefaults with App Group suite name")
        }
        self.defaults = defaults

        // Load persisted data
        self.rules = defaults.stringArray(forKey: rulesKey) ?? []
        self.actionLog = SharedStore.loadActionLog(from: defaults, key: actionLogKey)
        self.ollamaBaseURL = defaults.string(forKey: ollamaBaseURLKey) ?? ""
        self.ollamaModel = defaults.string(forKey: ollamaModelKey) ?? "llama3.2"
        self.dryRunEnabled = defaults.bool(forKey: dryRunEnabledKey)  // defaults to false
    }

    // MARK: - Rules Management

    private func saveRules() {
        defaults.set(rules, forKey: rulesKey)
    }

    func addRule(_ rule: String) {
        rules.append(rule)
    }

    func deleteRule(at index: Int) {
        guard index < rules.count else { return }
        rules.remove(at: index)
    }

    // MARK: - Action Log Management

    private static func loadActionLog(from defaults: UserDefaults, key: String) -> [LogEntry] {
        guard let data = defaults.data(forKey: key) else { return [] }
        let decoder = JSONDecoder()
        return (try? decoder.decode([LogEntry].self, from: data)) ?? []
    }

    private func saveActionLog() {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(actionLog) {
            defaults.set(data, forKey: actionLogKey)
        }
    }

    func reloadActionLog() {
        actionLog = SharedStore.loadActionLog(from: defaults, key: actionLogKey)
    }

    func addLogEntry(emailSubject: String, matchedRuleSnippet: String?, actionTaken: String, reasoning: String? = nil, isDryRun: Bool = false) {
        let entry = LogEntry(
            emailSubject: emailSubject,
            matchedRuleSnippet: matchedRuleSnippet,
            actionTaken: actionTaken,
            reasoning: reasoning,
            isDryRun: isDryRun
        )

        // Prepend new entry (most recent first)
        actionLog.insert(entry, at: 0)

        // Trim to max entries
        if actionLog.count > maxLogEntries {
            actionLog = Array(actionLog.prefix(maxLogEntries))
        }
    }

    func clearLog() {
        actionLog.removeAll()
    }
}

import SwiftUI

struct RulesAndFoldersView: View {
    @ObservedObject var store = SharedStore.shared

    @State private var testSubject = ""
    @State private var testBody = ""
    @State private var showingResult = false
    @State private var classificationResult = ""
    @State private var classificationPrompt = ""
    @State private var classificationRawResponse = ""
    @State private var isClassifying = false
    @State private var classificationError: String?

    @State private var editingRuleIndex: Int?
    @State private var editingRuleText = ""
    @State private var showingRuleEditor = false

    @State private var isTestingConnection = false
    @State private var showingConnectionResult = false
    @State private var connectionTestMessage = ""

    var body: some View {
        Form {
            // Ollama Settings Section
            Section(header: Text("Ollama Settings")) {
                TextField("Base URL", text: $store.ollamaBaseURL)
                    .textFieldStyle(.roundedBorder)

                TextField("Model", text: $store.ollamaModel)
                    .textFieldStyle(.roundedBorder)

                Toggle("Dry Run Mode", isOn: $store.dryRunEnabled)
                    .help("When enabled, classifications are logged but actions are not applied. Use this to test rules safely.")

                HStack {
                    Spacer()
                    Button(action: testConnection) {
                        if isTestingConnection {
                            ProgressView()
                                .controlSize(.small)
                                .padding(.trailing, 4)
                        }
                        Text("Test Connection")
                    }
                    .disabled(isTestingConnection || store.ollamaBaseURL.isEmpty || store.ollamaModel.isEmpty)
                }
            }

            // Rules Section
            Section(header: HStack {
                Text("Rules")
                Spacer()
                Button(action: addRule) {
                    Label("Add", systemImage: "plus")
                }
            }) {
                if store.rules.isEmpty {
                    Text("No rules configured")
                        .foregroundColor(.secondary)
                        .italic()
                } else {
                    ForEach(store.rules.indices, id: \.self) { index in
                        HStack(spacing: 8) {
                            Button(action: { editRule(at: index) }) {
                                HStack {
                                    Text(store.rules[index].isEmpty ? "Empty rule (tap to edit)" : store.rules[index])
                                        .foregroundColor(store.rules[index].isEmpty ? .secondary : .primary)
                                        .lineLimit(2)
                                        .truncationMode(.tail)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.secondary)
                                        .font(.caption)
                                }
                            }
                            .buttonStyle(.plain)

                            Button(action: { deleteRule(at: index) }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.plain)
                            .help("Delete rule")
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                deleteRule(at: index)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            // Test Classification Section
            Section(header: Text("Test Classification")) {
                TextField("Subject", text: $testSubject)
                    .textFieldStyle(.roundedBorder)

                VStack(alignment: .leading) {
                    Text("Body")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextEditor(text: $testBody)
                        .frame(minHeight: 100)
                        .border(Color.gray.opacity(0.2))
                }

                HStack {
                    Spacer()
                    Button(action: evaluateClassification) {
                        if isClassifying {
                            ProgressView()
                                .controlSize(.small)
                                .padding(.trailing, 4)
                        }
                        Text("Evaluate Now")
                    }
                    .disabled(isClassifying || store.ollamaBaseURL.isEmpty || store.ollamaModel.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .sheet(isPresented: $showingRuleEditor) {
            RuleEditorSheet(
                ruleText: $editingRuleText,
                onSave: saveEditedRule,
                onCancel: { showingRuleEditor = false }
            )
        }
        .sheet(isPresented: $showingResult) {
            EvaluationResultSheet(
                isPresented: $showingResult,
                result: classificationResult,
                prompt: classificationPrompt,
                rawResponse: classificationRawResponse,
                error: classificationError
            )
        }
        .alert("Connection Test", isPresented: $showingConnectionResult) {
            Button("OK") {
                showingConnectionResult = false
            }
        } message: {
            Text(connectionTestMessage)
        }
    }

    // MARK: - Actions

    private func addRule() {
        store.addRule("")
        editRule(at: store.rules.count - 1)
    }

    private func editRule(at index: Int) {
        guard index < store.rules.count else { return }
        editingRuleIndex = index
        editingRuleText = store.rules[index]
        showingRuleEditor = true
    }

    private func saveEditedRule() {
        if let index = editingRuleIndex, index < store.rules.count {
            store.rules[index] = editingRuleText
        }
        showingRuleEditor = false
        editingRuleIndex = nil
    }

    private func deleteRule(at index: Int) {
        guard index < store.rules.count else { return }
        store.deleteRule(at: index)
    }

    private func testConnection() {
        isTestingConnection = true

        Task {
            do {
                try await testOllamaConnection(baseURL: store.ollamaBaseURL)

                await MainActor.run {
                    connectionTestMessage = "Successfully connected to Ollama server"
                    isTestingConnection = false
                    showingConnectionResult = true
                }
            } catch {
                await MainActor.run {
                    connectionTestMessage = "Connection failed: \(error.localizedDescription)"
                    isTestingConnection = false
                    showingConnectionResult = true
                }
            }
        }
    }

    private func evaluateClassification() {
        isClassifying = true
        classificationError = nil

        Task {
            do {
                let result = try await classifyEmail(
                    subject: testSubject,
                    body: testBody,
                    rules: store.rules,
                    baseURL: store.ollamaBaseURL,
                    model: store.ollamaModel
                )

                await MainActor.run {
                    // Store prompt and raw response
                    classificationPrompt = result.prompt
                    classificationRawResponse = result.rawResponse

                    // Use EmailAction helpers
                    let prefix = store.dryRunEnabled ? "[DRY RUN] " : ""
                    classificationResult = prefix + result.action.displayText
                    store.addLogEntry(
                        emailSubject: testSubject,
                        matchedRuleSnippet: nil,
                        actionTaken: result.action.logDescription,
                        reasoning: result.reasoning,
                        isDryRun: store.dryRunEnabled
                    )

                    isClassifying = false
                    showingResult = true
                }
            } catch {
                await MainActor.run {
                    classificationError = error.localizedDescription
                    classificationPrompt = ""
                    classificationRawResponse = ""
                    isClassifying = false
                    showingResult = true
                }
            }
        }
    }
}

#Preview {
    RulesAndFoldersView()
}

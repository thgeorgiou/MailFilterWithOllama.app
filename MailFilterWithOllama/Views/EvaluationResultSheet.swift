import SwiftUI

struct EvaluationResultSheet: View {
    @Binding var isPresented: Bool
    let result: String
    let prompt: String
    let rawResponse: String
    let error: String?

    @State private var resultExpanded = true
    @State private var promptExpanded = true
    @State private var responseExpanded = true

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Evaluation Results")
                    .font(.headline)

                Spacer()

                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .imageScale(.large)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            // Content
            if let error = error {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 48))
                        .foregroundColor(.red)

                    Text("Error")
                        .font(.title2)
                        .bold()

                    Text(error)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    Button("Dismiss") {
                        isPresented = false
                    }
                    .keyboardShortcut(.defaultAction)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Classification Result Section
                        DisclosureGroup(isExpanded: $resultExpanded) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(result)
                                    .font(.system(.body, design: .default))
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(nsColor: .controlBackgroundColor))
                                    .cornerRadius(6)
                            }
                            .padding(.top, 8)
                        } label: {
                            Label("Classification Result", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .foregroundColor(.primary)
                        }

                        Divider()

                        // Prompt Section
                        DisclosureGroup(isExpanded: $promptExpanded) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(prompt)
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(nsColor: .controlBackgroundColor))
                                    .cornerRadius(6)
                            }
                            .padding(.top, 8)
                        } label: {
                            Label("Prompt Sent to Ollama", systemImage: "text.bubble.fill")
                                .font(.headline)
                                .foregroundColor(.primary)
                        }

                        Divider()

                        // Raw Response Section
                        DisclosureGroup(isExpanded: $responseExpanded) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(rawResponse)
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(nsColor: .controlBackgroundColor))
                                    .cornerRadius(6)
                            }
                            .padding(.top, 8)
                        } label: {
                            Label("Raw Response from Ollama", systemImage: "doc.text.fill")
                                .font(.headline)
                                .foregroundColor(.primary)
                        }
                    }
                    .padding()
                }
            }

            Divider()

            // Footer
            HStack {
                Spacer()
                Button("Dismiss") {
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 700, height: 600)
    }
}

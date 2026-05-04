import SwiftUI

struct RuleEditorSheet: View {
    @Binding var ruleText: String
    let onSave: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button("Cancel") {
                    onCancel()
                }

                Spacer()

                Text("Edit Rule")
                    .font(.headline)

                Spacer()

                Button("Save") {
                    onSave()
                }
                .keyboardShortcut(.return, modifiers: .command)
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            // Text Editor
            VStack(alignment: .leading, spacing: 8) {
                Text("Enter your filtering rule:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                TextEditor(text: $ruleText)
                    .font(.body)
                    .frame(minHeight: 200)
                    .border(Color.gray.opacity(0.2))
            }
            .padding()
        }
        .frame(width: 500, height: 350)
    }
}

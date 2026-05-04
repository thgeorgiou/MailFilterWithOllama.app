//
//  MessageActionHandler.swift
//  MailExtension
//
//  Created by Thanasis Georgiou on 2026-04-16.
//

import MailKit

class MessageActionHandler: NSObject, MEMessageActionHandler {

    static let shared = MessageActionHandler()

    func decideAction(for message: MEMessage, completionHandler: @escaping (MEMessageActionDecision?) -> Void) {
        let store = SharedStore.shared

        // Check if we have rules configured
        guard !store.rules.isEmpty else {
            completionHandler(nil)
            return
        }

        // Check if Ollama is configured
        guard !store.ollamaBaseURL.isEmpty, !store.ollamaModel.isEmpty else {
            completionHandler(nil)
            return
        }

        // Extract email content
        let subject = message.subject
        let from = message.fromAddress.rawString
        let body = extractBody(from: message)

        // Build email content for classification
        let emailContent = """
        From: \(from)

        \(body)
        """

        // Run classification asynchronously
        Task {
            do {
                let result = try await classifyEmail(
                    subject: subject,
                    body: emailContent,
                    rules: store.rules,
                    baseURL: store.ollamaBaseURL,
                    model: store.ollamaModel
                )

                // Log the action
                store.addLogEntry(
                    emailSubject: subject,
                    matchedRuleSnippet: nil,
                    actionTaken: result.action.logDescription,
                    reasoning: result.reasoning,
                    isDryRun: store.dryRunEnabled
                )

                // If dry-run is enabled, don't apply the action
                if store.dryRunEnabled {
                    completionHandler(nil)
                    return
                }

                // Apply the action
                let decision = self.makeDecision(for: result.action)
                completionHandler(decision)

            } catch {
                // Log the error and take no action
                store.addLogEntry(
                    emailSubject: subject,
                    matchedRuleSnippet: nil,
                    actionTaken: "Error: \(error.localizedDescription)",
                    isDryRun: store.dryRunEnabled
                )
                completionHandler(nil)
            }
        }
    }

    private func extractBody(from message: MEMessage) -> String {
        guard let rawData = message.rawData,
              let rawString = String(data: rawData, encoding: .utf8) else {
            return ""
        }

        // Simple extraction: find the blank line that separates headers from body
        // In MIME format, headers and body are separated by \r\n\r\n or \n\n
        if let range = rawString.range(of: "\r\n\r\n") {
            return String(rawString[range.upperBound...])
        } else if let range = rawString.range(of: "\n\n") {
            return String(rawString[range.upperBound...])
        }

        return rawString
    }

    private func makeDecision(for action: EmailAction) -> MEMessageActionDecision? {
        switch action {
        case .spam:
            return MEMessageActionDecision.action(.moveToJunk)

        case .trash:
            return MEMessageActionDecision.action(.moveToTrash)

        case .read:
            return MEMessageActionDecision.action(.markAsRead)

        case .flag:
            return MEMessageActionDecision.action(MEMessageAction.flag(.red))

        case .none:
            return nil
        }
    }
}

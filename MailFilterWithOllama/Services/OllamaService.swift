import Foundation

func classifyEmail(
    subject: String,
    body: String,
    rules: [String],
    baseURL: String,
    model: String
) async throws -> ClassificationResult {
    // Validate URL
    guard let url = URL(string: "\(baseURL)/api/generate") else {
        throw OllamaError.invalidURL
    }

    // Build the prompt
    let prompt = buildClassificationPrompt(subject: subject, body: body, rules: rules)

    // Create the request
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    let requestBody = OllamaRequest(
        model: model,
        prompt: prompt,
        stream: false,
        format: "json"
    )

    let encoder = JSONEncoder()
    request.httpBody = try encoder.encode(requestBody)

    // Make the API call
    let (data, response) = try await URLSession.shared.data(for: request)

    // Check response
    guard let httpResponse = response as? HTTPURLResponse,
          (200...299).contains(httpResponse.statusCode) else {
        throw OllamaError.invalidResponse
    }

    // Decode Ollama response
    let decoder = JSONDecoder()
    guard let ollamaResponse = try? decoder.decode(OllamaResponse.self, from: data) else {
        throw OllamaError.decodingError
    }

    // Parse the inner JSON response
    guard let responseData = ollamaResponse.response.data(using: .utf8) else {
        throw OllamaError.emptyResponse
    }

    guard let emailAction = try? decoder.decode(EmailAction.self, from: responseData) else {
        throw OllamaError.decodingError
    }

    let reasoning = (try? decoder.decode(ReasoningResponse.self, from: responseData))?.reasoning

    return ClassificationResult(
        action: emailAction,
        reasoning: reasoning,
        prompt: prompt,
        rawResponse: ollamaResponse.response
    )
}

func buildClassificationPrompt(subject: String, body: String, rules: [String]) -> String {
    var prompt = """
    You are an email classifier.
    Analyze the email and decide what action to take based on the rules.
    Respond only with JSON, no other text.
    The JSON template: `{"action": "spam", "reasoning": "..."}`.
    Include brief reasoning behind your decision in the `reasoning` key.
    If the mail matches none of the rules, you should always use `none` as the action.

    Available actions:
    <action>spam</action> # Move to spam/junk folder
    <action>trash</action> # Move to trash
    <action>mark_as_read</action> # Mark the mail as read
    <action>flag</action> # Flag the mail for attention
    <action>none</action> # Take no action

    <rules>
    """

    for (index, rule) in rules.enumerated() {
        prompt += "\n<rule index=\(index + 1)>\(rule)</rule>"
    }

    prompt += """

    </rules>
    <email>
    <subject>\(subject)</subject>
    <body>
    \(body)
    </body>
    </email>
    """

    return prompt
}

func testOllamaConnection(baseURL: String) async throws {
    guard let url = URL(string: "\(baseURL)/api/tags") else {
        throw OllamaError.invalidURL
    }

    var request = URLRequest(url: url)
    request.httpMethod = "GET"
    request.timeoutInterval = 5.0

    let (_, response) = try await URLSession.shared.data(for: request)

    guard let httpResponse = response as? HTTPURLResponse,
          (200...299).contains(httpResponse.statusCode) else {
        throw OllamaError.invalidResponse
    }
}

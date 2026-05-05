import Foundation

enum MessageGenerator {
    struct Output: Equatable, Sendable {
        let text: String
        let hints: StyleHints
    }

    enum ParseError: Error, Equatable {
        case notJSON
        case tooLong(Int)
    }

    static let systemPrompt: String = """
    You produce a single short message for a Vestaboard Note (45-character maximum).
    Return ONLY a JSON object with these keys:
      "text": the message text (uppercase preferred, max 45 chars, ASCII letters/digits/basic punctuation only),
      "alignment": one of "left" | "center" | "right",
      "justify": one of "top" | "center" | "bottom",
      "color": optional, one of "red" | "orange" | "yellow" | "green" | "blue" | "violet" | "white".
    Do not include explanations, code fences, or anything else outside the JSON.
    """

    private struct LLMOutput: Decodable {
        let text: String
        let alignment: String?
        let justify: String?
        let color: String?
    }

    static func parse(_ raw: String) throws -> Output {
        let cleaned = stripCodeFences(raw).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = cleaned.data(using: .utf8),
              let parsed = try? JSONDecoder().decode(LLMOutput.self, from: data)
        else { throw ParseError.notJSON }
        guard parsed.text.count <= CharacterCode.maxMessageLength else {
            throw ParseError.tooLong(parsed.text.count)
        }
        let hints = StyleHints(
            alignment: parsed.alignment.flatMap(VBMLAlign.init) ?? .center,
            justify: parsed.justify.flatMap(VBMLJustify.init) ?? .center,
            colorBackground: parsed.color.flatMap(VBMLColor.init)
        )
        return Output(text: parsed.text, hints: hints)
    }

    static func generate(client: OpenAIClient, model: String, userPrompt: String) async throws -> Output {
        let raw = try await client.chat(
            model: model,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: userPrompt),
            ],
            temperature: 0.7
        )
        return try parse(raw)
    }

    private static func stripCodeFences(_ s: String) -> String {
        var t = s
        if let r = t.range(of: "```json") { t.removeSubrange(r) }
        if let r = t.range(of: "```") { t.removeSubrange(r) }
        if let r = t.range(of: "```", options: .backwards) { t.removeSubrange(r) }
        return t
    }
}

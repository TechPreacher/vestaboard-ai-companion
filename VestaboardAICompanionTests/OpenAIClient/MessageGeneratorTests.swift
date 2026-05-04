import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("MessageGenerator")
struct MessageGeneratorTests {
    @Test func parsesJSONResponseFromLLM() throws {
        let raw = #"""
        {"text": "GOOD MORNING!", "alignment": "center", "justify": "center", "color": "yellow"}
        """#
        let result = try MessageGenerator.parse(raw)
        #expect(result.text == "GOOD MORNING!")
        #expect(result.hints.alignment == .center)
        #expect(result.hints.justify == .center)
        #expect(result.hints.colorBackground == .yellow)
    }

    @Test func parserToleratesCodeFences() throws {
        let raw = """
        ```json
        {"text": "HI", "alignment": "left", "justify": "top"}
        ```
        """
        let result = try MessageGenerator.parse(raw)
        #expect(result.text == "HI")
        #expect(result.hints.alignment == .left)
    }

    @Test func parserRejectsTooLongText() {
        let raw = #"{"text": "\#(String(repeating: "A", count: 46))", "alignment": "center", "justify": "center"}"#
        #expect(throws: MessageGenerator.ParseError.self) {
            try MessageGenerator.parse(raw)
        }
    }
}

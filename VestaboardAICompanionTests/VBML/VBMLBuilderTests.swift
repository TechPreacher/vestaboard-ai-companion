import Testing
import Foundation
@testable import VestaboardAICompanion

@Suite("VBMLBuilder")
struct VBMLBuilderTests {
    @Test func plainTextSingleComponent() throws {
        let hints = StyleHints(alignment: .center, justify: .center)
        let doc = try VBMLBuilder.build(text: "HELLO", hints: hints)
        #expect(doc.components.count == 1)
        #expect(doc.components[0].template == "HELLO")
        #expect(doc.components[0].style?.align == "center")
        #expect(doc.components[0].style?.justify == "center")
    }

    @Test func rejectsTextOver45Chars() {
        let long = String(repeating: "A", count: 46)
        #expect(throws: VBMLBuilder.BuildError.self) {
            try VBMLBuilder.build(text: long, hints: StyleHints())
        }
    }

    @Test func encodesToJSON() throws {
        let doc = try VBMLBuilder.build(text: "HI", hints: StyleHints())
        let data = try JSONEncoder().encode(doc)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains("\"template\":\"HI\""))
        #expect(json.contains("\"components\""))
    }

    @Test func injectsColorMarkers() throws {
        let hints = StyleHints(colorBackground: .red)
        let doc = try VBMLBuilder.build(text: "HI", hints: hints)
        #expect(doc.components[0].style?.fill == "red")
    }

    @Test func rejectsUnsupportedCharacter() {
        let hints = StyleHints()
        #expect(throws: VBMLBuilder.BuildError.self) {
            try VBMLBuilder.build(text: "CAFÉ", hints: hints)
        }
    }

    @Test func acceptsBasicASCII() throws {
        let doc = try VBMLBuilder.build(text: "HI 123!", hints: StyleHints())
        #expect(doc.components[0].template == "HI 123!")
    }
}

import Testing
@testable import VestaboardAICompanion

@Suite("CharacterCode")
struct CharacterCodeTests {
    @Test func blankIsZero() {
        #expect(CharacterCode.code(for: " ") == 0)
    }

    @Test func uppercaseLetters() {
        #expect(CharacterCode.code(for: "A") == 1)
        #expect(CharacterCode.code(for: "Z") == 26)
    }

    @Test func lowercaseFoldsToUppercase() {
        #expect(CharacterCode.code(for: "a") == 1)
        #expect(CharacterCode.code(for: "z") == 26)
    }

    @Test func digits() {
        #expect(CharacterCode.code(for: "0") == 36)
        #expect(CharacterCode.code(for: "9") == 35)
    }

    @Test func punctuation() {
        #expect(CharacterCode.code(for: "!") == 37)
        #expect(CharacterCode.code(for: "?") == 60)
    }

    @Test func unsupportedReturnsNil() {
        #expect(CharacterCode.code(for: "ñ") == nil)
    }

    @Test func encodeStringSubstitutesUnsupportedWithBlank() {
        let codes = CharacterCode.encode("HI!")
        #expect(codes == [8, 9, 37])
    }

    @Test func encodeRejectsTooLong() {
        let long = String(repeating: "A", count: 46)
        #expect(throws: CharacterCode.EncodeError.self) {
            try CharacterCode.encodeStrict(long)
        }
    }
}

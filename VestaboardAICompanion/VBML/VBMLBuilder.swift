import Foundation

enum VBMLBuilder {
    enum BuildError: Error, Equatable {
        case textTooLong(Int)
        case unsupportedCharacter(Character)
    }

    static func build(text: String, hints: StyleHints) throws -> VBMLDocument {
        do {
            _ = try CharacterCode.encodeStrict(text)
        } catch let e as CharacterCode.EncodeError {
            switch e {
            case .tooLong(_, let actual):
                throw BuildError.textTooLong(actual)
            case .unsupportedCharacter(let ch):
                throw BuildError.unsupportedCharacter(ch)
            }
        }
        let style = VBMLDocument.Component.Style(
            align: hints.alignment.rawValue,
            justify: hints.justify.rawValue,
            fill: hints.colorBackground?.rawValue
        )
        let comp = VBMLDocument.Component(template: text, style: style)
        return VBMLDocument(components: [comp])
    }
}

extension VBMLBuilder.BuildError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .textTooLong(let n): return "Message too long: \(n) chars (max 45)."
        case .unsupportedCharacter(let ch): return "Character '\(ch)' not supported by Vestaboard Note."
        }
    }
}

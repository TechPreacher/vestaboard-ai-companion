import Foundation

enum VBMLBuilder {
    enum BuildError: Error, Equatable {
        case textTooLong(Int)
    }

    static func build(text: String, hints: StyleHints) throws -> VBMLDocument {
        guard text.count <= CharacterCode.maxMessageLength else {
            throw BuildError.textTooLong(text.count)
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

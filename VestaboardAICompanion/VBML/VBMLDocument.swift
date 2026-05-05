import Foundation

struct VBMLDocument: Codable, Equatable, Sendable {
    struct Component: Codable, Equatable, Sendable {
        struct Style: Codable, Equatable, Sendable {
            var align: String?
            var justify: String?
            var fill: String?
        }
        var template: String
        var style: Style?
    }
    var components: [Component]
}

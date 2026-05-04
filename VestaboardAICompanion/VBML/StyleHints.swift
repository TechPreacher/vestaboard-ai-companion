import Foundation

enum VBMLAlign: String, Codable, Sendable { case left, center, right }
enum VBMLJustify: String, Codable, Sendable { case top, center, bottom }
enum VBMLColor: String, Codable, Sendable {
    case red, orange, yellow, green, blue, violet, white
}

struct StyleHints: Equatable, Sendable {
    var alignment: VBMLAlign = .center
    var justify: VBMLJustify = .center
    var colorBackground: VBMLColor?
}

import Foundation

enum CharacterCode {
    enum EncodeError: Error, Equatable {
        case tooLong(limit: Int, actual: Int)
        case unsupportedCharacter(Character)
    }

    static let maxMessageLength = 45

    private static let map: [Character: Int] = {
        var m: [Character: Int] = [" ": 0]
        let upper = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for (i, c) in upper.enumerated() { m[c] = i + 1 }   // 1...26
        let digits = Array("1234567890")                     // 1=27, 2=28, ..., 9=35, 0=36
        for (i, c) in digits.enumerated() { m[c] = i + 27 }
        let punct: [(Character, Int)] = [
            ("!", 37), ("@", 38), ("#", 39), ("$", 40), ("(", 41), (")", 42),
            ("-", 44), ("+", 46), ("&", 47), ("=", 48), (";", 49), (":", 50),
            ("'", 52), ("\"", 53), ("%", 54), (",", 55), (".", 56), ("/", 59),
            ("?", 60), ("°", 62),
        ]
        for (c, v) in punct { m[c] = v }
        return m
    }()

    static func code(for ch: Character) -> Int? {
        if let v = map[ch] { return v }
        let upper = Character(ch.uppercased())
        return map[upper]
    }

    /// Lossy: unsupported characters replaced with blank (0).
    static func encode(_ s: String) -> [Int] {
        s.map { code(for: $0) ?? 0 }
    }

    /// Strict: throws on unsupported character or oversize.
    static func encodeStrict(_ s: String) throws -> [Int] {
        guard s.count <= maxMessageLength else {
            throw EncodeError.tooLong(limit: maxMessageLength, actual: s.count)
        }
        var out: [Int] = []
        out.reserveCapacity(s.count)
        for ch in s {
            guard let v = code(for: ch) else { throw EncodeError.unsupportedCharacter(ch) }
            out.append(v)
        }
        return out
    }
}

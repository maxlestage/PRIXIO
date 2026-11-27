import Foundation

/// How PRIXIO reads a request: the same steps as `normalize` in Training/train.py, so the
/// models see in the app exactly what they saw when they were trained.
public enum Words {
    /// Units written against a number are split from it: "256go" is "256 go".
    static let units: Set<String> = [
        "go", "gb", "to", "tb", "mo", "mb", "kg", "cm", "mm", "ml", "cl", "mah", "hz", "w",
        "eur", "euros", "pouces",
    ]

    /// What French drops before a vowel: "l'iPhone" is "iphone".
    private static let elisions: Set<String> = ["l", "d", "j", "n", "s", "m", "t", "c", "qu"]

    /// Lower case, without accents, as words of letters and digits.
    public static func normalize(_ text: String) -> [String] {
        var prepared = ""
        prepared.reserveCapacity(text.count)
        for character in text {
            switch character {
            case "œ", "Œ": prepared += "oe"
            case "æ": prepared += "ae"
            case "ß": prepared += "ss"
            case "€": prepared += " eur "
            case "$": prepared += " usd "
            case "+": prepared += " plus "
            default: prepared.append(character)
            }
        }
        // Accents are marks after their letter once decomposed: they are dropped.
        var folded = String.UnicodeScalarView()
        for scalar in prepared.decomposedStringWithCanonicalMapping.unicodeScalars
        where scalar.properties.generalCategory != .nonspacingMark {
            folded.append(scalar)
        }

        var tokens: [String] = []
        var run = ""
        func close(before next: Character?) {
            guard !run.isEmpty else { return }
            defer { run = "" }
            if let next, next == "'" || next == "’" || next == "ʼ", elisions.contains(run) {
                return
            }
            tokens.append(contentsOf: split(run))
        }
        for character in String(folded).lowercased() {
            if character.isASCII, character.isLetter || character.isNumber {
                run.append(character)
            } else {
                close(before: character)
            }
        }
        close(before: nil)
        return tokens
    }

    /// "256go" → ["256", "go"]; anything else as it is.
    private static func split(_ token: String) -> [String] {
        guard let firstLetter = token.firstIndex(where: { !$0.isNumber }),
              firstLetter != token.startIndex
        else { return [token] }
        let unit = String(token[firstLetter...])
        return units.contains(unit) ? [String(token[..<firstLetter]), unit] : [token]
    }

    /// FNV-1a, 32 bits.
    public static func hash(_ text: String) -> UInt32 {
        var value: UInt32 = 2_166_136_261
        for byte in text.utf8 {
            value = (value ^ UInt32(byte)) &* 16_777_619
        }
        return value
    }

    /// "256 go" for a request, "256 Go" for a person.
    public static func title(_ tokens: [String]) -> String {
        tokens.map { token in
            switch token {
            case "go", "to", "mo": return token.capitalized
            case "gb", "tb", "mb", "tv", "ssd", "oled", "usb", "gps", "vr", "pc", "hz": return token.uppercased()
            default:
                return token.contains(where: \.isNumber) ? token.uppercased() : token.capitalized
            }
        }
        .joined(separator: " ")
    }
}

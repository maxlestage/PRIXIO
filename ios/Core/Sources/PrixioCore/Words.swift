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

    /// The letters and the digits of a word, apart: "s25" is "s" and "25", "flip7" is
    /// "flip" and "7". Stores write "Flip 7" as often as "Flip7".
    public static func pieces(_ token: String) -> [String] {
        var pieces: [String] = []
        var run = ""
        for character in token {
            if let last = run.last, last.isNumber != character.isNumber {
                pieces.append(run)
                run = ""
            }
            run.append(character)
        }
        if !run.isEmpty { pieces.append(run) }
        return pieces
    }

    public static func pieces(_ tokens: [String]) -> [String] {
        tokens.flatMap { pieces($0) }
    }

    /// What stores' data carries instead of quotes and ampersands.
    public static func decodingEntities(_ text: String) -> String {
        var text = text
        for (entity, character) in [("&quot;", "\""), ("&#34;", "\""), ("&#39;", "'"), ("&apos;", "'"), ("&amp;", "&"), ("&nbsp;", " ")] {
            text = text.replacingOccurrences(of: entity, with: character)
        }
        return text
    }

    /// "256 Go" from "256go", "256 GB" or "256 gb"; "1 To" from "1tb". `nil` when the
    /// words name no storage.
    public static func storage(in tokens: [String]) -> String? {
        for (amount, unit) in zip(tokens, tokens.dropFirst()) where amount.allSatisfy(\.isNumber) {
            switch unit {
            case "go", "gb": return "\(amount) Go"
            case "to", "tb": return "\(amount) To"
            default: continue
            }
        }
        return nil
    }

    /// FNV-1a, 32 bits.
    public static func hash(_ text: String) -> UInt32 {
        var value: UInt32 = 2_166_136_261
        for byte in text.utf8 {
            value = (value ^ UInt32(byte)) &* 16_777_619
        }
        return value
    }

    /// Names that are not written with one capital.
    private static let spellings: [String: String] = [
        "iphone": "iPhone", "ipad": "iPad", "imac": "iMac", "macbook": "MacBook", "airpods": "AirPods",
        "airtag": "AirTag", "playstation": "PlayStation", "oneplus": "OnePlus", "homepod": "HomePod",
        "youtube": "YouTube", "gopro": "GoPro", "lego": "LEGO", "ikea": "IKEA", "jbl": "JBL", "lg": "LG",
        "hp": "HP", "dji": "DJI", "asus": "ASUS", "tcl": "TCL", "amd": "AMD", "nvidia": "NVIDIA", "rtx": "RTX",
    ]

    /// "256 go" for a request, "256 Go" for a person.
    public static func title(_ tokens: [String]) -> String {
        tokens.map { token in
            switch token {
            case "go", "to", "mo": return token.capitalized
            case "gb", "tb", "mb", "tv", "ssd", "oled", "usb", "gps", "vr", "pc", "hz": return token.uppercased()
            default:
                if let written = spellings[token] { return written }
                return token.contains(where: \.isNumber) ? token.uppercased() : token.capitalized
            }
        }
        .joined(separator: " ")
    }
}

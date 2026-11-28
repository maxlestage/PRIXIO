import Foundation

/// What a listing says it sells, read from the words that name kinds of products: a
/// "Jeu vidéo Xbox Series X …" is a game, not the console it is played on.
///
/// A listing names the thing sold before the product it goes with ("Manette pour PS5",
/// "Coque iPhone 17", "Jeu vidéo Xbox Series X Hogwarts Legacy"): the first word of a
/// kind, before the name of the product, says what the listing is.
public struct KindTable: Sendable {
    /// Every way a kind is named ("jeu video", "console de jeux") → the kinds it names.
    let phrases: [String: Set<String>]
    /// The first word of those names ("jeu", "console", "casque") → the kinds it starts.
    let firsts: [String: Set<String>]
    /// The longest name, in words.
    let longest: Int
    /// A kind → the kinds a listing may name it by ("smartphone" for a foldable one).
    let groups: [String: Set<String>]
    /// Words that say nothing of what is sold: articles, offers, "5G", "neuf".
    let neutral: Set<String>

    init(lexicon: Lexicon, products: [Product]) {
        // The words of the products themselves start no kind: "ps5" names a console
        // before it starts "ps5 game".
        var named: Set<String> = []
        for product in products {
            named.formUnion(Words.normalize(product.fullName))
            for alias in product.alias { named.formUnion(Words.normalize(alias)) }
        }
        let neutral = Set(lexicon.neutral)
        var phrases: [String: Set<String>] = [:]
        var firsts: [String: Set<String>] = [:]
        var longest = 1
        for (kind, names) in lexicon.typeWords {
            for name in names {
                phrases[name, default: []].insert(kind)
                let words = name.split(separator: " ").map(String.init)
                longest = max(longest, words.count)
                if let first = words.first, first.count > 2, !neutral.contains(first), !first.allSatisfy(\.isNumber) {
                    // A word that only names products ("ps5", "switch") starts no kind,
                    // unless it is a kind by itself ("console").
                    if words.count == 1 || !named.contains(first) || lexicon.typeWords.values.contains(where: { $0.contains(first) }) {
                        firsts[first, default: []].insert(kind)
                    }
                }
            }
        }
        self.phrases = phrases
        self.firsts = firsts
        self.longest = longest
        self.neutral = neutral
        var groups: [String: Set<String>] = [:]
        for group in lexicon.kindGroups {
            for kind in group { groups[kind, default: [kind]].formUnion(group) }
        }
        self.groups = groups
    }

    /// The kinds a product may be named by.
    func kinds(like kind: String) -> Set<String> {
        groups[kind] ?? [kind]
    }

    /// The kinds named at `index` of `words`, by the longest name that starts there, and
    /// how many words that name takes. `nil` when no kind is named there.
    func kinds(in words: [String], at index: Int) -> (kinds: Set<String>, length: Int)? {
        var length = min(longest, words.count - index)
        while length >= 1 {
            if let found = phrases[words[index..<(index + length)].joined(separator: " ")] {
                return (found, length)
            }
            length -= 1
        }
        return firsts[words[index]].map { ($0, 1) }
    }
}

/// What the words of a listing, around the name of the product, say it is.
enum Verdict: Equatable {
    /// The product itself, as far as its words tell.
    case product
    /// Something else: another kind of thing, a pack, something made for the product.
    case other(String)
}

extension ListingReader {
    /// Kinds of products that other things are sold for: games, cases, parts. In their
    /// listings a word that is not known, before the name, names that other thing.
    static let hosts: Set<String> = ["phones", "computers", "tv", "gaming", "photo", "audio", "appliances"]
    /// Kinds whose listings are short: two words that are not known, after the name,
    /// are the name of something else ("Xbox Series X Hogwarts Legacy").
    static let terse: Set<String> = ["console", "handheld"]
    /// Things sold with, or for, another: named anywhere, they are what is sold.
    static let riders: Set<String> = ["game", "controller", "case", "charger"]

    /// Reads what a listing of the product sells from the words around its name.
    func verdict(on title: String, product: Product, kinds: KindTable) -> Verdict {
        // "Console PS5 + manette", "iPhone 17 + AirPods": two things for one price
        // (unless the product's own name is written with a "+").
        if !product.fullName.contains("+"), title.range(of: #"\s\+\s"#, options: .regularExpression) != nil {
            return .other("pack")
        }
        let words = Words.normalize(title)
        let own = kinds.kinds(like: product.type)
        // The words that are the product's: its name, its other names, its brand.
        var name: Set<String> = Set(Words.normalize(product.name))
        for alias in product.alias { name.formUnion(Words.normalize(alias)) }
        let brand = Set(Words.normalize(product.brand))
        let telling = name.filter { !kinds.neutral.contains($0) }
        guard let start = words.firstIndex(where: { telling.contains($0) }) else { return .product }

        // Before the name: the first word of a kind says what is sold.
        var index = 0
        var unknown = false
        var said = false
        while index < start {
            // A brand may be written like a kind ("Jean Paul Gaultier"): it is the brand.
            // So may a word of the product's own name ("The Frame", and "thé" is a kind).
            if !brand.contains(words[index]), !name.contains(words[index]), let found = kinds.kinds(in: words, at: index) {
                if found.kinds.isDisjoint(with: own) { return .other(found.kinds.sorted().first ?? "") }
                said = true
                break
            }
            let word = words[index]
            if !brand.contains(word), !kinds.neutral.contains(word), !word.allSatisfy(\.isNumber), word.count > 1 {
                unknown = true
            }
            index += 1
        }
        // A word nobody knows, before the name of a thing other things are sold for.
        if unknown, !said, Self.hosts.contains(product.category) { return .other("unknown") }

        // After the name: a game, a controller, a case named there is what is sold.
        let after = words[start...]
        var position = after.startIndex
        var strangers = 0
        let known = name.union(brand).union(kinds.neutral).union(engine.lexicon.generic)
        while position < after.endIndex {
            if let found = kinds.kinds(in: words, at: position) {
                if found.kinds.isDisjoint(with: own), !found.kinds.isDisjoint(with: Self.riders),
                   !words[position..<(position + found.length)].allSatisfy(name.contains) {
                    return .other(found.kinds.sorted().first ?? "")
                }
                position += found.length
                continue
            }
            let word = words[position]
            if word.count >= 4, word.allSatisfy(\.isLetter), !known.contains(word), !Engine.variants.contains(word) {
                strangers += 1
            }
            position += 1
        }
        if Self.terse.contains(product.type), strangers >= 2 { return .other("unknown") }
        return .product
    }
}

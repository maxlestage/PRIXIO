import Foundation

/// A real product, by name: PRIXIO stores no price for it.
public struct Product: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let brand: String
    public let name: String
    /// Its department (`Engine.categories`).
    public let category: String
    /// Its kind ("phone", "headphones"…), named in `Lexicon.types`.
    public let type: String
    public let storages: [String]
    /// Colour keys, named in `Lexicon.colours`.
    public let colours: [String]
    public let sizes: [String]
    public let alias: [String]

    /// "Apple iPhone 17 Pro Max", "Xiaomi 15" (not "Xiaomi Xiaomi 15").
    public var fullName: String {
        Words.normalize(name).first == Words.normalize(brand).first ? name : "\(brand) \(name)"
    }
}

/// The words the app shows and recognizes, in French, English and Spanish.
public struct Lexicon: Codable, Sendable {
    /// Colour key → language → word.
    public let colours: [String: [String: String]]
    /// Colour key → every word that means it, normalized.
    public let colourWords: [String: [String]]
    /// "new", "refurbished", "used" → the words that mean it, normalized.
    public let conditions: [String: [String]]
    /// Kind of product → language → word.
    public let types: [String: [String: String]]
    /// Words that describe a kind of product, a colour or a condition, normalized: they
    /// name no product in particular.
    public let generic: [String]
    /// Kind of product → every way it is named, in the three languages, normalized.
    public let typeWords: [String: [String]]
    /// Kinds a listing may name one for the other: a "smartphone" may be a foldable one.
    public let kindGroups: [[String]]
    /// Words that say nothing of what is sold: articles, offers, "5G", "neuf".
    public let neutral: [String]
}

struct CatalogFile: Codable {
    let products: [Product]
    let lexicon: Lexicon
}

/// Finds the products of the catalog closest to a request, typos included: each product
/// and the request become the pieces of their words (3 letters), weighted by how rare
/// each piece is in the catalog, and are compared by the angle between them.
public struct Matcher: Sendable {
    private struct Entry: Sendable {
        let product: Int
        let vector: [Int: Float]
        let norm: Float
        let length: Int
    }

    private let entries: [Entry]
    private let idf: [Int: Float]
    private let postings: [Int: [Int]]

    static func features(_ tokens: [String]) -> [Int] {
        var features: [Int] = []
        for token in tokens {
            features.append(Int(Words.hash("w|" + token)))
            let padded = Array("^" + token + "$")
            guard padded.count >= 3 else { continue }
            for start in 0...(padded.count - 3) {
                features.append(Int(Words.hash("c|" + String(padded[start..<(start + 3)]))))
            }
        }
        return features
    }

    public init(products: [Product]) {
        // Each product can be found by its name, by its name with its brand, and by its
        // other names.
        var documents: [(product: Int, tokens: [String])] = []
        for (index, product) in products.enumerated() {
            let name = Words.normalize(product.name)
            var seen: Set<[String]> = []
            for tokens in [name, Words.normalize(product.fullName)] + product.alias.map(Words.normalize)
            where !tokens.isEmpty && seen.insert(tokens).inserted {
                documents.append((index, tokens))
            }
        }
        var frequency: [Int: Int] = [:]
        let counted = documents.map { document -> [Int: Int] in
            var counts: [Int: Int] = [:]
            for feature in Self.features(document.tokens) { counts[feature, default: 0] += 1 }
            for feature in counts.keys { frequency[feature, default: 0] += 1 }
            return counts
        }
        let total = Float(documents.count)
        var idf: [Int: Float] = [:]
        for (feature, count) in frequency {
            idf[feature] = log(1 + total / Float(count))
        }
        var entries: [Entry] = []
        var postings: [Int: [Int]] = [:]
        for (index, counts) in counted.enumerated() {
            var vector: [Int: Float] = [:]
            var squares: Float = 0
            for (feature, count) in counts {
                let weight = Float(count) * (idf[feature] ?? 0)
                vector[feature] = weight
                squares += weight * weight
                postings[feature, default: []].append(index)
            }
            entries.append(Entry(
                product: documents[index].product, vector: vector,
                norm: squares.squareRoot(), length: documents[index].tokens.count
            ))
        }
        self.entries = entries
        self.idf = idf
        self.postings = postings
    }

    /// The indexes of the closest products, best first, with their closeness (0 to 1).
    public func search(_ tokens: [String], limit: Int = 8, minimum: Float = 0.3) -> [(product: Int, score: Float)] {
        guard !tokens.isEmpty else { return [] }
        var query: [Int: Float] = [:]
        for feature in Self.features(tokens) {
            guard let weight = idf[feature] else { continue }
            query[feature, default: 0] += weight
        }
        let norm = query.values.reduce(0) { $0 + $1 * $1 }.squareRoot()
        guard norm > 0 else { return [] }
        var dots: [Int: Float] = [:]
        for (feature, weight) in query {
            for entry in postings[feature] ?? [] {
                dots[entry, default: 0] += weight * (entries[entry].vector[feature] ?? 0)
            }
        }
        var best: [Int: Float] = [:]
        for (entry, dot) in dots {
            let score = dot / (norm * entries[entry].norm)
            let product = entries[entry].product
            if score > best[product, default: 0] { best[product] = score }
        }
        return best
            .filter { $0.value >= minimum }
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .prefix(limit)
            .map { ($0.key, $0.value) }
    }
}

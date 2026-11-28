import Foundation

/// What a request asks for, beyond the product.
public enum Intent: String, Sendable, CaseIterable {
    case product
    case cheapest
    case best
    case compare
    case timing
    case alternative
}

/// What PRIXIO understood of a request.
public struct Understanding: Sendable {
    public let text: String
    public let tokens: [String]
    public let tags: [Tag]
    /// The department, when the model is sure enough.
    public let category: String?
    /// How sure the department model is of its best guess (0 to 1).
    public let categoryConfidence: Double
    public let intent: Intent
    public let brand: String?
    public let model: String?
    public let storage: String?
    public let size: String?
    /// A colour key of `Lexicon.colours`.
    public let colour: String?
    public let condition: Condition?
    /// "under 1,000 €", in cents.
    public let budgetCents: Int?
    /// The words that name the product, without what is around them: what is searched.
    public let productTokens: [String]
    /// For a comparison, each product compared.
    public let compared: [String]

    /// What is sent to the stores: "iphone 17 pro max 256 go".
    public var searchText: String {
        productTokens.isEmpty ? tokens.joined(separator: " ") : productTokens.joined(separator: " ")
    }

    /// The same, for a title: "Iphone 17 Pro Max 256 Go".
    public var title: String {
        Words.title(productTokens.isEmpty ? tokens : productTokens)
    }

    public var isEmpty: Bool { tokens.isEmpty }
}

/// A request, or a store's listing, read by the three models and the catalog together:
/// the product it names when the catalog has exactly that one, and its variant.
public struct Reading: Sendable {
    public let understanding: Understanding
    /// The product of the catalog named, never a neighbour of it.
    public let product: Product?
    /// "256 Go", "1 To".
    public let storage: String?
    /// A colour key of `Lexicon.colours`.
    public let colour: String?

    public var category: String? { product?.category ?? understanding.category }
}

/// A trained model, for the page that presents them.
public struct ModelInfo: Codable, Identifiable, Sendable {
    public let id: String
    public let kind: String
    public let classes: [String]
    public let buckets: Int
    /// The number of requests it learned from.
    public let examples: Int
    /// Its share of right answers on products it had never seen.
    public let accuracy: Double
    public let bytes: Int
    /// For the department model: how sure it must be to say a department, how often it
    /// is then right, and on what share of the requests it is that sure.
    public let sure: Double?
    public let sureAccuracy: Double?
    public let sureShare: Double?
}

private struct ModelsFile: Codable {
    let models: [ModelInfo]
}

/// Everything PRIXIO knows on the phone: three trained models, the catalog and the
/// stores. Nothing here uses the network.
public final class Engine: Sendable {
    public let categories: [String]
    public let products: [Product]
    public let lexicon: Lexicon
    public let models: [ModelInfo]
    let rayon: Classifier
    let intention: Classifier
    let etiquettes: Tagger
    let matcher: Matcher
    /// How sure the department model must be to say a department.
    public let sure: Double
    private let colourOf: [String: String]
    private let conditionOf: [String: Condition]
    private let generic: Set<String>
    /// The words that name kinds of products, to read what a listing sells.
    public let kinds: KindTable

    public enum LoadError: Error {
        case missing(String)
    }

    /// Reads the models and the catalog from the app.
    public init() throws {
        let bundle = Bundle.module
        func json<T: Decodable>(_ name: String) throws -> T {
            guard let url = bundle.url(forResource: name, withExtension: "json") else {
                throw LoadError.missing(name)
            }
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        }
        let described: ModelsFile = try json("models")
        let catalog: CatalogFile = try json("catalog")
        func classes(_ id: String) throws -> [String] {
            guard let info = described.models.first(where: { $0.id == id }) else { throw LoadError.missing(id) }
            return info.classes
        }
        models = described.models
        products = catalog.products
        lexicon = catalog.lexicon
        categories = try classes("rayon")
        sure = described.models.first { $0.id == "rayon" }?.sure ?? 0.8
        rayon = Classifier(model: try HashedModel(named: "rayon", in: bundle), classes: categories)
        intention = Classifier(model: try HashedModel(named: "intention", in: bundle), classes: try classes("intention"))
        etiquettes = Tagger(
            model: try HashedModel(named: "etiquettes", in: bundle),
            tags: try classes("etiquettes").map { Tag(rawValue: $0) ?? .other }
        )
        matcher = Matcher(products: catalog.products)

        generic = Set(catalog.lexicon.generic)
        kinds = KindTable(lexicon: catalog.lexicon, products: catalog.products)
        var colourOf: [String: String] = [:]
        for (key, words) in catalog.lexicon.colourWords {
            for word in words { colourOf[word] = key }
        }
        self.colourOf = colourOf
        var conditionOf: [String: Condition] = [:]
        let fillers: Set<String> = ["de", "d", "brand", "second", "seconde"]
        for (key, phrases) in catalog.lexicon.conditions {
            guard let condition = Condition(rawValue: key) else { continue }
            for word in phrases.flatMap({ $0.split(separator: " ").map(String.init) }) where !fillers.contains(word) {
                conditionOf[word] = condition
            }
        }
        self.conditionOf = conditionOf
    }

    /// Reads a request with the three models.
    public func understand(_ text: String) -> Understanding {
        let tokens = Words.normalize(text)
        guard !tokens.isEmpty else {
            return Understanding(
                text: text, tokens: [], tags: [], category: nil, categoryConfidence: 0, intent: .product,
                brand: nil, model: nil, storage: nil, size: nil, colour: nil, condition: nil,
                budgetCents: nil, productTokens: [], compared: []
            )
        }
        let tags = etiquettes.tag(tokens)
        let department = rayon.predict(tokens)
        let intent = Intent(rawValue: intention.predict(tokens).label) ?? .product

        func words(_ tag: Tag) -> [String] {
            zip(tokens, tags).filter { $0.1 == tag }.map(\.0)
        }
        func phrase(_ tag: Tag) -> String? {
            let found = words(tag)
            return found.isEmpty ? nil : Words.title(found)
        }
        let naming: Set<Tag> = [.type, .brand, .model, .storage, .size, .colour]
        let productTokens = zip(tokens, tags).filter { naming.contains($0.1) }.map(\.0)
        // The products of a comparison are the runs of naming words.
        var compared: [String] = []
        if intent == .compare {
            var run: [String] = []
            for (token, tag) in zip(tokens, tags) {
                if naming.contains(tag) {
                    run.append(token)
                } else if !run.isEmpty {
                    compared.append(run.joined(separator: " "))
                    run = []
                }
            }
            if !run.isEmpty { compared.append(run.joined(separator: " ")) }
            if compared.count < 2 { compared = [] }
        }
        let budget = Int(words(.price).joined()).flatMap { $0 > 0 && $0 < 1_000_000 ? $0 * 100 : nil }
        return Understanding(
            text: text, tokens: tokens, tags: tags,
            category: department.confidence >= sure ? department.label : nil,
            categoryConfidence: department.confidence,
            intent: intent,
            brand: phrase(.brand), model: phrase(.model),
            storage: storage(tokens: tokens, tags: tags) ?? phrase(.storage), size: phrase(.size),
            colour: words(.colour).lazy.compactMap { self.colour(of: $0) }.first,
            condition: words(.condition).lazy.compactMap { self.conditionOf[$0] }.first,
            budgetCents: budget, productTokens: productTokens, compared: compared
        )
    }

    /// The colour a word means, plurals included ("blancas" is white).
    private func colour(of word: String) -> String? {
        if let key = colourOf[word] { return key }
        for ending in ["es", "s"] where word.hasSuffix(ending) {
            if let key = colourOf[String(word.dropLast(ending.count))] { return key }
        }
        return nil
    }

    /// The departments a request may belong to, most likely first, with how sure the
    /// model is of each (0 to 1).
    public func departments(for text: String, limit: Int = 3) -> [(category: String, confidence: Double)] {
        let tokens = Words.normalize(text)
        guard !tokens.isEmpty else { return [] }
        let logits = rayon.scores(tokens).map { Double($0) / Double(rayon.model.scale) }
        let top = logits.max() ?? 0
        let weights = logits.map { exp($0 - top) }
        let total = weights.reduce(0, +)
        return zip(categories, weights)
            .map { ($0, $1 / total) }
            .sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map { (category: $0.0, confidence: $0.1) }
    }

    /// The products of the catalog closest to a request, best first.
    public func suggestions(for text: String, limit: Int = 8) -> [Product] {
        suggestions(tokens: Words.normalize(text), limit: limit)
    }

    public func suggestions(tokens: [String], limit: Int = 8) -> [Product] {
        matcher.search(tokens, limit: limit).map { products[$0.product] }
    }

    /// "256 Go" from the words of a request: a number and its unit wherever they are,
    /// else the number the model read as a storage ("8/256").
    private func storage(tokens: [String], tags: [Tag]) -> String? {
        if let named = Words.storage(in: tokens) { return named }
        let sizes: Set<String> = ["16", "32", "64", "128", "256", "512"]
        return zip(tokens, tags).first { $0.1 == .storage && sizes.contains($0.0) }.map { "\($0.0) Go" }
    }

    /// Words that make another product of the same family: "iPhone 17 Pro" is neither
    /// "iPhone 17" nor "iPhone 17 Pro Max".
    static let variants: Set<String> = [
        "pro", "max", "plus", "mini", "ultra", "air", "lite", "fe", "slim", "digital",
        "edge", "fold", "flip", "se", "xl", "oled", "classic", "neo", "super", "ti", "xt",
        "ii", "iii", "iv", "vi", "vii", "viii",
    ]

    /// The words that are a product's own: those of its name, its brand and its other
    /// names that are neither numbers, lone letters, variant words, nor words for a kind
    /// of product. A text that has none of them does not name it: "tablettes
    /// lave-vaisselle" is no brand's in particular.
    private func ownWords(of product: Product) -> Set<String> {
        let all = Words.normalize(product.fullName) + product.alias.flatMap(Words.normalize)
        return Set(Words.pieces(all)).filter {
            $0.count > 1 && !$0.allSatisfy(\.isNumber) && !Self.variants.contains($0) && !generic.contains($0)
        }
    }

    /// The ways a product is named, as pieces: its name (with its brand when the name
    /// alone says little: "V15 Detect") and its other names.
    private func namings(of product: Product) -> [[String]] {
        let name = Words.normalize(product.name)
        let telling = name.filter { $0.count >= 3 && $0.allSatisfy(\.isLetter) }
        let main = telling.count >= 2 ? name : Words.normalize(product.fullName)
        return ([main] + product.alias.map(Words.normalize)).map { Words.pieces($0) }
    }

    /// The product a request or a listing names, when the catalog has exactly that one.
    ///
    /// The search proposes the closest products; one is kept only if the text has every
    /// number, every lone letter and every variant word of its name ("17", "a" of "9a",
    /// "Pro", "Max"), most of its other words, and no variant word the name does not
    /// have. "iPhone 17 Pro" is then never read as an "iPhone 17 Pro Max", nor a
    /// "Galaxy A17" as a "Galaxy A16".
    public func exactProduct(for understanding: Understanding) -> Product? {
        let said = Set(Words.pieces(understanding.tokens))
        guard !said.isEmpty else { return nil }
        let saidVariants = said.intersection(Self.variants)
        // Words made of letters and digits: "15c", "s25", "a56".
        let mixed = understanding.tokens.map { Set(Words.pieces($0)) }.filter { $0.count > 1 }
        var best: (product: Product, covered: Double, length: Int)?
        var candidates: [Int] = []
        let naming = zip(understanding.tokens, understanding.tags)
            .filter { $0.1 == .brand || $0.1 == .model || $0.1 == .type }
            .map(\.0)
        for tokens in [naming, understanding.tokens] where !tokens.isEmpty {
            for found in matcher.search(tokens, limit: 12, minimum: 0.15) where !candidates.contains(found.product) {
                candidates.append(found.product)
            }
        }
        for index in candidates {
            let product = products[index]
            let own = ownWords(of: product)
            guard own.isEmpty || !own.isDisjoint(with: said) else { continue }
            for name in namings(of: product) {
                let wanted = Set(name)
                // What the name cannot do without.
                let needed = wanted.filter { $0.allSatisfy(\.isNumber) || $0.count == 1 || Self.variants.contains($0) }
                guard needed.isSubset(of: said), saidVariants.isSubset(of: wanted) else { continue }
                // "Redmi 15c" is not the "Xiaomi 15": a word that carries a number of the
                // name must be in the name whole.
                let numbers = wanted.filter { $0.allSatisfy(\.isNumber) }
                guard mixed.allSatisfy({ $0.isDisjoint(with: numbers) || $0.isSubset(of: wanted) }) else { continue }
                let telling = wanted.filter { $0.count >= 3 && $0.allSatisfy(\.isLetter) }
                guard telling.isEmpty || !telling.isDisjoint(with: said) else { continue }
                let covered = Double(wanted.intersection(said).count) / Double(wanted.count)
                guard covered >= 0.6 else { continue }
                if best == nil || (covered, name.count) > (best!.covered, best!.length) {
                    best = (product, covered, name.count)
                }
            }
        }
        return best?.product
    }

    /// Reads a request, or a store's listing, with the three models and the catalog.
    public func read(_ text: String) -> Reading {
        let understanding = understand(Words.decodingEntities(text))
        let product = exactProduct(for: understanding)
        // A colour is a word the model read as one; else any colour word that is neither
        // a brand nor part of the product's own name ("Red Dead Redemption").
        let ownWords = Set(product.map { Words.normalize($0.fullName) + $0.alias.flatMap(Words.normalize) } ?? [])
        let colour = understanding.colour
            ?? zip(understanding.tokens, understanding.tags).lazy
                .filter { $0.1 != .brand && !ownWords.contains($0.0) }
                .compactMap { self.colour(of: $0.0) }
                .first
        return Reading(
            understanding: understanding,
            product: product,
            storage: understanding.storage.flatMap { Words.storage(in: Words.normalize($0)) },
            colour: colour
        )
    }

    public func products(in category: String) -> [Product] {
        products.filter { $0.category == category }
    }

    /// Other products of the same kind, for "an alternative to…".
    public func alternatives(to product: Product, limit: Int = 6) -> [Product] {
        let sameKind = products.filter { $0.type == product.type && $0.id != product.id }
        let others = sameKind.filter { $0.brand != product.brand }
        return Array((others + sameKind.filter { $0.brand == product.brand }).prefix(limit))
    }

    /// The stores worth opening for a request.
    public func merchants(
        for understanding: Understanding, product: Product? = nil,
        includeUsed: Bool, hidden: Set<String> = []
    ) -> [Merchant] {
        Merchants.relevant(
            category: product?.category ?? understanding.category,
            brand: product?.brand ?? understanding.brand,
            condition: understanding.condition,
            includeUsed: includeUsed, hidden: hidden
        )
    }
}

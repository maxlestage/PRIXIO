import Foundation

/// What a store's page shows for a product: its title, its price, the page it leads to.
public struct Listing: Hashable, Sendable {
    public let title: String
    public let cents: Int
    public let url: URL?

    public init(title: String, cents: Int, url: URL?) {
        self.title = title
        self.cents = cents
        self.url = url
    }
}

/// The listing kept for a store, and how it stands to the variant asked.
public struct ListingChoice: Hashable, Sendable {
    public let listing: Listing
    public let relation: Relation
    /// How many listings of the page are the product asked.
    public let count: Int
}

/// What the page of one product says: its name, its price, and, when the page declares
/// them, whether it is in stock, what its delivery costs and who sells it.
public struct ProductPage: Hashable, Sendable {
    public let title: String
    public let cents: Int
    public let available: Bool?
    public let shippingCents: Int?
    public let seller: String

    public init(title: String, cents: Int, available: Bool? = nil, shippingCents: Int? = nil, seller: String = "") {
        self.title = title
        self.cents = cents
        self.available = available
        self.shippingCents = shippingCents
        self.seller = seller
    }
}

/// What is looked for in a store: new products and second-hand ones (refurbished or
/// used) are two lists that are never mixed.
public enum Wanted: Sendable {
    /// New only: a listing that says "reconditionné" or "occasion" is left out.
    case new
    /// Refurbished or used only: a listing must say so.
    case secondHand
    /// Whatever the listing says: the store sells nothing but second-hand products.
    case any
}

/// Reads the listings of a store's page with the models, and keeps the one that is the
/// product asked: the very product, the storage and the colour chosen, new unless asked
/// otherwise, and not an accessory made for it.
///
/// A listing that is not known to be the product is left out: no price is better than
/// the price of something else.
public final class ListingReader {
    let engine: Engine
    private let product: Product?
    private let storage: String?
    private let colour: String?
    /// The words that name what is asked, when the catalog does not have it.
    private let named: [String]
    private let namedStorage: [String]
    private let asked: Set<String>
    private let condition: Condition?
    /// Whether the request asks for something that goes with the product ("coque iPhone
    /// 17"): then the words around its name are what is asked.
    private let asksAround: Bool
    /// The ways the product's own kind is named: "coque de telephone" for a case.
    private let ownNames: [[String]]

    /// The words of a title that name the product's own kind, as whole names: the
    /// "support" of "support telephone voiture", not the one of "support mural".
    private func ownWords(in words: [String]) -> Set<String> {
        var found: Set<String> = []
        for name in ownNames where name.count <= words.count {
            for start in 0...(words.count - name.count) where Array(words[start..<(start + name.count)]) == name {
                found.formUnion(name)
            }
        }
        return found
    }
    private var readings: [String: Reading] = [:]

    public init(engine: Engine, understanding: Understanding, product: Product?, storage: String?, colour: String?) {
        self.engine = engine
        self.product = product
        self.storage = storage
        self.colour = colour
        named = OpenPrices.naming(understanding, product: product)
        namedStorage = understanding.storage.map(Words.normalize) ?? []
        asked = Set(understanding.tokens).union(product.map { Words.normalize($0.fullName) } ?? [])
        condition = understanding.condition
        if let product {
            let own = engine.kinds.kinds(like: product.type)
            let words = understanding.tokens
            let name = Set(Words.normalize(product.fullName) + product.alias.flatMap(Words.normalize))
            asksAround = words.indices.contains { index in
                guard !name.contains(words[index]), let found = engine.kinds.kinds(in: words, at: index) else { return false }
                return found.kinds.isDisjoint(with: own)
            } || !Self.accessories.isDisjoint(with: Set(words).subtracting(name))
        } else {
            asksAround = false
        }
        ownNames = (product.flatMap { engine.lexicon.typeWords[$0.type] } ?? []).map { $0.split(separator: " ").map(String.init) }
    }

    /// What is sold for a product, not the product: "Coque pour iPhone 17 Pro Max".
    static let accessories: Set<String> = [
        "coque", "coques", "etui", "etuis", "housse", "housses", "protection", "protections", "protege",
        "verre", "film", "films", "vitre", "chargeur", "chargeurs", "cable", "cables", "adaptateur",
        "support", "supports", "bracelet", "bracelets", "sacoche", "pochette", "batterie", "ecran",
        "case", "cover", "funda", "fundas", "protector", "charger", "strap", "stand", "skin", "sticker",
        "compatible", "compatibles", "pack", "accessoire", "accessoires", "piece", "pieces", "reparation",
        "manette", "station", "dock", "garantie", "assurance", "abonnement", "forfait",
        "telecommande", "remote", "remplacement", "rechange", "replacement", "repuesto", "detachee", "detachees",
        "notice", "manuel", "guide", "livre", "book", "poster", "figurine", "volant", "extension", "kit",
    ]
    private static let made: Set<String> = ["pour", "for", "para"]

    /// Words by which a listing says it is not new.
    static let secondHand: Set<String> = [
        "reconditionne", "reconditionnee", "reconditionnes", "reconditionnees", "reconditionnement",
        "refurbished", "renewed", "refurb", "occasion", "occasions", "used", "usado", "usada",
        "reacondicionado", "reacondicionada", "seminuevo", "seminueva", "remanufacture",
    ]
    private static let secondHandPairs: Set<String> = [
        "seconde main", "second hand", "seconde vie", "segunda mano", "tres bon", "bon etat", "parfait etat",
        "etat correct", "comme neuf", "grade a", "grade b", "grade c", "pre owned", "deja utilise",
    ]

    /// Whether the request itself asks for refurbished or used products.
    public var asksSecondHand: Bool {
        condition == .refurbished || condition == .used
    }

    /// Whether a title says the product is refurbished or used.
    public func saysSecondHand(_ title: String) -> Bool {
        let read = reading(title)
        if let said = read.understanding.condition, said != .new { return true }
        let words = Words.normalize(title)
        if !Self.secondHand.isDisjoint(with: words) { return true }
        return zip(words, words.dropFirst()).contains { Self.secondHandPairs.contains("\($0) \($1)") }
    }

    private func reading(_ title: String) -> Reading {
        if let known = readings[title] { return known }
        let reading = engine.read(title)
        readings[title] = reading
        return reading
    }

    /// How a listing stands to what is asked; `nil` when it is something else.
    func relation(of listing: Listing, wanted: Wanted) -> Relation? {
        guard listing.cents > 0, listing.cents < 10_000_000 else { return nil }
        let read = reading(listing.title)
        let words = read.understanding.tokens
        // Something made for the product, unless that is what is asked, or what it is.
        guard Self.accessories.intersection(words).subtracting(asked).subtracting(ownWords(in: words)).isEmpty else { return nil }
        if let first = words.firstIndex(where: { asked.contains($0) && $0.count > 2 }),
           words[..<first].contains(where: { Self.made.contains($0) }) {
            return nil
        }
        // New and second-hand are two lists: a listing is in the one that is read.
        switch wanted {
        case .new: if saysSecondHand(listing.title) { return nil }
        case .secondHand: if !saysSecondHand(listing.title) { return nil }
        case .any: break
        }
        guard let product else {
            // Not in the catalog: every word asked, no variant that was not, the storage asked.
            return OpenPrices.closeness(named: named, storage: namedStorage, to: listing.title) == .exact ? .exact : nil
        }
        guard read.product?.id == product.id else { return nil }
        // The words around its name say what is sold: the product, or a game, a case,
        // a controller that goes with it.
        guard asksAround || verdict(on: listing.title, product: product, kinds: engine.kinds) == .product else { return nil }
        let saidStorage = self.storage(of: listing.title, product: product, read: read.storage)
        if let storage, let saidStorage, saidStorage != storage { return nil }
        if let colour, let said = read.colour, said != colour { return .otherColour }
        if (storage != nil && saidStorage == nil && !product.storages.isEmpty) || (colour != nil && read.colour == nil) {
            return .unspecified
        }
        return .exact
    }

    /// The storage a listing sells. Stores also write the memory ("12Go/256Go"): of the
    /// amounts written, the one the product is sold with is its storage; two of them
    /// say nothing.
    private func storage(of title: String, product: Product, read: String?) -> String? {
        guard !product.storages.isEmpty else { return read }
        let pieces = Words.pieces(Words.normalize(title))
        var written: Set<String> = []
        for (amount, unit) in zip(pieces, pieces.dropFirst()) where amount.allSatisfy(\.isNumber) {
            switch unit {
            case "go", "gb": written.insert("\(amount) Go")
            case "to", "tb": written.insert("\(amount) To")
            default: continue
            }
        }
        let sold = written.intersection(product.storages)
        if sold.count == 1 { return sold.first }
        return sold.isEmpty ? read : nil
    }

    /// The listings that are the product asked, the best first (three at most): the
    /// variant asked before a variant not stated, before another colour; among those,
    /// the cheapest that is not far under the others (a price far under is something
    /// else, whatever its title).
    public func candidates(from listings: [Listing], wanted: Wanted = .new) -> [ListingChoice] {
        var kept: [(listing: Listing, relation: Relation)] = []
        var seen: Set<Listing> = []
        for listing in listings where seen.insert(listing).inserted {
            if let relation = relation(of: listing, wanted: wanted) { kept.append((listing, relation)) }
        }
        var choices: [ListingChoice] = []
        for relation in [Relation.exact, .unspecified, .otherColour] {
            let tier = kept.filter { $0.relation == relation }.map(\.listing).sorted { ($0.cents, $0.title) < ($1.cents, $1.title) }
            guard !tier.isEmpty else { continue }
            let median = tier[tier.count / 2].cents
            for listing in tier where listing.cents * 2 >= median {
                choices.append(ListingChoice(listing: listing, relation: relation, count: kept.count))
            }
        }
        return Array(choices.prefix(3))
    }

    /// The listing to show for a store: the first of its candidates.
    public func choose(from listings: [Listing], wanted: Wanted = .new) -> ListingChoice? {
        candidates(from: listings, wanted: wanted).first
    }

    /// What stays of a listing once the page of its product is read. `nil` when the
    /// page says it is something else: second-hand when new is asked ("… · Reconditionné",
    /// which the list did not say), another product, another storage, or a price that
    /// has nothing to do with the one listed. Else the listing at the price of its page.
    public func confirm(_ choice: ListingChoice, with page: ProductPage, wanted: Wanted = .new) -> ListingChoice? {
        guard page.cents * 2 >= choice.listing.cents, page.cents <= choice.listing.cents * 2 else { return nil }
        var relation = choice.relation
        if !page.title.isEmpty {
            let read = reading(page.title)
            // New is asked: a page that says "reconditionné" says the list was wrong.
            if wanted == .new, saysSecondHand(page.title) { return nil }
            if let product, let named = read.product {
                guard named.id == product.id else { return nil }
                // The page may say what the list did not: a game for the console.
                guard asksAround || verdict(on: page.title, product: product, kinds: engine.kinds) == .product else { return nil }
                let said = self.storage(of: page.title, product: product, read: read.storage)
                if let storage, let said, said != storage { return nil }
                if let colour, let other = read.colour, other != colour { relation = min(relation, .otherColour) }
            }
        }
        let listing = Listing(title: choice.listing.title, cents: page.cents, url: choice.listing.url)
        return ListingChoice(listing: listing, relation: relation, count: choice.count)
    }

    /// The next page of the list, when the page's script found one.
    public static func next(json: String) -> URL? {
        let answer = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
        guard let next = answer?["next"] as? String, !next.isEmpty, let url = URL(string: next),
              url.scheme == "https" || url.scheme == "http"
        else { return nil }
        return url
    }

    /// The listings a page's script answered with:
    /// `{"items":[{"t":"iPhone 17 Pro Max 256 Go","p":1479,"u":"https://…"}]}`.
    public static func listings(json: String, base: URL?) -> [Listing] {
        guard let answer = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let items = answer["items"] as? [[String: Any]]
        else { return [] }
        return items.compactMap { item in
            guard let title = item["t"] as? String, !title.isEmpty,
                  let euros = (item["p"] as? NSNumber)?.doubleValue, euros > 0, euros < 100_000
            else { return nil }
            let url = (item["u"] as? String).flatMap { URL(string: $0, relativeTo: base)?.absoluteURL }
            return Listing(title: title, cents: Int((euros * 100).rounded()), url: url)
        }
    }

    /// Whether the page's script said the store refuses to be read.
    public static func refused(json: String) -> Bool {
        let answer = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
        return answer?["blocked"] as? Bool ?? false
    }
}

/// A second look at the prices read in several stores for the same product: a price far
/// from the others is the price of something else, whatever its listing says.
public enum PriceCheck {
    /// For each price, whether it is too far from the others to be trusted. With three
    /// prices or more: under half of the median, or over twice the median. With two:
    /// the lower one, when it is under 40 % of the other. One price alone is not doubted.
    public static func doubtful(_ cents: [Int]) -> [Bool] {
        let known = cents.filter { $0 > 0 }.sorted()
        guard known.count >= 2 else { return cents.map { _ in false } }
        if known.count == 2 {
            let (low, high) = (known[0], known[1])
            return cents.map { $0 == low && low * 5 < high * 2 }
        }
        let median = known.count % 2 == 1 ? known[known.count / 2] : (known[known.count / 2 - 1] + known[known.count / 2]) / 2
        return cents.map { $0 > 0 && ($0 * 2 < median || $0 > median * 2) }
    }
}

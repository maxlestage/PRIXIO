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

/// Reads the listings of a store's page with the models, and keeps the one that is the
/// product asked: the very product, the storage and the colour chosen, new unless asked
/// otherwise, and not an accessory made for it.
///
/// A listing that is not known to be the product is left out: no price is better than
/// the price of something else.
public final class ListingReader {
    private let engine: Engine
    private let product: Product?
    private let storage: String?
    private let colour: String?
    /// The words that name what is asked, when the catalog does not have it.
    private let named: [String]
    private let namedStorage: [String]
    private let asked: Set<String>
    private let condition: Condition?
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
    }

    /// What is sold for a product, not the product: "Coque pour iPhone 17 Pro Max".
    static let accessories: Set<String> = [
        "coque", "coques", "etui", "etuis", "housse", "housses", "protection", "protections", "protege",
        "verre", "film", "films", "vitre", "chargeur", "chargeurs", "cable", "cables", "adaptateur",
        "support", "supports", "bracelet", "bracelets", "sacoche", "pochette", "batterie", "ecran",
        "case", "cover", "funda", "fundas", "protector", "charger", "strap", "stand", "skin", "sticker",
        "compatible", "compatibles", "pack", "accessoire", "accessoires", "piece", "pieces", "reparation",
        "manette", "station", "dock", "garantie", "assurance", "abonnement", "forfait",
    ]
    private static let made: Set<String> = ["pour", "for", "para"]

    private func reading(_ title: String) -> Reading {
        if let known = readings[title] { return known }
        let reading = engine.read(title)
        readings[title] = reading
        return reading
    }

    /// How a listing stands to what is asked; `nil` when it is something else.
    func relation(of listing: Listing, anyCondition: Bool) -> Relation? {
        guard listing.cents > 0, listing.cents < 10_000_000 else { return nil }
        let read = reading(listing.title)
        let words = read.understanding.tokens
        // Something made for the product, unless that is what is asked.
        guard Self.accessories.intersection(words).subtracting(asked).isEmpty else { return nil }
        if let first = words.firstIndex(where: { asked.contains($0) && $0.count > 2 }),
           words[..<first].contains(where: { Self.made.contains($0) }) {
            return nil
        }
        if !anyCondition, condition == nil || condition == .new,
           let said = read.understanding.condition, said != .new {
            return nil
        }
        guard let product else {
            // Not in the catalog: every word asked, no variant that was not, the storage asked.
            return OpenPrices.closeness(named: named, storage: namedStorage, to: listing.title) == .exact ? .exact : nil
        }
        guard read.product?.id == product.id else { return nil }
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

    /// The listing to show for a store: the variant asked before a variant not stated,
    /// before another colour; among those, the cheapest that is not far under the others
    /// (a price far under is something else, whatever its title).
    public func choose(from listings: [Listing], anyCondition: Bool = false) -> ListingChoice? {
        var kept: [(listing: Listing, relation: Relation)] = []
        var seen: Set<Listing> = []
        for listing in listings where seen.insert(listing).inserted {
            if let relation = relation(of: listing, anyCondition: anyCondition) { kept.append((listing, relation)) }
        }
        guard let top = kept.map(\.relation).max() else { return nil }
        let tier = kept.filter { $0.relation == top }.map(\.listing).sorted { ($0.cents, $0.title) < ($1.cents, $1.title) }
        let median = tier[tier.count / 2].cents
        guard let best = tier.first(where: { $0.cents * 2 >= median }) else { return nil }
        return ListingChoice(listing: best, relation: top, count: kept.count)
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

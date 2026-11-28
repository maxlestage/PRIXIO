import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A product of Open Prices (https://prices.openfoodfacts.org): the open database of
/// prices seen in stores, kept by the Open Food Facts community (ODbL licence).
public struct OpenProduct: Codable, Hashable, Identifiable, Sendable {
    public let code: String
    public let productName: String?
    public let brands: String?
    /// "1 kg", as written on the package.
    public let quantity: String?
    public let productQuantity: Double?
    /// "g", "ml"…
    public let productQuantityUnit: String?
    public let priceCount: Int?
    public let locationCount: Int?

    public var id: String { code }

    /// "Nutella · 1 kg".
    public var title: String {
        let name = (productName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let size = (quantity ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return code }
        return size.isEmpty || Words.normalize(name).joined().contains(Words.normalize(size).joined())
            ? name : "\(name) · \(size)"
    }

    /// The price of a kilogram or a litre for a price of the package, in cents.
    public func unitPrice(forCents cents: Int) -> (cents: Int, unit: String)? {
        guard let amount = productQuantity, amount > 0 else { return nil }
        switch productQuantityUnit?.lowercased() {
        case "g": return (Int((Double(cents) * 1000 / amount).rounded()), "kg")
        case "kg": return (Int((Double(cents) / amount).rounded()), "kg")
        case "ml": return (Int((Double(cents) * 1000 / amount).rounded()), "l")
        case "cl": return (Int((Double(cents) * 100 / amount).rounded()), "l")
        case "l": return (Int((Double(cents) / amount).rounded()), "l")
        default: return nil
        }
    }
}

/// A price someone saw in a store and shared, with where and when.
public struct OpenPrice: Codable, Hashable, Identifiable, Sendable {
    public struct Location: Codable, Hashable, Sendable {
        public let osmName: String?
        public let osmBrand: String?
        public let osmAddressCity: String?
        public let osmAddressCountryCode: String?
    }

    public let id: Int
    public let price: Double
    public let currency: String
    /// "2026-11-04".
    public let date: String
    public let priceIsDiscounted: Bool?
    public let locationId: Int?
    public let location: Location?

    public var cents: Int { Int((price * 100).rounded()) }

    /// "E.Leclerc", the name of the store.
    public var store: String {
        let name = location?.osmBrand ?? location?.osmName ?? ""
        return name.isEmpty ? "—" : name
    }

    public var city: String? { location?.osmAddressCity }

    public var day: Date? {
        let parts = date.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }
}

/// How close a product of Open Prices is to what was asked.
public enum Closeness: Int, Sendable, Comparable {
    /// Another variant or a close product: shown apart, never as the same product.
    case similar
    /// Every word that names the product is there, and no word of another variant.
    case exact

    public static func < (lhs: Closeness, rhs: Closeness) -> Bool { lhs.rawValue < rhs.rawValue }
}

public struct OpenMatch: Hashable, Identifiable, Sendable {
    public let product: OpenProduct
    public let closeness: Closeness
    public var id: String { product.code }
}

/// How a record of Open Prices stands to the variant asked of the same product.
public enum Relation: Int, Sendable, Comparable {
    /// Another storage: another price, shown apart.
    case otherStorage
    /// The storage asked, another colour.
    case otherColour
    /// The record does not say the storage or the colour asked.
    case unspecified
    /// The variant asked, or no variant asked.
    case exact

    public static func < (lhs: Relation, rhs: Relation) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// The prices seen for one variant of a product of the catalog: a record of Open Prices
/// read by the models, so that it is known to be that product and which variant.
public struct OpenOffer: Identifiable, Sendable {
    public let record: OpenProduct
    /// "256 Go", when the record says it.
    public let storage: String?
    /// A colour key, when the record says it.
    public let colour: String?
    public let summary: OpenSummary

    public var id: String { record.code }

    /// The same record, without its prices seen before `day`; `nil` when none is left.
    public func since(_ day: String) -> OpenOffer? {
        summary.since(day).map { OpenOffer(record: record, storage: storage, colour: colour, summary: $0) }
    }

    public func relation(toStorage asked: String?, colour askedColour: String?) -> Relation {
        if let asked, let storage, storage != asked { return .otherStorage }
        if let askedColour, let colour, colour != askedColour { return .otherColour }
        if (asked != nil && storage == nil) || (askedColour != nil && colour == nil) { return .unspecified }
        return .exact
    }
}

/// What the prices of a product say, once reduced to the last one of each store.
public struct OpenSummary: Sendable {
    /// The last price of each store, cheapest first.
    public let latest: [OpenPrice]
    /// Every price, oldest first, for the history.
    public let history: [OpenPrice]
    public let lowest: Int
    public let highest: Int
    public let average: Int
    /// The day of the most recent price: "2026-11-04".
    public let newest: String

    public var best: OpenPrice? { latest.first }

    /// The last price of each store, most recent first.
    public var recentFirst: [OpenPrice] {
        latest.sorted { ($1.date, $0.cents, $0.id) < ($0.date, $1.cents, $1.id) }
    }

    /// The same prices, without those seen before `day` ("2026-08-29"). `nil` when none
    /// is that recent.
    public func since(_ day: String) -> OpenSummary? {
        OpenSummary(prices: history.filter { $0.date >= day })
    }

    /// The day `days` days before `now`, as Open Prices writes days.
    public static func day(_ days: Int, before now: Date = Date()) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let date = calendar.date(byAdding: .day, value: -days, to: now) ?? now
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// "2026-11-04" → "2025-11-04".
    static func yearBefore(_ date: String) -> String {
        guard let year = Int(date.prefix(4)) else { return "" }
        return "\(year - 1)\(date.dropFirst(4))"
    }

    /// Prices in euros only. `nil` when there is none.
    public init?(prices: [OpenPrice]) {
        let euros = prices.filter { $0.currency == "EUR" && $0.price > 0 }
        guard let newest = euros.map(\.date).max() else { return nil }
        // A store is compared on what it charged within a year of the newest price.
        let limit = Self.yearBefore(newest)
        var last: [String: OpenPrice] = [:]
        for price in euros where price.date >= limit {
            let key = price.locationId.map(String.init) ?? "\(price.store)|\(price.city ?? "")"
            if let known = last[key], known.date >= price.date { continue }
            last[key] = price
        }
        latest = last.values.sorted { ($0.cents, $1.date, $0.id) < ($1.cents, $0.date, $1.id) }
        history = euros.sorted { ($0.date, $0.id) < ($1.date, $1.id) }
        self.newest = newest
        let cents = latest.map(\.cents)
        lowest = cents.min() ?? 0
        highest = cents.max() ?? 0
        average = cents.reduce(0, +) / max(cents.count, 1)
    }
}

/// Reads Open Prices. The request sent is the name searched, with no account and no
/// identifier.
public struct OpenPrices: Sendable {
    public static let site = "https://prices.openfoodfacts.org"
    private static let agent = "PRIXIO/1.7 (iOS; https://prixio-99b2e6292fa0.herokuapp.com)"

    public init() {}

    private struct Page<Item: Decodable>: Decodable {
        let items: [Item]
    }

    static func decode<Item: Decodable>(_ type: Item.Type, from data: Data) throws -> [Item] {
        let decoder = JSONDecoder()
        decoder.keyFormatStrategy()
        return try decoder.decode(Page<Item>.self, from: data).items
    }

    static func productsURL(named name: String, size: Int = 12) -> URL? {
        var components = URLComponents(string: "\(site)/api/v1/products")
        components?.queryItems = [
            URLQueryItem(name: "product_name__like", value: name),
            URLQueryItem(name: "price_count__gte", value: "1"),
            URLQueryItem(name: "order_by", value: "-price_count"),
            URLQueryItem(name: "size", value: String(size)),
        ]
        return components?.url
    }

    static func pricesURL(code: String, size: Int = 100) -> URL? {
        var components = URLComponents(string: "\(site)/api/v1/prices")
        components?.queryItems = [
            URLQueryItem(name: "product_code", value: code),
            URLQueryItem(name: "order_by", value: "-date"),
            URLQueryItem(name: "size", value: String(size)),
        ]
        return components?.url
    }

    /// The page of a product on Open Prices, where anyone can add a price.
    public static func page(of product: OpenProduct) -> URL? {
        URL(string: "\(site)/products/\(product.code)")
    }

    private func get(_ url: URL?) async throws -> Data {
        guard let url else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.setValue(Self.agent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    /// The names to ask for, most precise first: Open Prices finds a name that contains
    /// the words asked, in that order, so the request is shortened until something is
    /// found. "iphone 17 pro max" → "iphone 17 pro max", "iphone 17 pro", "iphone 17".
    static func requests(for words: [String]) -> [String] {
        var requests: [String] = []
        var count = min(words.count, 4)
        while count >= 1, requests.count < 3 {
            // A lone number or a lone letter names nothing.
            if count == 1, words[0].count < 3 || words[0].allSatisfy(\.isNumber) { break }
            requests.append(words.prefix(count).joined(separator: " "))
            count -= 1
        }
        return requests
    }

    /// Words that make another product of the same family.
    private static let variants: Set<String> = [
        "pro", "max", "plus", "mini", "ultra", "air", "lite", "fe", "slim", "digital",
        "edge", "fold", "flip", "se", "xl", "bio", "zero", "light",
    ]
    private static let storageUnits: Set<String> = ["go", "gb", "to", "tb"]

    /// Whether a product of Open Prices is what `named` (the words of the product
    /// asked) and `storage` (its storage, when asked) describe.
    static func closeness(named: [String], storage: [String], to product: OpenProduct) -> Closeness? {
        let text = [product.productName, product.brands, product.quantity].compactMap { $0 }.joined(separator: " ")
        return closeness(named: named, storage: storage, to: text)
    }

    /// The same, for any text that names a product: a store's listing.
    static func closeness(named: [String], storage: [String], to text: String) -> Closeness? {
        guard !named.isEmpty else { return nil }
        let words = Words.normalize(text)
        let have = Set(words)
        let asked = Set(named)
        let found = asked.intersection(have).count
        guard Double(found) / Double(asked.count) >= 0.6 else { return nil }
        guard found == asked.count else { return .similar }
        // "iPhone 17 Pro" is not "iPhone 17": a variant word that was not asked.
        if !have.intersection(Self.variants).subtracting(asked).isEmpty { return .similar }
        // Nor is 512 Go the 256 Go asked.
        if let amount = storage.first(where: { $0.allSatisfy(\.isNumber) }) {
            let amounts = zip(words, words.dropFirst())
                .filter { Self.storageUnits.contains($0.1) && $0.0.allSatisfy(\.isNumber) }
                .map(\.0)
            if !amounts.isEmpty, !amounts.contains(amount) { return .similar }
        }
        return .exact
    }

    static func rank(_ products: [OpenProduct], named: [String], storage: [String]) -> [OpenMatch] {
        var seen: Set<String> = []
        return products
            .filter { seen.insert($0.code).inserted }
            .compactMap { product in
                closeness(named: named, storage: storage, to: product).map { OpenMatch(product: product, closeness: $0) }
            }
            .sorted {
                ($0.closeness, $0.product.priceCount ?? 0, $1.product.code) > ($1.closeness, $1.product.priceCount ?? 0, $0.product.code)
            }
    }

    /// The words that name what is asked: those of the product of the catalog (with its
    /// brand when its name alone says little: "Zero 1,5 L"), else the words of the request
    /// that name a product, variant words included ("zero", "max").
    static func naming(_ understanding: Understanding, product: Product?) -> [String] {
        if let product {
            let name = Words.normalize(product.name)
            let telling = name.filter { $0.count >= 3 && $0.allSatisfy(\.isLetter) }
            return telling.count >= 2 ? name : Words.normalize(product.fullName)
        }
        let naming = zip(understanding.tokens, understanding.tags)
            .filter { $0.1 == .model || $0.1 == .brand || $0.1 == .type || ($0.1 == .other && variants.contains($0.0)) }
            .map(\.0)
        return naming.isEmpty ? understanding.tokens : naming
    }

    /// The products of Open Prices that match a request, exact ones first, then by the
    /// number of prices they have.
    public func matches(for understanding: Understanding, product: Product? = nil, limit: Int = 6) async -> [OpenMatch] {
        let named = Self.naming(understanding, product: product)
        let storage = understanding.storage.map(Words.normalize) ?? []
        var found: [OpenProduct] = []
        for request in Self.requests(for: named) {
            guard let data = try? await get(Self.productsURL(named: request)),
                  let products = try? Self.decode(OpenProduct.self, from: data)
            else { continue }
            found.append(contentsOf: products)
            // A precise request that finds the product is enough.
            if Self.rank(found, named: named, storage: storage).contains(where: { $0.closeness == .exact }) { break }
        }
        return Array(Self.rank(found, named: named, storage: storage).prefix(limit))
    }

    /// The names to ask Open Prices for a product of the catalog. Stores write "Flip 7" as
    /// often as "Flip7" and drop the family name ("Samsung Z Flip 7"): several spellings
    /// are asked, and what comes back is read before it is kept.
    static func requests(for product: Product) -> [String] {
        let name = Words.normalize(product.name)
        var requests: [String] = []
        func add(_ words: [String]) {
            let request = words.joined(separator: " ")
            let telling = words.contains { $0.count >= 3 }
            if words.count >= 1, telling, request.count >= 3, !requests.contains(request) { requests.append(request) }
        }
        add(name)
        add(Words.pieces(name))
        if name.count >= 3 {
            add(Array(name.dropFirst()))
            add(Words.pieces(Array(name.dropFirst())))
        }
        if name.count >= 3 { add(Array(name.dropLast())) }
        for alias in product.alias.prefix(1) { add(Words.normalize(alias)) }
        // "a56", "1000xm6": the word that carries the model number.
        for word in name where word.count >= 3 && word.contains(where: \.isNumber) && word.contains(where: \.isLetter) {
            add([word])
        }
        return Array(requests.prefix(6))
    }

    /// The prices seen for a product of the catalog, one entry per variant recorded. A
    /// record is kept only when the models read it as that very product: an "iPhone 17
    /// Pro Max" is never listed under the "iPhone 17 Pro". `nil` when Open Prices could
    /// not be reached.
    public func offers(for product: Product, engine: Engine, limit: Int = 8) async -> [OpenOffer]? {
        var answered = false
        var records: [OpenProduct] = []
        await withTaskGroup(of: [OpenProduct]?.self) { group in
            for request in Self.requests(for: product) {
                group.addTask {
                    guard let data = try? await self.get(Self.productsURL(named: request, size: 30)) else { return nil }
                    return try? Self.decode(OpenProduct.self, from: data)
                }
            }
            for await found in group {
                guard let found else { continue }
                answered = true
                records.append(contentsOf: found)
            }
        }
        guard answered else { return nil }

        var seen: Set<String> = []
        let kept = records
            .filter { seen.insert($0.code).inserted }
            .compactMap { record -> (OpenProduct, Reading)? in
                let reading = engine.read(Self.text(of: record))
                return reading.product?.id == product.id ? (record, reading) : nil
            }
            .sorted { ($0.0.priceCount ?? 0, $1.0.code) > ($1.0.priceCount ?? 0, $0.0.code) }
            .prefix(limit)

        var offers: [OpenOffer] = []
        await withTaskGroup(of: OpenOffer?.self) { group in
            for (record, reading) in kept {
                group.addTask {
                    guard let prices = try? await self.prices(for: record),
                          let summary = OpenSummary(prices: prices)
                    else { return nil }
                    return OpenOffer(record: record, storage: reading.storage, colour: reading.colour, summary: summary)
                }
            }
            for await offer in group {
                if let offer { offers.append(offer) }
            }
        }
        // The most recently seen first.
        return offers.sorted { ($1.summary.newest, $0.id) < ($0.summary.newest, $1.id) }
    }

    /// The name of a record, with its brand when the name does not have it.
    static func text(of record: OpenProduct) -> String {
        let name = record.productName ?? ""
        guard let brand = record.brands?.split(separator: ",").first.map(String.init), !brand.isEmpty else { return name }
        let named = Set(Words.normalize(name))
        return Words.normalize(brand).allSatisfy(named.contains) ? name : "\(brand) \(name)"
    }

    /// The prices of a product, most recent first.
    public func prices(for product: OpenProduct) async throws -> [OpenPrice] {
        try Self.decode(OpenPrice.self, from: try await get(Self.pricesURL(code: product.code)))
    }
}

private extension JSONDecoder {
    /// `product_name` is read as `productName`.
    func keyFormatStrategy() {
        keyDecodingStrategy = .convertFromSnakeCase
    }
}

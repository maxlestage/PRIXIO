import Foundation

/// A real store: its name, and the address of its own search for a request. PRIXIO
/// opens that page, for the person or to read the prices it shows.
public struct Merchant: Hashable, Identifiable, Sendable {
    public enum Kind: String, Sendable {
        /// Sells nearly everything.
        case general
        /// Known for some departments.
        case specialist
        /// The brand's own store.
        case brand
        /// Refurbished products.
        case refurbished
        /// Second-hand products, sold by people.
        case used
    }

    enum Encoding: Sendable {
        /// `iphone+17`, in a query string.
        case plus
        /// `iphone%2017`, in a path.
        case percent
        /// `iphone-17`, in a path.
        case dash
    }

    public let id: String
    public let name: String
    public let domain: String
    public let kind: Kind
    /// The departments it is shown for; empty for all of them.
    public let categories: Set<String>
    /// The brands it is the store of (lower case).
    public let brands: Set<String>
    let template: String
    let encoding: Encoding

    public static func == (lhs: Merchant, rhs: Merchant) -> Bool { lhs.id == rhs.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// The store's search page for `query`.
    public func searchURL(for query: String) -> URL? {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return nil }
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let encoded = words.compactMap { $0.addingPercentEncoding(withAllowedCharacters: allowed) }
        let joined: String
        switch encoding {
        case .plus: joined = encoded.joined(separator: "+")
        case .percent: joined = encoded.joined(separator: "%20")
        case .dash: joined = encoded.joined(separator: "-")
        }
        return URL(string: template.replacingOccurrences(of: "{q}", with: joined))
    }
}

extension Merchant {
    /// Whether `url` is the store's own search (a list of products), whatever is
    /// searched there: the page of one product is never that page.
    public func isSearch(_ url: URL) -> Bool {
        guard let start = template.range(of: "{q}"),
              let search = URL(string: String(template[..<start.lowerBound])),
              let host = url.host?.lowercased(), let own = search.host?.lowercased(),
              host == own || host.hasSuffix("." + own) || own.hasSuffix("." + host)
        else { return false }
        // The request is in the path ("/recherche/iphone/"): what is before it starts
        // the address. Else it is in the query ("/s?k=iphone"): the path is that one.
        let inPath = !template[..<start.lowerBound].contains("?")
        let path = url.path.isEmpty ? "/" : url.path
        return inPath ? path.hasPrefix(search.path) && path.count > search.path.count : path == search.path
    }
}

public enum Merchants {
    private static let tech: Set<String> = ["phones", "computers", "tv", "gaming", "photo", "audio", "accessories"]

    private static func make(
        _ id: String, _ name: String, _ domain: String, _ kind: Merchant.Kind, _ template: String,
        _ encoding: Merchant.Encoding = .plus, categories: Set<String> = [], brands: Set<String> = []
    ) -> Merchant {
        Merchant(
            id: id, name: name, domain: domain, kind: kind, categories: categories,
            brands: brands, template: template, encoding: encoding
        )
    }

    /// The stores, in the order they are shown inside each group.
    public static let all: [Merchant] = [
        // The brands' own stores.
        make("apple", "Apple", "apple.com", .brand, "https://www.apple.com/fr/search/{q}?src=globalnav", .dash, brands: ["apple"]),
        make("samsung", "Samsung", "samsung.com", .brand, "https://www.samsung.com/fr/search/?searchvalue={q}", brands: ["samsung"]),
        make("nike", "Nike", "nike.com", .brand, "https://www.nike.com/fr/w?q={q}", .percent, brands: ["nike"]),
        make("adidas", "Adidas", "adidas.fr", .brand, "https://www.adidas.fr/search?q={q}", brands: ["adidas"]),
        // Known for some departments.
        make("fnac", "Fnac", "fnac.com", .specialist, "https://www.fnac.com/SearchResult/ResultList.aspx?Search={q}",
             categories: tech.union(["appliances", "toys"])),
        make("darty", "Darty", "darty.com", .specialist, "https://www.darty.com/nav/recherche?text={q}",
             categories: tech.union(["appliances", "beauty"])),
        make("boulanger", "Boulanger", "boulanger.com", .specialist, "https://www.boulanger.com/resultats?tr={q}",
             categories: tech.union(["appliances", "beauty"])),
        make("ldlc", "LDLC", "ldlc.com", .specialist, "https://www.ldlc.com/recherche/{q}/", .percent, categories: tech),
        make("rueducommerce", "Rue du Commerce", "rueducommerce.fr", .specialist, "https://www.rueducommerce.fr/recherche/{q}", .percent,
             categories: tech.union(["appliances"])),
        make("decathlon", "Decathlon", "decathlon.fr", .specialist, "https://www.decathlon.fr/search?Ntt={q}", categories: ["sport"],
             brands: ["decathlon"]),
        make("ikea", "IKEA", "ikea.com", .specialist, "https://www.ikea.com/fr/fr/search/?q={q}", categories: ["home"], brands: ["ikea"]),
        make("zalando", "Zalando", "zalando.fr", .specialist, "https://www.zalando.fr/catalogue/?q={q}", categories: ["fashion"]),
        make("leroymerlin", "Leroy Merlin", "leroymerlin.fr", .specialist, "https://www.leroymerlin.fr/recherche={q}", .percent,
             categories: ["tools", "home"]),
        make("manomano", "ManoMano", "manomano.fr", .specialist, "https://www.manomano.fr/recherche/{q}", .percent,
             categories: ["tools", "home"]),
        make("sephora", "Sephora", "sephora.fr", .specialist, "https://www.sephora.fr/recherche/?q={q}", categories: ["beauty"]),
        make("zooplus", "Zooplus", "zooplus.fr", .specialist, "https://www.zooplus.fr/search/results?q={q}", categories: ["pets"]),
        // Nearly everything.
        make("amazon", "Amazon", "amazon.fr", .general, "https://www.amazon.fr/s?k={q}"),
        make("cdiscount", "Cdiscount", "cdiscount.com", .general, "https://www.cdiscount.com/search/10/{q}.html"),
        make("carrefour", "Carrefour", "carrefour.fr", .general, "https://www.carrefour.fr/s?q={q}"),
        make("leclerc", "E.Leclerc", "e.leclerc", .general, "https://www.e.leclerc/recherche?q={q}"),
        make("auchan", "Auchan", "auchan.fr", .general, "https://www.auchan.fr/recherche?text={q}"),
        make("aliexpress", "AliExpress", "aliexpress.com", .general, "https://fr.aliexpress.com/w/wholesale-{q}.html", .dash,
             categories: ["phones", "computers", "audio", "accessories", "fashion", "home", "toys", "auto", "tools", "sport", "beauty", "pets"]),
        // Refurbished and second-hand.
        make("backmarket", "Back Market", "backmarket.fr", .refurbished, "https://www.backmarket.fr/fr-fr/search?q={q}",
             categories: tech.union(["appliances", "sport"])),
        make("ebay", "eBay", "ebay.fr", .used, "https://www.ebay.fr/sch/i.html?_nkw={q}"),
        make("leboncoin", "leboncoin", "leboncoin.fr", .used, "https://www.leboncoin.fr/recherche?text={q}"),
    ]

    public static func merchant(_ id: String) -> Merchant? {
        all.first { $0.id == id }
    }

    /// The stores worth opening for a request: the brand's own store, then the stores
    /// known for the department, then those that sell everything, then refurbished and
    /// second-hand ones (first when that is what the request asks for, left out when
    /// `includeUsed` is off and the request does not ask for them).
    public static func relevant(
        category: String?, brand: String?, condition: Condition?,
        includeUsed: Bool, hidden: Set<String> = []
    ) -> [Merchant] {
        let brand = brand.map { Words.normalize($0).joined(separator: " ") }
        func shown(_ merchant: Merchant) -> Bool {
            guard !hidden.contains(merchant.id) else { return false }
            switch merchant.kind {
            case .brand:
                return brand.map(merchant.brands.contains) ?? false
            case .refurbished, .used:
                guard includeUsed || condition == .refurbished || condition == .used else { return false }
                fallthrough
            case .general, .specialist:
                // A store for every department is always shown; the others need to
                // know the department of the request.
                if merchant.categories.isEmpty { return true }
                guard let category else { return false }
                return merchant.categories.contains(category)
            }
        }
        func rank(_ merchant: Merchant) -> Int {
            switch merchant.kind {
            case .brand: return 0
            case .specialist: return brand.map(merchant.brands.contains) == true ? 0 : 2
            case .general: return 3
            case .refurbished: return condition == .refurbished ? 1 : condition == .used ? 1 : 4
            case .used: return condition == .used ? 1 : 5
            }
        }
        return all.enumerated()
            .filter { shown($0.element) }
            .sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }
            .map(\.element)
    }
}

public enum Condition: String, Codable, Sendable {
    case new
    case refurbished
    case used
}

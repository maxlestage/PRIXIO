import Foundation

/// A text in the three languages of the app.
struct L: Hashable {
    let fr: String
    let en: String
    let es: String

    var text: String {
        switch Language.current {
        case .fr: return fr
        case .en: return en
        case .es: return es
        }
    }
}

enum Category: String, CaseIterable, Identifiable {
    case phones, audio, gaming, tv, home, sport, photo, computers

    var id: String { rawValue }

    var name: L {
        switch self {
        case .phones: return L(fr: "Smartphones", en: "Smartphones", es: "Smartphones")
        case .audio: return L(fr: "Audio", en: "Audio", es: "Audio")
        case .gaming: return L(fr: "Consoles", en: "Consoles", es: "Consolas")
        case .tv: return L(fr: "Téléviseurs", en: "TVs", es: "Televisores")
        case .home: return L(fr: "Électroménager", en: "Appliances", es: "Electrodomésticos")
        case .sport: return L(fr: "Sport", en: "Sport", es: "Deporte")
        case .photo: return L(fr: "Photo", en: "Cameras", es: "Fotografía")
        case .computers: return L(fr: "Ordinateurs", en: "Computers", es: "Ordenadores")
        }
    }

    var symbol: String {
        switch self {
        case .phones: return "iphone"
        case .audio: return "headphones"
        case .gaming: return "gamecontroller"
        case .tv: return "tv"
        case .home: return "washer"
        case .sport: return "figure.run"
        case .photo: return "camera"
        case .computers: return "laptopcomputer"
        }
    }
}

enum Condition {
    case new, refurbished, used

    var name: String {
        let t = Strings.current
        switch self {
        case .new: return t.conditionNew
        case .refurbished: return t.conditionRefurbished
        case .used: return t.conditionUsed
        }
    }
}

struct Offer: Identifiable, Hashable {
    let letter: Character
    let price: Int
    let shipping: Int
    let condition: Condition
    let deliveryDays: Int
    let inStock: Bool

    var id: Character { letter }
    var total: Int { price + shipping }
    var sellerName: String { "\(Strings.current.seller) \(letter)" }

    var shippingText: String {
        shipping == 0 ? Strings.current.free : shipping.euros
    }

    var details: String {
        let t = Strings.current
        let stock = inStock ? String(format: t.deliveryFormat, deliveryDays) : t.outOfStock
        return "\(condition.name) · \(stock)"
    }
}

struct Product: Identifiable, Hashable {
    let id: String
    let name: L
    let brand: String
    let category: Category
    let reference: String
    let offers: [Offer]
    /// Minutes since the prices were checked.
    let checkedMinutes: Int

    var symbol: String { category.symbol }

    /// The new offers in stock, cheapest total first.
    var newOffers: [Offer] {
        offers.filter { $0.condition == .new && $0.inStock }.sorted { $0.total < $1.total }
    }

    /// The best total price of a new product in stock: the price the history follows.
    var bestTotal: Int { newOffers.first?.total ?? offers.map(\.total).min() ?? 0 }

    /// What PRIXIO suggests waiting for: about 15 % less, in whole euros.
    var suggestedTarget: Int { bestTotal * 85 / 100 / 500 * 500 }

    func matches(_ query: String) -> Bool {
        let query = query.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        return [name.fr, name.en, name.es, brand, reference, category.name.text].contains {
            $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).contains(query)
        }
    }
}

struct PricePoint: Identifiable {
    let date: Date
    let cents: Int
    var id: Date { date }
    var euros: Double { Double(cents) / 100 }
}

enum Verdict {
    case good, average, high

    var text: String {
        let t = Strings.current
        switch self {
        case .good: return t.verdictGood
        case .average: return t.verdictMid
        case .high: return t.verdictHigh
        }
    }
}

/// What the history says over a period.
struct HistoryStats {
    let points: [PricePoint]
    let current: Int
    let lowest: Int
    let highest: Int
    let average: Int

    init(points: [PricePoint]) {
        self.points = points
        let cents = points.map(\.cents)
        current = cents.last ?? 0
        lowest = cents.min() ?? 0
        highest = cents.max() ?? 0
        average = cents.isEmpty ? 0 : cents.reduce(0, +) / cents.count
    }

    var verdict: Verdict {
        let span = max(highest - lowest, 1)
        let position = (current - lowest) * 100 / span
        if position <= 30 { return .good }
        if position >= 65 { return .high }
        return .average
    }
}

/// The sample catalog: made-up prices and sellers, the same on every launch.
enum Catalog {
    static let periods = [7, 30, 90, 180, 365]

    static let products: [Product] = [
        make("iphone-17-pro", L(fr: "iPhone 17 Pro 256 Go", en: "iPhone 17 Pro 256 GB", es: "iPhone 17 Pro 256 GB"),
             "Apple", .phones, "MG8X4", base: 104_900, shift: 0),
        make("headphones", L(fr: "Casque sans fil à réduction de bruit", en: "Noise-cancelling wireless headphones", es: "Auriculares inalámbricos con cancelación de ruido"),
             "Sonora", .audio, "NC-700", base: 22_900, shift: 1),
        make("console", L(fr: "Console de jeux 1 To", en: "Game console 1 TB", es: "Consola de videojuegos 1 TB"),
             "Pixel Play", .gaming, "PP5-1TB", base: 47_900, shift: 2),
        make("oled-tv", L(fr: "Téléviseur OLED 55 pouces", en: "55-inch OLED TV", es: "Televisor OLED de 55 pulgadas"),
             "Lumen", .tv, "OLED55-C6", base: 129_900, shift: 3),
        make("washer", L(fr: "Lave-linge 9 kg", en: "9 kg washing machine", es: "Lavadora de 9 kg"),
             "Clair", .home, "WM9-1400", base: 49_900, shift: 4),
        make("running", L(fr: "Chaussures de running", en: "Running shoes", es: "Zapatillas de running"),
             "Stride", .sport, "ST-Pace 4", base: 13_900, shift: 5),
        make("camera", L(fr: "Appareil photo hybride", en: "Mirrorless camera", es: "Cámara sin espejo"),
             "Optica", .photo, "OX-24", base: 89_900, shift: 1),
        make("laptop", L(fr: "Ordinateur portable 14 pouces", en: "14-inch laptop", es: "Portátil de 14 pulgadas"),
             "Nimbus", .computers, "NB14-M", base: 119_900, shift: 2),
    ]

    static func product(_ id: String) -> Product? {
        products.first { $0.id == id }
    }

    /// One year of daily best prices for each product, oldest first.
    private static let years: [String: [Int]] = Dictionary(
        uniqueKeysWithValues: products.enumerated().map { index, product in
            (product.id, year(for: product, index: index))
        }
    )

    static func history(of product: Product, days: Int) -> [PricePoint] {
        let year = years[product.id] ?? []
        let slice = year.suffix(days)
        let today = Calendar.current.startOfDay(for: .now)
        return slice.enumerated().map { offset, cents in
            let daysAgo = slice.count - 1 - offset
            let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            return PricePoint(date: date, cents: cents)
        }
    }

    /// The change of the best price over `days`, in percent (negative: cheaper).
    static func change(of product: Product, days: Int) -> Double {
        let points = history(of: product, days: days)
        guard let first = points.first?.cents, first > 0, let last = points.last?.cents else { return 0 }
        return Double(last - first) / Double(first) * 100
    }

    /// Whether today's price is within 2 % of the lowest of the year.
    static func isHistoricLow(_ product: Product) -> Bool {
        let year = years[product.id] ?? []
        guard let lowest = year.min(), let current = year.last else { return false }
        return current * 100 <= lowest * 102
    }

    // MARK: - Making the sample data

    /// Six sellers: (price ‰ of the base, shipping, condition, days, in stock).
    private static let template: [(Int, Int, Condition, Int, Bool)] = [
        (1_000, 0, .new, 2, true),
        (985, 1_490, .new, 4, true),
        (1_035, 0, .new, 1, true),
        (1_080, 590, .new, 3, true),
        (880, 690, .refurbished, 5, true),
        (1_150, 0, .new, 2, false),
    ]

    private static func make(
        _ id: String, _ name: L, _ brand: String, _ category: Category, _ reference: String,
        base: Int, shift: Int
    ) -> Product {
        let letters = Array("ABCDEF")
        let offers = template.indices.map { index -> Offer in
            let (permille, shipping, condition, days, inStock) = template[(index + shift) % template.count]
            // Shops like prices ending in ,99.
            let price = max(base * permille / 1_000 / 100 * 100 - 1, 99)
            return Offer(
                letter: letters[index], price: price, shipping: shipping,
                condition: condition, deliveryDays: days, inStock: inStock
            )
        }
        return Product(
            id: id, name: name, brand: brand, category: category, reference: reference,
            offers: offers, checkedMinutes: 2 + (shift * 7 + base / 1_000) % 13
        )
    }

    private static func year(for product: Product, index: Int) -> [Int] {
        let base = product.bestTotal
        // FNV-1a of the id: the same figures on every launch.
        var seed = product.id.utf8.reduce(UInt32(2_166_136_261)) { ($0 ^ UInt32($1)) &* 16_777_619 }
        // One product in three is at its lowest today: a deal.
        let deal = index % 3 == 1
        var prices: [Int] = []
        for day in 0..<365 {
            let phase = day % 120
            let wave = (phase < 60 ? phase - 30 : 90 - phase) * base / 1_200
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let noise = (Int(seed >> 16) % 2_001 - 1_000) * base / 100_000
            var promo = 0
            if (90...98).contains(day) { promo -= base * 10 / 100 }
            if (210...216).contains(day) { promo -= base * 14 / 100 }
            if deal && day < 345 { promo += base * 9 / 100 }
            let price = max(base + wave + noise + promo, base * 70 / 100)
            prices.append(price / 100 * 100 - 1)
        }
        prices[364] = base
        return prices
    }
}

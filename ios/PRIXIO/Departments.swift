import PrixioCore

/// A department of the app: its name in the three languages and its symbol.
struct Department: Identifiable, Hashable {
    let id: String
    let fr: String
    let en: String
    let es: String
    let symbol: String

    var name: String {
        switch Language.current {
        case .fr: return fr
        case .en: return en
        case .es: return es
        }
    }

    /// In the order of the department model's classes.
    static let all: [Department] = [
        Department(id: "phones", fr: "Smartphones", en: "Smartphones", es: "Smartphones", symbol: "iphone"),
        Department(id: "computers", fr: "Ordinateurs", en: "Computers", es: "Ordenadores", symbol: "laptopcomputer"),
        Department(id: "tv", fr: "Téléviseurs", en: "TVs", es: "Televisores", symbol: "tv"),
        Department(id: "gaming", fr: "Consoles et jeux", en: "Consoles and games", es: "Consolas y juegos", symbol: "gamecontroller"),
        Department(id: "photo", fr: "Photo", en: "Cameras", es: "Fotografía", symbol: "camera"),
        Department(id: "audio", fr: "Audio", en: "Audio", es: "Audio", symbol: "headphones"),
        Department(id: "appliances", fr: "Électroménager", en: "Appliances", es: "Electrodomésticos", symbol: "washer"),
        Department(id: "fashion", fr: "Mode", en: "Fashion", es: "Moda", symbol: "tshirt"),
        Department(id: "home", fr: "Maison", en: "Home", es: "Hogar", symbol: "sofa"),
        Department(id: "beauty", fr: "Beauté", en: "Beauty", es: "Belleza", symbol: "sparkles"),
        Department(id: "sport", fr: "Sport", en: "Sport", es: "Deporte", symbol: "figure.run"),
        Department(id: "tools", fr: "Outillage", en: "Tools", es: "Herramientas", symbol: "wrench.and.screwdriver"),
        Department(id: "accessories", fr: "Accessoires", en: "Accessories", es: "Accesorios", symbol: "cable.connector"),
        Department(id: "pets", fr: "Animaux", en: "Pets", es: "Mascotas", symbol: "pawprint"),
        Department(id: "toys", fr: "Jouets", en: "Toys", es: "Juguetes", symbol: "teddybear"),
        Department(id: "food", fr: "Alimentation", en: "Food", es: "Alimentación", symbol: "cart"),
        Department(id: "auto", fr: "Auto et moto", en: "Cars and bikes", es: "Coche y moto", symbol: "car"),
    ]

    static func of(_ id: String?) -> Department? {
        guard let id else { return nil }
        return all.first { $0.id == id }
    }
}

extension Product {
    var department: Department? { Department.of(category) }
    var symbol: String { department?.symbol ?? "tag" }
}

extension Lexicon {
    /// "bleu", "blue" or "azul" for the key `blue`.
    func colourName(_ key: String) -> String {
        colours[key]?[Language.current.code] ?? key
    }

    /// "smartphone", "casque audio"… for a kind of product.
    func typeName(_ key: String) -> String {
        types[key]?[Language.current.code] ?? key
    }
}

extension Merchant.Kind {
    var label: String {
        let t = Strings.current
        switch self {
        case .brand: return t.kindBrand
        case .specialist: return t.kindSpecialist
        case .general: return t.kindGeneral
        case .refurbished: return t.kindRefurbished
        case .used: return t.kindUsed
        }
    }
}

extension Intent {
    var label: String {
        let t = Strings.current
        switch self {
        case .product: return t.intentProduct
        case .cheapest: return t.intentCheapest
        case .best: return t.intentBest
        case .compare: return t.intentCompare
        case .timing: return t.intentTiming
        case .alternative: return t.intentAlternative
        }
    }

    /// What PRIXIO answers to the request, beyond the stores.
    var hint: String? {
        let t = Strings.current
        switch self {
        case .product: return nil
        case .cheapest: return t.hintCheapest
        case .best: return t.hintBest
        case .compare: return t.hintCompare
        case .timing: return t.hintTiming
        case .alternative: return t.hintAlternative
        }
    }
}

extension Condition {
    var label: String {
        let t = Strings.current
        switch self {
        case .new: return t.conditionNew
        case .refurbished: return t.conditionRefurbished
        case .used: return t.conditionUsed
        }
    }
}

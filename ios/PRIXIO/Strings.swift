// Generated from one table: every text exists in French, English and Spanish.

import Foundation

enum Language {
    case fr, en, es

    /// The first preferred language the app speaks, else English.
    static let current: Language = {
        for identifier in Locale.preferredLanguages {
            switch identifier.prefix(2) {
            case "fr": return .fr
            case "es": return .es
            case "en": return .en
            default: continue
            }
        }
        return .en
    }()
}

struct Strings {
    let tagline: String
    let slogan: String
    let demoNote: String
    let tabSearch: String
    let tabPrices: String
    let tabFavorites: String
    let tabDeals: String
    let searchPrompt: String
    let all: String
    let bestOffers: String
    let results: String
    let noResults: String
    let noResultsHint: String
    let seller: String
    let offersFormat: String
    let checkedFormat: String
    let lowestTotal: String
    let saving: String
    let sortLabel: String
    let sortListed: String
    let sortTotal: String
    let includeUsed: String
    let shipping: String
    let free: String
    let inStock: String
    let outOfStock: String
    let deliveryFormat: String
    let conditionNew: String
    let conditionRefurbished: String
    let conditionUsed: String
    let best: String
    let offersTitle: String
    let buy: String
    let buyDemoTitle: String
    let buyDemoText: String
    let ok: String
    let historyTitle: String
    let currentPrice: String
    let lowest: String
    let highest: String
    let average: String
    let verdictGood: String
    let verdictMid: String
    let verdictHigh: String
    let alertTitle: String
    let target: String
    let follow: String
    let reached: String
    let notReached: String
    let pricesTitle: String
    let days30: String
    let favoritesTitle: String
    let emptyFavorites: String
    let emptyFavoritesHint: String
    let dealsTitle: String
    let historicLow: String
    let drop: String
    let noDeals: String
    let periods: [String]

    static var current: Strings {
        switch Language.current {
        case .fr: return .fr
        case .en: return .en
        case .es: return .es
        }
    }

    static let fr = Strings(
        tagline: "Le meilleur prix, partout.",
        slogan: "Ne paye plus jamais trop cher.",
        demoNote: "Données d'exemple : prix et vendeurs fictifs.",
        tabSearch: "Recherche",
        tabPrices: "Prix",
        tabFavorites: "Favoris",
        tabDeals: "Bons plans",
        searchPrompt: "Produit, marque, référence…",
        all: "Tout",
        bestOffers: "Meilleures offres",
        results: "Résultats",
        noResults: "Aucun produit trouvé",
        noResultsHint: "Essayez un autre nom ou une autre marque.",
        seller: "Vendeur",
        offersFormat: "%d offres",
        checkedFormat: "Vérifié il y a %d min",
        lowestTotal: "Meilleur prix total",
        saving: "Économie",
        sortLabel: "Trier par",
        sortListed: "Prix affiché",
        sortTotal: "Prix total",
        includeUsed: "Inclure reconditionné et occasion",
        shipping: "Livraison",
        free: "offerte",
        inStock: "En stock",
        outOfStock: "Indisponible",
        deliveryFormat: "livré sous %d j",
        conditionNew: "Neuf",
        conditionRefurbished: "Reconditionné",
        conditionUsed: "Occasion",
        best: "Meilleure offre",
        offersTitle: "Offres",
        buy: "Acheter chez le vendeur",
        buyDemoTitle: "Version de démonstration",
        buyDemoText: "Les liens directs vers les vendeurs arriveront avec les marchands partenaires.",
        ok: "OK",
        historyTitle: "Historique des prix",
        currentPrice: "Actuel",
        lowest: "Plus bas",
        highest: "Plus haut",
        average: "Moyen",
        verdictGood: "Prix historiquement intéressant",
        verdictMid: "Prix moyen",
        verdictHigh: "Prix actuellement élevé",
        alertTitle: "Alerte de prix",
        target: "Objectif",
        follow: "Suivre ce produit",
        reached: "Seuil atteint : c'est le moment d'acheter.",
        notReached: "PRIXIO vous préviendra quand le prix passera sous votre objectif.",
        pricesTitle: "Évolution des prix",
        days30: "30 jours",
        favoritesTitle: "Favoris",
        emptyFavorites: "Aucun produit suivi",
        emptyFavoritesHint: "Touchez le cœur d'un produit pour suivre son prix et fixer une alerte.",
        dealsTitle: "Bons plans",
        historicLow: "Prix historiquement bas",
        drop: "Baisse de prix",
        noDeals: "Aucun bon plan pour l'instant",
        periods: ["7 j", "30 j", "90 j", "6 mois", "1 an"]
    )

    static let en = Strings(
        tagline: "The best price, everywhere.",
        slogan: "Never overpay again.",
        demoNote: "Sample data: made-up prices and sellers.",
        tabSearch: "Search",
        tabPrices: "Prices",
        tabFavorites: "Favorites",
        tabDeals: "Deals",
        searchPrompt: "Product, brand, model…",
        all: "All",
        bestOffers: "Best offers",
        results: "Results",
        noResults: "No product found",
        noResultsHint: "Try another name or brand.",
        seller: "Seller",
        offersFormat: "%d offers",
        checkedFormat: "Checked %d min ago",
        lowestTotal: "Best total price",
        saving: "Saving",
        sortLabel: "Sort by",
        sortListed: "Listed price",
        sortTotal: "Total price",
        includeUsed: "Include refurbished and used",
        shipping: "Shipping",
        free: "free",
        inStock: "In stock",
        outOfStock: "Out of stock",
        deliveryFormat: "delivered in %d d",
        conditionNew: "New",
        conditionRefurbished: "Refurbished",
        conditionUsed: "Used",
        best: "Best offer",
        offersTitle: "Offers",
        buy: "Buy from the seller",
        buyDemoTitle: "Demo version",
        buyDemoText: "Direct links to sellers will come with partner merchants.",
        ok: "OK",
        historyTitle: "Price history",
        currentPrice: "Current",
        lowest: "Lowest",
        highest: "Highest",
        average: "Average",
        verdictGood: "Historically good price",
        verdictMid: "Average price",
        verdictHigh: "Price currently high",
        alertTitle: "Price alert",
        target: "Target",
        follow: "Follow this product",
        reached: "Target reached: time to buy.",
        notReached: "PRIXIO will let you know when the price drops below your target.",
        pricesTitle: "Price trends",
        days30: "30 days",
        favoritesTitle: "Favorites",
        emptyFavorites: "No product followed",
        emptyFavoritesHint: "Tap the heart of a product to follow its price and set an alert.",
        dealsTitle: "Deals",
        historicLow: "Historic low",
        drop: "Price drop",
        noDeals: "No deal right now",
        periods: ["7 d", "30 d", "90 d", "6 mo", "1 yr"]
    )

    static let es = Strings(
        tagline: "El mejor precio, en todas partes.",
        slogan: "No vuelvas a pagar de más.",
        demoNote: "Datos de ejemplo: precios y vendedores ficticios.",
        tabSearch: "Buscar",
        tabPrices: "Precios",
        tabFavorites: "Favoritos",
        tabDeals: "Chollos",
        searchPrompt: "Producto, marca, referencia…",
        all: "Todo",
        bestOffers: "Mejores ofertas",
        results: "Resultados",
        noResults: "Ningún producto encontrado",
        noResultsHint: "Prueba con otro nombre u otra marca.",
        seller: "Vendedor",
        offersFormat: "%d ofertas",
        checkedFormat: "Comprobado hace %d min",
        lowestTotal: "Mejor precio total",
        saving: "Ahorro",
        sortLabel: "Ordenar por",
        sortListed: "Precio mostrado",
        sortTotal: "Precio total",
        includeUsed: "Incluir reacondicionado y de segunda mano",
        shipping: "Envío",
        free: "gratis",
        inStock: "En stock",
        outOfStock: "Agotado",
        deliveryFormat: "entrega en %d d",
        conditionNew: "Nuevo",
        conditionRefurbished: "Reacondicionado",
        conditionUsed: "Segunda mano",
        best: "Mejor oferta",
        offersTitle: "Ofertas",
        buy: "Comprar al vendedor",
        buyDemoTitle: "Versión de demostración",
        buyDemoText: "Los enlaces directos a los vendedores llegarán con los comercios asociados.",
        ok: "OK",
        historyTitle: "Historial de precios",
        currentPrice: "Actual",
        lowest: "Mínimo",
        highest: "Máximo",
        average: "Medio",
        verdictGood: "Precio históricamente interesante",
        verdictMid: "Precio medio",
        verdictHigh: "Precio actualmente alto",
        alertTitle: "Alerta de precio",
        target: "Objetivo",
        follow: "Seguir este producto",
        reached: "Objetivo alcanzado: es el momento de comprar.",
        notReached: "PRIXIO te avisará cuando el precio baje de tu objetivo.",
        pricesTitle: "Evolución de precios",
        days30: "30 días",
        favoritesTitle: "Favoritos",
        emptyFavorites: "Ningún producto seguido",
        emptyFavoritesHint: "Toca el corazón de un producto para seguir su precio y crear una alerta.",
        dealsTitle: "Chollos",
        historicLow: "Mínimo histórico",
        drop: "Bajada de precio",
        noDeals: "Ningún chollo por ahora",
        periods: ["7 d", "30 d", "90 d", "6 meses", "1 año"]
    )
}

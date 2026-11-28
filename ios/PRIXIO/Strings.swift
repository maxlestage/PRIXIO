// Written by Tools/strings.py from one table: every text exists in French, English
// and Spanish.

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

    var code: String {
        switch self {
        case .fr: return "fr"
        case .en: return "en"
        case .es: return "es"
        }
    }
}

struct Strings {
    let tagline: String
    let slogan: String
    let tabSearch: String
    let tabPrices: String
    let tabFavorites: String
    let tabSettings: String
    let bootCatalog: String
    let bootStores: String
    let bootDepartments: String
    let bootIntents: String
    let bootTags: String
    let bootProducts: String
    let bootStoreCount: String
    let bootFailed: String
    let searchPrompt: String
    let understood: String
    let searchInStores: String
    let catalogMatches: String
    let tryAsking: String
    let recents: String
    let clear: String
    let departments: String
    let results: String
    let freeSearch: String
    let budget: String
    let intentProduct: String
    let intentCheapest: String
    let intentBest: String
    let intentCompare: String
    let intentTiming: String
    let intentAlternative: String
    let hintCheapest: String
    let hintBest: String
    let hintCompare: String
    let hintTiming: String
    let hintAlternative: String
    let conditionNew: String
    let conditionRefurbished: String
    let conditionUsed: String
    let exactVariant: String
    let storesTitle: String
    let catNew: String
    let catSecond: String
    let catSecondHint: String
    let kindBrand: String
    let kindSpecialist: String
    let kindGeneral: String
    let kindRefurbished: String
    let kindUsed: String
    let openStore: String
    let best: String
    let lowestTotal: String
    let saving: String
    let notedOn: String
    let notePrice: String
    let priceSeen: String
    let shipping: String
    let shippingFree: String
    let noteFooter: String
    let later: String
    let save: String
    let removePrice: String
    let historyTitle: String
    let historyCount: String
    let alertTitle: String
    let alertOff: String
    let target: String
    let follow: String
    let reached: String
    let notReached: String
    let liveReading: String
    let liveBest: String
    let liveReadOn: String
    let liveNothing: String
    let liveRefused: String
    let liveUnavailable: String
    let liveDoubtful: String
    let liveUnconfirmed: String
    let liveSoldBy: String
    let liveShipping: String
    let liveCount: String
    let liveToggle: String
    let liveFooter: String
    let serverToggle: String
    let serverFooter: String
    let realPricesNote: String
    let storesOnline: String
    let storesHint: String
    let seePrice: String
    let close: String
    let pagePrice: String
    let pageNoted: String
    let pageSecondHand: String
    let openTitle: String
    let openLoading: String
    let openEmpty: String
    let openFailed: String
    let retry: String
    let openBest: String
    let openExact: String
    let openSimilar: String
    let openCount: String
    let openStores: String
    let openOneStore: String
    let openNoVariant: String
    let openSameModel: String
    let relOtherColour: String
    let relOtherStorage: String
    let relUnspecified: String
    let openRange: String
    let openDiscount: String
    let openOld: String
    let openNoRecent: String
    let openFreshHint: String
    let openShowOld: String
    let openHideOld: String
    let openSortRecent: String
    let openSortCheapest: String
    let maxAgeTitle: String
    let age30: String
    let age90: String
    let age180: String
    let refresh: String
    let refreshing: String
    let autoRefresh: String
    let autoRefreshFooter: String
    let checkedOn: String
    let openHistory: String
    let openAttribution: String
    let openContribute: String
    let lowest: String
    let average: String
    let highest: String
    let settingsPrices: String
    let openToggle: String
    let openFooter: String
    let creditsData: String
    let pricesTitle: String
    let emptyPrices: String
    let emptyPricesHint: String
    let favoritesTitle: String
    let emptyFavorites: String
    let emptyFavoritesHint: String
    let noPriceYet: String
    let storesCompared: String
    let settingsSearch: String
    let openInApp: String
    let askPrice: String
    let askPriceFooter: String
    let storesFooter: String
    let settingsIntelligence: String
    let modelsTitle: String
    let modelsFooter: String
    let modelsIntro: String
    let tryModels: String
    let modelRayon: String
    let modelIntention: String
    let modelEtiquettes: String
    let modelRayonRole: String
    let modelIntentionRole: String
    let modelEtiquettesRole: String
    let modelExamples: String
    let modelClasses: String
    let modelAccuracy: String
    let modelSure: String
    let modelSureShare: String
    let modelSureNote: String
    let modelSize: String
    let settingsAppearance: String
    let bootAnimation: String
    let haptics: String
    let replayBoot: String
    let settingsData: String
    let erase: String
    let eraseConfirm: String
    let eraseFooter: String
    let about: String
    let version: String
    let privacyDevice: String
    let privacyNone: String
    let website: String
    let privacyPolicy: String
    let credits: String
    let creditsBy: String
    let creditsSwift: String
    let creditsModels: String
    let creditsSite: String
    let creditsMarks: String
    let examples: [String]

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
        tabSearch: "Recherche",
        tabPrices: "Prix",
        tabFavorites: "Favoris",
        tabSettings: "Réglages",
        bootCatalog: "Catalogue",
        bootStores: "Boutiques",
        bootDepartments: "%d rayons",
        bootIntents: "%d intentions",
        bootTags: "%d étiquettes",
        bootProducts: "%d produits",
        bootStoreCount: "%d sites",
        bootFailed: "Les modèles n'ont pas pu être lus.",
        searchPrompt: "Produit, marque, référence…",
        understood: "Compris par PRIXIO",
        searchInStores: "Chercher dans %d boutiques",
        catalogMatches: "Produits reconnus",
        tryAsking: "Essayez de demander",
        recents: "Recherches récentes",
        clear: "Effacer",
        departments: "Rayons",
        results: "Résultats",
        freeSearch: "Recherche libre dans les boutiques",
        budget: "Budget",
        intentProduct: "Produit",
        intentCheapest: "Le moins cher",
        intentBest: "Le meilleur",
        intentCompare: "Comparaison",
        intentTiming: "Acheter ou attendre",
        intentAlternative: "Alternative",
        hintCheapest: "Ouvrez chaque boutique, puis notez les prix que vous voyez : PRIXIO les classe au prix total, livraison incluse.",
        hintBest: "Les boutiques ci-dessous s'ouvrent sur votre demande. Les comparatifs détaillés arriveront avec l'assistant.",
        hintCompare: "Ouvrez chaque produit pour comparer ses boutiques et ses prix.",
        hintTiming: "Notez le prix du jour et fixez un objectif : PRIXIO garde l'historique de vos relevés et vous dit quand l'objectif est atteint.",
        hintAlternative: "Voici des produits du même type, d'autres marques d'abord.",
        conditionNew: "Neuf",
        conditionRefurbished: "Reconditionné",
        conditionUsed: "Occasion",
        exactVariant: "Le modèle exact",
        storesTitle: "Boutiques",
        catNew: "Neuf",
        catSecond: "Reconditionné · Occasion",
        catSecondHint: "Produits reconditionnés ou d'occasion uniquement : comparez l'état et la garantie avant d'acheter.",
        kindBrand: "Boutique de la marque",
        kindSpecialist: "Spécialiste",
        kindGeneral: "Généraliste",
        kindRefurbished: "Reconditionné",
        kindUsed: "Occasion",
        openStore: "Ouvre la recherche dans cette boutique",
        best: "Meilleur prix",
        lowestTotal: "Meilleur prix total noté",
        saving: "Économie",
        notedOn: "Noté le %@",
        notePrice: "Noter le prix",
        priceSeen: "Prix vu",
        shipping: "Livraison",
        shippingFree: "livraison offerte",
        noteFooter: "Le prix que vous avez vu dans cette boutique. PRIXIO n'en invente aucun.",
        later: "Plus tard",
        save: "Enregistrer",
        removePrice: "Supprimer ce prix",
        historyTitle: "Historique de vos relevés",
        historyCount: "%d prix notés",
        alertTitle: "Alerte de prix",
        alertOff: "Activez l'alerte pour fixer le prix que vous attendez.",
        target: "Objectif",
        follow: "Suivre ce produit",
        reached: "Objectif atteint : c'est le moment d'acheter.",
        notReached: "PRIXIO compare cet objectif aux prix que vous notez.",
        liveReading: "Lecture des prix %d/%d…",
        liveBest: "Meilleur prix lu",
        liveReadOn: "Lu sur le site %@",
        liveNothing: "Prix non lu : ouvrez la boutique",
        liveRefused: "Lecture refusée par le site : ouvrez-le",
        liveUnavailable: "Indisponible",
        liveDoubtful: "Prix très éloigné des autres : à vérifier",
        liveUnconfirmed: "À vérifier sur le site",
        liveSoldBy: "vendu par %@",
        liveShipping: "+ %@ de livraison",
        liveCount: "%d boutiques comparées",
        liveToggle: "Lire les prix dans les boutiques",
        liveFooter: "PRIXIO ouvre la recherche de chaque boutique sur votre iPhone, lit ses pages de résultats puis la fiche du produit, et en affiche le prix, la livraison et la disponibilité. Certaines boutiques refusent : leur prix reste à voir en les ouvrant.",
        serverToggle: "Compléter avec le serveur PRIXIO",
        serverFooter: "Le serveur PRIXIO lit aussi les boutiques qui lui répondent, pour celles que votre iPhone n'a pas pu lire : votre recherche lui est envoyée, sans compte ni identifiant.",
        realPricesNote: "Aucun prix n'est inventé : PRIXIO affiche les prix lus à l'instant sur les sites des boutiques, les prix relevés en magasin (Open Prices) et ceux que vous notez. Chaque prix porte sa date : vérifiez-le sur le site avant d'acheter.",
        storesOnline: "Boutiques en ligne",
        storesHint: "PRIXIO lit dans chaque boutique les résultats de votre recherche, puis la fiche du produit, et affiche son prix. Touchez une boutique pour ouvrir cette fiche.",
        seePrice: "Voir le prix",
        close: "Fermer",
        pagePrice: "Prix lu sur cette page",
        pageNoted: "Prix noté",
        pageSecondHand: "Reconditionné : à noter dans l'onglet Reconditionné · Occasion",
        openTitle: "Prix relevés",
        openLoading: "Recherche des prix relevés…",
        openEmpty: "Aucun prix relevé pour ce produit depuis moins de 6 mois.",
        openFailed: "Open Prices ne répond pas.",
        retry: "Réessayer",
        openBest: "Meilleur prix relevé",
        openExact: "Produit exact",
        openSimilar: "Produit proche",
        openCount: "%d prix relevés",
        openStores: "%d magasins",
        openOneStore: "1 magasin",
        openNoVariant: "Aucun prix relevé pour %@.",
        openSameModel: "Même modèle, relevé par variante",
        relOtherColour: "Autre coloris",
        relOtherStorage: "Autre capacité",
        relUnspecified: "Variante non précisée",
        openRange: "De %@ à %@",
        openDiscount: "Promo",
        openOld: "Ce relevé est ancien : le prix a pu changer.",
        openNoRecent: "Aucun relevé de moins de %@. Dernier relevé : %@.",
        openFreshHint: "Pour le prix du jour, ouvrez une boutique ci-dessous : PRIXIO le lit sur la fiche du produit.",
        openShowOld: "Voir les anciens relevés",
        openHideOld: "Masquer les anciens relevés",
        openSortRecent: "Plus récents",
        openSortCheapest: "Moins chers",
        maxAgeTitle: "Relevés de moins de",
        age30: "1 mois",
        age90: "3 mois",
        age180: "6 mois",
        refresh: "Actualiser",
        refreshing: "Actualisation %d/%d…",
        autoRefresh: "Actualiser mes prix notés",
        autoRefreshFooter: "Pour garder vos prix à jour, PRIXIO relit la fiche du produit dont vous avez noté le prix, et seulement celle-là.",
        checkedOn: "Vérifié le %@",
        openHistory: "Historique des relevés",
        openAttribution: "Prix relevés en magasin et partagés par la communauté Open Prices (Open Food Facts), sous licence ODbL. Chacun porte son magasin et sa date.",
        openContribute: "Ajouter un prix sur Open Prices",
        lowest: "Plus bas",
        average: "Moyen",
        highest: "Plus haut",
        settingsPrices: "Prix en direct",
        openToggle: "Prix relevés en magasin (Open Prices)",
        openFooter: "Pour trouver ces prix, le nom du produit cherché est envoyé à Open Prices, sans compte ni identifiant.",
        creditsData: "Prix relevés : Open Prices, licence ODbL",
        pricesTitle: "Mes prix",
        emptyPrices: "Aucun prix noté",
        emptyPricesHint: "Cherchez un produit, ouvrez une boutique, puis notez le prix que vous y voyez : il apparaît ici.",
        favoritesTitle: "Favoris",
        emptyFavorites: "Aucun produit suivi",
        emptyFavoritesHint: "Touchez le cœur d'une recherche pour la retrouver ici.",
        noPriceYet: "Aucun prix noté",
        storesCompared: "%d boutiques",
        settingsSearch: "Recherche",
        openInApp: "Ouvrir les boutiques dans PRIXIO",
        askPrice: "Proposer de noter le prix au retour",
        askPriceFooter: "En revenant d'une boutique, PRIXIO vous propose de noter le prix que vous y avez vu.",
        storesFooter: "Chaque boutique s'ouvre sur sa propre recherche. PRIXIO n'est affilié à aucune d'elles.",
        settingsIntelligence: "Intelligence",
        modelsTitle: "Modèles entraînés",
        modelsFooter: "Les modèles tournent sur votre iPhone, sans réseau.",
        modelsIntro: "Trois modèles entraînés pour PRIXIO lisent chaque recherche et chaque intitulé de magasin, puis décident ensemble, avec le catalogue, du produit exact, de sa capacité et de son coloris.",
        tryModels: "Essayer les modèles",
        modelRayon: "Rayon",
        modelIntention: "Intention",
        modelEtiquettes: "Étiquettes",
        modelRayonRole: "Reconnaît le rayon d'une recherche pour choisir les bonnes boutiques.",
        modelIntentionRole: "Comprend ce que vous demandez : le moins cher, le meilleur, une comparaison, une alternative, le bon moment.",
        modelEtiquettesRole: "Lit chaque mot : marque, modèle, stockage, taille, couleur, état, budget.",
        modelExamples: "Exemples d'entraînement",
        modelClasses: "Réponses possibles",
        modelAccuracy: "Justesse sur des noms jamais vus",
        modelSure: "Justesse quand il se prononce",
        modelSureShare: "Se prononce sur",
        modelSureNote: "Sur un nom inconnu, ce modèle ne répond que s'il est sûr à 80 % ; sinon PRIXIO ne propose que les boutiques généralistes. Pour un produit du catalogue, le rayon vient du catalogue.",
        modelSize: "Taille",
        settingsAppearance: "Apparence",
        bootAnimation: "Animation de démarrage",
        haptics: "Vibrations",
        replayBoot: "Revoir le démarrage",
        settingsData: "Données",
        erase: "Effacer mes prix et mes favoris",
        eraseConfirm: "Effacer tous les prix notés, les favoris, les alertes et les recherches récentes ?",
        eraseFooter: "Tout est gardé sur cet iPhone uniquement.",
        about: "À propos",
        version: "Version",
        privacyDevice: "Les modèles lisent vos recherches sur votre iPhone",
        privacyNone: "Aucun compte, aucun traceur, aucune publicité",
        website: "Site web de PRIXIO",
        privacyPolicy: "Politique de confidentialité",
        credits: "Crédits",
        creditsBy: "Conçu et développé par",
        creditsSwift: "Application écrite en Swift",
        creditsModels: "Modèles entraînés pour PRIXIO",
        creditsSite: "Site écrit en Rust avec Paquets",
        creditsMarks: "Les marques et les enseignes citées appartiennent à leurs propriétaires ; PRIXIO n'est affilié à aucune d'elles.",
        examples: ["iPhone 17 Pro Max 256 Go", "Trouve-moi les AirPods les moins chers", "PS5 Pro vs Xbox Series X", "Meilleur ordinateur portable pour moins de 1 000 €", "Alternative moins chère au Dyson V15"]
    )

    static let en = Strings(
        tagline: "The best price, everywhere.",
        slogan: "Never overpay again.",
        tabSearch: "Search",
        tabPrices: "Prices",
        tabFavorites: "Favorites",
        tabSettings: "Settings",
        bootCatalog: "Catalog",
        bootStores: "Stores",
        bootDepartments: "%d departments",
        bootIntents: "%d intents",
        bootTags: "%d tags",
        bootProducts: "%d products",
        bootStoreCount: "%d sites",
        bootFailed: "The models could not be read.",
        searchPrompt: "Product, brand, model…",
        understood: "Understood by PRIXIO",
        searchInStores: "Search in %d stores",
        catalogMatches: "Recognized products",
        tryAsking: "Try asking",
        recents: "Recent searches",
        clear: "Clear",
        departments: "Departments",
        results: "Results",
        freeSearch: "Open search in the stores",
        budget: "Budget",
        intentProduct: "Product",
        intentCheapest: "Cheapest",
        intentBest: "The best",
        intentCompare: "Comparison",
        intentTiming: "Buy or wait",
        intentAlternative: "Alternative",
        hintCheapest: "Open each store, then note the prices you see: PRIXIO ranks them by total price, shipping included.",
        hintBest: "The stores below open on your request. Detailed comparisons will come with the assistant.",
        hintCompare: "Open each product to compare its stores and prices.",
        hintTiming: "Note today's price and set a target: PRIXIO keeps the history of your notes and tells you when the target is reached.",
        hintAlternative: "Here are products of the same kind, other brands first.",
        conditionNew: "New",
        conditionRefurbished: "Refurbished",
        conditionUsed: "Used",
        exactVariant: "The exact model",
        storesTitle: "Stores",
        catNew: "New",
        catSecond: "Refurbished · Used",
        catSecondHint: "Refurbished or used products only: compare their condition and warranty before you buy.",
        kindBrand: "Brand store",
        kindSpecialist: "Specialist",
        kindGeneral: "General store",
        kindRefurbished: "Refurbished",
        kindUsed: "Second hand",
        openStore: "Opens the search in this store",
        best: "Best price",
        lowestTotal: "Best total price noted",
        saving: "Saving",
        notedOn: "Noted on %@",
        notePrice: "Note the price",
        priceSeen: "Price seen",
        shipping: "Shipping",
        shippingFree: "free shipping",
        noteFooter: "The price you saw in this store. PRIXIO makes none up.",
        later: "Later",
        save: "Save",
        removePrice: "Remove this price",
        historyTitle: "History of your notes",
        historyCount: "%d prices noted",
        alertTitle: "Price alert",
        alertOff: "Turn the alert on to set the price you are waiting for.",
        target: "Target",
        follow: "Follow this product",
        reached: "Target reached: time to buy.",
        notReached: "PRIXIO compares this target with the prices you note.",
        liveReading: "Reading prices %d/%d…",
        liveBest: "Best price read",
        liveReadOn: "Read on the site %@",
        liveNothing: "Price not read: open the store",
        liveRefused: "The site refuses to be read: open it",
        liveUnavailable: "Out of stock",
        liveDoubtful: "Price far from the others: check it",
        liveUnconfirmed: "To check on the site",
        liveSoldBy: "sold by %@",
        liveShipping: "+ %@ shipping",
        liveCount: "%d stores compared",
        liveToggle: "Read the prices in the stores",
        liveFooter: "PRIXIO opens each store's search on your iPhone, reads its pages of results then the product's page, and shows its price, delivery and stock. Some stores refuse: their price stays to be seen by opening them.",
        serverToggle: "Fill in with the PRIXIO server",
        serverFooter: "The PRIXIO server also reads the stores that answer it, for those your iPhone could not read: your search is sent to it, with no account and no identifier.",
        realPricesNote: "No price is made up: PRIXIO shows the prices read a moment ago on the stores' sites, the prices seen in stores (Open Prices) and those you note. Each price carries its date: check it on the site before you buy.",
        storesOnline: "Online stores",
        storesHint: "PRIXIO reads in each store the results of your search, then the product's page, and shows its price. Tap a store to open that page.",
        seePrice: "See the price",
        close: "Close",
        pagePrice: "Price read on this page",
        pageNoted: "Price noted",
        pageSecondHand: "Refurbished: note it under Refurbished · Used",
        openTitle: "Prices seen",
        openLoading: "Looking for prices seen in stores…",
        openEmpty: "No price seen for this product in the last 6 months.",
        openFailed: "Open Prices does not answer.",
        retry: "Retry",
        openBest: "Best price seen",
        openExact: "Exact product",
        openSimilar: "Close product",
        openCount: "%d prices seen",
        openStores: "%d stores",
        openOneStore: "1 store",
        openNoVariant: "No price seen for %@.",
        openSameModel: "Same model, by variant recorded",
        relOtherColour: "Another colour",
        relOtherStorage: "Another storage",
        relUnspecified: "Variant not stated",
        openRange: "From %@ to %@",
        openDiscount: "Deal",
        openOld: "This price is old: it may have changed.",
        openNoRecent: "No price seen in the last %@. Latest one: %@.",
        openFreshHint: "For today's price, open a store below: PRIXIO reads it on the product page.",
        openShowOld: "Show older prices",
        openHideOld: "Hide older prices",
        openSortRecent: "Most recent",
        openSortCheapest: "Cheapest",
        maxAgeTitle: "Prices seen in the last",
        age30: "month",
        age90: "3 months",
        age180: "6 months",
        refresh: "Refresh",
        refreshing: "Refreshing %d/%d…",
        autoRefresh: "Refresh my noted prices",
        autoRefreshFooter: "To keep your prices up to date, PRIXIO reads again the product page whose price you noted, and only that one.",
        checkedOn: "Checked on %@",
        openHistory: "History of prices seen",
        openAttribution: "Prices seen in stores and shared by the Open Prices community (Open Food Facts), under the ODbL licence. Each one carries its store and its date.",
        openContribute: "Add a price on Open Prices",
        lowest: "Lowest",
        average: "Average",
        highest: "Highest",
        settingsPrices: "Live prices",
        openToggle: "Prices seen in stores (Open Prices)",
        openFooter: "To find these prices, the name of the product searched is sent to Open Prices, with no account and no identifier.",
        creditsData: "Prices seen: Open Prices, ODbL licence",
        pricesTitle: "My prices",
        emptyPrices: "No price noted",
        emptyPricesHint: "Search for a product, open a store, then note the price you see there: it shows up here.",
        favoritesTitle: "Favorites",
        emptyFavorites: "No product followed",
        emptyFavoritesHint: "Tap the heart of a search to find it here.",
        noPriceYet: "No price noted yet",
        storesCompared: "%d stores",
        settingsSearch: "Search",
        openInApp: "Open stores inside PRIXIO",
        askPrice: "Offer to note the price on return",
        askPriceFooter: "Back from a store, PRIXIO offers to note the price you saw there.",
        storesFooter: "Each store opens on its own search. PRIXIO is not affiliated with any of them.",
        settingsIntelligence: "Intelligence",
        modelsTitle: "Trained models",
        modelsFooter: "The models run on your iPhone, without the network.",
        modelsIntro: "Three models trained for PRIXIO read every search and every store listing, then decide together, with the catalog, on the exact product, its storage and its colour.",
        tryModels: "Try the models",
        modelRayon: "Department",
        modelIntention: "Intent",
        modelEtiquettes: "Tags",
        modelRayonRole: "Recognizes the department of a search to pick the right stores.",
        modelIntentionRole: "Understands what you ask for: the cheapest, the best, a comparison, an alternative, the right time.",
        modelEtiquettesRole: "Reads every word: brand, model, storage, size, colour, condition, budget.",
        modelExamples: "Training examples",
        modelClasses: "Possible answers",
        modelAccuracy: "Accuracy on names never seen",
        modelSure: "Accuracy when it gives an answer",
        modelSureShare: "Gives an answer on",
        modelSureNote: "On an unknown name, this model answers only when it is 80 % sure; otherwise PRIXIO offers the general stores only. For a product of the catalog, the department comes from the catalog.",
        modelSize: "Size",
        settingsAppearance: "Appearance",
        bootAnimation: "Boot animation",
        haptics: "Haptics",
        replayBoot: "Replay the boot screen",
        settingsData: "Data",
        erase: "Erase my prices and favorites",
        eraseConfirm: "Erase every noted price, favorite, alert and recent search?",
        eraseFooter: "Everything is kept on this iPhone only.",
        about: "About",
        version: "Version",
        privacyDevice: "The models read your searches on your iPhone",
        privacyNone: "No account, no tracker, no ads",
        website: "PRIXIO website",
        privacyPolicy: "Privacy policy",
        credits: "Credits",
        creditsBy: "Designed and developed by",
        creditsSwift: "App written in Swift",
        creditsModels: "Models trained for PRIXIO",
        creditsSite: "Website written in Rust with Paquets",
        creditsMarks: "The brands and stores named belong to their owners; PRIXIO is not affiliated with any of them.",
        examples: ["iPhone 17 Pro Max 256 GB", "Find me the cheapest AirPods", "PS5 Pro vs Xbox Series X", "Best laptop under 1,000 €", "Cheaper alternative to the Dyson V15"]
    )

    static let es = Strings(
        tagline: "El mejor precio, en todas partes.",
        slogan: "No vuelvas a pagar de más.",
        tabSearch: "Buscar",
        tabPrices: "Precios",
        tabFavorites: "Favoritos",
        tabSettings: "Ajustes",
        bootCatalog: "Catálogo",
        bootStores: "Tiendas",
        bootDepartments: "%d secciones",
        bootIntents: "%d intenciones",
        bootTags: "%d etiquetas",
        bootProducts: "%d productos",
        bootStoreCount: "%d sitios",
        bootFailed: "No se han podido leer los modelos.",
        searchPrompt: "Producto, marca, referencia…",
        understood: "Entendido por PRIXIO",
        searchInStores: "Buscar en %d tiendas",
        catalogMatches: "Productos reconocidos",
        tryAsking: "Prueba a pedir",
        recents: "Búsquedas recientes",
        clear: "Borrar",
        departments: "Secciones",
        results: "Resultados",
        freeSearch: "Búsqueda libre en las tiendas",
        budget: "Presupuesto",
        intentProduct: "Producto",
        intentCheapest: "Lo más barato",
        intentBest: "Lo mejor",
        intentCompare: "Comparación",
        intentTiming: "Comprar o esperar",
        intentAlternative: "Alternativa",
        hintCheapest: "Abre cada tienda y anota los precios que veas: PRIXIO los ordena por precio total, con el envío incluido.",
        hintBest: "Las tiendas de abajo se abren con tu búsqueda. Las comparativas detalladas llegarán con el asistente.",
        hintCompare: "Abre cada producto para comparar sus tiendas y precios.",
        hintTiming: "Anota el precio de hoy y fija un objetivo: PRIXIO guarda el historial de tus anotaciones y te dice cuándo se alcanza.",
        hintAlternative: "Aquí tienes productos del mismo tipo, primero de otras marcas.",
        conditionNew: "Nuevo",
        conditionRefurbished: "Reacondicionado",
        conditionUsed: "Segunda mano",
        exactVariant: "El modelo exacto",
        storesTitle: "Tiendas",
        catNew: "Nuevo",
        catSecond: "Reacondicionado · Usado",
        catSecondHint: "Solo productos reacondicionados o de segunda mano: compara su estado y su garantía antes de comprar.",
        kindBrand: "Tienda de la marca",
        kindSpecialist: "Especialista",
        kindGeneral: "Generalista",
        kindRefurbished: "Reacondicionado",
        kindUsed: "Segunda mano",
        openStore: "Abre la búsqueda en esta tienda",
        best: "Mejor precio",
        lowestTotal: "Mejor precio total anotado",
        saving: "Ahorro",
        notedOn: "Anotado el %@",
        notePrice: "Anotar el precio",
        priceSeen: "Precio visto",
        shipping: "Envío",
        shippingFree: "envío gratis",
        noteFooter: "El precio que has visto en esta tienda. PRIXIO no se inventa ninguno.",
        later: "Más tarde",
        save: "Guardar",
        removePrice: "Eliminar este precio",
        historyTitle: "Historial de tus anotaciones",
        historyCount: "%d precios anotados",
        alertTitle: "Alerta de precio",
        alertOff: "Activa la alerta para fijar el precio que esperas.",
        target: "Objetivo",
        follow: "Seguir este producto",
        reached: "Objetivo alcanzado: es el momento de comprar.",
        notReached: "PRIXIO compara este objetivo con los precios que anotas.",
        liveReading: "Leyendo precios %d/%d…",
        liveBest: "Mejor precio leído",
        liveReadOn: "Leído en el sitio %@",
        liveNothing: "Precio no leído: abre la tienda",
        liveRefused: "El sitio no deja leerlo: ábrelo",
        liveUnavailable: "Agotado",
        liveDoubtful: "Precio muy distinto de los demás: compruébalo",
        liveUnconfirmed: "Por comprobar en el sitio",
        liveSoldBy: "vendido por %@",
        liveShipping: "+ %@ de envío",
        liveCount: "%d tiendas comparadas",
        liveToggle: "Leer los precios en las tiendas",
        liveFooter: "PRIXIO abre la búsqueda de cada tienda en tu iPhone, lee sus páginas de resultados y luego la ficha del producto, y muestra su precio, envío y disponibilidad. Algunas tiendas se niegan: su precio queda por ver abriéndolas.",
        serverToggle: "Completar con el servidor de PRIXIO",
        serverFooter: "El servidor de PRIXIO también lee las tiendas que le responden, para las que tu iPhone no pudo leer: tu búsqueda se le envía, sin cuenta ni identificador.",
        realPricesNote: "No se inventa ningún precio: PRIXIO muestra los precios leídos hace un momento en los sitios de las tiendas, los vistos en tiendas (Open Prices) y los que anotas. Cada precio lleva su fecha: compruébalo en el sitio antes de comprar.",
        storesOnline: "Tiendas en línea",
        storesHint: "PRIXIO lee en cada tienda los resultados de tu búsqueda y luego la ficha del producto, y muestra su precio. Toca una tienda para abrir esa ficha.",
        seePrice: "Ver el precio",
        close: "Cerrar",
        pagePrice: "Precio leído en esta página",
        pageNoted: "Precio anotado",
        pageSecondHand: "Reacondicionado: anótalo en Reacondicionado · Usado",
        openTitle: "Precios vistos",
        openLoading: "Buscando precios vistos en tiendas…",
        openEmpty: "Ningún precio visto para este producto en los últimos 6 meses.",
        openFailed: "Open Prices no responde.",
        retry: "Reintentar",
        openBest: "Mejor precio visto",
        openExact: "Producto exacto",
        openSimilar: "Producto parecido",
        openCount: "%d precios vistos",
        openStores: "%d tiendas",
        openOneStore: "1 tienda",
        openNoVariant: "Ningún precio visto para %@.",
        openSameModel: "Mismo modelo, por variante registrada",
        relOtherColour: "Otro color",
        relOtherStorage: "Otra capacidad",
        relUnspecified: "Variante sin precisar",
        openRange: "De %@ a %@",
        openDiscount: "Oferta",
        openOld: "Este precio es antiguo: puede haber cambiado.",
        openNoRecent: "Ningún precio visto en menos de %@. El último: %@.",
        openFreshHint: "Para el precio de hoy, abre una tienda abajo: PRIXIO lo lee en la ficha del producto.",
        openShowOld: "Ver los precios antiguos",
        openHideOld: "Ocultar los precios antiguos",
        openSortRecent: "Más recientes",
        openSortCheapest: "Más baratos",
        maxAgeTitle: "Precios de menos de",
        age30: "1 mes",
        age90: "3 meses",
        age180: "6 meses",
        refresh: "Actualizar",
        refreshing: "Actualizando %d/%d…",
        autoRefresh: "Actualizar mis precios anotados",
        autoRefreshFooter: "Para mantener tus precios al día, PRIXIO vuelve a leer la ficha del producto cuyo precio anotaste, y solo esa.",
        checkedOn: "Comprobado el %@",
        openHistory: "Historial de precios vistos",
        openAttribution: "Precios vistos en tiendas y compartidos por la comunidad Open Prices (Open Food Facts), con licencia ODbL. Cada uno lleva su tienda y su fecha.",
        openContribute: "Añadir un precio en Open Prices",
        lowest: "Mínimo",
        average: "Medio",
        highest: "Máximo",
        settingsPrices: "Precios en directo",
        openToggle: "Precios vistos en tiendas (Open Prices)",
        openFooter: "Para encontrar estos precios, el nombre del producto buscado se envía a Open Prices, sin cuenta ni identificador.",
        creditsData: "Precios vistos: Open Prices, licencia ODbL",
        pricesTitle: "Mis precios",
        emptyPrices: "Ningún precio anotado",
        emptyPricesHint: "Busca un producto, abre una tienda y anota el precio que veas: aparecerá aquí.",
        favoritesTitle: "Favoritos",
        emptyFavorites: "Ningún producto seguido",
        emptyFavoritesHint: "Toca el corazón de una búsqueda para encontrarla aquí.",
        noPriceYet: "Sin precio anotado",
        storesCompared: "%d tiendas",
        settingsSearch: "Búsqueda",
        openInApp: "Abrir las tiendas en PRIXIO",
        askPrice: "Proponer anotar el precio al volver",
        askPriceFooter: "Al volver de una tienda, PRIXIO te propone anotar el precio que has visto.",
        storesFooter: "Cada tienda se abre en su propia búsqueda. PRIXIO no está afiliado a ninguna.",
        settingsIntelligence: "Inteligencia",
        modelsTitle: "Modelos entrenados",
        modelsFooter: "Los modelos funcionan en tu iPhone, sin red.",
        modelsIntro: "Tres modelos entrenados para PRIXIO leen cada búsqueda y cada nombre de tienda, y deciden juntos, con el catálogo, el producto exacto, su capacidad y su color.",
        tryModels: "Probar los modelos",
        modelRayon: "Sección",
        modelIntention: "Intención",
        modelEtiquettes: "Etiquetas",
        modelRayonRole: "Reconoce la sección de una búsqueda para elegir las tiendas adecuadas.",
        modelIntentionRole: "Entiende lo que pides: lo más barato, lo mejor, una comparación, una alternativa, el momento adecuado.",
        modelEtiquettesRole: "Lee cada palabra: marca, modelo, almacenamiento, tamaño, color, estado, presupuesto.",
        modelExamples: "Ejemplos de entrenamiento",
        modelClasses: "Respuestas posibles",
        modelAccuracy: "Acierto con nombres nunca vistos",
        modelSure: "Acierto cuando se pronuncia",
        modelSureShare: "Se pronuncia en",
        modelSureNote: "Con un nombre desconocido, este modelo solo responde si está seguro al 80 %; si no, PRIXIO propone solo las tiendas generalistas. Para un producto del catálogo, la sección viene del catálogo.",
        modelSize: "Tamaño",
        settingsAppearance: "Apariencia",
        bootAnimation: "Animación de inicio",
        haptics: "Vibraciones",
        replayBoot: "Volver a ver el inicio",
        settingsData: "Datos",
        erase: "Borrar mis precios y favoritos",
        eraseConfirm: "¿Borrar todos los precios anotados, favoritos, alertas y búsquedas recientes?",
        eraseFooter: "Todo se guarda solo en este iPhone.",
        about: "Acerca de",
        version: "Versión",
        privacyDevice: "Los modelos leen tus búsquedas en tu iPhone",
        privacyNone: "Sin cuenta, sin rastreadores, sin publicidad",
        website: "Sitio web de PRIXIO",
        privacyPolicy: "Política de privacidad",
        credits: "Créditos",
        creditsBy: "Diseñado y desarrollado por",
        creditsSwift: "Aplicación escrita en Swift",
        creditsModels: "Modelos entrenados para PRIXIO",
        creditsSite: "Sitio escrito en Rust con Paquets",
        creditsMarks: "Las marcas y tiendas citadas pertenecen a sus propietarios; PRIXIO no está afiliado a ninguna.",
        examples: ["iPhone 17 Pro Max 256 GB", "Encuéntrame los AirPods más baratos", "PS5 Pro vs Xbox Series X", "Mejor portátil por menos de 1000 €", "Alternativa más barata al Dyson V15"]
    )
}

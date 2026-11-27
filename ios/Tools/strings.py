"""Writes PRIXIO/Strings.swift from one table: every text exists in French,
English and Spanish.

    python3 ios/Tools/strings.py
"""

import os

T = [
    ("tagline", "Le meilleur prix, partout.", "The best price, everywhere.", "El mejor precio, en todas partes."),
    ("slogan", "Ne paye plus jamais trop cher.", "Never overpay again.", "No vuelvas a pagar de más."),
    # Tabs
    ("tabSearch", "Recherche", "Search", "Buscar"),
    ("tabPrices", "Prix", "Prices", "Precios"),
    ("tabFavorites", "Favoris", "Favorites", "Favoritos"),
    ("tabSettings", "Réglages", "Settings", "Ajustes"),
    # Boot
    ("bootCatalog", "Catalogue", "Catalog", "Catálogo"),
    ("bootStores", "Boutiques", "Stores", "Tiendas"),
    ("bootDepartments", "%d rayons", "%d departments", "%d secciones"),
    ("bootIntents", "%d intentions", "%d intents", "%d intenciones"),
    ("bootTags", "%d étiquettes", "%d tags", "%d etiquetas"),
    ("bootProducts", "%d produits", "%d products", "%d productos"),
    ("bootStoreCount", "%d sites", "%d sites", "%d sitios"),
    ("bootFailed", "Les modèles n'ont pas pu être lus.", "The models could not be read.", "No se han podido leer los modelos."),
    # Search
    ("searchPrompt", "Produit, marque, référence…", "Product, brand, model…", "Producto, marca, referencia…"),
    ("understood", "Compris par PRIXIO", "Understood by PRIXIO", "Entendido por PRIXIO"),
    ("searchInStores", "Chercher dans %d boutiques", "Search in %d stores", "Buscar en %d tiendas"),
    ("catalogMatches", "Produits reconnus", "Recognized products", "Productos reconocidos"),
    ("tryAsking", "Essayez de demander", "Try asking", "Prueba a pedir"),
    ("recents", "Recherches récentes", "Recent searches", "Búsquedas recientes"),
    ("clear", "Effacer", "Clear", "Borrar"),
    ("departments", "Rayons", "Departments", "Secciones"),
    ("results", "Résultats", "Results", "Resultados"),
    ("freeSearch", "Recherche libre dans les boutiques", "Open search in the stores", "Búsqueda libre en las tiendas"),
    ("budget", "Budget", "Budget", "Presupuesto"),
    # What the request asks for
    ("intentProduct", "Produit", "Product", "Producto"),
    ("intentCheapest", "Le moins cher", "Cheapest", "Lo más barato"),
    ("intentBest", "Le meilleur", "The best", "Lo mejor"),
    ("intentCompare", "Comparaison", "Comparison", "Comparación"),
    ("intentTiming", "Acheter ou attendre", "Buy or wait", "Comprar o esperar"),
    ("intentAlternative", "Alternative", "Alternative", "Alternativa"),
    ("hintCheapest", "Ouvrez chaque boutique, puis notez les prix que vous voyez : PRIXIO les classe au prix total, livraison incluse.", "Open each store, then note the prices you see: PRIXIO ranks them by total price, shipping included.", "Abre cada tienda y anota los precios que veas: PRIXIO los ordena por precio total, con el envío incluido."),
    ("hintBest", "Les boutiques ci-dessous s'ouvrent sur votre demande. Les comparatifs détaillés arriveront avec l'assistant.", "The stores below open on your request. Detailed comparisons will come with the assistant.", "Las tiendas de abajo se abren con tu búsqueda. Las comparativas detalladas llegarán con el asistente."),
    ("hintCompare", "Ouvrez chaque produit pour comparer ses boutiques et ses prix.", "Open each product to compare its stores and prices.", "Abre cada producto para comparar sus tiendas y precios."),
    ("hintTiming", "Notez le prix du jour et fixez un objectif : PRIXIO garde l'historique de vos relevés et vous dit quand l'objectif est atteint.", "Note today's price and set a target: PRIXIO keeps the history of your notes and tells you when the target is reached.", "Anota el precio de hoy y fija un objetivo: PRIXIO guarda el historial de tus anotaciones y te dice cuándo se alcanza."),
    ("hintAlternative", "Voici des produits du même type, d'autres marques d'abord.", "Here are products of the same kind, other brands first.", "Aquí tienes productos del mismo tipo, primero de otras marcas."),
    ("conditionNew", "Neuf", "New", "Nuevo"),
    ("conditionRefurbished", "Reconditionné", "Refurbished", "Reacondicionado"),
    ("conditionUsed", "Occasion", "Used", "Segunda mano"),
    # Result
    ("exactVariant", "Le modèle exact", "The exact model", "El modelo exacto"),
    ("storesTitle", "Boutiques", "Stores", "Tiendas"),
    ("includeUsed", "Reconditionné et occasion", "Refurbished and used", "Reacondicionado y segunda mano"),
    ("kindBrand", "Boutique de la marque", "Brand store", "Tienda de la marca"),
    ("kindSpecialist", "Spécialiste", "Specialist", "Especialista"),
    ("kindGeneral", "Généraliste", "General store", "Generalista"),
    ("kindRefurbished", "Reconditionné", "Refurbished", "Reacondicionado"),
    ("kindUsed", "Occasion", "Second hand", "Segunda mano"),
    ("openStore", "Ouvre la recherche dans cette boutique", "Opens the search in this store", "Abre la búsqueda en esta tienda"),
    ("best", "Meilleur prix", "Best price", "Mejor precio"),
    ("lowestTotal", "Meilleur prix total noté", "Best total price noted", "Mejor precio total anotado"),
    ("saving", "Économie", "Saving", "Ahorro"),
    ("notedOn", "Noté le %@", "Noted on %@", "Anotado el %@"),
    ("notePrice", "Noter le prix", "Note the price", "Anotar el precio"),
    ("priceSeen", "Prix vu", "Price seen", "Precio visto"),
    ("shipping", "Livraison", "Shipping", "Envío"),
    ("shippingFree", "livraison offerte", "free shipping", "envío gratis"),
    ("noteFooter", "Le prix que vous avez vu dans cette boutique. PRIXIO n'en invente aucun.", "The price you saw in this store. PRIXIO makes none up.", "El precio que has visto en esta tienda. PRIXIO no se inventa ninguno."),
    ("later", "Plus tard", "Later", "Más tarde"),
    ("save", "Enregistrer", "Save", "Guardar"),
    ("removePrice", "Supprimer ce prix", "Remove this price", "Eliminar este precio"),
    ("historyTitle", "Historique de vos relevés", "History of your notes", "Historial de tus anotaciones"),
    ("historyCount", "%d prix notés", "%d prices noted", "%d precios anotados"),
    ("alertTitle", "Alerte de prix", "Price alert", "Alerta de precio"),
    ("alertOff", "Activez l'alerte pour fixer le prix que vous attendez.", "Turn the alert on to set the price you are waiting for.", "Activa la alerta para fijar el precio que esperas."),
    ("target", "Objectif", "Target", "Objetivo"),
    ("follow", "Suivre ce produit", "Follow this product", "Seguir este producto"),
    ("reached", "Objectif atteint : c'est le moment d'acheter.", "Target reached: time to buy.", "Objetivo alcanzado: es el momento de comprar."),
    ("notReached", "PRIXIO compare cet objectif aux prix que vous notez.", "PRIXIO compares this target with the prices you note.", "PRIXIO compara este objetivo con los precios que anotas."),
    ("realPricesNote", "PRIXIO ouvre la vraie recherche de chaque boutique et compare les prix que vous y notez. Aucun prix n'est inventé ; les prix en direct arriveront avec les flux des marchands.", "PRIXIO opens each store's real search and compares the prices you note there. No price is made up; live prices will come with the merchants' feeds.", "PRIXIO abre la búsqueda real de cada tienda y compara los precios que anotas. No se inventa ningún precio; los precios en directo llegarán con los datos de los comercios."),
    # Lists
    ("pricesTitle", "Mes prix", "My prices", "Mis precios"),
    ("emptyPrices", "Aucun prix noté", "No price noted", "Ningún precio anotado"),
    ("emptyPricesHint", "Cherchez un produit, ouvrez une boutique, puis notez le prix que vous y voyez : il apparaît ici.", "Search for a product, open a store, then note the price you see there: it shows up here.", "Busca un producto, abre una tienda y anota el precio que veas: aparecerá aquí."),
    ("favoritesTitle", "Favoris", "Favorites", "Favoritos"),
    ("emptyFavorites", "Aucun produit suivi", "No product followed", "Ningún producto seguido"),
    ("emptyFavoritesHint", "Touchez le cœur d'une recherche pour la retrouver ici.", "Tap the heart of a search to find it here.", "Toca el corazón de una búsqueda para encontrarla aquí."),
    ("noPriceYet", "Aucun prix noté", "No price noted yet", "Sin precio anotado"),
    ("storesCompared", "%d boutiques", "%d stores", "%d tiendas"),
    # Settings
    ("settingsSearch", "Recherche", "Search", "Búsqueda"),
    ("openInApp", "Ouvrir les boutiques dans PRIXIO", "Open stores inside PRIXIO", "Abrir las tiendas en PRIXIO"),
    ("askPrice", "Proposer de noter le prix au retour", "Offer to note the price on return", "Proponer anotar el precio al volver"),
    ("askPriceFooter", "En revenant d'une boutique, PRIXIO vous propose de noter le prix que vous y avez vu.", "Back from a store, PRIXIO offers to note the price you saw there.", "Al volver de una tienda, PRIXIO te propone anotar el precio que has visto."),
    ("storesFooter", "Chaque boutique s'ouvre sur sa propre recherche. PRIXIO n'est affilié à aucune d'elles.", "Each store opens on its own search. PRIXIO is not affiliated with any of them.", "Cada tienda se abre en su propia búsqueda. PRIXIO no está afiliado a ninguna."),
    ("settingsIntelligence", "Intelligence", "Intelligence", "Inteligencia"),
    ("modelsTitle", "Modèles entraînés", "Trained models", "Modelos entrenados"),
    ("modelsFooter", "Les modèles tournent sur votre iPhone : vos recherches ne sont envoyées à personne.", "The models run on your iPhone: your searches are sent to no one.", "Los modelos funcionan en tu iPhone: tus búsquedas no se envían a nadie."),
    ("modelsIntro", "Trois modèles entraînés pour PRIXIO lisent chaque recherche, en français, en anglais et en espagnol.", "Three models trained for PRIXIO read every search, in French, English and Spanish.", "Tres modelos entrenados para PRIXIO leen cada búsqueda, en francés, inglés y español."),
    ("tryModels", "Essayer les modèles", "Try the models", "Probar los modelos"),
    ("modelRayon", "Rayon", "Department", "Sección"),
    ("modelIntention", "Intention", "Intent", "Intención"),
    ("modelEtiquettes", "Étiquettes", "Tags", "Etiquetas"),
    ("modelRayonRole", "Reconnaît le rayon d'une recherche pour choisir les bonnes boutiques.", "Recognizes the department of a search to pick the right stores.", "Reconoce la sección de una búsqueda para elegir las tiendas adecuadas."),
    ("modelIntentionRole", "Comprend ce que vous demandez : le moins cher, le meilleur, une comparaison, une alternative, le bon moment.", "Understands what you ask for: the cheapest, the best, a comparison, an alternative, the right time.", "Entiende lo que pides: lo más barato, lo mejor, una comparación, una alternativa, el momento adecuado."),
    ("modelEtiquettesRole", "Lit chaque mot : marque, modèle, stockage, taille, couleur, état, budget.", "Reads every word: brand, model, storage, size, colour, condition, budget.", "Lee cada palabra: marca, modelo, almacenamiento, tamaño, color, estado, presupuesto."),
    ("modelExamples", "Exemples d'entraînement", "Training examples", "Ejemplos de entrenamiento"),
    ("modelClasses", "Réponses possibles", "Possible answers", "Respuestas posibles"),
    ("modelAccuracy", "Justesse sur des produits jamais vus", "Accuracy on products never seen", "Acierto con productos nunca vistos"),
    ("modelSize", "Taille", "Size", "Tamaño"),
    ("settingsAppearance", "Apparence", "Appearance", "Apariencia"),
    ("bootAnimation", "Animation de démarrage", "Boot animation", "Animación de inicio"),
    ("haptics", "Vibrations", "Haptics", "Vibraciones"),
    ("replayBoot", "Revoir le démarrage", "Replay the boot screen", "Volver a ver el inicio"),
    ("settingsData", "Données", "Data", "Datos"),
    ("erase", "Effacer mes prix et mes favoris", "Erase my prices and favorites", "Borrar mis precios y favoritos"),
    ("eraseConfirm", "Effacer tous les prix notés, les favoris, les alertes et les recherches récentes ?", "Erase every noted price, favorite, alert and recent search?", "¿Borrar todos los precios anotados, favoritos, alertas y búsquedas recientes?"),
    ("eraseFooter", "Tout est gardé sur cet iPhone uniquement.", "Everything is kept on this iPhone only.", "Todo se guarda solo en este iPhone."),
    ("about", "À propos", "About", "Acerca de"),
    ("version", "Version", "Version", "Versión"),
    ("privacyDevice", "Vos recherches sont lues sur votre iPhone", "Your searches are read on your iPhone", "Tus búsquedas se leen en tu iPhone"),
    ("privacyNone", "Aucun compte, aucun traceur, aucune publicité", "No account, no tracker, no ads", "Sin cuenta, sin rastreadores, sin publicidad"),
    ("website", "Site web de PRIXIO", "PRIXIO website", "Sitio web de PRIXIO"),
    ("credits", "Crédits", "Credits", "Créditos"),
    ("creditsBy", "Conçu et développé par", "Designed and developed by", "Diseñado y desarrollado por"),
    ("creditsSwift", "Application écrite en Swift", "App written in Swift", "Aplicación escrita en Swift"),
    ("creditsModels", "Modèles entraînés pour PRIXIO", "Models trained for PRIXIO", "Modelos entrenados para PRIXIO"),
    ("creditsSite", "Site écrit en Rust avec Paquets", "Website written in Rust with Paquets", "Sitio escrito en Rust con Paquets"),
    ("creditsMarks", "Les marques et les enseignes citées appartiennent à leurs propriétaires ; PRIXIO n'est affilié à aucune d'elles.", "The brands and stores named belong to their owners; PRIXIO is not affiliated with any of them.", "Las marcas y tiendas citadas pertenecen a sus propietarios; PRIXIO no está afiliado a ninguna."),
]
ARRAYS = [
    (
        "examples",
        ["iPhone 17 Pro Max 256 Go", "Trouve-moi les AirPods les moins chers", "PS5 Pro vs Xbox Series X", "Meilleur ordinateur portable pour moins de 1 000 €", "Alternative moins chère au Dyson V15"],
        ["iPhone 17 Pro Max 256 GB", "Find me the cheapest AirPods", "PS5 Pro vs Xbox Series X", "Best laptop under 1,000 €", "Cheaper alternative to the Dyson V15"],
        ["iPhone 17 Pro Max 256 GB", "Encuéntrame los AirPods más baratos", "PS5 Pro vs Xbox Series X", "Mejor portátil por menos de 1000 €", "Alternativa más barata al Dyson V15"],
    ),
]


def quoted(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


out = [
    "// Written by Tools/strings.py from one table: every text exists in French, English",
    "// and Spanish.",
    "",
    "import Foundation",
    "",
    "enum Language {",
    "    case fr, en, es",
    "",
    "    /// The first preferred language the app speaks, else English.",
    "    static let current: Language = {",
    "        for identifier in Locale.preferredLanguages {",
    "            switch identifier.prefix(2) {",
    '            case "fr": return .fr',
    '            case "es": return .es',
    '            case "en": return .en',
    "            default: continue",
    "            }",
    "        }",
    "        return .en",
    "    }()",
    "",
    "    var code: String {",
    "        switch self {",
    '        case .fr: return "fr"',
    '        case .en: return "en"',
    '        case .es: return "es"',
    "        }",
    "    }",
    "}",
    "",
    "struct Strings {",
]
out += [f"    let {key}: String" for key, *_ in T]
out += [f"    let {key}: [String]" for key, *_ in ARRAYS]
out += [
    "",
    "    static var current: Strings {",
    "        switch Language.current {",
    "        case .fr: return .fr",
    "        case .en: return .en",
    "        case .es: return .es",
    "        }",
    "    }",
    "",
]
for index, language in enumerate(["fr", "en", "es"]):
    out.append(f"    static let {language} = Strings(")
    fields = [f"        {key}: {quoted(values[index])}" for key, *values in T]
    fields += [f"        {key}: [{', '.join(quoted(x) for x in values[index])}]" for key, *values in ARRAYS]
    out.append(",\n".join(fields))
    out.append("    )")
    out.append("")
out[-1:] = ["}", ""]
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "PRIXIO", "Strings.swift")
with open(path, "w", encoding="utf-8") as file:
    file.write("\n".join(out))
print(f"{len(T) + len(ARRAYS)} texts written")

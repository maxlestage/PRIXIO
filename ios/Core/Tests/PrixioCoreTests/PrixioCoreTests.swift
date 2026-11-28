import Foundation
import XCTest

@testable import PrixioCore

final class PrixioCoreTests: XCTestCase {
    static let engine = try! Engine()
    var engine: Engine { Self.engine }

    // MARK: - The models answer in the app as they did when they were trained

    private struct Case: Decodable {
        let text: String
        let tokens: [String]
        let rayon: [Int]
        let intention: [Int]
        let tags: [String]
    }

    func testTheAppPredictsWhatTheTrainingPredicted() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "parity", withExtension: "json"))
        let cases = try JSONDecoder().decode([Case].self, from: Data(contentsOf: url))
        XCTAssertGreaterThan(cases.count, 200)
        for expected in cases {
            let tokens = Words.normalize(expected.text)
            XCTAssertEqual(tokens, expected.tokens, expected.text)
            XCTAssertEqual(engine.rayon.scores(tokens), expected.rayon, expected.text)
            XCTAssertEqual(engine.intention.scores(tokens), expected.intention, expected.text)
            XCTAssertEqual(engine.etiquettes.tag(tokens).map(\.rawValue), expected.tags, expected.text)
        }
    }

    func testRequestsAreReadWithoutAccentsCaseOrElisions() {
        XCTAssertEqual(Words.normalize("L'iPhone 17 Pro Max 256Go"), ["iphone", "17", "pro", "max", "256", "go"])
        XCTAssertEqual(Words.normalize("Écouteurs à 99,90 €"), ["ecouteurs", "a", "99", "90", "eur"])
        XCTAssertEqual(Words.normalize("Galaxy S25+"), ["galaxy", "s25", "plus"])
        XCTAssertEqual(Words.normalize("canapé d’angle"), ["canape", "angle"])
        XCTAssertEqual(Words.normalize("  ??? "), [])
        XCTAssertEqual(Words.hash("w|iphone"), 1704891231, "FNV-1a, as in train.py")
        XCTAssertEqual(Words.title(["iphone", "17", "pro", "max", "256", "go"]), "iPhone 17 Pro Max 256 Go")
    }

    // MARK: - The search finds what is asked

    func testTheSearchOfTheScreenshotIsFound() throws {
        let understood = engine.understand("iPhone 17 pro Max")
        XCTAssertEqual(understood.category, "phones")
        XCTAssertEqual(understood.intent, .product)
        XCTAssertEqual(understood.model, "iPhone 17 Pro Max")
        XCTAssertEqual(understood.searchText, "iphone 17 pro max")
        let product = try XCTUnwrap(engine.exactProduct(for: understood))
        XCTAssertEqual(product.id, "apple-iphone-17-pro-max")
        XCTAssertEqual(product.fullName, "Apple iPhone 17 Pro Max")
        XCTAssertEqual(engine.suggestions(for: "iPhone 17 pro Max").first?.id, "apple-iphone-17-pro-max")
    }

    func testEveryProductIsFoundByItsNameAndItsOtherNames() {
        XCTAssertGreaterThan(engine.products.count, 400)
        for product in engine.products {
            for name in [product.name, product.fullName] + product.alias {
                let found = engine.suggestions(for: name, limit: 3).map(\.id)
                XCTAssertTrue(found.contains(product.id), "\(name) → \(found)")
            }
            XCTAssertEqual(engine.suggestions(for: product.fullName, limit: 1).first?.id, product.id, product.fullName)
            XCTAssertTrue(engine.categories.contains(product.category))
            XCTAssertNotNil(engine.lexicon.types[product.type]?["fr"], product.type)
            for colour in product.colours {
                XCTAssertNotNil(engine.lexicon.colours[colour]?["es"], colour)
            }
        }
    }

    func testTyposAndHalfTypedNamesStillFindTheProduct() {
        for (typed, expected) in [
            ("iphone 17 promax", "apple-iphone-17-pro-max"),
            ("ifone 17 pro max", "apple-iphone-17-pro-max"),
            ("iphone 17 pro ma", "apple-iphone-17-pro-max"),
            ("galaxy s25 ultra", "samsung-galaxy-s25-ultra"),
            ("samsung s25 ultra", "samsung-galaxy-s25-ultra"),
            ("airpod pro 3", "apple-airpods-pro-3"),
            ("playstation 5 pro", "sony-playstation-5-pro"),
            ("ps5 pro", "sony-playstation-5-pro"),
            ("switch 2", "nintendo-switch-2"),
            ("macbook air m4 13", "apple-macbook-air-13-m4"),
            ("dyson v15", "dyson-v15-detect"),
            ("wh1000xm6", "sony-wh-1000xm6"),
        ] {
            let found = engine.suggestions(for: typed, limit: 3).map(\.id)
            XCTAssertTrue(found.contains(expected), "\(typed) → \(found)")
        }
        XCTAssertTrue(engine.suggestions(for: "zzzzqqq").isEmpty)
        XCTAssertTrue(engine.suggestions(for: "").isEmpty)
    }

    func testARequestIsUnderstoodWordByWord() {
        let phone = engine.understand("Samsung Galaxy S25 Ultra 512Go noir reconditionné")
        XCTAssertEqual(phone.category, "phones")
        XCTAssertEqual(phone.brand, "Samsung")
        XCTAssertEqual(phone.model, "Galaxy S25 Ultra")
        XCTAssertEqual(phone.storage, "512 Go")
        XCTAssertEqual(phone.colour, "black")
        XCTAssertEqual(phone.condition, .refurbished)
        XCTAssertEqual(phone.searchText, "samsung galaxy s25 ultra 512 go noir")
        XCTAssertEqual(engine.exactProduct(for: phone)?.id, "samsung-galaxy-s25-ultra")

        let budget = engine.understand("meilleur ordinateur portable pour moins de 1 000 €")
        XCTAssertEqual(budget.category, "computers")
        XCTAssertEqual(budget.intent, .best)
        XCTAssertEqual(budget.budgetCents, 100_000)
        XCTAssertEqual(budget.searchText, "ordinateur portable")
        XCTAssertNil(engine.exactProduct(for: budget))

        let cheapest = engine.understand("trouve-moi les AirPods les moins chers")
        XCTAssertEqual(cheapest.intent, .cheapest)
        XCTAssertEqual(cheapest.category, "audio")
        XCTAssertEqual(cheapest.searchText, "airpods")

        let compare = engine.understand("PS5 Pro vs Xbox Series X")
        XCTAssertEqual(compare.intent, .compare)
        XCTAssertEqual(compare.compared, ["ps5 pro", "xbox series x"])

        XCTAssertEqual(engine.understand("est-ce le bon moment pour acheter un MacBook Air 13 M4").intent, .timing)
        XCTAssertEqual(engine.understand("alternative moins chère à l'iPhone 17").intent, .alternative)
        XCTAssertEqual(engine.understand("auriculares inalámbricos por menos de 100 €").budgetCents, 10_000)
        XCTAssertEqual(engine.understand("used iphone 16").condition, .used)
        XCTAssertEqual(engine.understand("perceuse visseuse bosch").category, "tools")
        XCTAssertEqual(engine.understand("croquettes pour chat").category, "pets")
        XCTAssertEqual(engine.understand("zapatillas nike air force 1 blancas").colour, "white")
        XCTAssertTrue(engine.understand("  ").isEmpty)
    }

    func testThreeModelsAreDescribed() {
        XCTAssertEqual(engine.models.map(\.id), ["rayon", "intention", "etiquettes"])
        for model in engine.models {
            XCTAssertGreaterThan(model.examples, 10_000)
            XCTAssertGreaterThan(model.accuracy, 0.5)
            XCTAssertLessThanOrEqual(model.accuracy, 1)
            XCTAssertGreaterThan(model.bytes, 100_000)
        }
        XCTAssertEqual(engine.categories.count, 17)
    }

    // MARK: - Real stores, opened on the request

    func testEachStoreOpensItsOwnSearch() throws {
        func url(_ id: String, _ query: String = "iphone 17 pro max") throws -> String {
            try XCTUnwrap(try XCTUnwrap(Merchants.merchant(id)).searchURL(for: query)).absoluteString
        }
        XCTAssertEqual(try url("amazon"), "https://www.amazon.fr/s?k=iphone+17+pro+max")
        XCTAssertEqual(try url("fnac"), "https://www.fnac.com/SearchResult/ResultList.aspx?Search=iphone+17+pro+max")
        XCTAssertEqual(try url("darty"), "https://www.darty.com/nav/recherche?text=iphone+17+pro+max")
        XCTAssertEqual(try url("cdiscount"), "https://www.cdiscount.com/search/10/iphone+17+pro+max.html")
        XCTAssertEqual(try url("ldlc"), "https://www.ldlc.com/recherche/iphone%2017%20pro%20max/")
        XCTAssertEqual(try url("apple"), "https://www.apple.com/fr/search/iphone-17-pro-max?src=globalnav")
        XCTAssertEqual(try url("backmarket"), "https://www.backmarket.fr/fr-fr/search?q=iphone+17+pro+max")
        XCTAssertEqual(try url("amazon", "café & thé 100%"), "https://www.amazon.fr/s?k=caf%C3%A9+%26+th%C3%A9+100%25")
        XCTAssertNil(Merchants.merchant("amazon")?.searchURL(for: "   "))
        for merchant in Merchants.all {
            let address = try XCTUnwrap(merchant.searchURL(for: "casque sony"), merchant.id)
            XCTAssertEqual(address.scheme, "https", merchant.id)
            XCTAssertTrue(address.host?.hasSuffix(merchant.domain) ?? false, merchant.id)
            XCTAssertFalse(address.absoluteString.contains("{q}"), merchant.id)
        }
        XCTAssertEqual(Set(Merchants.all.map(\.id)).count, Merchants.all.count)
    }

    func testTheStoresFitTheRequest() {
        let iphone = engine.understand("iPhone 17 pro Max")
        let product = engine.exactProduct(for: iphone)
        let stores = engine.merchants(for: iphone, product: product, includeUsed: false).map(\.id)
        XCTAssertEqual(stores.first, "apple", "the brand's own store first")
        for expected in ["fnac", "darty", "boulanger", "amazon", "cdiscount"] {
            XCTAssertTrue(stores.contains(expected), expected)
        }
        for unexpected in ["ikea", "decathlon", "zalando", "samsung", "backmarket", "leboncoin"] {
            XCTAssertFalse(stores.contains(unexpected), unexpected)
        }
        XCTAssertLessThan(stores.firstIndex(of: "fnac")!, stores.firstIndex(of: "amazon")!)

        let withUsed = engine.merchants(for: iphone, product: product, includeUsed: true).map(\.id)
        XCTAssertTrue(withUsed.contains("backmarket") && withUsed.contains("leboncoin"))
        XCTAssertGreaterThan(withUsed.firstIndex(of: "backmarket")!, withUsed.firstIndex(of: "amazon")!)

        let refurbished = engine.understand("iphone 16 reconditionné")
        let second = engine.merchants(for: refurbished, includeUsed: false).map(\.id)
        XCTAssertLessThan(second.firstIndex(of: "backmarket")!, second.firstIndex(of: "fnac")!)

        let hidden = engine.merchants(for: iphone, product: product, includeUsed: false, hidden: ["amazon"]).map(\.id)
        XCTAssertFalse(hidden.contains("amazon"))

        XCTAssertTrue(engine.merchants(for: engine.understand("chaussures de running"), includeUsed: false).map(\.id).contains("decathlon"))
        XCTAssertTrue(engine.merchants(for: engine.understand("étagère kallax"), includeUsed: false).map(\.id).contains("ikea"))
        XCTAssertTrue(engine.merchants(for: engine.understand("perceuse visseuse"), includeUsed: false).map(\.id).contains("leroymerlin"))
        // A request no model places still gets the stores that sell everything.
        let unknown = Merchants.relevant(category: nil, brand: nil, condition: nil, includeUsed: false).map(\.id)
        XCTAssertEqual(unknown, ["amazon", "cdiscount", "carrefour", "leclerc", "auchan"])
    }

    // MARK: - Real listings of stores, read by the models and the catalog together

    private struct Listing: Decodable {
        let text: String
        let product: String?
        let storage: String?
        let colour: String?
        let category: String
    }

    /// Fifty-nine names as stores wrote them (from Open Prices), with what a person reads
    /// in each. The models never saw them. The first lot served to set the rules; the
    /// second one was read afterwards and showed one mistake ("Watch 8 Classic" read as
    /// the Watch8), since corrected.
    func testRealListingsAreReadAsAPersonWould() throws {
        var products = 0, storages = 0, colours = 0, said = 0, rightlySaid = 0, total = 0
        for name in ["listings", "listings-2"] {
            let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
            for listing in try JSONDecoder().decode([Listing].self, from: Data(contentsOf: url)) {
                total += 1
                let reading = engine.read(listing.text)
                // A wrong product is the one mistake never allowed.
                if let found = reading.product?.id, found != listing.product {
                    XCTFail("\(listing.text): read as \(found), not \(listing.product ?? "none")")
                }
                if reading.product?.id == listing.product { products += 1 } else { print("product missed: \(listing.text)") }
                if reading.storage == listing.storage { storages += 1 } else { print("storage: \(listing.text) → \(reading.storage ?? "none")") }
                if reading.colour == listing.colour { colours += 1 } else { print("colour: \(listing.text) → \(reading.colour ?? "none")") }
                if let department = reading.category {
                    said += 1
                    if department == listing.category { rightlySaid += 1 } else { print("department: \(listing.text) → \(department), not \(listing.category)") }
                }
            }
        }
        print("real listings: products \(products)/\(total), storages \(storages)/\(total), colours \(colours)/\(total), departments \(rightlySaid)/\(said) said of \(total)")
        XCTAssertEqual(total, 59)
        XCTAssertGreaterThanOrEqual(products, 57)
        XCTAssertGreaterThanOrEqual(storages, 57)
        XCTAssertGreaterThanOrEqual(colours, 56)
        XCTAssertGreaterThanOrEqual(Double(rightlySaid), Double(said) * 0.85, "a department said must be right")
    }

    func testAProductIsNeverReadAsItsNeighbour() {
        func product(_ text: String) -> String? { engine.read(text).product?.id }
        XCTAssertEqual(product("iPhone 17 Pro"), "apple-iphone-17-pro")
        XCTAssertEqual(product("iPhone 17 Pro Max"), "apple-iphone-17-pro-max")
        XCTAssertEqual(product("iphone 17"), "apple-iphone-17")
        XCTAssertNil(product("iPhone 18 Pro"), "not in the catalog: no neighbour instead")
        XCTAssertNil(product("iPhone 17 Pro Max Ultra"))
        XCTAssertNil(product("Galaxy S24 Ultra"))
        XCTAssertEqual(product("galaxy s25 ultra 512 go"), "samsung-galaxy-s25-ultra")
        XCTAssertEqual(product("Galaxy S25+"), "samsung-galaxy-s25-plus")
        XCTAssertEqual(product("Galaxy S25"), "samsung-galaxy-s25")
        XCTAssertNil(product("PlayStation 5"), "Slim, Digital or Pro: not said")
        XCTAssertEqual(product("PS5 Pro"), "sony-playstation-5-pro")
        XCTAssertEqual(product("Nintendo Switch 2"), "nintendo-switch-2")
        XCTAssertNil(product("Nintendo Switch"))
        XCTAssertEqual(product("macbook air 13 m4"), "apple-macbook-air-13-m4")
        XCTAssertNil(product("macbook air"))
        XCTAssertEqual(product("casque sony wh-1000xm6 noir"), "sony-wh-1000xm6")
        XCTAssertEqual(product("dyson v15"), "dyson-v15-detect")
        XCTAssertNil(product("meilleur ordinateur portable pour moins de 1 000 €"))
        XCTAssertNil(product("Galaxy Watch 8 Classic"), "another watch than the Watch8")
        XCTAssertEqual(product("Galaxy Watch8 44 mm"), "samsung-galaxy-watch8")
        XCTAssertEqual(product("GeForce RTX 5070"), "nvidia-geforce-rtx-5070")
        XCTAssertEqual(product("RTX 5070 Ti"), "nvidia-geforce-rtx-5070-ti")
        XCTAssertEqual(product("Canon EOS R6 Mark II"), "canon-eos-r6-mark-ii")
        XCTAssertNil(product("Canon EOS R6 Mark III"))

        XCTAssertEqual(Words.pieces("s25"), ["s", "25"])
        XCTAssertEqual(Words.pieces("1000xm6"), ["1000", "xm", "6"])
        XCTAssertEqual(Words.storage(in: ["iphone", "256", "gb"]), "256 Go")
        XCTAssertEqual(Words.storage(in: ["ssd", "1", "tb"]), "1 To")
        XCTAssertNil(Words.storage(in: ["iphone", "17"]))
        XCTAssertEqual(Words.decodingEntities("6,2&quot; &amp; 5g"), "6,2\" & 5g")

        let reading = engine.read("iPhone 17 Pro 256 GB silver")
        XCTAssertEqual(reading.storage, "256 Go")
        XCTAssertEqual(reading.colour, "silver")
        XCTAssertEqual(reading.category, "phones")
    }

    // MARK: - Real prices, from Open Prices

    private func fixture<Item: Decodable>(_ name: String, _ type: Item.Type) throws -> [Item] {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
        return try OpenPrices.decode(type, from: Data(contentsOf: url))
    }

    func testPricesSeenInStoresAreReadAndSummed() throws {
        let prices = try fixture("prices-nutella", OpenPrice.self)
        XCTAssertEqual(prices.count, 40)
        let first = try XCTUnwrap(prices.first)
        XCTAssertEqual(first.cents, 748)
        XCTAssertEqual(first.store, "E. Leclerc")
        XCTAssertEqual(first.city, "Vandœuvre-lès-Nancy")
        XCTAssertEqual(first.date, "2026-11-04")
        XCTAssertNotNil(first.day)

        let summary = try XCTUnwrap(OpenSummary(prices: prices))
        // Euros only, one price per store (its last), cheapest first.
        XCTAssertTrue(summary.history.allSatisfy { $0.currency == "EUR" })
        XCTAssertLessThan(summary.history.count, prices.count, "the prices in Danish kroner are left out")
        XCTAssertEqual(Set(summary.latest.map(\.locationId)).count, summary.latest.count)
        XCTAssertEqual(summary.latest.map(\.cents), summary.latest.map(\.cents).sorted())
        XCTAssertEqual(summary.best?.cents, summary.lowest)
        XCTAssertLessThanOrEqual(summary.lowest, summary.average)
        XCTAssertLessThanOrEqual(summary.average, summary.highest)
        XCTAssertEqual(summary.history.map(\.date), summary.history.map(\.date).sorted())
        XCTAssertNil(OpenSummary(prices: []))
        // The most recent first, and only the recent ones when asked.
        XCTAssertEqual(summary.newest, "2026-11-04")
        XCTAssertEqual(summary.recentFirst.first?.date, "2026-11-04")
        XCTAssertEqual(summary.recentFirst.map(\.date), summary.recentFirst.map(\.date).sorted(by: >))
        let autumn = try XCTUnwrap(summary.since("2026-09-01"))
        XCTAssertTrue(autumn.history.allSatisfy { $0.date >= "2026-09-01" })
        XCTAssertLessThan(autumn.latest.count, summary.latest.count)
        XCTAssertEqual(autumn.newest, "2026-11-04")
        XCTAssertNil(summary.since("2027-01-01"), "nothing that recent")
        let day = try XCTUnwrap(first.day)
        XCTAssertEqual(OpenSummary.day(0, before: day), "2026-11-04")
        XCTAssertEqual(OpenSummary.day(90, before: day), "2026-08-06")
        // Prices older than a year before the newest one are history, not offers.
        XCTAssertEqual(OpenSummary.yearBefore("2026-11-04"), "2025-11-04")
        XCTAssertTrue(summary.latest.allSatisfy { $0.date >= "2025-11-04" })
        XCTAssertGreaterThan(summary.history.count, summary.latest.count)
    }

    func testOnlyTheProductAskedIsCalledExact() throws {
        let nutella = try fixture("products-nutella", OpenProduct.self)
        let kilo = try XCTUnwrap(nutella.first { $0.code == "3017620425035" })
        XCTAssertEqual(kilo.title, "Nutella · 1 kg")
        XCTAssertEqual(kilo.unitPrice(forCents: 748)?.cents, 748)
        XCTAssertEqual(kilo.unitPrice(forCents: 748)?.unit, "kg")
        let small = try XCTUnwrap(nutella.first { $0.code == "3017620422003" })
        XCTAssertEqual(small.unitPrice(forCents: 400)?.cents, 1000, "400 g at 4 € is 10 € a kilo")

        let asked = engine.understand("nutella 1 kg")
        let ranked = OpenPrices.rank(nutella, named: asked.tokens, storage: [])
        XCTAssertEqual(ranked.first?.product.code, "3017620425035")
        XCTAssertEqual(ranked.first?.closeness, .exact)
        XCTAssertEqual(ranked.filter { $0.closeness == .exact }.count, 1)

        // "iPhone 17 Pro Max" is not "iPhone 17 Pro", and 512 Go is not 256 Go.
        let iphones = try fixture("products-iphone", OpenProduct.self)
        let max = ["iphone", "17", "pro", "max"]
        let forMax = OpenPrices.rank(iphones, named: max, storage: ["256", "go"])
        XCTAssertEqual(forMax.first?.closeness, .exact)
        XCTAssertTrue(forMax.first?.product.productName?.contains("Pro Max") ?? false)
        XCTAssertEqual(forMax.filter { $0.closeness == .exact }.count, 1)
        let forPro = OpenPrices.rank(iphones, named: ["iphone", "17", "pro"], storage: [])
        XCTAssertEqual(forPro.first?.closeness, .exact)
        XCTAssertFalse(forPro.first?.product.productName?.contains("Max") ?? true)
        XCTAssertEqual(forPro.last?.closeness, .similar)
        let other = OpenPrices.rank(iphones, named: max, storage: ["512", "go"])
        XCTAssertTrue(other.allSatisfy { $0.closeness == .similar })
        XCTAssertTrue(OpenPrices.rank(iphones, named: ["galaxy", "s25"], storage: []).isEmpty)

        // The words that name what is asked.
        let iphone = engine.understand("iPhone 17 pro Max")
        XCTAssertEqual(OpenPrices.naming(iphone, product: engine.exactProduct(for: iphone)), max)
        let cola = try XCTUnwrap(engine.products.first { $0.id == "coca-cola-zero-1-5-l" })
        XCTAssertEqual(OpenPrices.naming(engine.understand("coca"), product: cola), ["coca", "cola", "zero", "1", "5", "l"])
        XCTAssertEqual(OpenPrices.naming(engine.understand("trouve-moi les AirPods les moins chers"), product: nil), ["airpods"])
    }

    func testRecordsAreSortedByVariantOfTheSameProduct() throws {
        func product(_ id: String) throws -> Product { try XCTUnwrap(engine.products.first { $0.id == id }) }
        XCTAssertEqual(OpenPrices.requests(for: try product("apple-iphone-17-pro")), ["iphone 17 pro", "17 pro", "iphone 17"])
        XCTAssertEqual(
            OpenPrices.requests(for: try product("samsung-galaxy-z-flip7")),
            ["galaxy z flip7", "galaxy z flip 7", "z flip7", "z flip 7", "galaxy z", "flip7"]
        )
        XCTAssertTrue(OpenPrices.requests(for: try product("samsung-galaxy-a56-5g")).contains("a56"))

        // The records of the fixture, read as the app reads them.
        let records = try fixture("products-iphone", OpenProduct.self)
        let pro = try product("apple-iphone-17-pro")
        let kept = records.filter { engine.read(OpenPrices.text(of: $0)).product?.id == pro.id }
        XCTAssertEqual(kept.map(\.productName), ["Iphone 17 Pro 256go Bleu Elegant"], "the Pro Max is another product")
        let reading = engine.read(OpenPrices.text(of: kept[0]))
        XCTAssertEqual(reading.storage, "256 Go")
        XCTAssertEqual(reading.colour, "blue")

        let prices = try fixture("prices-nutella", OpenPrice.self)
        let offer = OpenOffer(record: kept[0], storage: reading.storage, colour: reading.colour, summary: try XCTUnwrap(OpenSummary(prices: prices)))
        // What the screenshot asked: 256 Go, silver. The record is the blue one.
        XCTAssertEqual(offer.relation(toStorage: "256 Go", colour: "silver"), .otherColour)
        XCTAssertEqual(offer.relation(toStorage: "256 Go", colour: "blue"), .exact)
        XCTAssertEqual(offer.relation(toStorage: "512 Go", colour: "blue"), .otherStorage)
        XCTAssertEqual(offer.relation(toStorage: "256 Go", colour: nil), .exact)
        XCTAssertEqual(offer.relation(toStorage: nil, colour: nil), .exact)
        let vague = OpenOffer(record: kept[0], storage: nil, colour: nil, summary: offer.summary)
        XCTAssertEqual(vague.relation(toStorage: "256 Go", colour: nil), .unspecified)
        XCTAssertEqual(vague.relation(toStorage: nil, colour: nil), .exact)

        XCTAssertEqual(OpenPrices.text(of: OpenProduct(code: "1", productName: "WH-1000XM6", brands: "Sony, Sony Corp", quantity: nil, productQuantity: nil, productQuantityUnit: nil, priceCount: 1, locationCount: 1)), "Sony WH-1000XM6")
        XCTAssertEqual(OpenPrices.text(of: kept[0]), "Apple Iphone 17 Pro 256go Bleu Elegant")
    }

    func testRequestsGetShorterUntilSomethingIsFound() throws {
        XCTAssertEqual(OpenPrices.requests(for: ["iphone", "17", "pro", "max"]), ["iphone 17 pro max", "iphone 17 pro", "iphone 17"])
        XCTAssertEqual(OpenPrices.requests(for: ["nutella"]), ["nutella"])
        XCTAssertEqual(OpenPrices.requests(for: ["nutella", "1", "kg"]), ["nutella 1 kg", "nutella 1", "nutella"])
        XCTAssertEqual(OpenPrices.requests(for: ["17"]), [])
        XCTAssertEqual(OpenPrices.requests(for: []), [])
        XCTAssertEqual(
            try XCTUnwrap(OpenPrices.productsURL(named: "pâte à tartiner")).absoluteString,
            "https://prices.openfoodfacts.org/api/v1/products?product_name__like=p%C3%A2te%20%C3%A0%20tartiner&price_count__gte=1&order_by=-price_count&size=12"
        )
        XCTAssertEqual(
            try XCTUnwrap(OpenPrices.pricesURL(code: "3017620425035")).absoluteString,
            "https://prices.openfoodfacts.org/api/v1/prices?product_code=3017620425035&order_by=-date&size=100"
        )
    }

    /// Asks Open Prices for real: only with PRIXIO_LIVE=1, never in the usual runs.
    func testLiveOpenPrices() async throws {
        guard ProcessInfo.processInfo.environment["PRIXIO_LIVE"] == "1" else {
            throw XCTSkip("set PRIXIO_LIVE=1 to ask Open Prices")
        }
        let open = OpenPrices()
        for text in ["nutella 1 kg", "iPhone 17 pro Max", "iPhone 17 Pro", "Galaxy Z Flip7", "Galaxy A56 5G", "Pixel 9a", "perceuse bosch"] {
            let understood = engine.understand(text)
            if let product = engine.exactProduct(for: understood) {
                let offers = await open.offers(for: product, engine: engine) ?? []
                print("\(text) → \(product.fullName): \(offers.count) variant(s) with prices")
                for offer in offers {
                    print("   \(offer.storage ?? "?") · \(offer.colour ?? "?") — \(offer.record.productName ?? "") — from \(offer.summary.lowest) c at \(offer.summary.best?.store ?? "?") on \(offer.summary.best?.date ?? "")")
                }
                continue
            }
            let matches = await open.matches(for: understood, product: engine.exactProduct(for: understood))
            print("\(text): \(matches.count) match(es)")
            for match in matches.prefix(3) {
                let summary = OpenSummary(prices: (try? await open.prices(for: match.product)) ?? [])
                print("   \(match.closeness) \(match.product.title) — \(summary?.latest.count ?? 0) stores, from \(summary?.lowest ?? 0) c, best at \(summary?.best?.store ?? "?") \(summary?.best?.city ?? "") on \(summary?.best?.date ?? "")")
            }
        }
    }

    func testAlternativesAreOfTheSameKind() throws {
        let iphone = try XCTUnwrap(engine.products.first { $0.id == "apple-iphone-17-pro-max" })
        let others = engine.alternatives(to: iphone)
        XCTAssertEqual(others.count, 6)
        XCTAssertTrue(others.allSatisfy { $0.type == "phone" && $0.id != iphone.id })
        XCTAssertNotEqual(others.first?.brand, "Apple")
    }

    // MARK: - Listings read on a store's page

    private func reader(_ request: String, storage: String? = nil, colour: String? = nil) throws -> ListingReader {
        let engine = try Engine()
        let reading = engine.read(request)
        return ListingReader(
            engine: engine, understanding: reading.understanding, product: reading.product,
            storage: storage ?? reading.storage, colour: colour ?? reading.colour
        )
    }

    private func listing(_ title: String, _ euros: Double) -> PrixioCore.Listing {
        PrixioCore.Listing(title: title, cents: Int((euros * 100).rounded()), url: URL(string: "https://example.com/p"))
    }

    func testTheListingKeptIsTheProductAsked() throws {
        let reader = try reader("iPhone 17 Pro Max 256 Go", colour: "silver")
        let page = [
            listing("Coque pour iPhone 17 Pro Max transparente", 19.99),
            listing("Verre trempé iPhone 17 Pro Max", 9.9),
            listing("Apple iPhone 17 Pro 256 Go Argent", 1329),
            listing("Apple iPhone 17 Pro Max 512 Go Argent", 1729),
            listing("Apple iPhone 17 Pro Max 256 Go Bleu Intense", 1459),
            listing("Apple iPhone 17 Pro Max 256 Go Argent", 1479),
            listing("Apple iPhone 17 Pro Max 256 Go Argent 5G Double SIM", 1489),
            listing("Apple iPhone 17 Pro Max 256 Go Argent reconditionné", 1199),
            listing("iPhone 16 Pro Max 256 Go Argent", 1099),
        ]
        let choice = try XCTUnwrap(reader.choose(from: page))
        XCTAssertEqual(choice.listing.cents, 147_900)
        XCTAssertEqual(choice.relation, .exact)
        XCTAssertEqual(choice.count, 3, "two silver ones and the blue one")
        // A store of refurbished products sells nothing else.
        XCTAssertEqual(reader.choose(from: page, wanted: .any)?.listing.cents, 119_900)
    }

    func testAnotherColourOrNoColourIsSaid() throws {
        let reader = try reader("iPhone 17 Pro Max 256 Go", colour: "silver")
        let blue = try XCTUnwrap(reader.choose(from: [listing("Apple iPhone 17 Pro Max 256 Go Bleu Intense", 1459)]))
        XCTAssertEqual(blue.relation, .otherColour)
        let plain = try XCTUnwrap(reader.choose(from: [
            listing("Apple iPhone 17 Pro Max 256 Go Bleu Intense", 1459),
            listing("Apple iPhone 17 Pro Max 256 Go", 1479),
        ]))
        XCTAssertEqual(plain.relation, .unspecified)
        XCTAssertEqual(plain.listing.cents, 147_900)
        XCTAssertNil(reader.choose(from: [listing("Apple iPhone 17 Pro Max 512 Go Argent", 1729)]))
        XCTAssertNil(reader.choose(from: []))
    }

    func testAPriceFarUnderTheOthersIsSomethingElse() throws {
        let reader = try reader("PS5 Pro")
        let choice = try XCTUnwrap(reader.choose(from: [
            listing("Sony PS5 Pro", 39.99),
            listing("Console Sony PlayStation 5 Pro", 799.99),
            listing("PS5 Pro 2 To", 789),
            listing("Manette DualSense PS5 Pro", 69.99),
        ]))
        XCTAssertEqual(choice.listing.cents, 78_900)
    }

    func testAnAccessoryAskedIsFound() throws {
        let reader = try reader("coque iphone 17 pro max")
        XCTAssertNotNil(reader.choose(from: [listing("Coque iPhone 17 Pro Max silicone", 19.99)]))
    }

    func testAProductOutOfTheCatalogIsMatchedByItsWords() throws {
        let reader = try reader("nutella 1 kg")
        let choice = try XCTUnwrap(reader.choose(from: [
            listing("Pâte à tartiner Nutella 1 kg", 6.49),
            listing("Nutella B-ready x8", 2.99),
            listing("Pâte à tartiner bio 350 g", 3.2),
        ]))
        XCTAssertEqual(choice.listing.cents, 649)
    }

    func testThePageAnswerIsRead() {
        let json = #"{"items":[{"t":"iPhone 17","p":969,"u":"/p/1"},{"t":"","p":3},{"t":"x","p":"12"},{"t":"y","p":0}],"blocked":false}"#
        let found = ListingReader.listings(json: json, base: URL(string: "https://www.example.com/search?q=1"))
        XCTAssertEqual(found, [PrixioCore.Listing(title: "iPhone 17", cents: 96_900, url: URL(string: "https://www.example.com/p/1"))])
        XCTAssertFalse(ListingReader.refused(json: json))
        XCTAssertTrue(ListingReader.refused(json: #"{"items":[],"blocked":true}"#))
        XCTAssertEqual(ListingReader.listings(json: "oops", base: nil), [])
    }

    /// What five stores listed for "iPhone 17 Pro Max 256 Go" on 28 November 2026, as
    /// their pages were read: the price kept for each is the price of that very phone.
    func testRealStorePagesGiveThePriceOfTheProductAsked() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "store-pages", withExtension: "json", subdirectory: "Fixtures")
            ?? Bundle.module.url(forResource: "store-pages", withExtension: "json"))
        let pages = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        func choice(_ store: String, colour: String?) throws -> ListingChoice? {
            let json = String(decoding: try JSONSerialization.data(withJSONObject: ["items": pages[store]]), as: UTF8.self)
            return try reader("iPhone 17 Pro Max 256 Go", colour: colour).choose(from: ListingReader.listings(json: json, base: nil))
        }
        // Silver asked: the silver one where there is one, said as another colour elsewhere.
        XCTAssertEqual(try choice("ldlc", colour: "silver")?.listing.cents, 113_500)
        XCTAssertEqual(try choice("ldlc", colour: "silver")?.relation, .exact)
        XCTAssertEqual(try choice("leclerc", colour: "silver")?.listing.cents, 153_961)
        XCTAssertEqual(try choice("auchan", colour: "silver")?.relation, .unspecified)
        XCTAssertEqual(try choice("auchan", colour: "silver")?.listing.cents, 189_693)
        // No colour asked: the cheapest of that phone with 256 Go.
        XCTAssertEqual(try choice("ldlc", colour: nil)?.listing.cents, 110_600)
        XCTAssertEqual(try choice("auchan", colour: nil)?.listing.cents, 137_900)
        XCTAssertEqual(try choice("leclerc", colour: nil)?.listing.cents, 136_900)
        // 512 Go and 2 To are other phones; "0Go/256Go" is 256 Go.
        XCTAssertEqual(try choice("rueducommerce", colour: nil)?.listing.cents, 145_357)
        // Screens for it, the 17 Pro, the 18 Pro: none of them is the phone asked.
        XCTAssertNil(try choice("amazon", colour: nil))
    }

    // MARK: - The PRIXIO server

    func testTheServerIsAskedAndRead() throws {
        let url = try XCTUnwrap(ServerPrices.url(query: "café moulu 1+1", stores: ["ldlc", "leclerc"]))
        XCTAssertEqual(
            url.absoluteString,
            "https://prixio-99b2e6292fa0.herokuapp.com/api/prices?q=caf%C3%A9%20moulu%201%2B1&stores=ldlc,leclerc&pages=3"
        )
        XCTAssertNil(ServerPrices.url(query: "x", stores: []))

        let json = #"""
        {"query":"iphone 17 pro max 256 go","stores":[
          {"id":"ldlc","status":"ok","age":600,"url":"https://www.ldlc.com/recherche/iphone/","items":[
            {"t":"Apple iPhone 17 Pro Max 256 Go Argent","p":1135.0,"u":"https://www.ldlc.com/fiche/PB00702830.html"},
            {"t":"Apple iPhone 17 Pro Max 256 Go Bleu Intense","p":1106.0,"u":"/fiche/PB00702832.html"}]},
          {"id":"fnac","status":"refused","age":0,"url":"https://www.fnac.com/","items":[]}]}
        """#
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let answers = ServerPrices.answers(json: Data(json.utf8), now: now)
        XCTAssertEqual(answers.count, 2)
        let ldlc = try XCTUnwrap(answers["ldlc"])
        XCTAssertEqual(ldlc.status, "ok")
        XCTAssertEqual(ldlc.read, now.addingTimeInterval(-600))
        XCTAssertEqual(ldlc.listings.map(\.cents), [113_500, 110_600])
        XCTAssertEqual(ldlc.listings[1].url?.absoluteString, "https://www.ldlc.com/fiche/PB00702832.html")
        XCTAssertEqual(answers["fnac"]?.status, "refused")
        XCTAssertEqual(answers["fnac"]?.listings, [])
        XCTAssertTrue(ServerPrices.answers(json: Data("oops".utf8)).isEmpty)
        // What the server read goes through the same choice as what the phone reads.
        let choice = try reader("iPhone 17 Pro Max 256 Go", colour: "silver").choose(from: ldlc.listings)
        XCTAssertEqual(choice?.listing.cents, 113_500)
    }

    // MARK: - The page of a product

    /// The listing LDLC showed as "Apple iPhone 17 Pro Max 256 Go Argent" at 1 135 € on
    /// 28 November 2026 was a refurbished phone sold by someone else: only its page said so.
    func testThePageOfAProductCanSayItIsSomethingElse() throws {
        let reader = try reader("iPhone 17 Pro Max 256 Go", colour: "silver")
        let page = [
            listing("Apple iPhone 17 Pro Max 256 Go Argent", 1135),
            listing("Apple iPhone 17 Pro Max 256 Go Argent 5G", 1479),
            listing("Apple iPhone 17 Pro Max 256 Go Bleu Intense", 1106),
        ]
        let candidates = reader.candidates(from: page)
        XCTAssertEqual(candidates.map(\.listing.cents), [113_500, 147_900, 110_600])
        XCTAssertEqual(candidates.map(\.relation), [.exact, .exact, .otherColour])

        let refurbished = ProductPage(title: "Apple iPhone 17 Pro Max 256 Go Argent · Reconditionné", cents: 113_500, available: true, seller: "ALLOCCAZ")
        XCTAssertNil(reader.confirm(candidates[0], with: refurbished))
        XCTAssertNotNil(reader.confirm(candidates[0], with: refurbished, wanted: .any), "a store of refurbished products")

        // The price of the page is the price: it is what the person will see there.
        let new = ProductPage(title: "Apple iPhone 17 Pro Max 256 Go Argent", cents: 146_900, available: true, shippingCents: 0)
        let confirmed = try XCTUnwrap(reader.confirm(candidates[1], with: new))
        XCTAssertEqual(confirmed.listing.cents, 146_900)
        XCTAssertEqual(confirmed.relation, .exact)
        XCTAssertEqual(confirmed.listing.url, candidates[1].listing.url)

        // Another product, another storage, another colour, a price out of proportion.
        XCTAssertNil(reader.confirm(candidates[1], with: ProductPage(title: "Apple iPhone 17 Pro 256 Go Argent", cents: 147_900)))
        XCTAssertNil(reader.confirm(candidates[1], with: ProductPage(title: "Apple iPhone 17 Pro Max 512 Go Argent", cents: 147_900)))
        XCTAssertEqual(reader.confirm(candidates[1], with: ProductPage(title: "Apple iPhone 17 Pro Max 256 Go Bleu Intense", cents: 147_900))?.relation, .otherColour)
        XCTAssertNil(reader.confirm(candidates[1], with: ProductPage(title: "Apple iPhone 17 Pro Max 256 Go Argent", cents: 1_990)))
        // A page whose name tells nothing confirms the price all the same.
        XCTAssertEqual(reader.confirm(candidates[1], with: ProductPage(title: "", cents: 147_900))?.listing.cents, 147_900)
        XCTAssertEqual(reader.confirm(candidates[1], with: ProductPage(title: "Fiche produit", cents: 147_900))?.relation, .exact)
    }

    func testTheNextPageAndTheProductOfTheServerAreRead() {
        XCTAssertEqual(ListingReader.next(json: #"{"items":[],"next":"https://shop.example/s?p=2"}"#)?.absoluteString, "https://shop.example/s?p=2")
        XCTAssertNil(ListingReader.next(json: #"{"items":[],"next":""}"#))
        XCTAssertNil(ListingReader.next(json: #"{"items":[],"next":"javascript:alert(1)"}"#))
        XCTAssertNil(ListingReader.next(json: "{}"))

        let json = #"{"status":"ok","age":3,"url":"https://www.ldlc.com/fiche/PB00702830.html","product":{"title":"Apple iPhone 17 Pro Max 256 Go Argent · Reconditionné","price":1135.0,"available":true,"shipping":null,"seller":"ALLOCCAZ","brand":"Apple","code":"0195950638745","rating":5.0,"reviews":68}}"#
        let product = ServerPrices.product(json: Data(json.utf8))
        XCTAssertEqual(product, ProductPage(title: "Apple iPhone 17 Pro Max 256 Go Argent · Reconditionné", cents: 113_500, available: true, shippingCents: nil, seller: "ALLOCCAZ"))
        XCTAssertNil(ServerPrices.product(json: Data(#"{"status":"refused","product":null}"#.utf8)))
        let free = ServerPrices.product(json: Data(#"{"product":{"title":"x","price":10,"available":false,"shipping":0}}"#.utf8))
        XCTAssertEqual(free?.shippingCents, 0)
        XCTAssertEqual(free?.available, false)
    }

    // MARK: - New, and second-hand

    func testNewAndSecondHandAreTwoLists() throws {
        let reader = try reader("iPhone 17 Pro Max 256 Go", colour: "silver")
        let page = [
            listing("Apple iPhone 17 Pro Max 256 Go Argent", 1479),
            listing("Apple iPhone 17 Pro Max 256 Go Argent Reconditionné", 1199),
            listing("Apple iPhone 17 Pro Max 256 Go Argent - Occasion - Très bon état", 1099),
            listing("iPhone 17 Pro Max 256 Go Argent (Renewed)", 1149),
            listing("Apple iPhone 17 Pro Max 256 Go Argent Grade A", 1129),
            listing("Apple iPhone 17 Pro Max 256 Go Argent seconde main", 1089),
            listing("Coque iPhone 17 Pro Max occasion", 5),
        ]
        // New: the one listing that says nothing of a first life.
        XCTAssertEqual(reader.candidates(from: page).map(\.listing.cents), [147_900])
        // Second-hand: every one that says so, and only those, cheapest first.
        XCTAssertEqual(reader.candidates(from: page, wanted: .secondHand).map(\.listing.cents), [108_900, 109_900, 112_900])
        XCTAssertEqual(reader.choose(from: page, wanted: .secondHand)?.count, 5)
        XCTAssertNil(reader.choose(from: [page[0]], wanted: .secondHand))
        // A store of second-hand products: whatever the listing says.
        XCTAssertEqual(reader.choose(from: [page[0]], wanted: .any)?.listing.cents, 147_900)

        XCTAssertFalse(reader.saysSecondHand("Apple iPhone 17 Pro Max 256 Go Argent"))
        for title in ["iPhone 17 reconditionné", "iPhone 17 Refurbished", "iPhone 17 d'occasion", "iPhone 17 comme neuf", "iPhone 17 reacondicionado"] {
            XCTAssertTrue(reader.saysSecondHand(title), title)
        }
        XCTAssertFalse(reader.asksSecondHand)
        XCTAssertTrue(try self.reader("iphone 17 pro max reconditionné").asksSecondHand)

        // The page of a second-hand listing may say so or not: it stays second-hand.
        let choice = try XCTUnwrap(reader.choose(from: page, wanted: .secondHand))
        XCTAssertNotNil(reader.confirm(choice, with: ProductPage(title: "Apple iPhone 17 Pro Max 256 Go Argent", cents: 108_900), wanted: .secondHand))
        XCTAssertNil(reader.confirm(choice, with: ProductPage(title: "Apple iPhone 17 Pro Max 512 Go Argent", cents: 108_900), wanted: .secondHand))
    }

    /// A store's search page lists products: no price read there is the price of one.
    func testTheSearchOfAStoreIsKnownFromTheAddress() throws {
        func merchant(_ id: String) throws -> Merchant { try XCTUnwrap(Merchants.merchant(id)) }
        func url(_ text: String) throws -> URL { try XCTUnwrap(URL(string: text)) }
        // Every store's own search address is its search.
        for store in Merchants.all {
            let search = try XCTUnwrap(store.searchURL(for: "apple airpods 4"))
            XCTAssertTrue(store.isSearch(search), store.id)
        }
        let boulanger = try merchant("boulanger")
        XCTAssertTrue(boulanger.isSearch(try url("https://www.boulanger.com/resultats?tr=apple+airpods+4&page=2")))
        XCTAssertFalse(boulanger.isSearch(try url("https://www.boulanger.com/ref/1213456")))
        XCTAssertFalse(boulanger.isSearch(try url("https://www.boulanger.com/")))
        let ldlc = try merchant("ldlc")
        XCTAssertTrue(ldlc.isSearch(try url("https://www.ldlc.com/recherche/iphone%2017/page2/")))
        XCTAssertFalse(ldlc.isSearch(try url("https://www.ldlc.com/fiche/PB00702830.html")))
        XCTAssertFalse(ldlc.isSearch(try url("https://www.ldlc.com/recherche/")))
        let amazon = try merchant("amazon")
        XCTAssertTrue(amazon.isSearch(try url("https://www.amazon.fr/s?k=airpods")))
        XCTAssertFalse(amazon.isSearch(try url("https://www.amazon.fr/samsung-galaxy/dp/B0")))
        XCTAssertFalse(amazon.isSearch(try url("https://www.fnac.com/s?k=airpods")))
    }

    /// Boulanger's results for "apple airpods 4" on 28 November 2026: the cheapest of
    /// the list was a refurbished pair. It is no price of the new list.
    func testARefurbishedListingIsNotThePriceOfTheNewOne() throws {
        let reader = try reader("apple airpods 4")
        let refurbished = "Ecouteurs APPLE AirPods 4 - Sans fil, autonomie 30h Reconditionné"
        XCTAssertTrue(reader.saysSecondHand(refurbished))
        XCTAssertFalse(reader.saysSecondHand("Ecouteurs APPLE AirPods 4 - Sans fil, autonomie 30h"))
        let page = [listing(refurbished, 99.99), listing("Ecouteurs APPLE AirPods 4 - Sans fil, autonomie 30h", 129)]
        XCTAssertEqual(reader.choose(from: page)?.listing.cents, 12_900)
        XCTAssertEqual(reader.choose(from: page, wanted: .secondHand)?.listing.cents, 9_999)
        XCTAssertNil(reader.choose(from: [page[0]]))
    }

    // MARK: - Every product of the catalog, and what is sold around it

    /// For each product of the catalog: listings of the product itself, as stores write
    /// them, are kept; listings of what is sold for it or with it are not.
    func testEveryProductIsToldFromWhatIsSoldAroundIt() throws {
        let engine = try Engine()
        // What stores sell around a product, whatever the product.
        let around: [(String) -> String] = [
            { "Coque pour \($0) transparente" }, { "Coque \($0) silicone" }, { "Housse de protection \($0)" },
            { "Verre trempé \($0)" }, { "Chargeur rapide \($0)" }, { "Câble USB-C compatible \($0)" },
            { "Batterie de remplacement \($0)" }, { "Support mural \($0)" }, { "Pièce détachée \($0)" },
            { "Extension de garantie 2 ans \($0)" }, { "\($0) + Coque offerte" }, { "Pack \($0) + accessoires" },
            { "Sticker skin \($0)" }, { "Notice et guide \($0) livre" }, { "Poster officiel \($0)" },
        ]
        // What is sold for a thing other things are made for: named before or after it.
        let hosted: [(String) -> String] = [
            { "Jeu vidéo \($0) Hogwarts Legacy Standard" }, { "Hogwarts Legacy \($0)" },
            { "Jeu \($0) Forza Horizon 5" }, { "Manette sans fil \($0)" }, { "\($0) - manette supplémentaire" },
            { "Casque gaming pour \($0)" }, { "Disque dur externe \($0) 2 To" }, { "Abonnement 12 mois \($0)" },
            { "Volant de course \($0)" }, { "Station de charge \($0)" }, { "EA Sports FC 26 \($0)" },
            { "\($0) - Télécommande de remplacement" }, { "\($0) : écran de rechange" }, { "\($0) coque de protection" },
            { "Dalle LCD \($0)" }, { "Clavier AZERTY \($0)" },
        ]
        // A console is sold with its games: their names come after its own.
        let played: [(String) -> String] = [
            { "\($0) Hogwarts Legacy Standard" }, { "\($0) Forza Horizon 5 Edition Standard" }, { "\($0) - Jeu Astro Bot" },
        ]
        var kept = 0, wanted = 0, wrong: [String] = [], missed: [String] = []
        for product in engine.products {
            let reading = engine.read(product.fullName)
            guard reading.product?.id == product.id else { continue }
            let reader = ListingReader(
                engine: engine, understanding: reading.understanding, product: product,
                storage: product.storages.first, colour: nil
            )
            func chosen(_ title: String) -> Bool {
                reader.choose(from: [PrixioCore.Listing(title: title, cents: 10_000, url: nil)]) != nil
            }
            let kind = engine.lexicon.types[product.type]?["fr"] ?? ""
            let storage = product.storages.first.map { " \($0)" } ?? ""
            // The product itself, as stores write it.
            let own = [
                product.fullName + storage,
                "\(kind.capitalized) \(product.fullName)\(storage)",
                "\(product.brand.uppercased()) \(kind.capitalized) \(product.name)\(storage)",
                "\(product.fullName)\(storage) - Neuf",
                "Nouveau \(product.fullName)\(storage)",
            ]
            for title in own {
                wanted += 1
                if chosen(title) { kept += 1 } else { missed.append(title) }
            }
            // What is sold around it, unless the product is itself one of those things.
            let rider = ["case", "charger", "controller", "game", "powerbank", "storage", "stylus", "tracker", "keyboard"].contains(product.type)
            let host = ListingReader.hosts.contains(product.category) && !rider
            let console = ["console", "handheld"].contains(product.type)
            for make in around + (host ? hosted : []) + (console ? played : []) where !rider {
                let title = make(product.fullName)
                if chosen(title) { wrong.append(title) }
            }
        }
        print("AUDIT kept \(kept)/\(wanted) own listings; \(wrong.count) wrong; \(missed.count) missed")
        for title in wrong.prefix(60) { print("AUDIT WRONG  \(title)") }
        for title in missed.prefix(60) { print("AUDIT MISSED \(title)") }
        XCTAssertEqual(wrong, [], "something else was read as the product")
        XCTAssertGreaterThanOrEqual(Double(kept) / Double(wanted), 0.95, "the product itself must be kept")
    }

    /// Carrefour's listing for "Xbox Series X 1 To" on 28 November 2026 was a game for
    /// the console, at 26,40 €: the words before the name say what is sold.
    func testAGameForAConsoleIsNotTheConsole() throws {
        let reader = try reader("Microsoft Xbox Series X 1 To")
        let game = "MICROSOFT Jeu Vidéo Xbox Series X Microsoft Hogwarts Legacy Standard"
        XCTAssertNil(reader.choose(from: [listing(game, 26.40)]))
        for title in [
            "Hogwarts Legacy - Xbox Series X", "Xbox Series X Hogwarts Legacy Standard", "Jeu Xbox Series X Forza Horizon 5",
            "EA Sports FC 26 Xbox Series X", "Manette Xbox Series X sans fil", "Xbox Series X + Forza Horizon 5",
            "Abonnement Game Pass Ultimate 3 mois Xbox Series X", "Disque dur Seagate 2 To pour Xbox Series X",
        ] {
            XCTAssertNil(reader.choose(from: [listing(title, 49.99)]), title)
        }
        for title in [
            "Console Microsoft Xbox Series X 1 To Noir", "Xbox Series X 1 To", "MICROSOFT Console Xbox Series X - 1To",
            "Console de jeux Xbox Series X 1 To Noir Carbone", "Microsoft Xbox Series X 1TB Console",
            "Console Xbox Series X Edition Standard 1 To",
        ] {
            XCTAssertNotNil(reader.choose(from: [listing(title, 549.99)]), title)
        }
        // Its page says the same: a game is not confirmed as the console.
        let console = try XCTUnwrap(reader.choose(from: [listing("Xbox Series X 1 To", 549.99)]))
        XCTAssertNil(reader.confirm(console, with: ProductPage(title: game, cents: 54_999)))
    }

    /// Seven stores, one at 26,40 € among consoles around 500 €: that one is doubted.
    func testAPriceFarFromTheOthersIsDoubted() {
        XCTAssertEqual(
            PriceCheck.doubtful([2_640, 49_999, 54_999, 52_990, 79_995, 51_900, 54_900]),
            [true, false, false, false, false, false, false]
        )
        XCTAssertEqual(PriceCheck.doubtful([49_999, 54_999, 129_900]), [false, false, true])
        XCTAssertEqual(PriceCheck.doubtful([49_999, 54_999, 59_900]), [false, false, false])
        // Two prices: the lower one, when the other is far above; one alone is not doubted.
        XCTAssertEqual(PriceCheck.doubtful([2_640, 54_999]), [true, false])
        XCTAssertEqual(PriceCheck.doubtful([44_999, 54_999]), [false, false])
        XCTAssertEqual(PriceCheck.doubtful([2_640]), [false])
        XCTAssertEqual(PriceCheck.doubtful([]), [])
    }
}

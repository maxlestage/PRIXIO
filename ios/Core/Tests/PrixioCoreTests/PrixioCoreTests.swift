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
        XCTAssertEqual(unknown, ["amazon", "cdiscount", "rakuten", "carrefour", "leclerc", "auchan"])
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
}

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// What the PRIXIO server read in a store for a request.
public struct ServerAnswer: Sendable {
    /// Whether listings were read ("ok"), or why not ("empty", "refused", "error", "busy").
    public let status: String
    /// When the server read the store's page.
    public let read: Date
    public let listings: [Listing]
}

/// The PRIXIO server (written in Rust, with the website): it reads the search page of
/// the stores that answer it, and the app keeps, with its models, the listing that is
/// the product asked. It fills in for the stores the phone could not read.
public struct ServerPrices: Sendable {
    public static let site = "https://prixio-99b2e6292fa0.herokuapp.com"

    public init() {}

    /// `…/api/prices?q=iphone%2017&stores=ldlc,leclerc&pages=3`: the first pages of each
    /// store's results.
    static func url(query: String, stores: [String], pages: Int = 3) -> URL? {
        guard !stores.isEmpty, var parts = URLComponents(string: site + "/api/prices") else { return nil }
        parts.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "stores", value: stores.joined(separator: ",")),
            URLQueryItem(name: "pages", value: String(pages)),
        ]
        // A "+" is a space to the server: written as what it is.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return parts.url
    }

    /// What the server answers, by store:
    /// `{"stores":[{"id":"ldlc","status":"ok","age":12,"url":…,"items":[{"t":…,"p":…,"u":…}]}]}`.
    static func answers(json: Data, now: Date = Date()) -> [String: ServerAnswer] {
        guard let answer = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
              let stores = answer["stores"] as? [[String: Any]]
        else { return [:] }
        var answers: [String: ServerAnswer] = [:]
        for store in stores {
            guard let id = store["id"] as? String, let status = store["status"] as? String else { continue }
            let age = (store["age"] as? NSNumber)?.doubleValue ?? 0
            let base = (store["url"] as? String).flatMap { URL(string: $0) }
            let items = (try? JSONSerialization.data(withJSONObject: ["items": store["items"] ?? []])) ?? Data()
            answers[id] = ServerAnswer(
                status: status, read: now.addingTimeInterval(-age),
                listings: ListingReader.listings(json: String(decoding: items, as: UTF8.self), base: base)
            )
        }
        return answers
    }

    /// Asks the server what `stores` list for `query`. Empty when it does not answer:
    /// the phone's own reading stands alone then.
    public func read(query: String, stores: [String]) async -> [String: ServerAnswer] {
        guard let url = Self.url(query: query, stores: Array(stores.prefix(12))) else { return [:] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 40
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200
        else { return [:] }
        return Self.answers(json: data)
    }

    /// What the server answers about the page of a product:
    /// `{"status":"ok","product":{"title":…,"price":…,"available":…,"shipping":…,"seller":…}}`.
    static func product(json: Data) -> ProductPage? {
        guard let answer = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
              let product = answer["product"] as? [String: Any],
              let euros = (product["price"] as? NSNumber)?.doubleValue, euros > 0, euros < 100_000
        else { return nil }
        return ProductPage(
            title: product["title"] as? String ?? "",
            cents: Int((euros * 100).rounded()),
            available: product["available"] as? Bool,
            shippingCents: (product["shipping"] as? NSNumber).map { Int(($0.doubleValue * 100).rounded()) },
            seller: product["seller"] as? String ?? ""
        )
    }

    /// Asks the server to read the page of a product in one of the stores. `nil` when
    /// the store does not let the server read it, or when the page declares no price.
    public func product(at page: URL) async -> ProductPage? {
        guard var parts = URLComponents(string: Self.site + "/api/product") else { return nil }
        parts.queryItems = [URLQueryItem(name: "url", value: page.absoluteString)]
        parts.percentEncodedQuery = parts.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
            .replacingOccurrences(of: "&", with: "%26")
        guard let url = parts.url else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        return Self.product(json: data)
    }
}

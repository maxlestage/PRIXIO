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

    /// `…/api/prices?q=iphone%2017&stores=ldlc,leclerc`.
    static func url(query: String, stores: [String]) -> URL? {
        guard !stores.isEmpty, var parts = URLComponents(string: site + "/api/prices") else { return nil }
        parts.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "stores", value: stores.joined(separator: ",")),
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
}

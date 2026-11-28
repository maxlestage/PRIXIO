import Observation
import PrixioCore
import SwiftUI

/// A search worth coming back to: followed, or with prices noted.
struct SavedSearch: Codable, Hashable, Identifiable {
    /// What is sent to the stores, normalized: "iphone 17 pro max 256 go".
    let key: String
    let title: String
    /// What is searched in the stores.
    let query: String
    let productID: String?
    let category: String?
    /// The variant chosen: "256 Go", "65 pouces", a colour key.
    var storage: String?
    var size: String?
    var colour: String?
    /// Whether it is the search of refurbished and used products.
    var secondHand: Bool?

    var id: String { key }
}

/// A price seen in a store and written down by the person: PRIXIO invents none.
struct PriceNote: Codable, Hashable, Identifiable {
    var id = UUID()
    let key: String
    let merchantID: String
    let cents: Int
    let shippingCents: Int
    let date: Date
    /// The product page the price was read on, to read it again later.
    var pageURL: URL?
    /// The last time that page still said this price.
    var checked: Date?

    /// When the price was last seen to be true.
    var seen: Date { checked ?? date }
    var total: Int { cents + shippingCents }
    var euros: Double { Double(total) / 100 }
}

/// What the person keeps, on the phone only.
@MainActor
@Observable
final class Store {
    private struct Saved: Codable {
        var searches: [String: SavedSearch] = [:]
        var favorites: [String] = []
        var notes: [PriceNote] = []
        var targets: [String: Int] = [:]
        var recents: [String] = []
    }

    private var saved: Saved {
        didSet { save() }
    }

    /// Plays the boot screen again (from the settings).
    var replayBoot = false

    private static let file = "prixio.store"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.file),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            self.saved = saved
        } else {
            saved = Saved()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: Self.file)
        }
    }

    // MARK: - Favorites

    var favorites: [SavedSearch] {
        saved.favorites.compactMap { saved.searches[$0] }
    }

    func isFavorite(_ key: String) -> Bool {
        saved.favorites.contains(key)
    }

    func toggleFavorite(_ search: SavedSearch) {
        if let index = saved.favorites.firstIndex(of: search.key) {
            saved.favorites.remove(at: index)
        } else {
            saved.searches[search.key] = search
            saved.favorites.insert(search.key, at: 0)
        }
    }

    func removeFavorites(at offsets: IndexSet) {
        saved.favorites.remove(atOffsets: offsets)
    }

    func moveFavorites(from offsets: IndexSet, to destination: Int) {
        saved.favorites.move(fromOffsets: offsets, toOffset: destination)
    }

    // MARK: - Prices noted

    /// The prices noted for a search, oldest first.
    func notes(for key: String) -> [PriceNote] {
        saved.notes.filter { $0.key == key }.sorted { $0.date < $1.date }
    }

    /// The last price noted in each store for a search, cheapest total first. A price
    /// last seen more than six months ago is history: it is compared to nothing.
    func latest(for key: String) -> [PriceNote] {
        let sixMonthsAgo = Date.now.addingTimeInterval(-Double(Prefs.oldest) * 86400)
        var last: [String: PriceNote] = [:]
        for note in notes(for: key) {
            last[note.merchantID] = note
        }
        return last.values.filter { $0.seen >= sixMonthsAgo }.sorted { ($0.total, $0.merchantID) < ($1.total, $1.merchantID) }
    }

    func best(for key: String) -> PriceNote? {
        latest(for: key).first
    }

    func note(_ search: SavedSearch, merchant: Merchant, cents: Int, shippingCents: Int, pageURL: URL? = nil) {
        saved.searches[search.key] = search
        saved.notes.append(PriceNote(
            key: search.key, merchantID: merchant.id, cents: cents,
            shippingCents: shippingCents, date: .now, pageURL: pageURL
        ))
    }

    /// The last price of each store that was read on a product page, least recently
    /// seen first: for one search, or for all of them.
    func pages(for key: String? = nil) -> [PriceNote] {
        var last: [String: PriceNote] = [:]
        for note in saved.notes.sorted(by: { $0.date < $1.date }) where key == nil || note.key == key {
            last["\(note.key)|\(note.merchantID)"] = note
        }
        return last.values.filter { $0.pageURL != nil }.sorted { ($0.seen, $0.id.uuidString) < ($1.seen, $1.id.uuidString) }
    }

    /// A price read on a store's page for a search that is followed: the same price as
    /// last time is still true today, another one is a new price in the history.
    func saw(_ search: SavedSearch, merchant: Merchant, cents: Int, pageURL: URL?) {
        if let last = notes(for: search.key).last(where: { $0.merchantID == merchant.id }), last.cents == cents,
           let index = saved.notes.firstIndex(where: { $0.id == last.id }) {
            saved.notes[index].checked = .now
            saved.notes[index].pageURL = pageURL ?? last.pageURL
        } else {
            note(search, merchant: merchant, cents: cents, shippingCents: 0, pageURL: pageURL)
        }
    }

    /// The page of `note` was read again: the same price is still true today, another
    /// one is a new price in the history.
    func refreshed(_ note: PriceNote, cents: Int) {
        if cents == note.cents {
            guard let index = saved.notes.firstIndex(where: { $0.id == note.id }) else { return }
            saved.notes[index].checked = .now
        } else {
            saved.notes.append(PriceNote(
                key: note.key, merchantID: note.merchantID, cents: cents,
                shippingCents: note.shippingCents, date: .now, pageURL: note.pageURL
            ))
        }
    }

    func removeNotes(for key: String, merchantID: String) {
        saved.notes.removeAll { $0.key == key && $0.merchantID == merchantID }
    }

    /// The searches with at least one price, most recently noted first.
    var priced: [SavedSearch] {
        var last: [String: Date] = [:]
        for note in saved.notes {
            last[note.key] = max(last[note.key] ?? .distantPast, note.seen)
        }
        return last.sorted { $0.value > $1.value }.compactMap { saved.searches[$0.key] }
    }

    // MARK: - Alerts

    func target(for key: String) -> Int? {
        saved.targets[key]
    }

    func setTarget(_ cents: Int?, for search: SavedSearch) {
        saved.searches[search.key] = search
        saved.targets[search.key] = cents
    }

    /// Whether the best price noted is at or under the target.
    func reached(_ key: String) -> Bool {
        guard let target = target(for: key), let best = best(for: key) else { return false }
        return best.total <= target
    }

    // MARK: - Recent searches

    var recents: [String] { saved.recents }

    func remember(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        var recents = saved.recents.filter { $0.caseInsensitiveCompare(text) != .orderedSame }
        recents.insert(text, at: 0)
        saved.recents = Array(recents.prefix(8))
    }

    func clearRecents() {
        saved.recents = []
    }

    /// Forgets everything the person kept.
    func erase() {
        saved = Saved()
    }
}

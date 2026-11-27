import Foundation
import Observation

/// What the person follows, kept on the device.
@MainActor
@Observable
final class AppModel {
    /// The products followed, by id, most recent first.
    var favorites: [String] {
        didSet { UserDefaults.standard.set(favorites, forKey: "favorites") }
    }

    /// The price alert of each followed product, in cents.
    var targets: [String: Int] {
        didSet { UserDefaults.standard.set(targets, forKey: "targets") }
    }

    init() {
        let defaults = UserDefaults.standard
        favorites = defaults.stringArray(forKey: "favorites") ?? ["headphones"]
        targets = (defaults.dictionary(forKey: "targets") as? [String: Int]) ?? ["headphones": 18_000]
    }

    func isFavorite(_ product: Product) -> Bool {
        favorites.contains(product.id)
    }

    func toggle(_ product: Product) {
        if let index = favorites.firstIndex(of: product.id) {
            favorites.remove(at: index)
        } else {
            favorites.insert(product.id, at: 0)
            if targets[product.id] == nil {
                targets[product.id] = product.suggestedTarget
            }
        }
    }

    func target(for product: Product) -> Int {
        targets[product.id] ?? product.suggestedTarget
    }

    func setTarget(_ cents: Int, for product: Product) {
        targets[product.id] = cents
    }

    var followed: [Product] {
        favorites.compactMap(Catalog.product)
    }
}

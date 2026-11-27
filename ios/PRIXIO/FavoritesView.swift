import SwiftUI

/// The products followed, with their alert.
struct FavoritesView: View {
    @Environment(AppModel.self) private var model
    private let t = Strings.current

    var body: some View {
        NavigationStack {
            Group {
                if model.followed.isEmpty {
                    ContentUnavailableView(
                        t.emptyFavorites,
                        systemImage: "heart",
                        description: Text(verbatim: t.emptyFavoritesHint)
                    )
                } else {
                    List {
                        ForEach(model.followed) { product in
                            NavigationLink(value: product) {
                                FavoriteRow(product: product, target: model.target(for: product))
                            }
                        }
                        .onDelete { offsets in
                            withAnimation { model.favorites.remove(atOffsets: offsets) }
                        }
                        .onMove { from, to in
                            model.favorites.move(fromOffsets: from, toOffset: to)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .toolbar { EditButton() }
                }
            }
            .background(Theme.background)
            .navigationTitle(t.favoritesTitle)
            .navigationDestination(for: Product.self) { ProductView(product: $0) }
        }
    }
}

private struct FavoriteRow: View {
    let product: Product
    let target: Int
    private let t = Strings.current

    var body: some View {
        let reached = product.bestTotal <= target
        VStack(alignment: .leading, spacing: 8) {
            ProductRow(product: product)
            HStack(spacing: 6) {
                Image(systemName: reached ? "bell.badge.fill" : "bell")
                    .foregroundStyle(reached ? Theme.mint : Color.secondary)
                    .symbolEffect(.pulse, isActive: reached)
                Text(verbatim: "\(t.target) : \(target.eurosShort)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(reached ? Theme.mint : Color.secondary)
            }
        }
    }
}

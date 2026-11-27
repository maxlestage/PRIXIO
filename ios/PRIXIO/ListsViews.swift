import PrixioCore
import SwiftUI

/// A saved search in a list: its title, the best price noted, where and when.
private struct SavedRow: View {
    let search: SavedSearch
    @Environment(Store.self) private var store
    private let t = Strings.current

    var body: some View {
        let latest = store.latest(for: search.key)
        let best = latest.first
        let reached = store.reached(search.key)
        HStack(spacing: 14) {
            SymbolTile(symbol: Department.of(search.category)?.symbol ?? "magnifyingglass")
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: search.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                if let best, let merchant = Merchants.merchant(best.merchantID) {
                    Text(verbatim: "\(merchant.name) · \(best.seen.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(verbatim: t.noPriceYet)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let target = store.target(for: search.key) {
                    Label {
                        Text(verbatim: "\(t.target) : \(target.eurosShort)")
                    } icon: {
                        Image(systemName: reached ? "bell.badge.fill" : "bell")
                            .symbolEffect(.pulse, isActive: reached)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(reached ? Theme.mint : Color.secondary)
                }
            }
            Spacer(minLength: 6)
            if let best {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(verbatim: best.total.euros)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(reached ? Theme.mint : Color.primary)
                    if latest.count > 1 {
                        Text(verbatim: String(format: t.storesCompared, latest.count))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// The prices the person noted, most recent first.
struct PricesView: View {
    let engine: Engine
    @Environment(Store.self) private var store
    @Environment(PriceRefresher.self) private var refresher
    private let t = Strings.current

    var body: some View {
        NavigationStack {
            Group {
                if store.priced.isEmpty {
                    ContentUnavailableView {
                        Label(t.emptyPrices, systemImage: "chart.xyaxis.line")
                    } description: {
                        Text(verbatim: t.emptyPricesHint)
                    }
                } else {
                    List {
                        Section {
                            ForEach(store.priced) { search in
                                NavigationLink(value: Query(search)) { SavedRow(search: search) }
                            }
                        } footer: {
                            NotedPricesNote().padding(.top, 8)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .refreshable { await refresher.refresh(store.pages(), into: store) }
                }
            }
            .background(Theme.background)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if refresher.running {
                        ProgressView()
                    } else if !store.pages().isEmpty {
                        Button {
                            Task { await refresher.refresh(store.pages(), into: store) }
                        } label: {
                            Label(t.refresh, systemImage: "arrow.clockwise")
                        }
                    }
                }
            }
            .navigationTitle(t.pricesTitle)
            .navigationDestination(for: Query.self) { ResultView(engine: engine, query: $0) }
        }
    }
}

/// The searches followed, with their alert.
struct FavoritesView: View {
    let engine: Engine
    @Environment(Store.self) private var store
    private let t = Strings.current

    var body: some View {
        NavigationStack {
            Group {
                if store.favorites.isEmpty {
                    ContentUnavailableView {
                        Label(t.emptyFavorites, systemImage: "heart")
                    } description: {
                        Text(verbatim: t.emptyFavoritesHint)
                    }
                } else {
                    List {
                        ForEach(store.favorites) { search in
                            NavigationLink(value: Query(search)) { SavedRow(search: search) }
                        }
                        .onDelete { offsets in
                            withAnimation { store.removeFavorites(at: offsets) }
                        }
                        .onMove { from, to in
                            store.moveFavorites(from: from, to: to)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .toolbar { EditButton() }
                }
            }
            .background(Theme.background)
            .navigationTitle(t.favoritesTitle)
            .navigationDestination(for: Query.self) { ResultView(engine: engine, query: $0) }
        }
    }
}

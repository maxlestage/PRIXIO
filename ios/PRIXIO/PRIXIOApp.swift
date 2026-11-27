import SwiftUI

@main
struct PRIXIOApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(Theme.accent)
                .preferredColorScheme(.dark)
        }
    }
}

/// The four tabs of the app: search, prices, favorites, deals.
struct RootView: View {
    @Environment(AppModel.self) private var model
    private let t = Strings.current

    var body: some View {
        TabView {
            SearchView()
                .tabItem { Label(t.tabSearch, systemImage: "magnifyingglass") }
            PricesView()
                .tabItem { Label(t.tabPrices, systemImage: "chart.xyaxis.line") }
            FavoritesView()
                .tabItem { Label(t.tabFavorites, systemImage: "heart") }
                .badge(model.favorites.count)
            DealsView()
                .tabItem { Label(t.tabDeals, systemImage: "bolt") }
        }
    }
}

enum Theme {
    static let accent = Color(red: 79 / 255, green: 124 / 255, blue: 1)
    static let violet = Color(red: 139 / 255, green: 92 / 255, blue: 246 / 255)
    static let mint = Color(red: 46 / 255, green: 230 / 255, blue: 166 / 255)
    static let coral = Color(red: 1, green: 93 / 255, blue: 115 / 255)
    static let amber = Color(red: 1, green: 176 / 255, blue: 32 / 255)
    static let background = Color(red: 7 / 255, green: 8 / 255, blue: 15 / 255)
    static let card = Color.white.opacity(0.05)
    static let line = Color.white.opacity(0.09)
    static let gradient = LinearGradient(
        colors: [accent, violet],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension View {
    /// A rounded card, as on the website.
    func card(highlight: Color? = nil) -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(highlight.map { $0.opacity(0.1) } ?? Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(highlight.map { $0.opacity(0.5) } ?? Theme.line)
            )
    }
}

extension Int {
    /// Cents as euros, the way the device's language writes them.
    var euros: String {
        (Double(self) / 100).formatted(.currency(code: "EUR"))
    }

    /// Without the cents when there are none.
    var eurosShort: String {
        guard self % 100 == 0 else { return euros }
        return (Double(self) / 100).formatted(.currency(code: "EUR").precision(.fractionLength(0)))
    }
}

import PrixioCore
import SwiftUI

@main
struct PRIXIOApp: App {
    @State private var store = Store()
    @State private var refresher = PriceRefresher()
    @State private var scanner = PriceScanner()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(refresher)
                .environment(scanner)
                .tint(Theme.accent)
                .preferredColorScheme(.dark)
        }
    }
}

/// The boot screen, then the four tabs of the app.
struct RootView: View {
    @Environment(Store.self) private var store
    @State private var engine: Engine?
    @State private var booting = true
    private let t = Strings.current

    var body: some View {
        ZStack {
            if let engine {
                TabView {
                    SearchView(engine: engine)
                        .tabItem { Label(t.tabSearch, systemImage: "magnifyingglass") }
                    PricesView(engine: engine)
                        .tabItem { Label(t.tabPrices, systemImage: "chart.xyaxis.line") }
                    FavoritesView(engine: engine)
                        .tabItem { Label(t.tabFavorites, systemImage: "heart") }
                        .badge(store.favorites.count)
                    SettingsView(engine: engine)
                        .tabItem { Label(t.tabSettings, systemImage: "gearshape") }
                }
            }
            if booting || store.replayBoot {
                BootView(loaded: engine) { loaded in
                    engine = loaded
                    withAnimation(.easeInOut(duration: 0.45)) {
                        booting = false
                        store.replayBoot = false
                    }
                }
                .transition(.opacity)
                .zIndex(1)
            }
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

    /// A tap felt in the hand when `trigger` changes, unless vibrations are turned off.
    func haptic<T: Equatable>(_ trigger: T, _ feedback: SensoryFeedback = .selection) -> some View {
        modifier(Haptic(trigger: trigger, feedback: feedback))
    }
}

private struct Haptic<T: Equatable>: ViewModifier {
    let trigger: T
    let feedback: SensoryFeedback
    @AppStorage(Prefs.haptics) private var enabled = true

    func body(content: Content) -> some View {
        content.sensoryFeedback(trigger: trigger) { _, _ in enabled ? feedback : nil }
    }
}

/// The names of the settings kept on the phone.
enum Prefs {
    static let haptics = "haptics"
    static let bootAnimation = "bootAnimation"
    static let openInApp = "openInApp"
    static let includeUsed = "includeUsed"
    static let askPrice = "askPrice"
    static let hiddenMerchants = "hiddenMerchants"
    static let openPrices = "openPrices"
    /// How old a price seen in a store may be, in days: 0 for any age.
    static let maxAge = "maxAge"
    static let autoRefresh = "autoRefresh"
    /// Whether the prices are read on the stores' pages.
    static let livePrices = "livePrices"
    /// Whether the PRIXIO server is asked for the stores the phone could not read.
    static let serverPrices = "serverPrices"

    /// No price older than six months is shown, anywhere.
    static let oldest = 180
    static let ages = [30, 90, oldest]

    /// The age chosen, never more than six months.
    static func age(_ days: Int) -> Int {
        days > 0 && days <= oldest ? days : oldest
    }

    static var maxAgeDays: Int {
        age(UserDefaults.standard.object(forKey: maxAge) as? Int ?? 90)
    }

    /// "3 mois".
    static func ageLabel(_ days: Int) -> String {
        let t = Strings.current
        switch age(days) {
        case 30: return t.age30
        case 90: return t.age90
        default: return t.age180
        }
    }

    /// The stores turned off, from their saved list ("ebay,auchan").
    static func hidden(_ saved: String) -> Set<String> {
        Set(saved.split(separator: ",").map(String.init))
    }
}

extension Int {
    /// Cents as euros, the way the phone's language writes them.
    var euros: String {
        (Double(self) / 100).formatted(.currency(code: "EUR"))
    }

    /// Without the cents when there are none.
    var eurosShort: String {
        guard self % 100 == 0 else { return euros }
        return (Double(self) / 100).formatted(.currency(code: "EUR").precision(.fractionLength(0)))
    }
}

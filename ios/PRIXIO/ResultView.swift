import Charts
import PrixioCore
import SwiftUI

/// The page of a search: what PRIXIO understood, the real stores that sell it (each
/// opened on the request), and the prices the person noted there, compared.
struct ResultView: View {
    let engine: Engine
    let query: Query

    @Environment(Store.self) private var store
    @Environment(PriceRefresher.self) private var refresher
    @Environment(PriceScanner.self) private var scanner
    @Environment(\.openURL) private var openURL
    @AppStorage(Prefs.autoRefresh) private var autoRefresh = true
    @AppStorage(Prefs.livePrices) private var livePrices = true
    @AppStorage(Prefs.serverPrices) private var serverPrices = true
    @AppStorage(Prefs.openInApp) private var openInApp = true
    @AppStorage(Prefs.askPrice) private var askPrice = true
    @AppStorage(Prefs.hiddenMerchants) private var hiddenMerchants = ""
    @State private var storage: String?
    @State private var size: String?
    @State private var colour: String?
    /// The list shown: new products, or refurbished and used ones. Never both.
    @State private var secondHand: Bool
    @State private var visit: Visit?
    @State private var visited: Merchant?
    @State private var notedInStore = false
    @State private var noting: Merchant?
    private let understanding: Understanding
    private let product: Product?
    private let t = Strings.current

    private struct Visit: Identifiable {
        let merchant: Merchant
        let url: URL
        var id: String { merchant.id }
    }

    init(engine: Engine, query: Query) {
        self.engine = engine
        self.query = query
        // The request, read once by the three models and the catalog together.
        let reading = engine.read(query.text)
        let understanding = reading.understanding
        let product = query.productID.flatMap { id in engine.products.first { $0.id == id } } ?? reading.product
        self.understanding = understanding
        self.product = product
        // The variant saved with the search, else the one the request names.
        func same(_ a: String, _ b: String?) -> Bool {
            b.map { Words.normalize(a) == Words.normalize($0) } ?? false
        }
        _storage = State(initialValue: query.storage ?? product?.storages.first { $0 == reading.storage })
        _size = State(initialValue: query.size ?? product?.sizes.first { same($0, understanding.size) })
        _colour = State(initialValue: query.colour ?? product?.colours.first { $0 == reading.colour })
        // The list saved with the search, else the one the request asks for.
        let asked = understanding.condition == .refurbished || understanding.condition == .used
        _secondHand = State(initialValue: query.secondHand ?? asked)
    }

    // MARK: - What is searched

    /// What is sent to the stores: the exact product and its variant, or the request.
    private var searchQuery: String {
        guard let product else { return understanding.searchText }
        var parts = [product.fullName]
        if let storage { parts.append(storage) }
        if let size { parts.append(size) }
        if let colour { parts.append(engine.lexicon.colourName(colour)) }
        return parts.joined(separator: " ")
    }

    /// The two lists are two searches: their prices, history and alert are kept apart.
    private var key: String {
        Words.normalize(searchQuery).joined(separator: " ") + (secondHand ? " reconditionne" : "")
    }

    private var title: String {
        let title = product == nil ? understanding.title : searchQuery
        return secondHand ? "\(title) · \(t.conditionRefurbished)" : title
    }

    private var search: SavedSearch {
        SavedSearch(
            key: key, title: title, query: product?.fullName ?? query.text, productID: product?.id,
            category: product?.category ?? understanding.category,
            storage: storage, size: size, colour: colour, secondHand: secondHand
        )
    }

    /// The stores of the list shown. New: the stores that sell new products. Second
    /// hand: the stores of refurbished and used products first, then those that sell
    /// both, read for what they sell refurbished.
    private var relevant: [Merchant] {
        let all = engine.merchants(
            for: understanding, product: product,
            includeUsed: true, hidden: Prefs.hidden(hiddenMerchants)
        )
        let second = all.filter { $0.kind == .refurbished || $0.kind == .used }
        let first = all.filter { $0.kind != .refurbished && $0.kind != .used }
        return secondHand ? second + first.filter { $0.kind == .general || $0.kind == .specialist } : first
    }

    /// The price shown for a store: the one read on its site a moment ago, else the last
    /// one noted there.
    private struct Shown: Equatable {
        let merchant: Merchant
        let total: Int
        let date: Date
        let live: LivePrice?
        let note: PriceNote?
        /// A price read on a site, far from the prices of the other stores: it may be
        /// the price of something else.
        var doubtful = false
    }

    private func shown(_ merchant: Merchant, _ latest: [PriceNote]) -> Shown? {
        let note = latest.first { $0.merchantID == merchant.id }
        if let live = scanner.price(key, merchant) {
            // The delivery its page declares, else the one noted for the store.
            let shipping = live.shippingCents ?? note?.shippingCents ?? 0
            return Shown(merchant: merchant, total: live.cents + shipping, date: live.date, live: live, note: note)
        }
        return note.map { Shown(merchant: merchant, total: $0.total, date: $0.seen, live: nil, note: $0) }
    }

    /// The stores with a price, cheapest total first.
    private func ranked(_ latest: [PriceNote]) -> [Shown] {
        var stores = relevant
        for note in latest {
            if let merchant = Merchants.merchant(note.merchantID), !stores.contains(merchant) { stores.append(merchant) }
        }
        var prices = stores.compactMap { shown($0, latest) }
        // A second look: a price read far from the others is doubted, and never the best.
        let doubts = PriceCheck.doubtful(prices.map(\.total))
        for index in prices.indices where doubts[index] && prices[index].live != nil {
            prices[index].doubtful = true
        }
        // What is out of stock, or doubted, comes after what can be bought.
        func rank(_ price: Shown) -> Int { price.live?.available == false || price.doubtful ? 1 : 0 }
        return prices.sorted {
            (rank($0), $0.total, $0.merchant.id) < (rank($1), $1.total, $1.merchant.id)
        }
    }

    /// What starts a new reading of the stores.
    private var scanID: String {
        "\(key)|\(hiddenMerchants)|\(livePrices)|\(serverPrices)"
    }

    private func scan(force: Bool = false) async {
        if livePrices {
            await scanner.scan(
                search: search, query: searchQuery, secondHand: secondHand, merchants: relevant,
                engine: engine, understanding: understanding, product: product, storage: storage, colour: colour,
                store: store, askServer: serverPrices, force: force
            )
        }
        guard autoRefresh || force, !Task.isCancelled else { return }
        // The prices noted on a product page, in the stores whose search said nothing.
        let hourAgo = Date.now.addingTimeInterval(force ? 0 : -3600)
        let stale = store.pages(for: key).filter { note in
            note.seen < hourAgo && Merchants.merchant(note.merchantID).map { scanner.price(key, $0) == nil } ?? true
        }
        await refresher.refresh(stale, into: store)
    }

    var body: some View {
        let latest = store.latest(for: key)
        let ranked = self.ranked(latest)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                understood
                if let product { variants(product) }
                category
                // Prices seen in stores are prices of new products.
                if !secondHand {
                    OpenPricesSection(
                        engine: engine, understanding: understanding, product: product,
                        storage: storage, colour: colour
                    )
                }
                if let best = ranked.first { bestCard(best, ranked: ranked) }
                stores(ranked)
                history
                if let best = ranked.first { alert(best.total) }
                NotedPricesNote()
            }
            .padding()
            .animation(.spring(duration: 0.5, bounce: 0.25), value: ranked)
            .animation(.snappy, value: key)
        }
        .background(Theme.background)
        // The prices are read in the stores when the page opens, and again when the
        // variant or the stores change.
        .task(id: scanID) { await scan() }
        .navigationTitle(product?.brand ?? t.results)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.spring) { store.toggleFavorite(search) }
                    if store.isFavorite(key) { keepLivePrices() }
                } label: {
                    Image(systemName: store.isFavorite(key) ? "heart.fill" : "heart")
                        .foregroundStyle(store.isFavorite(key) ? Theme.coral : Color.primary)
                        .symbolEffect(.bounce, value: store.isFavorite(key))
                }
                .accessibilityLabel(t.follow)
                .haptic(store.isFavorite(key), .success)
            }
        }
        .fullScreenCover(item: $visit, onDismiss: {
            // Back from the store: the price seen there can be written down, unless it
            // was noted from the page itself.
            if askPrice, !notedInStore, let merchant = visited { noting = merchant }
            visited = nil
            notedInStore = false
        }) { visit in
            StoreBrowser(merchant: visit.merchant, url: visit.url, refuse: { price in
                // New and second-hand are two lists: a refurbished product is not noted as new.
                guard !secondHand else { return nil }
                let reader = ListingReader(
                    engine: engine, understanding: understanding, product: product, storage: storage, colour: colour
                )
                return reader.saysSecondHand(price.name) ? t.pageSecondHand : nil
            }) { cents, page in
                store.note(search, merchant: visit.merchant, cents: cents, shippingCents: 0, pageURL: page)
                notedInStore = true
            }
        }
        .sheet(item: $noting) { merchant in
            NoteSheet(
                merchant: merchant, title: title,
                previous: latest.first { $0.merchantID == merchant.id }
            ) { cents, shipping in
                store.note(search, merchant: merchant, cents: cents, shippingCents: shipping)
            }
        }
    }

    /// A product followed keeps the prices read as the start of its history.
    private func keepLivePrices() {
        for merchant in relevant {
            if let live = scanner.price(key, merchant) {
                store.saw(search, merchant: merchant, cents: live.cents, pageURL: live.url)
            }
        }
    }

    /// Opens the listing whose price was read, else the store's search.
    private func open(_ merchant: Merchant) {
        let asked = PriceScanner.query(searchQuery, in: merchant, secondHand: secondHand)
        guard let url = scanner.price(key, merchant)?.url ?? merchant.searchURL(for: asked) else { return }
        if openInApp {
            visited = merchant
            visit = Visit(merchant: merchant, url: url)
        } else {
            openURL(url)
        }
    }

    // MARK: - Sections

    /// New, or refurbished and used: two lists, one at a time.
    private var category: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(t.catNew, selection: $secondHand) {
                Text(verbatim: t.catNew).tag(false)
                Text(verbatim: t.catSecond).tag(true)
            }
            .pickerStyle(.segmented)
            if secondHand {
                Text(verbatim: t.catSecondHint)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .haptic(secondHand)
    }

    private var header: some View {
        HStack(spacing: 14) {
            SymbolTile(symbol: product?.symbol ?? Department.of(understanding.category)?.symbol ?? "magnifyingglass", size: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.title3.weight(.bold))
                if let product {
                    Text(verbatim: "\(product.department?.name ?? "") · \(engine.lexicon.typeName(product.type))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(verbatim: t.freeSearch)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder private var understood: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(t.understood, systemImage: "brain")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            UnderstandingChips(
                engine: engine, understanding: understanding, product: product,
                storage: storage, size: size, colour: colour
            )
            if let hint = understanding.intent.hint {
                Text(verbatim: hint)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !understanding.compared.isEmpty {
                ForEach(understanding.compared, id: \.self) { phrase in
                    NavigationLink(value: Query(text: phrase)) {
                        Label(Words.title(Words.normalize(phrase)), systemImage: "arrow.right.circle.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
            if understanding.intent == .alternative, let product {
                ForEach(engine.alternatives(to: product)) { other in
                    NavigationLink(value: Query(text: other.fullName, productID: other.id)) {
                        Label(other.fullName, systemImage: "arrow.triangle.branch")
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
        }
        .card()
    }

    @ViewBuilder private func variants(_ product: Product) -> some View {
        if !(product.storages.isEmpty && product.sizes.isEmpty && product.colours.isEmpty) {
            VStack(alignment: .leading, spacing: 10) {
                Text(verbatim: t.exactVariant)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                picker(product.storages, selection: $storage) { $0 }
                picker(product.sizes, selection: $size) { $0 }
                picker(product.colours, selection: $colour) { engine.lexicon.colourName($0).capitalized }
            }
            .haptic(key)
        }
    }

    @ViewBuilder private func picker(
        _ options: [String], selection: Binding<String?>, name: @escaping (String) -> String
    ) -> some View {
        if !options.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { option in
                        let selected = selection.wrappedValue == option
                        Button {
                            selection.wrappedValue = selected ? nil : option
                        } label: {
                            Text(verbatim: name(option))
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selected ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.card), in: Capsule())
                                .overlay(Capsule().stroke(selected ? Color.clear : Theme.line))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func bestCard(_ best: Shown, ranked: [Shown]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: best.live == nil ? t.lowestTotal : t.liveBest).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: best.total.euros)
                        .font(.system(size: 34, weight: .heavy, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                }
                Spacer()
                Text(verbatim: best.merchant.name)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.mint, in: Capsule())
                    .foregroundStyle(.black)
            }
            if let live = best.live {
                // The listing the price is the price of.
                Text(verbatim: live.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
            }
            if let highest = ranked.last(where: { !$0.doubtful }), highest.total > best.total {
                Label {
                    Text(verbatim: "\(t.saving) : \((highest.total - best.total).euros) · \(String(format: t.liveCount, ranked.count))")
                } icon: {
                    Image(systemName: "arrow.down.circle.fill")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.mint)
            }
            Text(verbatim: seen(best))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card(highlight: Theme.mint)
    }

    /// "Lu sur le site il y a 2 minutes", "Noté le 27 nov. à 21:40".
    private func seen(_ price: Shown) -> String {
        if price.live != nil {
            return String(format: t.liveReadOn, price.date.formatted(.relative(presentation: .named)))
        }
        let day = price.date.formatted(date: .abbreviated, time: .shortened)
        return String(format: price.note?.checked == nil ? t.notedOn : t.checkedOn, day)
    }

    private func stores(_ ranked: [Shown]) -> some View {
        // The stores with a price first, cheapest first, then the others.
        let priced = ranked.map(\.merchant)
        let merchants = priced + relevant.filter { !priced.contains($0) }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(verbatim: t.storesOnline).font(.title3.weight(.bold))
                Spacer()
                Text(verbatim: "\(merchants.count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(verbatim: livePrices ? t.storesHint : t.askPriceFooter)
                .font(.footnote)
                .foregroundStyle(.secondary)
            refreshButton
            VStack(spacing: 8) {
                ForEach(merchants) { merchant in
                    let price = ranked.first { $0.merchant == merchant }
                    MerchantRow(
                        merchant: merchant, state: scanner.state(key, merchant),
                        total: price?.total, date: price?.date, note: price?.note,
                        doubtful: price?.doubtful ?? false,
                        best: price != nil && merchant == ranked.first?.merchant,
                        open: { open(merchant) },
                        edit: { noting = merchant }
                    )
                    .contextMenu {
                        if price?.note != nil {
                            Button(role: .destructive) {
                                withAnimation { store.removeNotes(for: key, merchantID: merchant.id) }
                            } label: {
                                Label(t.removePrice, systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    /// Reads the stores again; while they are read, how far the reading is.
    @ViewBuilder private var refreshButton: some View {
        if let progress = scanner.progress(key) {
            HStack(spacing: 8) {
                ProgressView()
                Text(verbatim: String(format: t.liveReading, min(progress.done + 1, progress.total), progress.total))
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
        } else if refresher.running {
            HStack(spacing: 8) {
                ProgressView()
                Text(verbatim: String(format: t.refreshing, min(refresher.done + 1, refresher.total), refresher.total))
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
        } else if livePrices || !store.pages(for: key).isEmpty {
            Button {
                Task { await scan(force: true) }
            } label: {
                Label(t.refresh, systemImage: "arrow.clockwise")
            }
            .font(.subheadline.weight(.semibold))
        }
    }

    @ViewBuilder private var history: some View {
        let notes = store.notes(for: key)
        if notes.count >= 2 {
            let low = notes.map(\.euros).min() ?? 0
            let high = notes.map(\.euros).max() ?? 1
            let margin = max((high - low) * 0.15, 1)
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: t.historyTitle).font(.title3.weight(.bold))
                Chart(notes) { note in
                    LineMark(x: .value("Date", note.date), y: .value("Price", note.euros))
                        .foregroundStyle(Theme.mint)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    PointMark(x: .value("Date", note.date), y: .value("Price", note.euros))
                        .foregroundStyle(Theme.mint)
                }
                .chartYScale(domain: (low - margin)...(high + margin))
                .frame(height: 170)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
                Text(verbatim: String(format: t.historyCount, notes.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func alert(_ best: Int) -> some View {
        let target = store.target(for: key)
        let reached = target.map { best <= $0 } ?? false
        let step = best < 10_000 ? 100 : 500
        let lower = Double(max(best / 2 / step * step, step))
        let upper = Double((best * 11 / 10 / step + 1) * step)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(t.alertTitle, systemImage: reached ? "bell.badge.fill" : "bell")
                    .font(.title3.weight(.bold))
                    .symbolEffect(.bounce, value: reached)
                Spacer()
                Toggle(t.alertTitle, isOn: Binding(
                    get: { target != nil },
                    set: { on in
                        withAnimation(.spring) {
                            store.setTarget(on ? best * 9 / 10 / step * step : nil, for: search)
                        }
                        if on { keepLivePrices() }
                    }
                ))
                .labelsHidden()
                .tint(Theme.mint)
            }
            if let target {
                HStack {
                    Text(verbatim: t.target).foregroundStyle(.secondary)
                    Spacer()
                    Text(verbatim: target.eurosShort)
                        .font(.title2.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Theme.mint)
                        .contentTransition(.numericText())
                }
                Slider(
                    value: Binding(
                        get: { min(max(Double(target), lower), upper) },
                        set: { store.setTarget(Int($0) / step * step, for: search) }
                    ),
                    in: lower...upper,
                    step: Double(step)
                )
                .tint(Theme.mint)
                Text(verbatim: reached ? t.reached : t.notReached)
                    .font(.subheadline)
                    .foregroundStyle(reached ? Theme.mint : Color.secondary)
            } else {
                Text(verbatim: t.alertOff)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .card(highlight: reached ? Theme.mint : nil)
        .haptic(reached, .success)
    }
}

/// A store: the price read on its site (or noted there), with the listing it is the
/// price of. A tap opens that listing, else the store's search for the request; the
/// price seen there is noted on the right.
private struct MerchantRow: View {
    let merchant: Merchant
    /// What reading the store's page gave, once it was read.
    let state: PriceScanner.State?
    let total: Int?
    let date: Date?
    let note: PriceNote?
    /// Its price is far from the prices of the other stores.
    var doubtful = false
    let best: Bool
    let open: () -> Void
    let edit: () -> Void
    private let t = Strings.current

    private var live: LivePrice? {
        if case .found(let price)? = state { return price }
        return nil
    }

    private var reading: Bool {
        state == .waiting || state == .reading
    }

    /// Under the name: the listing read (and who sells it, when it is not the store),
    /// else why there is no price, else the store.
    private var detail: String {
        if let live {
            let seller = live.seller.trimmingCharacters(in: .whitespaces)
            let own = seller.isEmpty || seller.localizedCaseInsensitiveContains(merchant.name)
                || merchant.name.localizedCaseInsensitiveContains(seller)
            return own ? live.title : "\(live.title) · \(String(format: t.liveSoldBy, seller))"
        }
        if total == nil, state == .refused { return t.liveRefused }
        if total == nil, state == .nothing { return t.liveNothing }
        return "\(merchant.kind.label) · \(merchant.domain)"
    }

    var body: some View {
        HStack(spacing: 10) {
            Button(action: open) {
                HStack(spacing: 12) {
                    MerchantTile(merchant: merchant)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(verbatim: merchant.name).font(.headline)
                            if best {
                                Text(verbatim: t.best)
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.mint, in: Capsule())
                                    .foregroundStyle(.black)
                            }
                        }
                        Text(verbatim: detail)
                            .font(.caption)
                            .foregroundStyle(total == nil && state == .refused ? Theme.amber : Color.secondary)
                            .lineLimit(live == nil ? 1 : 2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 4)
                    if total == nil {
                        if reading {
                            ProgressView().controlSize(.small)
                        } else {
                            // "See the price" where there is room, an arrow elsewhere.
                            ViewThatFits(in: .horizontal) {
                                Label(t.seePrice, systemImage: "arrow.up.right")
                                    .labelStyle(.titleAndIcon)
                                    .font(.caption.weight(.bold))
                                    .lineLimit(1)
                                    .fixedSize()
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(Theme.accent.opacity(0.18), in: Capsule())
                                Image(systemName: "arrow.up.right").font(.footnote.weight(.bold))
                            }
                            .foregroundStyle(Theme.accent)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(t.openStore)

            Button(action: edit) {
                if let total, let date {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(verbatim: total.euros)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(best ? Theme.mint : doubtful ? Color.secondary : Color.primary)
                            .contentTransition(.numericText())
                        if let live {
                            // What the person must know before the price: out of stock,
                            // not quite the variant asked, or a price its page did not confirm.
                            if doubtful {
                                Text(verbatim: t.liveDoubtful)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.coral)
                            } else if live.available == false {
                                Text(verbatim: t.liveUnavailable)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.coral)
                            } else if live.relation != .exact {
                                Text(verbatim: live.relation == .otherColour ? t.relOtherColour : t.relUnspecified)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.amber)
                            } else if doubtful || !live.confirmed {
                                Text(verbatim: t.liveUnconfirmed)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.amber)
                            }
                            if let shipping = live.shippingCents {
                                Text(verbatim: shipping == 0 ? t.shippingFree : String(format: t.liveShipping, shipping.euros))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        } else if let note {
                            Text(verbatim: note.shippingCents == 0 ? t.shippingFree : "\(note.cents.euros) + \(note.shippingCents.euros)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        // When the price was last seen to be true: old ones stand out.
                        Text(verbatim: date.formatted(.relative(presentation: .named)))
                            .font(.caption2)
                            .foregroundStyle(date < Date.now.addingTimeInterval(-7 * 86400) ? Theme.amber : Color.secondary)
                    }
                } else {
                    Label(t.notePrice, systemImage: "plus.circle.fill")
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .foregroundStyle(Theme.mint)
                        .frame(width: 36, height: 44)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t.notePrice)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(best ? Theme.mint.opacity(0.1) : Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(best ? Theme.mint.opacity(0.5) : Theme.line)
        )
    }
}

/// Writes down the price seen in a store, and its shipping.
private struct NoteSheet: View {
    let merchant: Merchant
    let title: String
    let previous: PriceNote?
    let save: (Int, Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var price = ""
    @State private var shipping = ""
    @FocusState private var focused: Bool
    private let t = Strings.current

    /// "1 479,00" or "1479.5" as cents.
    private func cents(_ text: String) -> Int? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: ".")
            .filter { $0.isNumber || $0 == "." }
        guard let value = Double(cleaned), value >= 0, value < 1_000_000 else { return nil }
        return Int((value * 100).rounded())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        MerchantTile(merchant: merchant)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: merchant.name).font(.headline)
                            Text(verbatim: title).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                }
                Section {
                    LabeledContent(t.priceSeen) {
                        TextField("0,00", text: $price)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .focused($focused)
                    }
                    LabeledContent(t.shipping) {
                        TextField("0,00", text: $shipping)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                } footer: {
                    Text(verbatim: t.noteFooter)
                }
            }
            .navigationTitle(t.notePrice)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t.later) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t.save) {
                        if let amount = cents(price), amount > 0 {
                            save(amount, cents(shipping) ?? 0)
                        }
                        dismiss()
                    }
                    .disabled((cents(price) ?? 0) <= 0)
                }
            }
            .onAppear {
                if let previous {
                    price = String(format: "%.2f", Double(previous.cents) / 100)
                    shipping = previous.shippingCents == 0 ? "" : String(format: "%.2f", Double(previous.shippingCents) / 100)
                }
                focused = true
            }
        }
        .presentationDetents([.medium, .large])
    }
}

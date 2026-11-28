import Charts
import PrixioCore
import SwiftUI

extension OpenPrice {
    /// "il y a 3 jours", then "oct. 2025" once the price is more than a month old, and
    /// whether it is older than the person wants (three months, unless set otherwise).
    var when: (text: String, old: Bool) {
        guard let day else { return (date, false) }
        let days = Calendar.current.dateComponents([.day], from: day, to: .now).day ?? 0
        let text = days <= 30
            ? day.formatted(.relative(presentation: .named))
            : day.formatted(.dateTime.month(.abbreviated).year())
        return (text, days > Prefs.maxAgeDays)
    }
}

/// A price seen in a store: the store, the city, when, and the price.
private struct OpenPriceRow: View {
    let price: OpenPrice
    var best = false
    private let t = Strings.current

    var body: some View {
        let age = price.when
        HStack(spacing: 12) {
            Text(verbatim: String(price.store.prefix(1)).uppercased())
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(
                    Color(hue: Double(Words.hash(price.store) % 360) / 360, saturation: 0.55, brightness: 0.72).gradient,
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: price.store).font(.subheadline.weight(.semibold)).lineLimit(1)
                    if price.priceIsDiscounted == true {
                        Text(verbatim: t.openDiscount)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Theme.coral, in: Capsule())
                    }
                }
                Text(verbatim: [price.city, age.text].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(age.old ? Theme.amber : Color.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Text(verbatim: price.cents.euros)
                .font(.headline.monospacedDigit())
                .foregroundStyle(best ? Theme.mint : Color.primary)
        }
    }
}

/// On the page of a search: the real prices people saw in stores, from Open Prices.
///
/// For a product of the catalog, the records are those the models read as that very
/// product, sorted by variant: the variant chosen first, then its other colours, then
/// its other storages, each one said for what it is. For any other search, the records
/// whose name has the words asked.
///
/// Recent prices only, the most recent first: what is older than the age chosen in the
/// settings is said to be old, and shown only when asked. A price seen more than six
/// months ago is never shown.
struct OpenPricesSection: View {
    let engine: Engine
    let understanding: Understanding
    let product: Product?
    /// The variant chosen on the page.
    let storage: String?
    let colour: String?

    @AppStorage(Prefs.openPrices) private var enabled = true
    @AppStorage(Prefs.maxAge) private var maxAge = 90
    @State private var phase = Phase.loading
    @State private var showOld = false
    private let t = Strings.current

    /// A variant recorded and what is shown of its prices.
    private struct Entry: Identifiable {
        let offer: OpenOffer
        let relation: Relation
        let summary: OpenSummary
        var id: String { offer.id }
    }

    /// The prices of a record that are recent enough, or all of them when asked.
    private func shown(_ summary: OpenSummary) -> OpenSummary? {
        showOld ? summary : summary.since(OpenSummary.day(Prefs.age(maxAge)))
    }

    /// The variant chosen first, then the most recently seen, then the cheapest.
    private func entries(_ offers: [OpenOffer]) -> [Entry] {
        let kept: [Entry] = offers.compactMap { offer in
            guard let summary = shown(offer.summary) else { return nil }
            return Entry(offer: offer, relation: offer.relation(toStorage: storage, colour: colour), summary: summary)
        }
        return kept.sorted {
            ($1.relation, $1.summary.newest, $0.summary.lowest) < ($0.relation, $0.summary.newest, $1.summary.lowest)
        }
    }

    /// Nothing recent: said, with the date of the last price, the way to today's price,
    /// and the old prices one tap away.
    private func staleCard(_ newest: OpenPrice?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(verbatim: String(format: t.openNoRecent, Prefs.ageLabel(maxAge), newest?.when.text ?? "—"))
            } icon: {
                Image(systemName: "clock.badge.exclamationmark")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.amber)
            Text(verbatim: t.openFreshHint)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button(t.openShowOld) {
                withAnimation(.snappy) { showOld = true }
            }
            .font(.subheadline.weight(.semibold))
        }
        .card(highlight: Theme.amber)
    }

    /// Shows or hides the prices older than the age chosen.
    private func oldToggle(hidden: Bool) -> some View {
        Button(hidden ? t.openShowOld : t.openHideOld) {
            withAnimation(.snappy) { showOld = hidden }
        }
        .font(.footnote.weight(.semibold))
    }

    private enum Phase {
        case loading
        case failed
        case offers([OpenOffer])
        case matches([OpenMatch], OpenSummary?)
    }

    var body: some View {
        if enabled {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(verbatim: t.openTitle).font(.title3.weight(.bold))
                    Spacer()
                    Chip(text: "Open Prices", symbol: "checkmark.seal.fill", tint: Theme.mint)
                }
                content
            }
            // The variant chosen changes how the records are sorted, not the records.
            .task(id: product?.id ?? understanding.searchText) { await load() }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text(verbatim: t.openLoading).font(.subheadline).foregroundStyle(.secondary)
            }
            .card()
        case .failed:
            HStack {
                Label(t.openFailed, systemImage: "wifi.exclamationmark").font(.subheadline)
                Spacer()
                Button(t.retry) { Task { await load() } }.font(.subheadline.weight(.semibold))
            }
            .card()
        case .offers(let offers):
            offersView(offers)
        case .matches(let matches, let summary):
            matchesView(matches, summary)
        }
    }

    // MARK: - A product of the catalog

    /// "256 Go · Argent", or what the record does not say.
    private func variant(_ storage: String?, _ colour: String?) -> String? {
        let parts = [storage, colour.map { engine.lexicon.colourName($0).capitalized }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    @ViewBuilder private func offersView(_ offers: [OpenOffer]) -> some View {
        let entries = self.entries(offers)
        let exact = entries.filter { $0.relation == .exact }
        if offers.isEmpty {
            Text(verbatim: t.openEmpty)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .card()
        } else if entries.isEmpty {
            staleCard(offers.compactMap(\.summary.history.last).max { $0.date < $1.date })
        } else {
            if let best = exact.first {
                NavigationLink {
                    OpenProductView(product: best.offer.record, loaded: best.offer.summary)
                } label: {
                    headline(best)
                }
                .buttonStyle(.plain)
            } else {
                // Nothing for the variant chosen: said, before the other variants.
                Label {
                    Text(verbatim: String(format: t.openNoVariant, variant(storage, colour) ?? ""))
                } icon: {
                    Image(systemName: "exclamationmark.circle.fill")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.amber)
                .card(highlight: Theme.amber)
            }
            let others = entries.filter { $0.id != exact.first?.id }
            if !others.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: t.openSameModel)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 6)
                    ForEach(others) { entry in
                        NavigationLink {
                            OpenProductView(product: entry.offer.record, loaded: entry.offer.summary)
                        } label: {
                            offerRow(entry)
                        }
                        .buttonStyle(.plain)
                        if entry.id != others.last?.id { Divider().overlay(Theme.line) }
                    }
                }
                .card()
            }
            if showOld {
                oldToggle(hidden: false)
            } else if entries.count < offers.count {
                oldToggle(hidden: true)
            }
        }
    }

    private func headline(_ entry: Entry) -> some View {
        let offer = entry.offer
        let summary = entry.summary
        return VStack(alignment: .leading, spacing: 12) {
            if let best = summary.best {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: t.openBest).font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: best.cents.euros)
                            .font(.system(size: 34, weight: .heavy, design: .rounded).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(verbatim: best.store)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Theme.mint, in: Capsule())
                            .foregroundStyle(.black)
                            .lineLimit(1)
                        Text(verbatim: best.when.text)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(best.when.old ? Theme.amber : Color.secondary)
                    }
                }
            }
            // The variant the price is for, as the record gives it.
            Label(variant(offer.storage, offer.colour) ?? t.relUnspecified, systemImage: "checkmark.seal.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.mint)
            ForEach(summary.recentFirst.prefix(3)) { price in
                OpenPriceRow(price: price, best: price.id == summary.best?.id)
            }
            HStack {
                if summary.latest.count > 1 {
                    Text(verbatim: String(format: t.openRange, summary.lowest.euros, summary.highest.euros))
                }
                Spacer()
                Text(verbatim: storesCount(summary.latest.count))
                Image(systemName: "chevron.right")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
        }
        .card(highlight: Theme.mint)
    }

    private func offerRow(_ entry: Entry) -> some View {
        let offer = entry.offer
        let relation = entry.relation
        let tag: (text: String, color: Color)? = switch relation {
        case .exact: nil
        case .otherColour: (t.relOtherColour, Theme.amber)
        case .otherStorage: (t.relOtherStorage, Theme.coral)
        case .unspecified: (t.relUnspecified, Color.secondary)
        }
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: variant(offer.storage, offer.colour) ?? offer.record.title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                if let tag, variant(offer.storage, offer.colour) != nil || relation != .unspecified {
                    Text(verbatim: tag.text)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(tag.color.opacity(0.18), in: Capsule())
                        .foregroundStyle(tag.color)
                }
                if let best = entry.summary.best {
                    Text(verbatim: [best.store, best.city, best.when.text].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(best.when.old ? Theme.amber : Color.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 6)
            Text(verbatim: entry.summary.lowest.euros)
                .font(.subheadline.weight(.bold).monospacedDigit())
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }

    private func storesCount(_ count: Int) -> String {
        count == 1 ? t.openOneStore : String(format: t.openStores, count)
    }

    // MARK: - Any other search

    @ViewBuilder private func matchesView(_ matches: [OpenMatch], _ summary: OpenSummary?) -> some View {
        if matches.isEmpty {
            Text(verbatim: t.openEmpty)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .card()
        } else {
            if let first = matches.first, first.closeness == .exact, let summary {
                if let recent = shown(summary) {
                    NavigationLink {
                        OpenProductView(product: first.product, loaded: summary)
                    } label: {
                        exactCard(first.product, recent)
                    }
                    .buttonStyle(.plain)
                    if showOld { oldToggle(hidden: false) }
                } else {
                    staleCard(summary.history.last)
                }
            }
            let others = matches.dropFirst(matches.first?.closeness == .exact && summary != nil ? 1 : 0)
            if !others.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(others)) { match in
                        NavigationLink {
                            OpenProductView(product: match.product, loaded: nil)
                        } label: {
                            matchRow(match)
                        }
                        .buttonStyle(.plain)
                        if match.id != others.last?.id { Divider().overlay(Theme.line) }
                    }
                }
                .card()
            }
        }
    }

    private func exactCard(_ found: OpenProduct, _ summary: OpenSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let best = summary.best {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: t.openBest).font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: best.cents.euros)
                            .font(.system(size: 34, weight: .heavy, design: .rounded).monospacedDigit())
                        if let unit = found.unitPrice(forCents: best.cents) {
                            Text(verbatim: "\(unit.cents.euros)/\(unit.unit)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(verbatim: best.store)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Theme.mint, in: Capsule())
                            .foregroundStyle(.black)
                            .lineLimit(1)
                        Text(verbatim: best.when.text)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(best.when.old ? Theme.amber : Color.secondary)
                    }
                }
            }
            Text(verbatim: found.title)
                .font(.subheadline.weight(.semibold))
            ForEach(summary.recentFirst.prefix(3)) { price in
                OpenPriceRow(price: price, best: price.id == summary.best?.id)
            }
            HStack {
                if summary.latest.count > 1 {
                    Text(verbatim: String(format: t.openRange, summary.lowest.euros, summary.highest.euros))
                }
                Spacer()
                Text(verbatim: storesCount(summary.latest.count))
                Image(systemName: "chevron.right")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
        }
        .card(highlight: Theme.mint)
    }

    private func matchRow(_ match: OpenMatch) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: match.product.title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Text(verbatim: match.closeness == .exact ? t.openExact : t.openSimilar)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background((match.closeness == .exact ? Theme.mint : Theme.amber).opacity(0.18), in: Capsule())
                        .foregroundStyle(match.closeness == .exact ? Theme.mint : Theme.amber)
                    Text(verbatim: String(format: t.openCount, match.product.priceCount ?? 0))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }

    private func load() async {
        phase = .loading
        showOld = false
        // What was seen more than six months ago is left out for good.
        let sixMonthsAgo = OpenSummary.day(Prefs.oldest)
        let open = OpenPrices()
        let loaded: Phase
        if let product {
            guard let offers = await open.offers(for: product, engine: engine) else {
                phase = .failed
                return
            }
            loaded = .offers(offers.compactMap { $0.since(sixMonthsAgo) })
        } else {
            let matches = await open.matches(for: understanding)
            var summary: OpenSummary?
            if let first = matches.first, first.closeness == .exact {
                guard let prices = try? await open.prices(for: first.product) else {
                    phase = .failed
                    return
                }
                summary = OpenSummary(prices: prices)?.since(sixMonthsAgo)
            }
            loaded = .matches(matches, summary)
        }
        guard !Task.isCancelled else { return }
        withAnimation(.spring(duration: 0.5)) { phase = loaded }
    }
}

/// Every price seen for a product: the best, the range, the history and each store.
struct OpenProductView: View {
    let product: OpenProduct
    /// What the page that leads here already read.
    let loaded: OpenSummary?

    @AppStorage(Prefs.maxAge) private var maxAge = 90
    @State private var summary: OpenSummary?
    @State private var failed = false
    /// Open Prices answered: nothing was seen in six months.
    @State private var nothingRecent = false
    @State private var cheapestFirst = false
    private let t = Strings.current

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: product.title).font(.title3.weight(.bold))
                    Text(verbatim: [product.brands, product.code].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let summary {
                    // The figures are those of the recent prices, when there are some.
                    let recent = summary.since(OpenSummary.day(Prefs.age(maxAge)))
                    let counted = recent ?? summary
                    stats(counted, old: recent == nil)
                    if summary.history.count >= 2 { chart(summary) }
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: summary.latest.count == 1 ? t.openOneStore : String(format: t.openStores, summary.latest.count)).font(.title3.weight(.bold))
                        if summary.latest.count > 1 {
                            Picker(t.openTitle, selection: $cheapestFirst) {
                                Text(verbatim: t.openSortRecent).tag(false)
                                Text(verbatim: t.openSortCheapest).tag(true)
                            }
                            .pickerStyle(.segmented)
                        }
                        ForEach(cheapestFirst ? summary.latest : summary.recentFirst) { price in
                            OpenPriceRow(price: price, best: price.id == counted.best?.id)
                        }
                    }
                } else if nothingRecent {
                    Label(t.openEmpty, systemImage: "clock.badge.xmark").card()
                } else if failed {
                    Label(t.openFailed, systemImage: "wifi.exclamationmark").card()
                } else {
                    ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(verbatim: t.openAttribution)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if let page = OpenPrices.page(of: product) {
                        Link(destination: page) {
                            Label(t.openContribute, systemImage: "plus.circle").font(.footnote.weight(.semibold))
                        }
                    }
                }
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle("Open Prices")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let loaded {
                summary = loaded
            } else if let prices = try? await OpenPrices().prices(for: product) {
                // Nothing seen more than six months ago.
                let recent = OpenSummary(prices: prices)?.since(OpenSummary.day(Prefs.oldest))
                withAnimation(.spring(duration: 0.5)) { summary = recent }
                nothingRecent = recent == nil
            } else {
                failed = true
            }
        }
    }

    private func stats(_ summary: OpenSummary, old: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let best = summary.best {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: t.openBest).font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: best.cents.euros)
                            .font(.system(size: 34, weight: .heavy, design: .rounded).monospacedDigit())
                        if let unit = product.unitPrice(forCents: best.cents) {
                            Text(verbatim: "\(unit.cents.euros)/\(unit.unit)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(verbatim: best.store).font(.subheadline.weight(.bold)).foregroundStyle(Theme.mint)
                        Text(verbatim: [best.city, best.when.text].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(best.when.old ? Theme.amber : Color.secondary)
                    }
                }
                if old || best.when.old {
                    Label(t.openOld, systemImage: "clock.badge.exclamationmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.amber)
                }
            }
            HStack(spacing: 8) {
                stat(t.lowest, summary.lowest, Theme.mint)
                stat(t.average, summary.average, .primary)
                stat(t.highest, summary.highest, Theme.coral)
            }
        }
        .card(highlight: Theme.mint)
    }

    private func stat(_ label: String, _ cents: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: label).font(.caption).foregroundStyle(.secondary)
            Text(verbatim: cents.euros).font(.subheadline.weight(.bold).monospacedDigit()).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chart(_ summary: OpenSummary) -> some View {
        let points = summary.history.compactMap { price in price.day.map { (day: $0, euros: price.price, id: price.id) } }
        let low = points.map(\.euros).min() ?? 0
        let high = points.map(\.euros).max() ?? 1
        let margin = max((high - low) * 0.15, 0.05)
        return VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: t.openHistory).font(.title3.weight(.bold))
            Chart(points, id: \.id) { point in
                PointMark(x: .value("Date", point.day), y: .value("Price", point.euros))
                    .foregroundStyle(Theme.mint.opacity(0.75))
                    .symbolSize(36)
            }
            .chartYScale(domain: (low - margin)...(high + margin))
            .frame(height: 180)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
            Text(verbatim: String(format: t.openCount, summary.history.count))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

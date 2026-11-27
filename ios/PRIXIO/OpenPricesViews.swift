import Charts
import PrixioCore
import SwiftUI

extension OpenPrice {
    /// "il y a 3 semaines", and whether the price is too old to count on.
    var age: (text: String, old: Bool) {
        guard let day else { return (date, false) }
        let days = Calendar.current.dateComponents([.day], from: day, to: .now).day ?? 0
        return (day.formatted(.relative(presentation: .named)), days > 90)
    }
}

/// A price seen in a store: the store, the city, when, and the price.
private struct OpenPriceRow: View {
    let price: OpenPrice
    var best = false
    private let t = Strings.current

    var body: some View {
        let age = price.age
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

/// On the page of a search: the real prices people saw in stores for that product, from
/// Open Prices. Loaded when the page opens; nothing is shown as the product asked unless
/// it is that product.
struct OpenPricesSection: View {
    let understanding: Understanding
    let product: Product?

    @AppStorage(Prefs.openPrices) private var enabled = true
    @State private var phase = Phase.loading
    private let t = Strings.current

    private enum Phase {
        case loading
        case failed
        case loaded(matches: [OpenMatch], summary: OpenSummary?)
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
            .task(id: understanding.searchText + (product?.id ?? "")) { await load() }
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
        case .loaded(let matches, let summary):
            if matches.isEmpty {
                Text(verbatim: t.openEmpty)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .card()
            } else {
                if let first = matches.first, first.closeness == .exact, let summary {
                    NavigationLink {
                        OpenProductView(product: first.product, loaded: summary)
                    } label: {
                        exactCard(first.product, summary)
                    }
                    .buttonStyle(.plain)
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
                    Text(verbatim: best.store)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.mint, in: Capsule())
                        .foregroundStyle(.black)
                        .lineLimit(1)
                }
            }
            Text(verbatim: found.title)
                .font(.subheadline.weight(.semibold))
            ForEach(summary.latest.prefix(3)) { price in
                OpenPriceRow(price: price, best: price.id == summary.best?.id)
            }
            HStack {
                if summary.latest.count > 1 {
                    Text(verbatim: String(format: t.openRange, summary.lowest.euros, summary.highest.euros))
                }
                Spacer()
                Text(verbatim: String(format: t.openStores, summary.latest.count))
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
        let open = OpenPrices()
        let matches = await open.matches(for: understanding, product: product)
        var summary: OpenSummary?
        if let first = matches.first, first.closeness == .exact {
            guard let prices = try? await open.prices(for: first.product) else {
                phase = .failed
                return
            }
            summary = OpenSummary(prices: prices)
        }
        guard !Task.isCancelled else { return }
        withAnimation(.spring(duration: 0.5)) {
            phase = .loaded(matches: matches, summary: summary)
        }
    }
}

/// Every price seen for a product: the best, the range, the history and each store.
struct OpenProductView: View {
    let product: OpenProduct
    /// What the page that leads here already read.
    let loaded: OpenSummary?

    @State private var summary: OpenSummary?
    @State private var failed = false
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
                    stats(summary)
                    if summary.history.count >= 2 { chart(summary) }
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: String(format: t.openStores, summary.latest.count)).font(.title3.weight(.bold))
                        ForEach(summary.latest) { price in
                            OpenPriceRow(price: price, best: price.id == summary.best?.id)
                        }
                    }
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
                withAnimation(.spring(duration: 0.5)) { summary = OpenSummary(prices: prices) }
                failed = summary == nil
            } else {
                failed = true
            }
        }
    }

    private func stats(_ summary: OpenSummary) -> some View {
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
                        Text(verbatim: [best.city, best.age.text].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(best.age.old ? Theme.amber : Color.secondary)
                    }
                }
                if best.age.old {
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

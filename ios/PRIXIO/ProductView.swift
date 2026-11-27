import Charts
import SwiftUI

/// Everything about one product: its offers ranked by total price, its price history
/// and its alert.
struct ProductView: View {
    let product: Product
    @Environment(AppModel.self) private var model
    @State private var showDemo = false
    private let t = Strings.current

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                BestOfferCard(product: product) { showDemo = true }
                OffersSection(product: product)
                HistorySection(product: product)
                AlertSection(product: product)
                DemoNote()
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(product.brand)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.spring) { model.toggle(product) }
                } label: {
                    Image(systemName: model.isFavorite(product) ? "heart.fill" : "heart")
                        .foregroundStyle(model.isFavorite(product) ? Theme.coral : Color.primary)
                        .symbolEffect(.bounce, value: model.isFavorite(product))
                }
                .accessibilityLabel(t.follow)
                .sensoryFeedback(.success, trigger: model.isFavorite(product))
            }
        }
        .alert(t.buyDemoTitle, isPresented: $showDemo) {
            Button(t.ok, role: .cancel) {}
        } message: {
            Text(verbatim: t.buyDemoText)
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            ProductTile(product: product, size: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: product.name.text)
                    .font(.title3.weight(.bold))
                Text(verbatim: "\(product.reference) · \(String(format: t.checkedFormat, product.checkedMinutes))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct BestOfferCard: View {
    let product: Product
    let buy: () -> Void
    private let t = Strings.current

    var body: some View {
        let offers = product.newOffers
        let best = offers.first
        let highest = offers.last?.total ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: t.lowestTotal).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: product.bestTotal.euros)
                        .font(.system(size: 34, weight: .heavy, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                }
                Spacer()
                if let best {
                    Text(verbatim: best.sellerName)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.mint, in: Capsule())
                        .foregroundStyle(.black)
                }
            }
            if highest > product.bestTotal {
                Label {
                    Text(verbatim: "\(t.saving) : \((highest - product.bestTotal).euros)")
                } icon: {
                    Image(systemName: "arrow.down.circle.fill")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.mint)
            }
            Button(action: buy) {
                Label(t.buy, systemImage: "link")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .card(highlight: Theme.mint)
    }
}

private struct OffersSection: View {
    let product: Product
    @State private var byTotal = true
    @State private var includeUsed = false
    private let t = Strings.current

    private var offers: [Offer] {
        product.offers
            .filter { includeUsed || $0.condition == .new }
            .sorted { lhs, rhs in
                if lhs.inStock != rhs.inStock { return lhs.inStock }
                return byTotal ? lhs.total < rhs.total : lhs.price < rhs.price
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: t.offersTitle).font(.title3.weight(.bold))
            Picker(t.sortLabel, selection: $byTotal) {
                Text(verbatim: t.sortListed).tag(false)
                Text(verbatim: t.sortTotal).tag(true)
            }
            .pickerStyle(.segmented)
            Toggle(t.includeUsed, isOn: $includeUsed)
                .font(.subheadline)
                .tint(Theme.accent)
            VStack(spacing: 8) {
                ForEach(Array(offers.enumerated()), id: \.element.id) { rank, offer in
                    OfferRow(offer: offer, rank: rank + 1, best: rank == 0 && offer.inStock, byTotal: byTotal)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.55, bounce: 0.3), value: byTotal)
            .animation(.spring(duration: 0.55, bounce: 0.3), value: includeUsed)
        }
        .sensoryFeedback(.selection, trigger: byTotal)
    }
}

private struct OfferRow: View {
    let offer: Offer
    let rank: Int
    let best: Bool
    let byTotal: Bool
    private let t = Strings.current

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: "\(rank)")
                .font(.subheadline.weight(.bold))
                .frame(width: 30, height: 30)
                .background(best ? Theme.mint : Color.white.opacity(0.08), in: Circle())
                .foregroundStyle(best ? Color.black : Color.primary)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: offer.sellerName).font(.headline)
                    if best {
                        Text(verbatim: t.best)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Theme.mint, in: Capsule())
                            .foregroundStyle(.black)
                    }
                }
                Text(verbatim: offer.details)
                    .font(.caption)
                    .foregroundStyle(offer.inStock ? Color.secondary : Theme.coral)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 2) {
                Text(verbatim: (byTotal ? offer.total : offer.price).euros)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(best ? Theme.mint : Color.primary)
                    .contentTransition(.numericText())
                Text(verbatim: byTotal ? "\(offer.price.euros) + \(offer.shippingText)" : "\(t.shipping) : \(offer.shippingText)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .opacity(offer.inStock ? 1 : 0.55)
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

private struct HistorySection: View {
    let product: Product
    @State private var period = 1
    @State private var drawn = false
    private let t = Strings.current

    var body: some View {
        let stats = HistoryStats(points: Catalog.history(of: product, days: Catalog.periods[period]))
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: t.historyTitle).font(.title3.weight(.bold))
            Picker(t.historyTitle, selection: $period) {
                ForEach(Catalog.periods.indices, id: \.self) { index in
                    Text(verbatim: t.periods[index]).tag(index)
                }
            }
            .pickerStyle(.segmented)
            chart(stats)
                .frame(height: 190)
                .mask(alignment: .leading) {
                    GeometryReader { geometry in
                        Rectangle().frame(width: drawn ? geometry.size.width : 0)
                    }
                }
                .onAppear { withAnimation(.easeOut(duration: 1.2)) { drawn = true } }
                .onChange(of: period) {
                    drawn = false
                    withAnimation(.easeOut(duration: 0.9)) { drawn = true }
                }
            verdict(stats.verdict)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                stat(t.currentPrice, stats.current, .primary)
                stat(t.lowest, stats.lowest, Theme.mint)
                stat(t.highest, stats.highest, Theme.coral)
                stat(t.average, stats.average, .primary)
            }
        }
        .sensoryFeedback(.selection, trigger: period)
    }

    private func chart(_ stats: HistoryStats) -> some View {
        let low = Double(stats.lowest) / 100
        let high = Double(stats.highest) / 100
        let margin = max((high - low) * 0.1, 1)
        return Chart(stats.points) { point in
            AreaMark(
                x: .value("Date", point.date),
                yStart: .value("Min", low - margin),
                yEnd: .value("Price", point.euros)
            )
            .foregroundStyle(
                LinearGradient(colors: [Theme.mint.opacity(0.3), Theme.mint.opacity(0)], startPoint: .top, endPoint: .bottom)
            )
            LineMark(x: .value("Date", point.date), y: .value("Price", point.euros))
                .foregroundStyle(Theme.mint)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        .chartYScale(domain: (low - margin)...(high + margin))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine().foregroundStyle(Theme.line)
                AxisValueLabel {
                    if let euros = value.as(Double.self) {
                        Text(verbatim: Int(euros * 100).eurosShort).font(.caption2)
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
    }

    private func verdict(_ verdict: Verdict) -> some View {
        let color: Color = switch verdict {
        case .good: Theme.mint
        case .average: Theme.amber
        case .high: Theme.coral
        }
        return Label {
            Text(verbatim: verdict.text)
        } icon: {
            Circle().fill(color).frame(width: 10, height: 10).shadow(color: color, radius: 6)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .animation(.easeInOut, value: period)
    }

    private func stat(_ label: String, _ cents: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: label).font(.caption).foregroundStyle(.secondary)
            Text(verbatim: cents.euros)
                .font(.headline.monospacedDigit())
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.card))
        .animation(.snappy, value: cents)
    }
}

private struct AlertSection: View {
    let product: Product
    @Environment(AppModel.self) private var model
    private let t = Strings.current

    var body: some View {
        let target = model.target(for: product)
        let reached = product.bestTotal <= target
        let range = Double(product.bestTotal * 60 / 100)...Double(max(product.bestTotal * 110 / 100, product.bestTotal + 1_000))
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(t.alertTitle, systemImage: reached ? "bell.badge.fill" : "bell")
                    .font(.title3.weight(.bold))
                    .symbolEffect(.bounce, value: reached)
                Spacer()
                Toggle(t.follow, isOn: Binding(
                    get: { model.isFavorite(product) },
                    set: { _ in withAnimation(.spring) { model.toggle(product) } }
                ))
                .labelsHidden()
                .tint(Theme.mint)
            }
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
                    get: { Double(target) },
                    set: { model.setTarget(Int($0) / 500 * 500, for: product) }
                ),
                in: range,
                step: 500
            )
            .tint(Theme.mint)
            Text(verbatim: reached ? t.reached : t.notReached)
                .font(.subheadline)
                .foregroundStyle(reached ? Theme.mint : Color.secondary)
                .animation(.snappy, value: reached)
        }
        .card(highlight: reached ? Theme.mint : nil)
        .sensoryFeedback(.impact, trigger: reached)
    }
}

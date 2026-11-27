import SwiftUI

/// Every product and how its best price moved over 30 days, biggest drop first.
struct PricesView: View {
    private let t = Strings.current

    private var products: [Product] {
        Catalog.products.sorted { Catalog.change(of: $0, days: 30) < Catalog.change(of: $1, days: 30) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Array(products.enumerated()), id: \.element.id) { index, product in
                        NavigationLink(value: product) {
                            PriceCard(product: product)
                        }
                        .buttonStyle(.plain)
                        .scrollTransition(.animated.threshold(.visible(0.2))) { content, phase in
                            content
                                .opacity(phase.isIdentity ? 1 : 0)
                                .offset(y: phase.isIdentity ? 0 : 24)
                        }
                    }
                    DemoNote().padding(.top, 4)
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle(t.pricesTitle)
            .navigationDestination(for: Product.self) { ProductView(product: $0) }
        }
    }
}

private struct PriceCard: View {
    let product: Product
    private let t = Strings.current

    var body: some View {
        let points = Catalog.history(of: product, days: 30)
        let verdict = HistoryStats(points: Catalog.history(of: product, days: 90)).verdict
        VStack(alignment: .leading, spacing: 10) {
            ProductRow(product: product)
            Sparkline(points: points).frame(height: 54)
            HStack {
                Text(verbatim: t.days30).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(verbatim: verdict.text)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(verdict == .good ? Theme.mint : verdict == .high ? Theme.coral : Theme.amber)
            }
        }
        .card()
    }
}

import SwiftUI

/// The prices worth it today: historic lows and drops over 30 days.
struct DealsView: View {
    private let t = Strings.current

    private var deals: [Product] {
        Catalog.products
            .filter { Catalog.isHistoricLow($0) || Catalog.change(of: $0, days: 30) <= -5 }
            .sorted { Catalog.change(of: $0, days: 30) < Catalog.change(of: $1, days: 30) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if deals.isEmpty {
                    ContentUnavailableView(t.noDeals, systemImage: "bolt")
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(deals) { product in
                            NavigationLink(value: product) { DealCard(product: product) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
                DemoNote().padding(.horizontal)
            }
            .background(Theme.background)
            .navigationTitle(t.dealsTitle)
            .navigationDestination(for: Product.self) { ProductView(product: $0) }
        }
    }
}

private struct DealCard: View {
    let product: Product
    @State private var shine = false
    private let t = Strings.current

    var body: some View {
        let change = Catalog.change(of: product, days: 30)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ProductTile(product: product, size: 42)
                Spacer()
                ChangeBadge(change: change)
            }
            Text(verbatim: product.name.text)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2, reservesSpace: true)
            Text(verbatim: product.bestTotal.euros)
                .font(.title3.weight(.heavy).monospacedDigit())
            Text(verbatim: Catalog.isHistoricLow(product) ? t.historicLow : t.drop)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.amber)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Theme.coral.opacity(0.18), Theme.amber.opacity(0.05), Theme.card],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.line)
        }
        .overlay {
            // A glint crossing the card, now and then.
            LinearGradient(colors: [.clear, .white.opacity(0.12), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 60)
                .rotationEffect(.degrees(20))
                .offset(x: shine ? 220 : -220)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: false).delay(0.5)) { shine = true }
        }
    }
}

import Charts
import SwiftUI

/// The icon of a product: its category's symbol on the brand gradient.
struct ProductTile: View {
    let product: Product
    var size: CGFloat = 52

    var body: some View {
        Image(systemName: product.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.gradient, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A row of the lists: the product, its best price and how it moved.
struct ProductRow: View {
    let product: Product
    var days = 30

    var body: some View {
        let change = Catalog.change(of: product, days: days)
        HStack(spacing: 14) {
            ProductTile(product: product, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: product.name.text)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Text(verbatim: "\(product.brand) · \(String(format: Strings.current.offersFormat, product.offers.count))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(verbatim: product.bestTotal.euros)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                ChangeBadge(change: change)
            }
        }
        .padding(.vertical, 4)
    }
}

/// `-12 %` in mint, `+4 %` in coral.
struct ChangeBadge: View {
    let change: Double

    var body: some View {
        let rounded = Int(change.rounded())
        let color = rounded < 0 ? Theme.mint : rounded > 0 ? Theme.coral : Color.secondary
        HStack(spacing: 2) {
            Image(systemName: rounded < 0 ? "arrow.down.right" : rounded > 0 ? "arrow.up.right" : "equal")
            Text(verbatim: "\(abs(rounded)) %")
        }
        .font(.caption2.weight(.bold).monospacedDigit())
        .foregroundStyle(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.14), in: Capsule())
    }
}

/// The last days of the price, without axes.
struct Sparkline: View {
    let points: [PricePoint]

    var body: some View {
        let low = points.map(\.euros).min() ?? 0
        let high = points.map(\.euros).max() ?? 1
        Chart(points) { point in
            AreaMark(
                x: .value("Date", point.date),
                yStart: .value("Min", low),
                yEnd: .value("Price", point.euros)
            )
            .foregroundStyle(Theme.mint.opacity(0.15))
            LineMark(x: .value("Date", point.date), y: .value("Price", point.euros))
                .foregroundStyle(Theme.mint)
                .interpolationMethod(.catmullRom)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: low...max(high, low + 1))
        .accessibilityHidden(true)
    }
}

/// The note under the sample data.
struct DemoNote: View {
    var body: some View {
        Label(Strings.current.demoNote, systemImage: "info.circle")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

import PrixioCore
import SwiftUI

/// A square tile with a symbol, on the brand gradient.
struct SymbolTile: View {
    let symbol: String
    var size: CGFloat = 46

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.gradient, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// The tile of a store: its initial, not its logo (logos belong to the stores).
struct MerchantTile: View {
    let merchant: Merchant
    var size: CGFloat = 42

    var body: some View {
        Text(verbatim: String(merchant.name.prefix(1)).uppercased())
            .font(.system(size: size * 0.46, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }

    /// A colour of its own, the same on every launch.
    private var color: Color {
        Color(hue: Double(Words.hash(merchant.id) % 360) / 360, saturation: 0.55, brightness: 0.72)
    }
}

/// A small label: "Smartphones", "256 Go", "Budget 1 000 €".
struct Chip: View {
    let text: String
    var symbol: String?
    var tint: Color = .primary
    var filled = false

    var body: some View {
        HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol).imageScale(.small)
            }
            Text(verbatim: text)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(filled ? Color.white : tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(filled ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(tint.opacity(0.12)), in: Capsule())
    }
}

/// Chips on as many lines as they need.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indexes {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(
                    at: CGPoint(x: x, y: bounds.minY + row.y),
                    proposal: ProposedViewSize(width: min(size.width, bounds.width), height: size.height)
                )
                x += min(size.width, bounds.width) + spacing
            }
        }
    }

    private struct Row {
        var indexes: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
        var y: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let item = min(size.width, width)
            if !row.indexes.isEmpty, row.width + spacing + item > width {
                rows.append(row)
                row = Row(y: row.y + row.height + spacing)
            }
            row.width += (row.indexes.isEmpty ? 0 : spacing) + item
            row.height = max(row.height, size.height)
            row.indexes.append(index)
        }
        if !row.indexes.isEmpty { rows.append(row) }
        return rows
    }
}

/// What PRIXIO understood of a request, as chips.
struct UnderstandingChips: View {
    let engine: Engine
    let understanding: Understanding
    /// The product of the catalog the request names: it then gives the department, the
    /// brand and the model, as the catalog writes them.
    var product: Product?
    /// The variant chosen on the page, when there is one to choose.
    var storage: String?
    var size: String?
    var colour: String?
    private let t = Strings.current

    var body: some View {
        FlowLayout {
            if let product, let department = product.department {
                Chip(text: department.name, symbol: department.symbol, filled: true)
            } else if let department = Department.of(understanding.category) {
                Chip(
                    text: "\(department.name) · \(Int((understanding.categoryConfidence * 100).rounded())) %",
                    symbol: department.symbol, filled: true
                )
            }
            if understanding.intent != .product {
                Chip(text: understanding.intent.label, symbol: "sparkles", tint: Theme.amber)
            }
            if let brand = product?.brand ?? understanding.brand {
                Chip(text: brand, symbol: "building.2", tint: Theme.accent)
            }
            if let model = product?.name ?? understanding.model {
                Chip(text: model, symbol: "tag", tint: Theme.mint)
            }
            if let storage = product == nil ? understanding.storage : storage {
                Chip(text: storage, symbol: "internaldrive")
            }
            if let size = product == nil ? understanding.size : size {
                Chip(text: size, symbol: "ruler")
            }
            if let colour = product == nil ? understanding.colour : colour {
                Chip(text: engine.lexicon.colourName(colour).capitalized, symbol: "paintpalette")
            }
            if let condition = understanding.condition {
                Chip(text: condition.label, symbol: "arrow.triangle.2.circlepath", tint: Theme.violet)
            }
            if let budget = understanding.budgetCents {
                Chip(text: "\(t.budget) ≤ \(budget.eurosShort)", symbol: "eurosign.circle", tint: Theme.coral)
            }
        }
    }
}

/// A row of the lists: a product of the catalog.
struct ProductRow: View {
    let engine: Engine
    let product: Product

    var body: some View {
        HStack(spacing: 14) {
            SymbolTile(symbol: product.symbol)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: product.fullName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Text(verbatim: engine.lexicon.typeName(product.type).capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 3)
    }
}

/// Where a tap on a search or a product leads.
struct Query: Hashable {
    let text: String
    var productID: String?
    /// The variant chosen, when the search was saved with one.
    var storage: String?
    var size: String?
    var colour: String?
    /// The list to open: new products, or refurbished and used ones.
    var secondHand: Bool?

    init(text: String, productID: String? = nil) {
        self.text = text
        self.productID = productID
    }

    init(_ search: SavedSearch) {
        text = search.query
        productID = search.productID
        storage = search.storage
        size = search.size
        colour = search.colour
        secondHand = search.secondHand
    }
}

/// The note under what the person wrote down.
struct NotedPricesNote: View {
    var body: some View {
        Label(Strings.current.realPricesNote, systemImage: "info.circle")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

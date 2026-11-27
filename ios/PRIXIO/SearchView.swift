import SwiftUI

/// Search any product, by name, brand, reference or category.
struct SearchView: View {
    @State private var query = ""
    @State private var category: Category?
    private let t = Strings.current

    private var results: [Product] {
        Catalog.products.filter { product in
            (category == nil || product.category == category)
                && (query.isEmpty || product.matches(query))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty && category == nil {
                    Section { Hero() }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                Section {
                    CategoryBar(selection: $category)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                Section {
                    if results.isEmpty {
                        ContentUnavailableView(
                            t.noResults,
                            systemImage: "magnifyingglass",
                            description: Text(verbatim: t.noResultsHint)
                        )
                    } else {
                        ForEach(results) { product in
                            NavigationLink(value: product) { ProductRow(product: product) }
                        }
                    }
                } header: {
                    Text(verbatim: query.isEmpty && category == nil ? t.bestOffers : t.results)
                } footer: {
                    DemoNote().padding(.top, 8)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("PRIXIO")
            .searchable(text: $query, prompt: Text(verbatim: t.searchPrompt))
            .navigationDestination(for: Product.self) { ProductView(product: $0) }
            .animation(.snappy, value: category)
        }
    }
}

private struct Hero: View {
    private let t = Strings.current
    @State private var shown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: t.tagline)
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [.white, Theme.accent, Theme.mint], startPoint: .leading, endPoint: .trailing)
                )
            Text(verbatim: t.slogan)
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .opacity(shown ? 1 : 0)
        .offset(y: shown ? 0 : 12)
        .onAppear { withAnimation(.spring(duration: 0.8)) { shown = true } }
    }
}

private struct CategoryBar: View {
    @Binding var selection: Category?
    private let t = Strings.current

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(t.all, symbol: "square.grid.2x2", selected: selection == nil) { selection = nil }
                ForEach(Category.allCases) { category in
                    chip(category.name.text, symbol: category.symbol, selected: selection == category) {
                        selection = selection == category ? nil : category
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
    }

    private func chip(_ title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(selected ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.card), in: Capsule())
                .overlay(Capsule().stroke(selected ? Color.clear : Theme.line))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

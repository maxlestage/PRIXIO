import PrixioCore
import SwiftUI

/// Search anything: the request is read by the models as it is typed, the catalog
/// suggests the exact product, and any request can be opened in the stores.
struct SearchView: View {
    let engine: Engine
    @Environment(Store.self) private var store
    @State private var query = ""
    @State private var path = NavigationPath()
    private let t = Strings.current

    private var trimmed: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if trimmed.isEmpty {
                    home
                } else {
                    typing
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("PRIXIO")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(verbatim: t.searchPrompt))
            .autocorrectionDisabled()
            .onSubmit(of: .search) { open(trimmed) }
            .navigationDestination(for: Query.self) { ResultView(engine: engine, query: $0) }
            .navigationDestination(for: Department.self) { DepartmentView(engine: engine, department: $0) }
            .animation(.snappy, value: trimmed.isEmpty)
        }
    }

    private func open(_ text: String) {
        guard !text.isEmpty else { return }
        store.remember(text)
        path.append(Query(text: text))
    }

    // MARK: - While typing

    @ViewBuilder private var typing: some View {
        let understanding = engine.understand(trimmed)
        let products = engine.suggestions(tokens: understanding.productTokens.isEmpty ? understanding.tokens : understanding.productTokens)
        let stores = engine.merchants(for: understanding, product: products.first.flatMap { _ in engine.exactProduct(for: understanding) }, includeUsed: false)
        Section {
            UnderstandingChips(engine: engine, understanding: understanding)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        } header: {
            Label(t.understood, systemImage: "brain")
        }
        Section {
            Button {
                open(trimmed)
            } label: {
                HStack(spacing: 14) {
                    SymbolTile(symbol: "magnifyingglass")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: "« \(understanding.searchText) »")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                        Text(verbatim: String(format: t.searchInStores, stores.count))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                }
            }
        }
        if !products.isEmpty {
            Section {
                ForEach(products) { product in
                    NavigationLink(value: Query(text: product.fullName, productID: product.id)) {
                        ProductRow(engine: engine, product: product)
                    }
                }
            } header: {
                Text(verbatim: t.catalogMatches)
            }
        }
    }

    // MARK: - Before typing

    @ViewBuilder private var home: some View {
        Section {
            Hero()
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

        Section {
            ForEach(t.examples, id: \.self) { example in
                Button {
                    query = example
                } label: {
                    Label {
                        Text(verbatim: example).foregroundStyle(.primary)
                    } icon: {
                        Image(systemName: "sparkles").foregroundStyle(Theme.amber)
                    }
                    .font(.subheadline)
                }
            }
        } header: {
            Text(verbatim: t.tryAsking)
        }

        if !store.recents.isEmpty {
            Section {
                ForEach(store.recents, id: \.self) { recent in
                    NavigationLink(value: Query(text: recent)) {
                        Label(recent, systemImage: "clock.arrow.circlepath").font(.subheadline)
                    }
                }
            } header: {
                HStack {
                    Text(verbatim: t.recents)
                    Spacer()
                    Button(t.clear) { withAnimation { store.clearRecents() } }
                        .font(.caption)
                        .textCase(nil)
                }
            }
        }

        Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                ForEach(Department.all) { department in
                    NavigationLink(value: department) {
                        VStack(spacing: 8) {
                            Image(systemName: department.symbol)
                                .font(.title2)
                                .foregroundStyle(Theme.accent)
                                .frame(height: 30)
                            Text(verbatim: department.name)
                                .font(.caption.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(2, reservesSpace: true)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 6)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line))
                    }
                    .buttonStyle(.plain)
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 12, trailing: 16))
        } header: {
            Text(verbatim: t.departments)
        }
    }
}

private struct Hero: View {
    private let t = Strings.current
    @State private var shown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: t.tagline)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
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

/// The products of the catalog in a department.
struct DepartmentView: View {
    let engine: Engine
    let department: Department

    var body: some View {
        List(engine.products(in: department.id)) { product in
            NavigationLink(value: Query(text: product.fullName, productID: product.id)) {
                ProductRow(engine: engine, product: product)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(department.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

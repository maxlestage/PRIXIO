import Observation
import PrixioCore
import SwiftUI
import WebKit

/// The price a product page declares, read from the page the person is looking at.
struct PagePrice: Equatable {
    let cents: Int
    let name: String

    /// From what the script answers: `{"price":1479,"name":"…"}`, or `{}`.
    init?(json: String) {
        guard let found = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let euros = (found["price"] as? NSNumber)?.doubleValue, euros > 0, euros < 100_000
        else { return nil }
        cents = Int((euros * 100).rounded())
        name = found["name"] as? String ?? ""
    }
}

/// A store's site, inside the app. When the page open is a product page that declares
/// its price (the way stores tell search engines), PRIXIO offers to note it: one tap
/// instead of typing. Nothing is read from pages the person did not open.
struct StoreBrowser: View {
    let merchant: Merchant
    let url: URL
    /// Called with the price, in cents, and the page it is on, when the person notes it.
    let note: (Int, URL?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var page = Page()
    @State private var noted: Int?
    private let t = Strings.current

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark").font(.body.weight(.bold)).frame(width: 36, height: 36)
                }
                .accessibilityLabel(t.close)
                VStack(spacing: 1) {
                    Text(verbatim: merchant.name).font(.subheadline.weight(.bold))
                    Text(verbatim: page.host).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                Button {
                    page.webView.goBack()
                } label: {
                    Image(systemName: "chevron.backward").frame(width: 30, height: 36)
                }
                .disabled(!page.canGoBack)
                Button {
                    page.webView.reload()
                } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 30, height: 36)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Theme.background)

            ProgressView(value: page.progress)
                .tint(Theme.mint)
                .opacity(page.loading ? 1 : 0)

            WebView(webView: page.webView)

            if let found = page.price {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: noted == found.cents ? t.pageNoted : t.pagePrice)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(verbatim: found.cents.euros)
                            .font(.title3.weight(.heavy).monospacedDigit())
                        Text(verbatim: found.name)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Button {
                        note(found.cents, page.webView.url)
                        withAnimation(.spring) { noted = found.cents }
                    } label: {
                        Label(noted == found.cents ? t.pageNoted : t.notePrice, systemImage: noted == found.cents ? "checkmark" : "plus")
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(noted == found.cents ? AnyShapeStyle(Theme.mint.opacity(0.25)) : AnyShapeStyle(Theme.gradient), in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .disabled(noted == found.cents)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.background)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(Theme.background)
        .animation(.spring(duration: 0.4), value: page.price)
        .haptic(noted, .success)
        .task {
            page.open(url)
            // Pages change without loading (and prices appear late): look again now and
            // then, while the store is open.
            while !Task.isCancelled {
                await page.read()
                try? await Task.sleep(for: .seconds(1.5))
            }
        }
    }

    /// The web view and what is known of the page it shows.
    @MainActor
    @Observable
    final class Page {
        let webView = WKWebView()
        var price: PagePrice?
        var host = ""
        var canGoBack = false
        var loading = true
        var progress = 0.0

        func open(_ url: URL) {
            webView.allowsBackForwardNavigationGestures = true
            webView.load(URLRequest(url: url))
            host = url.host ?? ""
        }

        func read() async {
            host = webView.url?.host ?? host
            canGoBack = webView.canGoBack
            loading = webView.isLoading
            progress = webView.estimatedProgress
            guard !webView.isLoading else { return }
            // The script answers with text, read here: "{}" when the page declares no price.
            let answer: String = await withCheckedContinuation { continuation in
                webView.evaluateJavaScript(PagePrice.script) { result, _ in
                    continuation.resume(returning: result as? String ?? "{}")
                }
            }
            price = PagePrice(json: answer)
        }
    }
}

/// Brings the noted prices up to date: reads again the product page each one was noted
/// on, one page at a time. Only those pages, which the person opened: no other page of
/// a store is read.
@MainActor
@Observable
final class PriceRefresher {
    private(set) var running = false
    private(set) var done = 0
    private(set) var total = 0

    func refresh(_ notes: [PriceNote], into store: Store) async {
        let pages = notes.filter { $0.pageURL != nil }
        guard !running, !pages.isEmpty else { return }
        running = true
        done = 0
        total = pages.count
        // The size of a phone, for the page a phone gets.
        let view = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        for note in pages {
            guard !Task.isCancelled, let url = note.pageURL else { break }
            if let cents = await read(url, in: view) {
                withAnimation(.spring(duration: 0.5)) { store.refreshed(note, cents: cents) }
            }
            done += 1
        }
        view.stopLoading()
        running = false
    }

    /// The price the page declares, once loaded; nothing when the store answers with
    /// another page, or when the page says no price within twenty seconds.
    private func read(_ url: URL, in view: WKWebView) async -> Int? {
        view.load(URLRequest(url: url))
        var looks = 0
        for _ in 0..<20 {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return nil }
            guard !view.isLoading else { continue }
            guard let shown = view.url, shown.host == url.host, shown.path == url.path else { return nil }
            let answer: String = await withCheckedContinuation { continuation in
                view.evaluateJavaScript(PagePrice.script) { result, _ in
                    continuation.resume(returning: result as? String ?? "{}")
                }
            }
            if let price = PagePrice(json: answer) { return price.cents }
            looks += 1
            if looks == 5 { return nil }
        }
        return nil
    }
}

private struct WebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

extension PagePrice {
    /// Reads the price of a product page from what the page declares: its schema.org
    /// product (JSON-LD), its Open Graph price, or its microdata. Returns nothing on a
    /// page that lists several products, or whose price is not in euros.
    static let script = #"""
    (function () {
      function number(value) {
        if (value === null || value === undefined) return null;
        var text = String(value).replace(/[\s  ]/g, "");
        if (/,\d{1,2}$/.test(text)) text = text.replace(/\./g, "").replace(",", ".");
        else text = text.replace(/,/g, "");
        var parsed = parseFloat(text.replace(/[^0-9.]/g, ""));
        return isFinite(parsed) && parsed > 0 ? parsed : null;
      }
      var products = [];
      function walk(node) {
        if (!node || typeof node !== "object") return;
        if (Array.isArray(node)) { node.forEach(walk); return; }
        var type = node["@type"];
        if (type === "Product" || (Array.isArray(type) && type.indexOf("Product") >= 0)) products.push(node);
        if (node["@graph"]) walk(node["@graph"]);
        if (node.mainEntity) walk(node.mainEntity);
      }
      var scripts = document.querySelectorAll('script[type="application/ld+json"]');
      for (var i = 0; i < scripts.length; i++) {
        try { walk(JSON.parse(scripts[i].textContent)); } catch (error) {}
      }
      function offerOf(product) {
        var offers = product.offers;
        if (Array.isArray(offers)) offers = offers[0];
        if (!offers) return null;
        var detail = offers.priceSpecification;
        if (Array.isArray(detail)) detail = detail[0];
        var raw = offers.price !== undefined ? offers.price
          : offers.lowPrice !== undefined ? offers.lowPrice
          : detail ? detail.price : null;
        var price = number(raw);
        var currency = offers.priceCurrency || (detail && detail.priceCurrency) || "";
        return price === null ? null : { price: price, currency: String(currency).toUpperCase() };
      }
      var found = null;
      if (products.length === 1) {
        var offer = offerOf(products[0]);
        if (offer) found = { price: offer.price, currency: offer.currency, name: products[0].name || document.title };
      }
      if (!found && products.length <= 1) {
        var amount = document.querySelector('meta[property="product:price:amount"], meta[property="og:price:amount"]');
        if (amount) {
          var metaPrice = number(amount.getAttribute("content"));
          var metaCurrency = document.querySelector('meta[property="product:price:currency"], meta[property="og:price:currency"]');
          var title = document.querySelector('meta[property="og:title"]');
          if (metaPrice !== null) {
            found = {
              price: metaPrice,
              currency: metaCurrency ? String(metaCurrency.getAttribute("content")).toUpperCase() : "",
              name: title ? title.getAttribute("content") : document.title
            };
          }
        }
      }
      if (!found && products.length <= 1) {
        var marked = document.querySelectorAll('[itemprop="price"]');
        if (marked.length === 1) {
          var markedPrice = number(marked[0].getAttribute("content") || marked[0].textContent);
          var markedCurrency = document.querySelector('[itemprop="priceCurrency"]');
          if (markedPrice !== null) {
            found = {
              price: markedPrice,
              currency: markedCurrency ? String(markedCurrency.getAttribute("content") || markedCurrency.textContent).toUpperCase() : "",
              name: document.title
            };
          }
        }
      }
      if (!found || (found.currency !== "" && found.currency !== "EUR")) return "{}";
      return JSON.stringify({ price: found.price, name: String(found.name || "").slice(0, 140) });
    })()
    """#
}

import Observation
import PrixioCore
import SwiftUI
import WebKit

/// A price read a moment ago on a store's page, with the listing it is the price of.
struct LivePrice: Equatable {
    let cents: Int
    let title: String
    /// The page of the listing, else the store's search.
    let url: URL?
    /// How the listing stands to the variant asked.
    let relation: Relation
    let date: Date
    /// Whether the page of the product was read and said the same thing.
    var confirmed = false
    /// What that page says of the stock and of the delivery, when it says it.
    var available: Bool?
    var shippingCents: Int?
    var seller = ""

    /// A listing kept, as its list gave it or as the page of its product confirmed it.
    init(_ choice: ListingChoice, page: ProductPage? = nil, fallback: URL?, date: Date) {
        cents = choice.listing.cents
        title = choice.listing.title
        url = choice.listing.url ?? fallback
        relation = choice.relation
        self.date = date
        confirmed = page != nil
        available = page?.available
        shippingCents = page?.shippingCents
        seller = page?.seller ?? ""
    }
}

/// Web views nobody looks at: in the window, so that pages run as they do on screen,
/// but out of sight, and without images, videos or fonts.
@MainActor
enum Offscreen {
    private static var rules: WKContentRuleList?
    private static var prepared = false

    static func prepare() async {
        guard !prepared else { return }
        prepared = true
        let light = #"[{"trigger":{"url-filter":".*","resource-type":["image","media","font"]},"action":{"type":"block"}}]"#
        rules = try? await WKContentRuleListStore.default()
            .compileContentRuleList(forIdentifier: "prixio-light", encodedContentRuleList: light)
    }

    static func webView() -> WKWebView {
        let configuration = WKWebViewConfiguration()
        // As a private window: the stores' cookies and storage are forgotten with the view.
        configuration.websiteDataStore = .nonPersistent()
        configuration.mediaTypesRequiringUserActionForPlayback = .all
        if let rules { configuration.userContentController.add(rules) }
        let view = WKWebView(frame: CGRect(x: -2000, y: 0, width: 390, height: 844), configuration: configuration)
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        window?.insertSubview(view, at: 0)
        return view
    }

    static func remove(_ view: WKWebView) {
        view.stopLoading()
        view.removeFromSuperview()
    }

    /// What a script answers on the page shown, as text: "{}" when it answers nothing.
    static func evaluate(_ script: String, in view: WKWebView) async -> String {
        await withCheckedContinuation { continuation in
            view.evaluateJavaScript(script) { result, _ in
                continuation.resume(returning: result as? String ?? "{}")
            }
        }
    }
}

/// Reads the prices of a search in the stores: opens each store's own search page, on
/// the phone, as a tap on the store does, reads the listings and their prices there, and
/// keeps the listing the models know to be the product asked.
///
/// For each store: the first pages of its results (three at most, and only while the
/// product asked is not found), then the page of the product kept, which confirms the
/// price and says what the list does not (refurbished, out of stock, the delivery).
/// Three stores at a time, each read kept half an hour. A store that answers with a
/// check ("are you a robot?") is left alone: its price stays to be seen by opening it,
/// unless the PRIXIO server (`ServerPrices`) could read it.
@MainActor
@Observable
final class PriceScanner {
    enum State: Equatable {
        case waiting
        case reading
        case found(LivePrice)
        /// The page was read: nothing there is known to be the product.
        case nothing
        /// The store does not let its page be read.
        case refused
    }

    /// What is known of each store, for each search read.
    private(set) var states: [String: [String: State]] = [:]
    /// The stores still to read, and how many there were, for each search being read.
    private(set) var pending: [String: Int] = [:]
    private(set) var totals: [String: Int] = [:]
    @ObservationIgnored private var readAt: [String: Date] = [:]

    func state(_ key: String, _ merchant: Merchant) -> State? {
        states[key]?[merchant.id]
    }

    func price(_ key: String, _ merchant: Merchant) -> LivePrice? {
        if case .found(let price)? = state(key, merchant) { return price }
        return nil
    }

    /// "4 of 11", while the stores of a search are being read.
    func progress(_ key: String) -> (done: Int, total: Int)? {
        guard let left = pending[key], let total = totals[key], left > 0 else { return nil }
        return (total - left, total)
    }

    /// One reading of the stores of a search.
    @MainActor
    private final class Run {
        let key: String
        let query: String
        /// Whether the list read is that of refurbished and used products.
        let secondHand: Bool
        let reader: ListingReader
        let store: Store
        let search: SavedSearch
        var line: [Merchant]
        /// What the PRIXIO server read, once it answered.
        var server: [String: ServerAnswer] = [:]

        init(key: String, query: String, secondHand: Bool, reader: ListingReader, store: Store, search: SavedSearch, line: [Merchant]) {
            self.key = key
            self.query = query
            self.secondHand = secondHand
            self.reader = reader
            self.store = store
            self.search = search
            self.line = line
        }
    }

    /// What is kept of a store's listings: the list read, or anything where the store
    /// sells nothing but second-hand products.
    static func wanted(in merchant: Merchant, secondHand: Bool) -> Wanted {
        if merchant.kind == .refurbished || merchant.kind == .used { return .any }
        return secondHand ? .secondHand : .new
    }

    /// What a store is asked: where it also sells new products, second-hand ones are
    /// asked for by name.
    static func query(_ query: String, in merchant: Merchant, secondHand: Bool) -> String {
        wanted(in: merchant, secondHand: secondHand) == .secondHand ? "\(query) reconditionné" : query
    }

    func scan(
        search: SavedSearch, query: String, secondHand: Bool = false, merchants: [Merchant],
        engine: Engine, understanding: Understanding, product: Product?, storage: String?, colour: String?,
        store: Store, askServer: Bool = true, force: Bool = false
    ) async {
        let key = search.key
        // The same search is read once at a time.
        var waited = 0
        while pending[key] != nil, waited < 40, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(100))
            waited += 1
        }
        guard pending[key] == nil, !Task.isCancelled else { return }
        let halfHourAgo = Date.now.addingTimeInterval(-1800)
        // Second-hand listings are one of a kind: their prices are not compared.
        let line = merchants.filter { merchant in
            guard merchant.kind != .used else { return false }
            return force || (readAt["\(key)|\(merchant.id)"] ?? .distantPast) < halfHourAgo
        }
        guard !line.isEmpty else { return }
        pending[key] = line.count
        totals[key] = line.count
        for merchant in line where price(key, merchant) == nil {
            states[key, default: [:]][merchant.id] = .waiting
        }
        await Offscreen.prepare()
        let run = Run(
            key: key, query: query, secondHand: secondHand,
            reader: ListingReader(engine: engine, understanding: understanding, product: product, storage: storage, colour: colour),
            store: store, search: search, line: line
        )
        var workers = (0..<min(3, line.count)).map { _ in
            Task { @MainActor in await self.work(run) }
        }
        if askServer {
            // Meanwhile the PRIXIO server reads the stores that answer it: its prices fill
            // in where the phone reads nothing.
            let ids = line.map(\.id)
            workers.append(Task { @MainActor in
                let asked = secondHand ? "\(query) reconditionné" : query
                let answers = await ServerPrices().read(query: asked, stores: ids)
                guard !Task.isCancelled else { return }
                run.server = answers
                for merchant in line where self.state(key, merchant) == .nothing || self.state(key, merchant) == .refused {
                    await self.fill(merchant, run)
                }
            })
        }
        let all = workers
        await withTaskCancellationHandler {
            for worker in all { await worker.value }
        } onCancel: {
            for worker in all { worker.cancel() }
        }
        // What was not read (the person went elsewhere) is not said to be anything.
        for (id, state) in states[key] ?? [:] where state == .waiting || state == .reading {
            states[key]?[id] = nil
        }
        pending[key] = nil
        totals[key] = nil
    }

    private func work(_ run: Run) async {
        let view = Offscreen.webView()
        while !Task.isCancelled, !run.line.isEmpty {
            let merchant = run.line.removeFirst()
            if price(run.key, merchant) == nil { states[run.key, default: [:]][merchant.id] = .reading }
            let outcome = await read(merchant, run, in: view)
            guard !Task.isCancelled, let outcome else { break }
            withAnimation(.spring(duration: 0.5, bounce: 0.2)) {
                states[run.key, default: [:]][merchant.id] = outcome
                pending[run.key] = max((pending[run.key] ?? 1) - 1, 0)
            }
            if outcome == .nothing || outcome == .refused { await fill(merchant, run) }
            readAt["\(run.key)|\(merchant.id)"] = .now
            if case .found(let price) = outcome { keep(price, merchant, run) }
        }
        Offscreen.remove(view)
    }

    /// A product followed keeps the history of what was read.
    private func keep(_ price: LivePrice, _ merchant: Merchant, _ run: Run) {
        guard run.store.isFavorite(run.key) || run.store.target(for: run.key) != nil else { return }
        run.store.saw(run.search, merchant: merchant, cents: price.cents, pageURL: price.url)
    }

    /// Where the phone read nothing in a store, the listing the server read there, if
    /// the models know one to be the product asked and its page, read by the server
    /// too, does not say otherwise.
    private func fill(_ merchant: Merchant, _ run: Run) async {
        guard let answer = run.server[merchant.id] else { return }
        let wanted = Self.wanted(in: merchant, secondHand: run.secondHand)
        var kept: LivePrice?
        for choice in run.reader.candidates(from: answer.listings, wanted: wanted) {
            let fallback = merchant.searchURL(for: Self.query(run.query, in: merchant, secondHand: run.secondHand))
            guard let url = choice.listing.url, let page = await ServerPrices().product(at: url) else {
                // Its page could not be read: the listing stands as the list gave it.
                kept = LivePrice(choice, fallback: fallback, date: answer.read)
                break
            }
            guard !Task.isCancelled else { return }
            if let confirmed = run.reader.confirm(choice, with: page, wanted: wanted) {
                kept = LivePrice(confirmed, page: page, fallback: fallback, date: .now)
                break
            }
        }
        // The phone may have read the store meanwhile: what it read stands.
        guard let kept, !Task.isCancelled, price(run.key, merchant) == nil else { return }
        withAnimation(.spring(duration: 0.5, bounce: 0.2)) {
            states[run.key, default: [:]][merchant.id] = .found(kept)
        }
        keep(kept, merchant, run)
    }

    /// The listings of the page shown, read for a few seconds while they come, and the
    /// next page of the list. `nil` when the reading was called off.
    private func listings(
        of merchant: Merchant, in view: WKWebView, seconds: Int, enough: ([Listing]) -> Bool
    ) async -> (listings: [Listing], refused: Bool, next: URL?)? {
        var listings: [Listing] = []
        var refused = false
        var next: URL?
        var looksAfterLoad = 0
        var looksAfterFound = 0
        for second in 1...seconds {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return nil }
            // A page that never finishes loading is read anyway after a few seconds.
            guard !view.isLoading || second >= 4 else { continue }
            let answer = await Offscreen.evaluate(Self.script, in: view)
            listings = ListingReader.listings(json: answer, base: view.url)
            refused = ListingReader.refused(json: answer)
            next = ListingReader.next(json: answer)
            // A precise request may lead to the product's own page: then the address
            // is no longer that of the store's search.
            if listings.isEmpty, let shown = view.url, !merchant.isSearch(shown),
               let single = PagePrice(json: await Offscreen.evaluate(PagePrice.script, in: view)) {
                listings = [Listing(title: single.name, cents: single.cents, url: view.url)]
            }
            if enough(listings) { looksAfterFound += 1 }
            if !view.isLoading { looksAfterLoad += 1 }
            // Listings keep coming for a moment: two more looks, then the page is read.
            if looksAfterFound >= 3 || looksAfterLoad >= 5 { break }
        }
        return (listings, refused, next)
    }

    /// What the page of a product declares, once it is loaded: ten seconds at most.
    private func product(at url: URL, in view: WKWebView) async -> ProductPage? {
        view.load(URLRequest(url: url))
        var looks = 0
        for second in 1...10 {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return nil }
            guard !view.isLoading || second >= 4 else { continue }
            if let page = PagePrice(json: await Offscreen.evaluate(PagePrice.script, in: view)) {
                return ProductPage(
                    title: page.name, cents: page.cents, available: page.available,
                    shippingCents: page.shippingCents, seller: page.seller
                )
            }
            looks += 1
            if looks >= 4 { break }
        }
        return nil
    }

    /// Reads a store for the request: its results, page after page while the product is
    /// not found, then the page of the product kept. `nil` when the reading was called off.
    private func read(_ merchant: Merchant, _ run: Run, in view: WKWebView) async -> State? {
        let wanted = Self.wanted(in: merchant, secondHand: run.secondHand)
        guard let search = merchant.searchURL(for: Self.query(run.query, in: merchant, secondHand: run.secondHand)) else { return .nothing }
        var all: [Listing] = []
        var refused = false
        var page: URL? = search
        var pages = 0
        while let url = page, pages < 3 {
            view.load(URLRequest(url: url))
            let known = all
            let shown = await self.listings(of: merchant, in: view, seconds: pages == 0 ? 16 : 10) { found in
                run.reader.choose(from: known + found, wanted: wanted) != nil
            }
            guard let shown else { return nil }
            pages += 1
            if pages == 1 { refused = shown.refused }
            let before = all.count
            for listing in shown.listings where !all.contains(listing) { all.append(listing) }
            // The product asked is there, or the list brings nothing more: no next page.
            if run.reader.choose(from: all, wanted: wanted)?.relation == .exact || all.count == before { break }
            page = shown.next
        }
        // The page of each candidate, best first: the first one it does not contradict.
        for choice in run.reader.candidates(from: all, wanted: wanted) {
            guard let url = choice.listing.url, url != search, url != view.url || pages > 1 else {
                return .found(LivePrice(choice, fallback: search, date: .now))
            }
            let declared = await self.product(at: url, in: view)
            guard !Task.isCancelled else { return nil }
            guard let declared else {
                // Its page declares no price: the listing stands as the list gave it.
                return .found(LivePrice(choice, fallback: search, date: .now))
            }
            if let confirmed = run.reader.confirm(choice, with: declared, wanted: wanted) {
                return .found(LivePrice(confirmed, page: declared, fallback: search, date: .now))
            }
        }
        return refused ? .refused : .nothing
    }
}

extension PriceScanner {
    /// Reads the listings of a page and their prices: what the page declares (schema.org
    /// products, as JSON-LD or on the elements), then what it shows (each price in euros
    /// with the title of the card it is in). Crossed-out prices, prices per month or per
    /// kilo, savings and fees are left out; in a card with several prices, the one
    /// written largest is kept. Also finds the next page of the list. Answers
    /// `{"items":[{"t":…,"p":…,"u":…}],"blocked":…,"next":…}`.
    static let script = #"""
    (function () {
      var items = [], seen = {};
      function clean(value) {
        return String(value === null || value === undefined ? "" : value).replace(/\s+/g, " ").trim();
      }
      // A price written for machines: "1479.00", "1 479,00".
      function number(value) {
        if (value === null || value === undefined) return null;
        var text = String(value).replace(/[\s  ]/g, "");
        if (/,\d{1,2}$/.test(text)) text = text.replace(/\./g, "").replace(",", ".");
        else text = text.replace(/,/g, "");
        var parsed = parseFloat(text.replace(/[^0-9.]/g, ""));
        return isFinite(parsed) && parsed > 0 ? parsed : null;
      }
      // A price written for people: "1 479,00 €", "1 479€00", "1369 € , 99", "1.479 €".
      function shown(value) {
        var text = clean(value).replace(/[\s  ]/g, "");
        text = text.replace(/(?:€|EUR),?(\d{2})$/i, ",$1").replace(/€|EUR/gi, "");
        if (text.indexOf(",") >= 0) text = text.replace(/\./g, "").replace(",", ".");
        else if (/\.\d{3}$/.test(text)) text = text.replace(/\./g, "");
        var parsed = parseFloat(text);
        return isFinite(parsed) && parsed > 0 ? parsed : null;
      }
      function add(title, price, url) {
        title = clean(title);
        if (title.length < 3 || price === null || !(price > 0) || items.length >= 80) return;
        var link = "";
        try { if (url) link = new URL(String(url), location.href).href; } catch (error) {}
        var key = title + "|" + price;
        if (seen[key]) return;
        seen[key] = true;
        items.push({ t: title.slice(0, 200), p: price, u: link });
      }

      // 1. What the page declares: schema.org products (JSON-LD).
      // "From 99 € to 199 €, 7 offers" sums up a list: it is not the price of a product.
      function several(offers) {
        if (offers.price !== undefined) return false;
        var low = number(offers.lowPrice), high = number(offers.highPrice);
        return (low !== null && high !== null && high > low) || parseInt(offers.offerCount, 10) > 1;
      }
      function offerOf(product) {
        var offers = product.offers;
        if (Array.isArray(offers)) offers = offers[0];
        if (!offers || typeof offers !== "object" || several(offers)) return null;
        var detail = offers.priceSpecification;
        if (Array.isArray(detail)) detail = detail[0];
        var raw = offers.price !== undefined ? offers.price
          : offers.lowPrice !== undefined ? offers.lowPrice
          : detail ? detail.price : null;
        var price = number(raw);
        var currency = String(offers.priceCurrency || (detail && detail.priceCurrency) || "").toUpperCase();
        return price === null || (currency !== "" && currency !== "EUR") ? null : { price: price, url: offers.url };
      }
      function walk(node, depth) {
        if (!node || typeof node !== "object" || depth > 9) return;
        if (Array.isArray(node)) { for (var i = 0; i < node.length; i++) walk(node[i], depth + 1); return; }
        var type = node["@type"];
        if (type === "Product" || (Array.isArray(type) && type.indexOf("Product") >= 0)) {
          var offer = offerOf(node);
          if (offer) add(node.name, offer.price, node.url || offer.url || "");
        }
        for (var key in node) if (node[key] && typeof node[key] === "object") walk(node[key], depth + 1);
      }
      var scripts = document.querySelectorAll('script[type="application/ld+json"]');
      for (var s = 0; s < scripts.length; s++) {
        try { walk(JSON.parse(scripts[s].textContent), 0); } catch (error) {}
      }

      // 2. The same, written on the elements (microdata).
      var scopes = document.querySelectorAll('[itemtype*="schema.org/Product"]');
      for (var m = 0; m < scopes.length; m++) {
        var name = scopes[m].querySelector('[itemprop="name"]');
        var marked = scopes[m].querySelector('[itemprop="price"]');
        var currency = scopes[m].querySelector('[itemprop="priceCurrency"]');
        var code = currency ? clean(currency.getAttribute("content") || currency.textContent).toUpperCase() : "";
        if (!name || !marked || (code !== "" && code !== "EUR" && code !== "€")) continue;
        var content = marked.getAttribute("content");
        var link = scopes[m].querySelector('a[itemprop="url"], link[itemprop="url"], a[href]');
        add(name.getAttribute("content") || name.textContent, content ? number(content) : shown(marked.textContent),
            link ? link.getAttribute("href") : "");
      }

      // 3. What the page shows: each price in euros, with the title of the card it is in.
      var PRICE = /^\d{1,3}(?:[\s  .]?\d{3})*(?:[.,]\d{1,2})?\s?(?:€|EUR)\s?(?:,?\s?\d{2})?$/i;
      var NOISE = /€|livraison|stock|panier|vendu|avis|offre|promo|garantie|retrait|disponib|exp[ée]di|commander|ajouter|comparer|sponsoris|voir |redevance|[ée]co-?part|copie priv|DEEE|rembours|paiement|mensualit|\bdont\b/i;
      var prices = [], kept = new Set();
      if (document.body) {
        var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
        var node;
        while ((node = walker.nextNode()) && prices.length < 300) {
          if (node.nodeValue.indexOf("€") < 0 && !/EUR/.test(node.nodeValue)) continue;
          // The whole price: "1 479" and "€" and "00" are often three elements.
          var whole = null;
          for (var up = node.parentElement, level = 0; up && level < 4; up = up.parentElement, level++) {
            var tag = up.tagName;
            if (tag === "SCRIPT" || tag === "STYLE" || tag === "NOSCRIPT" || tag === "OPTION") { whole = null; break; }
            var text = clean(up.textContent);
            if (text.length > 24) break;
            if (PRICE.test(text)) whole = up;
          }
          if (whole && !kept.has(whole)) { kept.add(whole); prices.push(whole); }
        }
      }
      function classes(element) {
        var value = element.className;
        return typeof value === "string" ? value : value && value.baseVal ? value.baseVal : "";
      }
      // A price crossed out, hidden, or named as an old one.
      function crossed(element) {
        for (var n = element, depth = 0; n && depth < 4; n = n.parentElement, depth++) {
          if (n.tagName === "DEL" || n.tagName === "S" || n.tagName === "STRIKE") return true;
          var names = classes(n);
          if (/(^|[\s_-])(old|strike|striked|strikethrough|crossed|barre|barred|was|before|previous)([\s_-]|$)/i.test(names)) return true;
          if (/oldPrice|PriceOld|priceBefore|wasPrice|crossedPrice|strikePrice|strikethrough|line-through/i.test(names)) return true;
          var style = getComputedStyle(n);
          if (String(style.textDecorationLine || style.textDecoration || "").indexOf("line-through") >= 0) return true;
          if (style.display === "none" || style.visibility === "hidden") return true;
        }
        return false;
      }
      // Whether an element has a price of its own: its words are about that one.
      function priced(node) {
        if (node.nodeType !== 1) return false;
        for (var i = 0; i < prices.length; i++) if (node.contains(prices[i])) return true;
        return false;
      }
      // A price that is not the price: per month, per kilo, a saving, a fee.
      function partial(element) {
        var before = "", after = "";
        for (var n = element, depth = 0; n && depth < 2; n = n.parentElement, depth++) {
          if (!before && n.previousSibling && !priced(n.previousSibling)) before = clean(n.previousSibling.textContent).slice(-32);
          if (!after && n.nextSibling && !priced(n.nextSibling)) after = clean(n.nextSibling.textContent).slice(0, 32);
        }
        if (/^(\/|par\s|x\s?\d)|\/\s?(mois|kg|l|unit|pi[eè]ce|100)|mois/i.test(after)) return true;
        return /(conseill|barr|au lieu de|avant|[ée]tait|dont|[ée]co-?part|[ée]conomi|remise|r[ée]duction|mensualit|d[èe]s|\d\s?x|-)\S*\s*:?$/i.test(before);
      }
      function size(element) {
        var largest = parseFloat(getComputedStyle(element).fontSize) || 0;
        var inner = element.querySelectorAll("*");
        for (var i = 0; i < inner.length && i < 6; i++) {
          largest = Math.max(largest, parseFloat(getComputedStyle(inner[i]).fontSize) || 0);
        }
        return largest;
      }
      function good(text) {
        return text.length >= 10 && text.length <= 200 && text.split(" ").length >= 2 && !NOISE.test(text) && !PRICE.test(text);
      }
      // The title of a card: what is marked as one, else the longest name a link carries.
      function titleIn(card) {
        var best = null, i, text;
        var named = card.querySelectorAll('h1,h2,h3,h4,h5,[itemprop="name"],[class*="title" i],[class*="name" i],[class*="designation" i],[class*="libelle" i]');
        for (i = 0; i < named.length && i < 12; i++) {
          text = clean(named[i].getAttribute("title") || named[i].innerText || named[i].textContent);
          if (good(text) && (!best || text.length > best.text.length)) best = { text: text, element: named[i] };
        }
        if (best) return best;
        var links = card.querySelectorAll("a[href], img[alt]");
        for (i = 0; i < links.length && i < 12; i++) {
          text = clean(links[i].getAttribute("title") || links[i].getAttribute("aria-label") || links[i].getAttribute("alt") || links[i].textContent);
          if (good(text) && (!best || text.length > best.text.length)) best = { text: text, element: links[i] };
        }
        return best;
      }
      function linkOf(card, element) {
        var link = element.closest("a[href]") || element.querySelector("a[href]") || card.closest("a[href]");
        if (!link) {
          var links = card.querySelectorAll("a[href]");
          for (var i = 0; i < links.length; i++) {
            var href = links[i].getAttribute("href") || "";
            if (href && href.charAt(0) !== "#" && href.indexOf("javascript:") !== 0) { link = links[i]; break; }
          }
        }
        return link ? link.getAttribute("href") : "";
      }
      // Each price with the nearest element around it that has a title: its card.
      var found = [], olds = [];
      prices.forEach(function (element) {
        var value = shown(element.textContent);
        if (value === null) return;
        if (crossed(element)) { olds.push({ element: element, price: value }); return; }
        if (partial(element)) return;
        for (var card = element.parentElement, depth = 0; card && card !== document.body && depth < 9; card = card.parentElement, depth++) {
          var inside = 0;
          for (var i = 0; i < prices.length; i++) if (card.contains(prices[i])) inside++;
          // More than a few prices: the list, not a card.
          if (inside > 4) return;
          var title = titleIn(card);
          if (!title) continue;
          found.push({ card: card, title: title, price: value, weight: size(element) });
          return;
        }
      });
      var cards = new Map();
      found.forEach(function (entry) {
        // A "card" that holds another card is the list: its title is another product's.
        for (var i = 0; i < found.length; i++) {
          if (found[i].card !== entry.card && entry.card.contains(found[i].card)) return;
        }
        // A small amount beside a crossed-out price is the saving, not the price.
        for (var o = 0; o < olds.length; o++) {
          if (entry.card.contains(olds[o].element) && entry.price < olds[o].price * 0.3) return;
        }
        // The price written largest is the price to pay.
        var known = cards.get(entry.card);
        if (!known || entry.weight > known.weight) {
          cards.set(entry.card, { title: entry.title.text, price: entry.price, link: linkOf(entry.card, entry.title.element), weight: entry.weight });
        }
      });
      cards.forEach(function (card) { add(card.title, card.price, card.link); });

      // The next page of the list: what the page declares, a link named "next", or, among
      // the numbered links of a pagination, the one after the page shown. Same site only.
      function nextPage() {
        function keep(link) {
          try {
            var url = new URL(link, location.href);
            return url.host === location.host && url.href !== location.href && /^https?:$/.test(url.protocol) ? url.href : "";
          } catch (error) { return ""; }
        }
        var i, declared = document.querySelectorAll('link[rel~="next" i][href], a[rel~="next" i][href]');
        for (i = 0; i < declared.length; i++) {
          var found = keep(declared[i].getAttribute("href"));
          if (found) return found;
        }
        function paged(element) {
          for (var n = element.parentElement, depth = 0; n && depth < 6; n = n.parentElement, depth++) {
            var names = [classes(n), n.id || "", n.getAttribute("data-testid") || "", n.getAttribute("aria-label") || ""].join(" ");
            if (/pagin/i.test(names)) return true;
          }
          return false;
        }
        var links = [], all = document.querySelectorAll("a[href]");
        for (i = 0; i < all.length; i++) if (paged(all[i])) links.push(all[i]);
        for (i = 0; i < links.length; i++) {
          var texts = [links[i].getAttribute("aria-label"), links[i].getAttribute("title"), links[i].textContent];
          for (var t = 0; t < texts.length; t++) {
            if (texts[t] && /^(page\s)?suivante?(\s|$)|^next(\s|$)|page suivante|next page|^[›»>]+$/i.test(clean(texts[t]))) {
              var named = keep(links[i].getAttribute("href"));
              if (named) return named;
            }
          }
        }
        var shownPage = 1, marked = document.querySelectorAll("[aria-current], [class]");
        for (i = 0; i < marked.length; i++) {
          if ((marked[i].hasAttribute("aria-current") || /current|active|selected/i.test(classes(marked[i]))) &&
              /^\d+$/.test(clean(marked[i].textContent)) && paged(marked[i])) {
            shownPage = parseInt(clean(marked[i].textContent), 10);
            break;
          }
        }
        for (i = 0; i < links.length; i++) {
          if (clean(links[i].textContent) === String(shownPage + 1)) {
            var numbered = keep(links[i].getAttribute("href"));
            if (numbered) return numbered;
          }
        }
        return "";
      }

      var words = clean((document.title || "") + " " + (document.body ? (document.body.textContent || "").slice(0, 2500) : ""));
      var blocked = items.length === 0 && words.length < 2600 &&
        /captcha|robot|access denied|acc[èe]s refus|unusual traffic|pardon our interruption|are you human|v[ée]rifi(er|ez|cation)|blocked|bloqu[ée]/i.test(words);
      return JSON.stringify({ items: items, blocked: blocked, next: nextPage() });
    })()
    """#
}

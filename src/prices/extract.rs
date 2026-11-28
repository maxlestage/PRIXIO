//! Reads the listings of a store's page and their prices, from its HTML.
//!
//! First what the page declares: schema.org products, as JSON-LD or on the elements
//! (microdata). Then what it shows: each price in euros, with the title of the card it
//! is in. Crossed-out prices, prices per month or per kilo, savings and fees are left
//! out. A card that shows several prices says nothing here: the page is not laid out,
//! so the one written largest cannot be told from the others, and a wrong price is
//! worse than none.

use std::collections::{HashMap, HashSet};
use std::sync::LazyLock;

use ego_tree::{NodeId, NodeRef};
use regex::Regex;
use scraper::{ElementRef, Html, Node, Selector};
use serde_json::Value;

/// A listing of a page: its title, its price in euros, the page it leads to.
#[derive(Debug, Clone, PartialEq)]
pub struct Listing {
    pub title: String,
    pub price: f64,
    pub url: String,
}

/// What a page says.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct Page {
    pub items: Vec<Listing>,
    /// The store answered with a check ("are you a robot?") instead of its listings.
    pub blocked: bool,
}

const MAX_ITEMS: usize = 80;

fn regex(pattern: &str) -> Regex {
    Regex::new(pattern).expect("a valid pattern")
}

/// "1 479,00 €", "1 479€00", "1369 € , 99", "1.479 €".
static PRICE: LazyLock<Regex> = LazyLock::new(|| {
    regex(r"(?i)^\d{1,3}(?:[\s.]?\d{3})*(?:[.,]\d{1,2})?\s?(?:€|EUR)\s?(?:,?\s?\d{2})?$")
});
static CENTS_AFTER: LazyLock<Regex> = LazyLock::new(|| regex(r"(?i)(?:€|EUR),?(\d{2})$"));
static THOUSANDS: LazyLock<Regex> = LazyLock::new(|| regex(r"\.\d{3}$"));
/// What is not the title of a product.
static NOISE: LazyLock<Regex> = LazyLock::new(|| {
    regex(
        r"(?i)€|livraison|stock|panier|vendu|avis|offre|promo|garantie|retrait|disponib|exp[ée]di|commander|ajouter|comparer|sponsoris|voir |redevance|[ée]co-?part|copie priv|DEEE|rembours|paiement|mensualit|\bdont\b",
    )
});
static OLD_CLASS: LazyLock<Regex> = LazyLock::new(|| {
    regex(
        r"(?i)(^|[\s_-])(old|strike|striked|strikethrough|crossed|barre|barred|was|before|previous)([\s_-]|$)|oldprice|priceold|pricebefore|wasprice|crossedprice|strikeprice|strikethrough|line-through",
    )
});
static AFTER: LazyLock<Regex> =
    LazyLock::new(|| regex(r"(?i)^(/|par\s|x\s?\d)|/\s?(mois|kg|l|unit|pi[eè]ce|100)|mois"));
static BEFORE: LazyLock<Regex> = LazyLock::new(|| {
    regex(
        r"(?i)(conseill|barr|au lieu de|avant|[ée]tait|dont|[ée]co-?part|[ée]conomi|remise|r[ée]duction|mensualit|d[èe]s|\d\s?x|-)\S*\s*:?$",
    )
});
static BLOCKED: LazyLock<Regex> = LazyLock::new(|| {
    regex(
        r"(?i)captcha|robot|access denied|acc[èe]s refus|unusual traffic|pardon our interruption|are you human|v[ée]rifi(er|ez|cation)|blocked|bloqu[ée]",
    )
});

/// One space between words, none around.
fn clean(text: &str) -> String {
    text.split_whitespace().collect::<Vec<_>>().join(" ")
}

/// A price written for machines: "1479.00", "1 479,00".
fn number(text: &str) -> Option<f64> {
    let mut text: String = text.chars().filter(|c| !c.is_whitespace()).collect();
    let cents = text
        .rfind(',')
        .is_some_and(|at| (1..=2).contains(&(text.len() - at - 1)));
    if cents {
        text = text.replace('.', "").replace(',', ".");
    } else {
        text = text.replace(',', "");
    }
    let digits: String = text
        .chars()
        .filter(|c| c.is_ascii_digit() || *c == '.')
        .collect();
    digits
        .parse::<f64>()
        .ok()
        .filter(|price| price.is_finite() && *price > 0.0)
}

/// A price written for people; `None` when the text is not a price in euros.
fn shown(text: &str) -> Option<f64> {
    let text = clean(text);
    if !PRICE.is_match(&text) {
        return None;
    }
    let text: String = text.chars().filter(|c| !c.is_whitespace()).collect();
    let text = CENTS_AFTER.replace(&text, ",$1");
    let mut text = text.replace('€', "").replace("EUR", "").replace("eur", "");
    if text.contains(',') {
        text = text.replace('.', "").replace(',', ".");
    } else if THOUSANDS.is_match(&text) {
        text = text.replace('.', "");
    }
    text.parse::<f64>()
        .ok()
        .filter(|price| price.is_finite() && *price > 0.0)
}

/// The text of an element, as it is written (no space added between its parts).
fn text_of(node: NodeRef<Node>) -> String {
    node.descendants()
        .filter_map(|n| n.value().as_text().map(|t| &**t))
        .collect()
}

/// The same, with a space between its parts: two blocks side by side are two words.
fn words_of(node: NodeRef<Node>) -> String {
    let parts: Vec<&str> = node
        .descendants()
        .filter_map(|n| n.value().as_text().map(|t| &**t))
        .collect();
    clean(&parts.join(" "))
}

struct Reader<'a> {
    base: &'a str,
    items: Vec<Listing>,
    seen: HashSet<String>,
}

impl Reader<'_> {
    fn add(&mut self, title: &str, price: Option<f64>, url: &str) {
        let title = clean(title);
        let Some(price) = price else { return };
        if title.chars().count() < 3 || self.items.len() >= MAX_ITEMS {
            return;
        }
        if !self.seen.insert(format!("{title}|{price}")) {
            return;
        }
        self.items.push(Listing {
            title: title.chars().take(200).collect(),
            price,
            url: absolute(self.base, url),
        });
    }
}

/// `url` as a whole address, from the page it was found on; empty when it is none.
fn absolute(base: &str, url: &str) -> String {
    let url = url.trim();
    if url.is_empty() || url.starts_with('#') || url.starts_with("javascript:") {
        return String::new();
    }
    if url.starts_with("https://") || url.starts_with("http://") {
        return url.to_owned();
    }
    let Some(scheme_end) = base.find("://") else {
        return String::new();
    };
    let host_end = base[scheme_end + 3..]
        .find(['/', '?', '#'])
        .map_or(base.len(), |at| at + scheme_end + 3);
    let origin = &base[..host_end];
    if let Some(rest) = url.strip_prefix("//") {
        return format!("{}://{rest}", &base[..scheme_end]);
    }
    if url.starts_with('/') {
        return format!("{origin}{url}");
    }
    let path = base[host_end..].split(['?', '#']).next().unwrap_or("");
    let folder = path.rfind('/').map_or("/", |at| &path[..=at]);
    format!("{origin}{folder}{url}")
}

// --- 1. JSON-LD

fn is_product(node: &Value) -> bool {
    match &node["@type"] {
        Value::String(kind) => kind == "Product",
        Value::Array(kinds) => kinds.iter().any(|kind| kind == "Product"),
        _ => false,
    }
}

fn text_value(value: &Value) -> Option<String> {
    match value {
        Value::String(text) => Some(text.clone()),
        Value::Number(number) => Some(number.to_string()),
        _ => None,
    }
}

/// The price in euros of a product, and the page of its offer.
fn offer_of(product: &Value) -> Option<(f64, String)> {
    let offers = match &product["offers"] {
        Value::Array(list) => list.first()?,
        other => other,
    };
    if !offers.is_object() {
        return None;
    }
    let detail = match &offers["priceSpecification"] {
        Value::Array(list) => list.first().unwrap_or(&Value::Null),
        other => other,
    };
    let raw = [&offers["price"], &offers["lowPrice"], &detail["price"]]
        .into_iter()
        .find_map(text_value)?;
    let currency = [&offers["priceCurrency"], &detail["priceCurrency"]]
        .into_iter()
        .find_map(text_value)
        .unwrap_or_default()
        .to_uppercase();
    if !currency.is_empty() && currency != "EUR" {
        return None;
    }
    Some((
        number(&raw)?,
        text_value(&offers["url"]).unwrap_or_default(),
    ))
}

fn walk(reader: &mut Reader, node: &Value, depth: usize) {
    if depth > 9 {
        return;
    }
    match node {
        Value::Array(list) => list.iter().for_each(|item| walk(reader, item, depth + 1)),
        Value::Object(map) => {
            if is_product(node)
                && let Some((price, offer_url)) = offer_of(node)
            {
                let url = text_value(&node["url"]).unwrap_or(offer_url);
                let name = text_value(&node["name"]).unwrap_or_default();
                reader.add(&name, Some(price), &url);
            }
            for value in map.values() {
                if value.is_object() || value.is_array() {
                    walk(reader, value, depth + 1);
                }
            }
        }
        _ => {}
    }
}

// --- 3. What the page shows

fn element<'a>(node: NodeRef<'a, Node>) -> Option<ElementRef<'a>> {
    ElementRef::wrap(node)
}

fn tag<'a>(element: &ElementRef<'a>) -> &'a str {
    element.value().name()
}

/// A price crossed out, hidden, or named as an old one.
fn crossed(price: ElementRef) -> bool {
    std::iter::once(*price)
        .chain(price.ancestors())
        .take(4)
        .filter_map(element)
        .any(|node| {
            if matches!(tag(&node), "del" | "s" | "strike") || node.attr("hidden").is_some() {
                return true;
            }
            if node
                .attr("class")
                .is_some_and(|names| OLD_CLASS.is_match(names))
            {
                return true;
            }
            node.attr("style").is_some_and(|style| {
                let style: String = style.chars().filter(|c| !c.is_whitespace()).collect();
                style.contains("line-through")
                    || style.contains("display:none")
                    || style.contains("visibility:hidden")
            })
        })
}

/// A price that is not the price: per month, per kilo, a saving, a fee. The words of a
/// neighbour that has a price of its own are about that one.
fn partial(price: ElementRef, prices: &HashSet<NodeId>) -> bool {
    let own = |node: NodeRef<Node>| node.descendants().any(|n| prices.contains(&n.id()));
    let mut before = String::new();
    let mut after = String::new();
    for node in std::iter::once(*price).chain(price.ancestors()).take(2) {
        if before.is_empty()
            && let Some(previous) = node.prev_sibling().filter(|n| !own(*n))
        {
            let text = clean(&text_of(previous));
            let count = text.chars().count();
            before = text.chars().skip(count.saturating_sub(32)).collect();
        }
        if after.is_empty()
            && let Some(next) = node.next_sibling().filter(|n| !own(*n))
        {
            after = clean(&text_of(next)).chars().take(32).collect();
        }
    }
    AFTER.is_match(&after) || BEFORE.is_match(&before)
}

fn good(text: &str) -> bool {
    let length = text.chars().count();
    (10..=200).contains(&length)
        && text.split(' ').count() >= 2
        && !NOISE.is_match(text)
        && !PRICE.is_match(text)
}

/// The title of a card: what is marked as one, else the longest name a link carries.
fn title_in<'a>(card: ElementRef<'a>) -> Option<(String, ElementRef<'a>)> {
    let mut best: Option<(String, ElementRef)> = None;
    let keep = |text: String, node: ElementRef<'a>, best: &mut Option<(String, ElementRef<'a>)>| {
        if good(&text)
            && best
                .as_ref()
                .is_none_or(|(known, _)| text.len() > known.len())
        {
            *best = Some((text, node));
        }
    };
    let named = card.descendent_elements().filter(|node| {
        matches!(tag(node), "h1" | "h2" | "h3" | "h4" | "h5")
            || node.attr("itemprop") == Some("name")
            || node.attr("class").is_some_and(|names| {
                let names = names.to_lowercase();
                ["title", "name", "designation", "libelle"]
                    .iter()
                    .any(|word| names.contains(word))
            })
    });
    for node in named.take(12) {
        let text = node.attr("title").map_or_else(|| words_of(*node), clean);
        keep(text, node, &mut best);
    }
    if best.is_some() {
        return best;
    }
    let links = card.descendent_elements().filter(|node| {
        (tag(node) == "a" && node.attr("href").is_some())
            || (tag(node) == "img" && node.attr("alt").is_some())
    });
    for node in links.take(12) {
        let text = ["title", "aria-label", "alt"]
            .iter()
            .find_map(|name| node.attr(name))
            .map_or_else(|| words_of(*node), clean);
        keep(text, node, &mut best);
    }
    best
}

fn href<'a>(node: &ElementRef<'a>) -> Option<&'a str> {
    (tag(node) == "a")
        .then(|| node.attr("href"))
        .flatten()
        .filter(|link| {
            !link.is_empty() && !link.starts_with('#') && !link.starts_with("javascript:")
        })
}

/// The link an element is in, itself included.
fn link_around<'a>(node: ElementRef<'a>) -> Option<&'a str> {
    std::iter::once(*node)
        .chain(node.ancestors())
        .filter_map(element)
        .find_map(|n| href(&n))
}

/// The page a card leads to: the link around its title, in it, around the card, or the
/// first link of the card.
fn link_of(card: ElementRef, title: ElementRef) -> String {
    link_around(title)
        .or_else(|| title.descendent_elements().find_map(|n| href(&n)))
        .or_else(|| link_around(card))
        .or_else(|| card.descendent_elements().find_map(|n| href(&n)))
        .unwrap_or("")
        .to_owned()
}

struct Found<'a> {
    card: ElementRef<'a>,
    title: String,
    link: String,
    price: f64,
}

fn shown_listings(reader: &mut Reader, document: &Html) {
    // Every price in euros: "1 479", "€" and "00" are often three elements, so the
    // price is the outermost element around a "€" whose whole text is a price.
    let mut prices: Vec<ElementRef> = Vec::new();
    let mut ids: HashSet<NodeId> = HashSet::new();
    for node in document.tree.nodes() {
        let Some(text) = node.value().as_text() else {
            continue;
        };
        if !text.contains('€') && !text.contains("EUR") {
            continue;
        }
        let mut whole = None;
        for up in node.ancestors().filter_map(element).take(4) {
            if matches!(
                tag(&up),
                "script" | "style" | "noscript" | "option" | "template"
            ) {
                whole = None;
                break;
            }
            let text = clean(&text_of(*up));
            if text.chars().count() > 24 {
                break;
            }
            if PRICE.is_match(&text) {
                whole = Some(up);
            }
        }
        if let Some(whole) = whole
            && prices.len() < 300
            && ids.insert(whole.id())
        {
            prices.push(whole);
        }
    }

    // Each price with the nearest element around it that has a title: its card.
    let mut found: Vec<Found> = Vec::new();
    let mut olds: Vec<(ElementRef, f64)> = Vec::new();
    for price in &prices {
        let Some(value) = shown(&text_of(**price)) else {
            continue;
        };
        if crossed(*price) {
            olds.push((*price, value));
            continue;
        }
        if partial(*price, &ids) {
            continue;
        }
        for card in price.ancestors().filter_map(element).take(9) {
            if tag(&card) == "body" || tag(&card) == "html" {
                break;
            }
            // More than a few prices: the list, not a card.
            let inside = card.descendants().filter(|n| ids.contains(&n.id())).count();
            if inside > 4 {
                break;
            }
            if let Some((title, node)) = title_in(card) {
                found.push(Found {
                    card,
                    link: link_of(card, node),
                    title,
                    price: value,
                });
                break;
            }
        }
    }

    let holds = |outer: &ElementRef, inner: &ElementRef| {
        outer.id() != inner.id() && inner.ancestors().any(|n| n.id() == outer.id())
    };
    let mut cards: Vec<(NodeId, &Found, Vec<f64>)> = Vec::new();
    let mut index: HashMap<NodeId, usize> = HashMap::new();
    for entry in &found {
        // A "card" that holds another card is the list: its title is another product's.
        if found.iter().any(|other| holds(&entry.card, &other.card)) {
            continue;
        }
        // A small amount beside a crossed-out price is the saving, not the price.
        let saving = olds.iter().any(|(old, was)| {
            old.ancestors().any(|n| n.id() == entry.card.id()) && entry.price < was * 0.3
        });
        if saving {
            continue;
        }
        let at = *index.entry(entry.card.id()).or_insert_with(|| {
            cards.push((entry.card.id(), entry, Vec::new()));
            cards.len() - 1
        });
        if !cards[at].2.contains(&entry.price) {
            cards[at].2.push(entry.price);
        }
    }
    for (_, entry, values) in cards {
        // Several prices in one card: which one is to pay cannot be told from here.
        if let [price] = values[..] {
            reader.add(&entry.title, Some(price), &entry.link);
        }
    }
}

/// Reads a page. `base` is its address, for the links it writes in short.
pub fn read(html: &str, base: &str) -> Page {
    let document = Html::parse_document(html);
    let mut reader = Reader {
        base,
        items: Vec::new(),
        seen: HashSet::new(),
    };
    let select = |css: &str| Selector::parse(css).expect("a valid selector");

    for script in document.select(&select(r#"script[type="application/ld+json"]"#)) {
        if let Ok(value) = serde_json::from_str::<Value>(&text_of(*script)) {
            walk(&mut reader, &value, 0);
        }
    }

    let name = select(r#"[itemprop="name"]"#);
    let price = select(r#"[itemprop="price"]"#);
    let currency = select(r#"[itemprop="priceCurrency"]"#);
    let link = select(r#"a[itemprop="url"], link[itemprop="url"], a[href]"#);
    for scope in document.select(&select(r#"[itemtype*="schema.org/Product"]"#)) {
        let (Some(name), Some(price)) = (scope.select(&name).next(), scope.select(&price).next())
        else {
            continue;
        };
        let code = scope.select(&currency).next().map(|node| {
            node.attr("content")
                .map_or_else(|| words_of(*node), clean)
                .to_uppercase()
        });
        if code.is_some_and(|code| !matches!(code.as_str(), "" | "EUR" | "€")) {
            continue;
        }
        let value = match price.attr("content") {
            Some(content) => number(content),
            None => shown(&text_of(*price)),
        };
        let title = name.attr("content").map_or_else(|| words_of(*name), clean);
        let url = scope
            .select(&link)
            .next()
            .and_then(|node| node.attr("href"))
            .unwrap_or("");
        reader.add(&title, value, url);
    }

    shown_listings(&mut reader, &document);

    let title = document
        .select(&select("title"))
        .next()
        .map(|node| words_of(*node))
        .unwrap_or_default();
    let body: String = document
        .select(&select("body"))
        .next()
        .map(|node| words_of(*node))
        .unwrap_or_default()
        .chars()
        .take(2500)
        .collect();
    let blocked = reader.items.is_empty()
        && body.chars().count() < 2400
        && BLOCKED.is_match(&format!("{title} {body}"));
    Page {
        items: reader.items,
        blocked,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn page(body: &str) -> Page {
        read(
            &format!(
                "<!doctype html><html><head><meta charset=\"utf-8\"></head><body>{body}</body></html>"
            ),
            "https://shop.example/search?q=x",
        )
    }

    fn card(title: &str, price: &str, extra: &str) -> String {
        format!(
            r#"<li class="product-card"><a href="/p/1"><img alt="photo"><h3 class="product-title">{title}</h3></a>{extra}<div class="price">{price}</div><button>Ajouter au panier</button></li>"#
        )
    }

    fn pairs(page: &Page) -> Vec<(&str, f64)> {
        page.items
            .iter()
            .map(|item| (item.title.as_str(), item.price))
            .collect()
    }

    #[test]
    fn reads_prices_written_for_people() {
        for (text, price) in [
            ("1 479,00 €", 1479.0),
            ("1\u{a0}479€00", 1479.0),
            ("1369 € , 99", 1369.99),
            ("1.479 €", 1479.0),
            ("19,99 €", 19.99),
            ("799€", 799.0),
            ("1 479,00 EUR", 1479.0),
        ] {
            assert_eq!(shown(text), Some(price), "{text}");
        }
        for text in ["À partir de 1 479 €", "61,62 €/mois", "$999", "1 479", "€"] {
            assert_eq!(shown(text), None, "{text}");
        }
    }

    #[test]
    fn reads_declared_products() {
        let found = page(
            r#"<script type="application/ld+json">{"@type":"ItemList","itemListElement":[
                {"@type":"ListItem","item":{"@type":"Product","name":"iPhone 17 Pro Max 256 Go Argent","url":"/p/1","offers":{"price":"1479.00","priceCurrency":"EUR"}}},
                {"@type":"ListItem","item":{"@type":"Product","name":"iPhone 17 Pro 256 Go","offers":{"@type":"AggregateOffer","lowPrice":1329,"priceCurrency":"EUR"}}},
                {"@type":"ListItem","item":{"@type":"Product","name":"Dollars","offers":{"price":999,"priceCurrency":"USD"}}}]}</script>
               <div itemscope itemtype="https://schema.org/Product"><a href="x"><span itemprop="name">Casque Sony WH-1000XM6</span></a><span itemprop="price" content="399.00">399,00 €</span><meta itemprop="priceCurrency" content="EUR"></div>"#,
        );
        assert_eq!(
            pairs(&found),
            [
                ("iPhone 17 Pro Max 256 Go Argent", 1479.0),
                ("iPhone 17 Pro 256 Go", 1329.0),
                ("Casque Sony WH-1000XM6", 399.0)
            ]
        );
        assert_eq!(found.items[0].url, "https://shop.example/p/1");
        assert_eq!(found.items[2].url, "https://shop.example/x");
    }

    #[test]
    fn reads_cards_and_leaves_out_what_is_not_the_price() {
        let found = page(&format!(
            "<ul>{}{}{}{}</ul>",
            card(
                "Apple iPhone 17 Pro Max 256 Go Argent",
                r#"<span>1 479</span><span>€</span><sup>00</sup>"#,
                r#"<del>1 599,00 €</del><p>ou <span>61,62 €</span>/mois</p>"#
            ),
            card(
                "Apple iPhone 17 Pro Max 512 Go Argent",
                "1 729€<sup>00</sup>",
                r#"<span class="old-price">1 829,00 €</span><span>dont <span>0,02 €</span> d'éco-participation</span>"#
            ),
            card(
                "Téléviseur LG OLED 65 pouces C5",
                "1 999,99 €",
                r#"<span style="text-decoration: line-through">2 499,99 €</span><span>Économisez <b>500 €</b></span>"#
            ),
            card("Coque iPhone 17 Pro Max", "19,99 €", ""),
        ));
        assert_eq!(
            pairs(&found),
            [
                ("Apple iPhone 17 Pro Max 256 Go Argent", 1479.0),
                ("Apple iPhone 17 Pro Max 512 Go Argent", 1729.0),
                ("Téléviseur LG OLED 65 pouces C5", 1999.99),
                ("Coque iPhone 17 Pro Max", 19.99),
            ]
        );
        assert_eq!(found.items[0].url, "https://shop.example/p/1");
    }

    #[test]
    fn a_title_is_never_borrowed_and_two_prices_say_nothing() {
        // The second card has no title: the title of the first one is not its title.
        let found = page(&format!(
            r#"<div class="results">{}<li class="product-card"><div class="price">1 329,00 €</div></li></div>"#,
            card("Apple iPhone 17 Pro Max 256 Go Argent", "1 479,00 €", "")
        ));
        assert_eq!(
            pairs(&found),
            [("Apple iPhone 17 Pro Max 256 Go Argent", 1479.0)]
        );
        // Which of the two is to pay cannot be told without the layout.
        let found = page(&card(
            "Aspirateur Dyson V15 Detect Absolute",
            "649,00 €",
            "<span>699,00 €</span>",
        ));
        assert_eq!(found.items, []);
        // The saving badge beside a crossed-out price is not the price.
        let found = page(&card(
            "Apple iPhone 17 Pro Max 256 Go Bleu",
            "<span>1369</span><span> € </span><span>,</span><span>99</span>",
            "<s>1 522,21€</s><span>152,22 €</span>",
        ));
        assert_eq!(
            pairs(&found),
            [("Apple iPhone 17 Pro Max 256 Go Bleu", 1369.99)]
        );
    }

    #[test]
    fn says_when_the_store_refuses() {
        assert!(page("<p>Please verify you are human. CAPTCHA</p>").blocked);
        let nothing = page("<h1>Aucun résultat pour votre recherche</h1>");
        assert!(!nothing.blocked && nothing.items.is_empty());
    }

    #[test]
    fn completes_links() {
        let base = "https://shop.example/search/phones?q=x";
        assert_eq!(absolute(base, "/p/1"), "https://shop.example/p/1");
        assert_eq!(absolute(base, "p/1"), "https://shop.example/search/p/1");
        assert_eq!(absolute(base, "//cdn.example/p"), "https://cdn.example/p");
        assert_eq!(
            absolute(base, "https://other.example/p"),
            "https://other.example/p"
        );
        assert_eq!(absolute(base, "#top"), "");
    }
}

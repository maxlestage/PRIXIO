//! The stores whose search page is read, and the address of that search. The same
//! stores, under the same names, as in the iOS app (`ios/Core/…/Merchants.swift`),
//! but for those that sell second-hand things: each of those is one of a kind.

/// How a store writes a request in the address of its search.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Encoding {
    /// `iphone+17`, in a query string.
    Plus,
    /// `iphone%2017`, in a path.
    Percent,
    /// `iphone-17`, in a path.
    Dash,
}

#[derive(Debug)]
pub struct Store {
    pub id: &'static str,
    template: &'static str,
    encoding: Encoding,
}

const fn store(id: &'static str, template: &'static str, encoding: Encoding) -> Store {
    Store {
        id,
        template,
        encoding,
    }
}

pub const STORES: &[Store] = &[
    store(
        "apple",
        "https://www.apple.com/fr/search/{q}?src=globalnav",
        Encoding::Dash,
    ),
    store(
        "samsung",
        "https://www.samsung.com/fr/search/?searchvalue={q}",
        Encoding::Plus,
    ),
    store("nike", "https://www.nike.com/fr/w?q={q}", Encoding::Percent),
    store(
        "adidas",
        "https://www.adidas.fr/search?q={q}",
        Encoding::Plus,
    ),
    store(
        "fnac",
        "https://www.fnac.com/SearchResult/ResultList.aspx?Search={q}",
        Encoding::Plus,
    ),
    store(
        "darty",
        "https://www.darty.com/nav/recherche?text={q}",
        Encoding::Plus,
    ),
    store(
        "boulanger",
        "https://www.boulanger.com/resultats?tr={q}",
        Encoding::Plus,
    ),
    store(
        "ldlc",
        "https://www.ldlc.com/recherche/{q}/",
        Encoding::Percent,
    ),
    store(
        "rueducommerce",
        "https://www.rueducommerce.fr/recherche/{q}",
        Encoding::Percent,
    ),
    store(
        "decathlon",
        "https://www.decathlon.fr/search?Ntt={q}",
        Encoding::Plus,
    ),
    store(
        "ikea",
        "https://www.ikea.com/fr/fr/search/?q={q}",
        Encoding::Plus,
    ),
    store(
        "zalando",
        "https://www.zalando.fr/catalogue/?q={q}",
        Encoding::Plus,
    ),
    store(
        "leroymerlin",
        "https://www.leroymerlin.fr/recherche={q}",
        Encoding::Percent,
    ),
    store(
        "manomano",
        "https://www.manomano.fr/recherche/{q}",
        Encoding::Percent,
    ),
    store(
        "sephora",
        "https://www.sephora.fr/recherche/?q={q}",
        Encoding::Plus,
    ),
    store(
        "zooplus",
        "https://www.zooplus.fr/search/results?q={q}",
        Encoding::Plus,
    ),
    store("amazon", "https://www.amazon.fr/s?k={q}", Encoding::Plus),
    store(
        "cdiscount",
        "https://www.cdiscount.com/search/10/{q}.html",
        Encoding::Plus,
    ),
    store(
        "carrefour",
        "https://www.carrefour.fr/s?q={q}",
        Encoding::Plus,
    ),
    store(
        "leclerc",
        "https://www.e.leclerc/recherche?q={q}",
        Encoding::Plus,
    ),
    store(
        "auchan",
        "https://www.auchan.fr/recherche?text={q}",
        Encoding::Plus,
    ),
    store(
        "aliexpress",
        "https://fr.aliexpress.com/w/wholesale-{q}.html",
        Encoding::Dash,
    ),
    store(
        "backmarket",
        "https://www.backmarket.fr/fr-fr/search?q={q}",
        Encoding::Plus,
    ),
];

pub fn find(id: &str) -> Option<&'static Store> {
    STORES.iter().find(|store| store.id == id)
}

/// `www.ldlc.com` of `https://www.ldlc.com/fiche/1.html`, in lower case.
fn host(url: &str) -> Option<String> {
    let rest = url.strip_prefix("https://")?;
    let host = rest.split(['/', '?', '#']).next()?;
    (!host.is_empty() && !host.contains(['@', ':'])).then(|| host.to_lowercase())
}

/// The store a page belongs to: its site, or a part of its site (`fr.` for `www.`).
/// `None` for any other address: only the stores' own pages are read.
pub fn of_page(url: &str) -> Option<&'static Store> {
    let host = host(url)?;
    STORES.iter().find(|store| {
        let site = host_of(store.template);
        let site = site
            .strip_prefix("www.")
            .or_else(|| site.strip_prefix("fr."))
            .unwrap_or(site);
        host == site || host.ends_with(&format!(".{site}"))
    })
}

fn host_of(template: &'static str) -> &'static str {
    let rest = template.strip_prefix("https://").unwrap_or(template);
    rest.split(['/', '?']).next().unwrap_or("")
}

impl Store {
    /// The store's search page for `query`; `None` when the request has no word.
    pub fn search_url(&self, query: &str) -> Option<String> {
        let words: Vec<String> = query
            .split_whitespace()
            .map(|word| {
                word.bytes()
                    .map(|byte| {
                        if byte.is_ascii_alphanumeric() || b"-._~".contains(&byte) {
                            char::from(byte).to_string()
                        } else {
                            format!("%{byte:02X}")
                        }
                    })
                    .collect()
            })
            .collect();
        if words.is_empty() {
            return None;
        }
        let joined = words.join(match self.encoding {
            Encoding::Plus => "+",
            Encoding::Percent => "%20",
            Encoding::Dash => "-",
        });
        Some(self.template.replace("{q}", &joined))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn writes_the_search_of_each_store() {
        let url = |id: &str, query: &str| find(id).and_then(|store| store.search_url(query));
        assert_eq!(
            url("ldlc", "iPhone 17 Pro Max").as_deref(),
            Some("https://www.ldlc.com/recherche/iPhone%2017%20Pro%20Max/")
        );
        assert_eq!(
            url("leclerc", " café  moulu 1 kg ").as_deref(),
            Some("https://www.e.leclerc/recherche?q=caf%C3%A9+moulu+1+kg")
        );
        assert_eq!(
            url("apple", "iphone 17").as_deref(),
            Some("https://www.apple.com/fr/search/iphone-17?src=globalnav")
        );
        assert_eq!(url("ldlc", "   "), None);
        // A page is read only on a store's own site.
        let store = |url: &str| of_page(url).map(|store| store.id);
        assert_eq!(
            store("https://www.ldlc.com/fiche/PB00702830.html"),
            Some("ldlc")
        );
        assert_eq!(store("https://secure.e.leclerc/fp/x"), Some("leclerc"));
        assert_eq!(
            store("https://www.aliexpress.com/item/1.html"),
            Some("aliexpress")
        );
        assert_eq!(store("https://ldlc.com.evil.example/fiche"), None);
        assert_eq!(store("https://evil.example/?u=https://www.ldlc.com/"), None);
        assert_eq!(store("http://www.ldlc.com/fiche"), None);
        assert_eq!(store("https://user@www.ldlc.com/"), None);
        assert_eq!(store("https://localhost:8080/"), None);
        assert!(find("leboncoin").is_none());
        // Every store is named once, and its search is on its own site, over HTTPS.
        for (index, store) in STORES.iter().enumerate() {
            assert!(STORES[..index].iter().all(|other| other.id != store.id));
            assert!(store.template.starts_with("https://") && store.template.contains("{q}"));
        }
    }
}

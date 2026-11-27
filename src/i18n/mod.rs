//! The three languages of the site: English, French and Spanish.
//!
//! [`Ui`] holds the short texts of the islands (compiled for the browser too);
//! [`Texts`] holds everything the server writes in a page. Both are plain structs:
//! a missing translation does not compile.

mod ui;

#[cfg(not(target_arch = "wasm32"))]
mod en;
#[cfg(not(target_arch = "wasm32"))]
mod es;
#[cfg(not(target_arch = "wasm32"))]
mod fr;

pub use ui::Ui;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Lang {
    En,
    Fr,
    Es,
}

impl Lang {
    pub const ALL: [Lang; 3] = [Lang::Fr, Lang::En, Lang::Es];

    /// The language of the pages a static host serves without knowing the visitor.
    pub const DEFAULT: Lang = Lang::Fr;

    pub fn code(self) -> &'static str {
        match self {
            Lang::En => "en",
            Lang::Fr => "fr",
            Lang::Es => "es",
        }
    }

    /// Its own name, as written in the language switch.
    pub fn name(self) -> &'static str {
        match self {
            Lang::En => "English",
            Lang::Fr => "Français",
            Lang::Es => "Español",
        }
    }

    /// Open Graph locale.
    pub fn locale(self) -> &'static str {
        match self {
            Lang::En => "en_US",
            Lang::Fr => "fr_FR",
            Lang::Es => "es_ES",
        }
    }

    pub fn parse(code: &str) -> Option<Lang> {
        match code {
            "en" => Some(Lang::En),
            "fr" => Some(Lang::Fr),
            "es" => Some(Lang::Es),
            _ => None,
        }
    }

    /// The texts of the islands.
    pub fn ui(self) -> &'static Ui {
        match self {
            Lang::En => &ui::EN,
            Lang::Fr => &ui::FR,
            Lang::Es => &ui::ES,
        }
    }

    /// The texts of the pages.
    #[cfg(not(target_arch = "wasm32"))]
    pub fn texts(self) -> &'static Texts {
        match self {
            Lang::En => &en::EN,
            Lang::Fr => &fr::FR,
            Lang::Es => &es::ES,
        }
    }
}

/// The best language for an `Accept-Language` header (`fr-FR,fr;q=0.9,en;q=0.8`).
pub fn pick_lang(accept_language: &str) -> Lang {
    let mut best: Option<(f32, Lang)> = None;
    for part in accept_language.split(',') {
        let mut pieces = part.trim().split(';');
        let tag = pieces.next().unwrap_or("").trim().to_ascii_lowercase();
        let quality = pieces
            .find_map(|p| p.trim().strip_prefix("q=")?.parse::<f32>().ok())
            .unwrap_or(1.0);
        let Some(lang) = tag.get(..2).and_then(Lang::parse) else {
            continue;
        };
        if quality > 0.0 && best.is_none_or(|(q, _)| quality > q) {
            best = Some((quality, lang));
        }
    }
    best.map_or(Lang::DEFAULT, |(_, lang)| lang)
}

/// A price in euros, written the way the language writes it: `1 049,00 €`,
/// `€1,049.00`, `1049,00 €`.
pub fn price(lang: Lang, cents: u32) -> String {
    let (units, rest) = (cents / 100, cents % 100);
    let grouped = |sep: &str| {
        let digits = units.to_string();
        let mut out = String::new();
        for (i, c) in digits.chars().enumerate() {
            if i > 0 && (digits.len() - i) % 3 == 0 {
                out.push_str(sep);
            }
            out.push(c);
        }
        out
    };
    match lang {
        Lang::En => format!("€{}.{rest:02}", grouped(",")),
        // A narrow no-break space between thousands, a no-break space before the sign.
        Lang::Fr => format!("{},{rest:02}\u{a0}€", grouped("\u{202f}")),
        Lang::Es if units < 10_000 => format!("{units},{rest:02}\u{a0}€"),
        Lang::Es => format!("{},{rest:02}\u{a0}€", grouped(".")),
    }
}

/// A price without cents when they are zero: `180 €`, `€180`.
pub fn price_short(lang: Lang, cents: u32) -> String {
    if !cents.is_multiple_of(100) {
        return price(lang, cents);
    }
    let full = price(lang, cents);
    match lang {
        Lang::En => full.trim_end_matches(".00").to_owned(),
        Lang::Fr | Lang::Es => full.replace(",00", ""),
    }
}

/// A title and its text.
pub type Pair = (&'static str, &'static str);

/// The heading of a section of the home page.
#[cfg(not(target_arch = "wasm32"))]
pub struct Section {
    pub label: &'static str,
    pub title: &'static str,
    pub lead: &'static str,
}

/// A legal page: privacy, terms, legal notice.
#[cfg(not(target_arch = "wasm32"))]
pub struct Legal {
    pub title: &'static str,
    pub intro: &'static str,
    pub sections: &'static [Pair],
}

/// Everything the server writes in a page.
#[cfg(not(target_arch = "wasm32"))]
pub struct Texts {
    // ----- Meta -----
    pub meta_title: &'static str,
    pub meta_description: &'static str,
    pub tagline: &'static str,
    pub slogan: &'static str,
    pub skip: &'static str,
    pub fictive: &'static str,
    pub example: &'static str,
    pub soon: &'static str,

    // ----- Navigation -----
    /// One label per entry of `routes::NAV`.
    pub nav: [&'static str; 8],
    pub nav_cta: &'static str,
    pub menu: &'static str,
    pub close: &'static str,
    pub language: &'static str,
    pub install: &'static str,
    pub install_hint: &'static str,

    // ----- Hero -----
    pub hero_badge: &'static str,
    pub hero_title: [&'static str; 2],
    pub hero_lead: &'static str,
    pub hero_primary: &'static str,
    pub hero_secondary: &'static str,
    pub store_small: &'static str,
    pub hero_points: [&'static str; 3],
    pub phone_query: &'static str,
    pub phone_best: &'static str,
    pub phone_lowest: &'static str,
    pub phone_vendor: &'static str,
    pub phone_saving: &'static str,
    pub phone_buy: &'static str,
    pub phone_offers: &'static str,
    pub phone_checked: &'static str,
    pub phone_tabs: [&'static str; 4],
    pub hero_chips: [&'static str; 3],
    pub scroll: &'static str,

    // ----- Categories -----
    pub categories: [&'static str; 16],

    // ----- How it works -----
    pub how: Section,
    pub how_steps: [Pair; 4],

    // ----- Universal search -----
    pub search: Section,
    pub search_modes: [&'static str; 8],
    pub search_quote: &'static str,
    pub search_quote_note: &'static str,
    pub scan_title: &'static str,
    pub scan_text: &'static str,
    pub scan_steps: [&'static str; 4],
    pub photo_title: &'static str,
    pub photo_text: &'static str,
    pub photo_tags: [&'static str; 5],
    pub photo_exact: &'static str,
    pub photo_similar: &'static str,
    pub voice_title: &'static str,
    pub voice_text: &'static str,

    // ----- Comparison -----
    pub compare: Section,
    pub compare_fields: [&'static str; 10],
    pub offer_new: &'static str,
    pub offer_stock: &'static str,
    pub offer_delivery: &'static str,
    pub offer_free_shipping: &'static str,
    pub offer_link: &'static str,
    pub offer_link_note: &'static str,
    pub filters_title: &'static str,
    pub filters: [&'static str; 11],

    // ----- Total price -----
    pub total: Section,
    pub total_fees_title: &'static str,
    pub total_fees: [&'static str; 6],

    // ----- Exact product -----
    pub exact: Section,
    pub exact_query: &'static str,
    pub exact_variants: [&'static str; 5],
    pub exact_never: &'static str,
    pub exact_diffs_title: &'static str,
    pub exact_diffs: [&'static str; 9],
    pub exact_note: &'static str,

    // ----- Price history -----
    pub history: Section,
    pub history_points: [Pair; 3],

    // ----- Alerts -----
    pub alerts: Section,
    pub alert_types: [&'static str; 6],

    // ----- Wish lists -----
    pub lists: Section,
    pub list_names: [&'static str; 7],
    pub list_fields_title: &'static str,
    pub list_fields: [&'static str; 6],

    // ----- Assistant -----
    pub assistant: Section,
    pub assistant_tagline: &'static str,

    // ----- Alternatives -----
    pub alt: Section,
    pub alt_steps: [&'static str; 5],
    pub alt_note: &'static str,

    // ----- Basket -----
    pub basket: Section,
    pub basket_points: [&'static str; 6],
    pub basket_goal: &'static str,

    // ----- Deals -----
    pub deals: Section,
    pub deals_items: [&'static str; 8],
    pub deals_note: &'static str,

    // ----- Product sheet -----
    pub sheet: Section,
    pub sheet_items: [&'static str; 22],

    // ----- iOS app -----
    pub app: Section,
    pub app_tabs: [Pair; 4],
    pub app_home_title: &'static str,
    pub app_home: [&'static str; 10],
    pub app_native: &'static str,

    // ----- More features -----
    pub more: Section,
    pub more_items: [Pair; 18],

    // ----- Trust -----
    pub trust: Section,
    pub trust_items: [&'static str; 12],
    pub trust_note: &'static str,

    // ----- Pricing -----
    pub pricing: Section,
    pub free_title: &'static str,
    pub free_price: &'static str,
    pub free_note: &'static str,
    pub free_items: [&'static str; 8],
    pub plus_title: &'static str,
    pub plus_badge: &'static str,
    pub plus_price: &'static str,
    pub plus_note: &'static str,
    pub plus_items: [&'static str; 10],
    pub affiliation_title: &'static str,
    pub affiliation: &'static str,

    // ----- Vision -----
    pub vision_label: &'static str,
    pub vision_lines: [&'static str; 3],
    pub vision_text: &'static str,
    pub vision_items: [&'static str; 14],
    pub vision_close: &'static str,

    // ----- FAQ -----
    pub faq: Section,
    pub faq_items: [Pair; 8],

    // ----- Footer -----
    pub footer_about: &'static str,
    pub footer_product: &'static str,
    pub footer_features: &'static str,
    pub footer_features_links: [&'static str; 8],
    pub footer_project: &'static str,
    pub footer_project_links: [&'static str; 5],
    pub footer_legal: &'static str,
    pub footer_languages: &'static str,
    pub footer_app: &'static str,
    pub footer_app_text: &'static str,
    pub footer_status: &'static str,
    pub footer_made: &'static str,
    pub footer_top: &'static str,
    pub footer_rights: &'static str,
    pub footer_disclaimers: [&'static str; 4],
    pub footer_badges: [&'static str; 4],

    // ----- Legal pages -----
    pub legal_updated: &'static str,
    pub legal_back: &'static str,
    pub privacy: Legal,
    pub terms: Legal,
    pub notice: Legal,

    // ----- Not found -----
    pub nf_title: &'static str,
    pub nf_text: &'static str,
    pub nf_back: &'static str,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn picks_the_preferred_language() {
        assert_eq!(pick_lang("fr-FR,fr;q=0.9,en;q=0.8"), Lang::Fr);
        assert_eq!(pick_lang("es-MX,es;q=0.9"), Lang::Es);
        assert_eq!(pick_lang("de-DE,de;q=0.9,en;q=0.5"), Lang::En);
        assert_eq!(pick_lang("en;q=0.2, es;q=0.7"), Lang::Es);
        assert_eq!(pick_lang("de"), Lang::DEFAULT);
        assert_eq!(pick_lang(""), Lang::DEFAULT);
    }

    #[test]
    fn writes_prices_like_each_language() {
        assert_eq!(price(Lang::En, 104_900), "€1,049.00");
        assert_eq!(price(Lang::Fr, 104_900), "1\u{202f}049,00\u{a0}€");
        assert_eq!(price(Lang::Es, 104_900), "1049,00\u{a0}€");
        assert_eq!(price(Lang::Es, 1_250_000), "12.500,00\u{a0}€");
        assert_eq!(price(Lang::Fr, 17_999), "179,99\u{a0}€");
        assert_eq!(price_short(Lang::Fr, 18_000), "180\u{a0}€");
        assert_eq!(price_short(Lang::En, 18_000), "€180");
        assert_eq!(price_short(Lang::En, 17_999), "€179.99");
    }

    #[test]
    fn codes_round_trip() {
        for lang in Lang::ALL {
            assert_eq!(Lang::parse(lang.code()), Some(lang));
        }
        assert_eq!(Lang::parse("de"), None);
    }
}

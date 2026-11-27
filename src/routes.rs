//! The URLs of the site: `/{lang}/`, `/{lang}/privacy/`, `/{lang}/terms/`,
//! `/{lang}/legal/`, behind an optional base path (`/PRIXIO` on GitHub Pages).

use std::sync::OnceLock;

pub use crate::i18n::Lang;

/// The source code of the project.
pub const REPOSITORY: &str = "https://github.com/maxlestage/PRIXIO";
/// The framework the site is written with.
pub const PAQUETS: &str = "https://github.com/maxlestage/Paquets";

/// The sections of the home page listed in the menu (their `id`).
pub const NAV: [&str; 8] = [
    "how",
    "compare",
    "history",
    "alerts",
    "assistant",
    "basket",
    "pricing",
    "faq",
];

static BASE: OnceLock<String> = OnceLock::new();

/// Sets the base path once, before anything is rendered: `""` (the default) or
/// `/PRIXIO`. The server takes it from `BASE_PATH`, the browser from `data-base`.
pub fn set_base(base: &str) {
    let _ = BASE.set(normalize_base(base));
}

/// `""`, or `/something` without a trailing slash.
pub fn normalize_base(base: &str) -> String {
    let base = base.trim().trim_end_matches('/');
    match base {
        "" => String::new(),
        b if b.starts_with('/') => b.to_owned(),
        b => format!("/{b}"),
    }
}

/// The base path, without trailing slash (empty by default).
pub fn base() -> &'static str {
    BASE.get().map_or("", String::as_str)
}

/// A link to `path` (which starts with `/`), behind the base path.
pub fn link(path: &str) -> String {
    format!("{}{path}", base())
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Page {
    Home,
    Privacy,
    Terms,
    Notice,
    NotFound,
}

impl Page {
    /// The pages with their own address.
    pub const ALL: [Page; 4] = [Page::Home, Page::Privacy, Page::Terms, Page::Notice];

    fn slug(self) -> &'static str {
        match self {
            Page::Home => "",
            Page::Privacy => "privacy/",
            Page::Terms => "terms/",
            Page::Notice => "legal/",
            Page::NotFound => "404/",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Route {
    pub lang: Lang,
    pub page: Page,
}

impl Route {
    pub fn new(lang: Lang, page: Page) -> Route {
        Route { lang, page }
    }

    /// The route of a path (without the base path); `None` when it does not start
    /// with a language.
    pub fn parse(path: &str) -> Option<Route> {
        let parts: Vec<&str> = path.split('/').filter(|p| !p.is_empty()).collect();
        let lang = Lang::parse(parts.first()?)?;
        let page = match parts[1..] {
            [] => Page::Home,
            ["privacy"] => Page::Privacy,
            ["terms"] => Page::Terms,
            ["legal"] => Page::Notice,
            _ => Page::NotFound,
        };
        Some(Route { lang, page })
    }

    /// The path of the page, without the base path.
    pub fn path(&self) -> String {
        format!("/{}/{}", self.lang.code(), self.page.slug())
    }

    /// A link to the page, behind the base path.
    pub fn href(&self) -> String {
        link(&self.path())
    }

    /// A link to a section of the home page of the same language.
    pub fn section(&self, id: &str) -> String {
        format!("{}#{id}", Route::new(self.lang, Page::Home).href())
    }

    /// The same page in another language.
    pub fn with_lang(&self, lang: Lang) -> Route {
        Route { lang, ..*self }
    }

    /// Every page of the site, in every language (what the static export writes).
    pub fn all() -> Vec<Route> {
        Lang::ALL
            .into_iter()
            .flat_map(|lang| Page::ALL.map(|page| Route::new(lang, page)))
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_and_builds_urls() {
        let privacy = Route::parse("/fr/privacy/").unwrap();
        assert_eq!(privacy, Route::new(Lang::Fr, Page::Privacy));
        assert_eq!(privacy.path(), "/fr/privacy/");
        assert_eq!(privacy.with_lang(Lang::Es).path(), "/es/privacy/");
        assert_eq!(Route::parse("/en").unwrap().page, Page::Home);
        assert_eq!(Route::parse("/en/").unwrap().page, Page::Home);
        assert_eq!(Route::parse("/es/legal").unwrap().page, Page::Notice);
        assert_eq!(Route::parse("/en/terms/").unwrap().page, Page::Terms);
        assert_eq!(Route::parse("/en/nope/").unwrap().page, Page::NotFound);
        assert_eq!(Route::parse("/de/"), None);
        assert_eq!(Route::parse("/"), None);
        assert_eq!(privacy.section("faq"), "/fr/#faq");
    }

    #[test]
    fn lists_every_page_once() {
        let all = Route::all();
        assert_eq!(all.len(), 12);
        let mut paths: Vec<String> = all.iter().map(Route::path).collect();
        paths.sort();
        paths.dedup();
        assert_eq!(paths.len(), all.len());
    }

    #[test]
    fn normalizes_the_base_path() {
        assert_eq!(normalize_base(""), "");
        assert_eq!(normalize_base("/"), "");
        assert_eq!(normalize_base("PRIXIO/"), "/PRIXIO");
        assert_eq!(normalize_base(" /PRIXIO "), "/PRIXIO");
        // The base is not set in unit tests.
        assert_eq!(link("/en/"), "/en/");
    }
}

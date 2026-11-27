//! Every page of the site, written with Active views (through Paquets' prelude).

use paquets::prelude::*;

use super::Site;
use crate::data::{ALTERNATIVES, OFFERS};
use crate::i18n::{Lang, Legal, Section, Texts, price, price_short};
use crate::icons::{icon, mark};
use crate::islands;
use crate::routes::{NAV, PAQUETS, Page as PageKind, REPOSITORY, Route, base, link};

/// What a request needs to render a page.
pub struct Ctx<'a> {
    pub site: &'a Site,
    pub route: Route,
    /// Absolute origin of the site (with the base path), for canonical and Open
    /// Graph URLs, e.g. `https://maxlestage.github.io/PRIXIO`.
    pub origin: String,
}

impl Ctx<'_> {
    fn t(&self) -> &'static Texts {
        self.route.lang.texts()
    }

    fn lang(&self) -> Lang {
        self.route.lang
    }

    /// A link to a section of the home page.
    fn section(&self, id: &str) -> String {
        self.route.section(id)
    }

    fn page(&self, page: PageKind) -> String {
        Route::new(self.lang(), page).href()
    }
}

// ----- Small pieces -------------------------------------------------------------------

/// Appears when it scrolls into view (`data-reveal`, the browser bundle adds `is-in`);
/// `delay` staggers neighbours, in milliseconds.
fn reveal(element: Element, kind: &'static str, delay: usize) -> Element {
    let element = element.attr("data-reveal", kind);
    if delay == 0 {
        element
    } else {
        element.style(format!("--d:{delay}ms"))
    }
}

/// Each letter rises in turn (CSS); `offset` chains several lines.
fn split(text: &str, offset: usize) -> Element {
    let mut root = span().class("split");
    let mut index = offset;
    let words: Vec<&str> = text.split(' ').collect();
    for (w, word) in words.iter().enumerate() {
        let letters = (index..).zip(word.chars()).map(|(i, c)| {
            span()
                .class("split__ch")
                .style(format!("--i:{i}"))
                .text(c.to_string())
        });
        root = root.child(span().class("split__word").children(letters));
        index += word.chars().count() + 1;
        if w + 1 < words.len() {
            root = root.text(" ");
        }
    }
    root
}

fn chip(icon_name: &str, text: &'static str) -> Element {
    span()
        .class("chip")
        .child(icon(icon_name))
        .child(span().text(text))
}

fn note(text: &'static str) -> Element {
    p().class("note").text(text)
}

fn pill(text: &'static str) -> Element {
    span().class("pill").text(text)
}

/// A number that counts up when it scrolls into view (`data-count`), written the way
/// the language writes euros.
fn euros(lang: Lang, amount: u32) -> Element {
    let (prefix, suffix) = match lang {
        Lang::En => ("€", ""),
        Lang::Fr | Lang::Es => ("", "\u{a0}€"),
    };
    span()
        .class("count")
        .attr("data-count", amount.to_string())
        .attr("data-prefix", prefix)
        .attr("data-suffix", suffix)
        .text(price_short(lang, amount * 100))
}

/// A section of the home page: its numbered heading, then its content.
fn section_of(id: &'static str, number: usize, heading: &Section) -> Element {
    section()
        .id(id)
        .class("sec")
        .class(format!("sec--{id}"))
        .attr("data-live", "")
        .child(
            div().class("wrap").child(
                header()
                    .class("sec__head")
                    .child(reveal(
                        p().class("eyebrow")
                            .child(span().class("eyebrow__num").text(format!("{number:02}")))
                            .child(span().text(heading.label)),
                        "up",
                        0,
                    ))
                    .child(reveal(
                        h2().class("sec__title").text(heading.title),
                        "up",
                        80,
                    ))
                    .child(reveal(p().class("sec__lead").text(heading.lead), "up", 160)),
            ),
        )
}

/// The content of a section, inside the page width.
fn body(content: impl IntoIterator<Item = Node>) -> Element {
    div().class("wrap sec__body").children(content)
}

fn brand(href: String) -> Element {
    a().class("brand")
        .href(href)
        .attr("aria-label", "PRIXIO")
        .child(mark())
        .child(span().class("brand__name").text("PRIXIO"))
}

fn external(href: &str) -> Element {
    a().href(href.to_owned())
        .attr("target", "_blank")
        .attr("rel", "noopener")
}

/// "Coming soon on the App Store": a label, not a link.
fn store_badge(t: &Texts) -> Element {
    div().class("store").child(icon("phone")).child(
        span()
            .class("store__text")
            .child(small().text(t.store_small))
            .child(b().text("App Store")),
    )
}

/// Shown by the browser bundle when the browser offers to install the site.
fn install_button(t: &Texts, class: &'static str) -> Element {
    button()
        .class("btn")
        .class(class)
        .attr("type", "button")
        .attr("data-install", "")
        .attr("hidden", "")
        .child(icon("download"))
        .child(span().text(t.install))
}

fn lang_switch(ctx: &Ctx<'_>, class: &'static str) -> Element {
    let t = ctx.t();
    nav()
        .class("langs")
        .class(class)
        .attr("aria-label", t.language)
        .children(Lang::ALL.map(|l| {
            let link = a()
                .class("langs__link")
                .href(ctx.route.with_lang(l).href())
                .attr("hreflang", l.code())
                .attr("lang", l.code())
                .attr("title", l.name())
                .attr("data-no-prefetch", "")
                .child(
                    span()
                        .attr("aria-hidden", "true")
                        .text(l.code().to_uppercase()),
                )
                .child(span().class("sr").text(l.name()));
            if l == ctx.lang() {
                link.class("is-current").attr("aria-current", "true")
            } else {
                link
            }
        }))
}

// ----- Layout -------------------------------------------------------------------------

fn layout(ctx: &Ctx<'_>, title: &str, description: &str, content: Element) -> Page {
    let lang = ctx.lang();
    let route = ctx.route;
    let t = ctx.t();
    let mut seo = Seo::new()
        .site_name("PRIXIO")
        .base_url(ctx.origin.clone())
        .image("/og.png")
        .meta_property("og:image:width", "1200")
        .meta_property("og:image:height", "630")
        .meta_property("og:image:alt", t.meta_title)
        .og_type("website")
        .locale(lang.locale())
        .meta_name("author", "Maxime Nathan Lestage")
        .meta_name("application-name", "PRIXIO")
        .meta_name("apple-mobile-web-app-title", "PRIXIO")
        .meta_name("format-detection", "telephone=no");
    if route.page == PageKind::NotFound {
        seo = seo.noindex(true);
    } else {
        seo = seo.canonical(route.path());
        for l in Lang::ALL {
            seo = seo.alternate(l.code(), route.with_lang(l).path());
        }
        seo = seo.alternate("x-default", route.with_lang(Lang::DEFAULT).path());
    }
    if route.page == PageKind::Home {
        seo = seo.json_ld(format!(
            r#"{{"@context":"https://schema.org","@type":"WebSite","name":"PRIXIO","alternateName":"{}","url":"{}{}","inLanguage":"{}"}}"#,
            json_text(t.tagline),
            ctx.origin,
            route.path(),
            lang.code(),
        ));
    }
    let head = format!(
        r##"<meta name="color-scheme" content="dark"/><link rel="icon" href="{}" type="image/svg+xml"/><link rel="apple-touch-icon" sizes="180x180" href="{}"/>"##,
        link("/favicon.svg"),
        link("/icons/apple-touch-icon.png"),
    );
    let root = div()
        .class("site")
        .attr("data-base", base())
        .child(a().class("skip").href("#main").text(t.skip))
        .child(div().class("progress").attr("aria-hidden", "true"))
        .child(navbar(ctx))
        .child(menu(ctx))
        .child(content.id("main"))
        .child(site_footer(ctx))
        // Loads the browser bundle on every page: the animations need it.
        .child(island("fx", "", islands::fx));
    Page::new(title)
        .lang(lang.code())
        .description(description)
        .seo(seo)
        .plain()
        .stylesheet(format!(
            "{}?v={}",
            link("/assets/site.css"),
            ctx.site.css_version
        ))
        .head(head)
        .view_transitions()
        .prefetch(Prefetch::Hover)
        .body(root)
}

/// A text inside a JSON string.
fn json_text(text: &str) -> String {
    text.replace('\\', "\\\\").replace('"', "\\\"")
}

fn navbar(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    header().class("nav").child(
        div()
            .class("nav__inner")
            .child(brand(ctx.page(PageKind::Home)))
            .child(
                nav()
                    .class("nav__links")
                    .attr("aria-label", t.menu)
                    .children(
                        NAV.iter()
                            .zip(t.nav)
                            .take(6)
                            .map(|(id, label)| a().href(ctx.section(id)).text(label)),
                    ),
            )
            .child(
                div()
                    .class("nav__tools")
                    .child(lang_switch(ctx, "langs--nav"))
                    .child(
                        a().class("btn btn--primary btn--sm nav__cta")
                            .href(ctx.section("how"))
                            .text(t.nav_cta),
                    )
                    .child(
                        button()
                            .class("nav__burger")
                            .attr("type", "button")
                            .attr("popovertarget", "menu")
                            .attr("aria-label", t.menu)
                            .child(icon("menu")),
                    ),
            ),
    )
}

/// The full-screen menu: a popover, opened and closed by the browser itself.
fn menu(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    div()
        .id("menu")
        .class("menu")
        .attr("popover", "")
        .child(
            div()
                .class("menu__head")
                .child(brand(ctx.page(PageKind::Home)))
                .child(
                    button()
                        .class("nav__burger")
                        .attr("type", "button")
                        .attr("popovertarget", "menu")
                        .attr("popovertargetaction", "hide")
                        .attr("aria-label", t.close)
                        .child(icon("close")),
                ),
        )
        .child(
            nav()
                .class("menu__links")
                .attr("aria-label", t.menu)
                .children(NAV.iter().zip(t.nav).enumerate().map(|(i, (id, label))| {
                    a().href(ctx.section(id))
                        .style(format!("--i:{i}"))
                        .attr("data-close", "")
                        .child(span().class("menu__num").text(format!("{:02}", i + 1)))
                        .child(span().text(label))
                        .child(icon("arrow"))
                })),
        )
        .child(
            div()
                .class("menu__foot")
                .child(lang_switch(ctx, "langs--menu"))
                .child(install_button(t, "btn--ghost"))
                .child(p().class("menu__slogan").text(t.slogan)),
        )
}

fn site_footer(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let column = |title: &'static str, links: Vec<Element>| {
        nav()
            .class("foot__col")
            .attr("aria-label", title)
            .child(h3().text(title))
            .child(ul().children(links.into_iter().map(|link| li().child(link))))
    };
    let product = NAV
        .iter()
        .zip(t.nav)
        .map(|(id, label)| a().href(ctx.section(id)).text(label))
        .collect();
    let features = [
        "search",
        "total",
        "exact",
        "lists",
        "alternatives",
        "deals",
        "sheet",
        "app",
    ]
    .iter()
    .zip(t.footer_features_links)
    .map(|(id, label)| a().href(ctx.section(id)).text(label))
    .collect();
    let [vision, trust, more, source, issue] = t.footer_project_links;
    let project = vec![
        a().href(ctx.section("vision")).text(vision),
        a().href(ctx.section("trust")).text(trust),
        a().href(ctx.section("more")).text(more),
        external(REPOSITORY).text(source),
        external(&format!("{REPOSITORY}/issues")).text(issue),
    ];
    let legal = vec![
        a().href(ctx.page(PageKind::Privacy)).text(t.privacy.title),
        a().href(ctx.page(PageKind::Terms)).text(t.terms.title),
        a().href(ctx.page(PageKind::Notice)).text(t.notice.title),
    ];
    let languages = Lang::ALL
        .map(|l| {
            let link = a()
                .href(ctx.route.with_lang(l).href())
                .attr("hreflang", l.code())
                .attr("lang", l.code())
                .attr("data-no-prefetch", "")
                .text(l.name());
            if l == ctx.lang() {
                link.attr("aria-current", "true")
            } else {
                link
            }
        })
        .to_vec();
    let badge_icons = ["shield", "eye", "wifi", "gear"];
    footer()
        .class("foot")
        .attr("data-live", "")
        .child(
            div().class("foot__word").attr("aria-hidden", "true").child(
                div()
                    .class("foot__track")
                    .children((0..6).map(|_| span().text("PRIXIO"))),
            ),
        )
        .child(
            div()
                .class("wrap foot__top")
                .child(
                    div()
                        .class("foot__brand")
                        .child(brand(ctx.page(PageKind::Home)))
                        .child(p().class("foot__slogan").text(t.slogan))
                        .child(p().class("foot__about").text(t.footer_about))
                        .child(
                            p().class("foot__status")
                                .child(span().class("badge__dot").attr("aria-hidden", "true"))
                                .child(span().text(t.footer_status)),
                        ),
                )
                .child(
                    div()
                        .class("foot__app")
                        .child(h3().text(t.footer_app))
                        .child(p().text(t.footer_app_text))
                        .child(store_badge(t))
                        .child(install_button(t, "btn--ghost btn--sm"))
                        .child(p().class("foot__hint").text(t.install_hint)),
                ),
        )
        .child(
            div()
                .class("wrap foot__cols")
                .child(column(t.footer_product, product))
                .child(column(t.footer_features, features))
                .child(column(t.footer_project, project))
                .child(column(t.footer_legal, legal))
                .child(column(t.footer_languages, languages)),
        )
        .child(
            div().class("wrap").child(
                ul().class("foot__badges").children(
                    badge_icons
                        .iter()
                        .zip(t.footer_badges)
                        .map(|(name, text)| li().child(chip(name, text))),
                ),
            ),
        )
        .child(
            div().class("wrap foot__notes").children(
                t.footer_disclaimers
                    .iter()
                    .map(|text| p().class("foot__note").text(*text)),
            ),
        )
        .child(
            div()
                .class("wrap foot__bottom")
                .child(p().text(format!(
                    "© 2026 PRIXIO · Maxime Nathan Lestage. {}",
                    t.footer_rights
                )))
                .child(
                    p().class("foot__made")
                        .child(external(PAQUETS).text(t.footer_made)),
                )
                .child(
                    a().class("foot__up")
                        .href("#main")
                        .child(icon("up"))
                        .child(span().text(t.footer_top)),
                ),
        )
}

// ----- Home ---------------------------------------------------------------------------

pub fn home(ctx: &Ctx<'_>) -> Page {
    let t = ctx.t();
    let content = main()
        .class("home")
        .child(hero(ctx))
        .child(categories(t))
        .child(how(t))
        .child(search_section(t))
        .child(compare(ctx))
        .child(total(ctx))
        .child(exact(t))
        .child(history(ctx))
        .child(alerts(ctx))
        .child(lists(t))
        .child(assistant(ctx))
        .child(alternatives(ctx))
        .child(basket(ctx))
        .child(deals(t))
        .child(sheet(t))
        .child(app(t))
        .child(more(t))
        .child(trust(t))
        .child(pricing(t))
        .child(vision(ctx))
        .child(faq(t));
    layout(ctx, t.meta_title, t.meta_description, content)
}

fn hero(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let lang = ctx.lang();
    let first = t.hero_title[0];
    let chip_icons = ["bell", "truck", "link"];
    section()
        .id("top")
        .class("hero")
        .attr("data-live", "")
        .child(
            canvas()
                .class("hero__canvas")
                .attr("data-field", "")
                .attr("aria-hidden", "true"),
        )
        .child(
            div()
                .class("hero__glow hero__glow--a")
                .attr("aria-hidden", "true"),
        )
        .child(
            div()
                .class("hero__glow hero__glow--b")
                .attr("aria-hidden", "true"),
        )
        .child(
            div()
                .class("wrap hero__inner")
                .child(
                    div()
                        .class("hero__copy")
                        .child(
                            p().class("badge")
                                .child(span().class("badge__dot").attr("aria-hidden", "true"))
                                .child(span().text(t.hero_badge)),
                        )
                        .child(
                            h1().class("hero__title")
                                .attr("aria-label", t.tagline)
                                .child(
                                    span()
                                        .class("hero__line")
                                        .attr("aria-hidden", "true")
                                        .child(split(first, 0)),
                                )
                                .child(
                                    span()
                                        .class("hero__line hero__line--grad")
                                        .attr("aria-hidden", "true")
                                        .child(split(t.hero_title[1], first.chars().count() + 1)),
                                ),
                        )
                        .child(p().class("hero__slogan").text(t.slogan))
                        .child(p().class("hero__lead").text(t.hero_lead))
                        .child(
                            div()
                                .class("hero__actions")
                                .child(
                                    a().class("btn btn--primary")
                                        .href("#how")
                                        .attr("data-magnetic", "")
                                        .child(span().text(t.hero_primary))
                                        .child(icon("down")),
                                )
                                .child(
                                    external(REPOSITORY)
                                        .class("btn btn--ghost")
                                        .child(icon("github"))
                                        .child(span().text(t.hero_secondary)),
                                ),
                        )
                        .child(store_badge(t))
                        .child(
                            ul().class("hero__points").children(
                                t.hero_points.iter().map(|point| {
                                    li().child(icon("check")).child(span().text(*point))
                                }),
                            ),
                        ),
                )
                .child(
                    div()
                        .class("hero__visual")
                        .attr("data-parallax", "")
                        .child(phone(t, lang))
                        .child(
                            div()
                                .class("hero__floats")
                                .attr("aria-hidden", "true")
                                .children(chip_icons.iter().zip(t.hero_chips).enumerate().map(
                                    |(i, (name, text))| {
                                        span()
                                            .class("float")
                                            .class(format!("float--{}", i + 1))
                                            .child(icon(name))
                                            .child(span().text(text))
                                    },
                                )),
                        )
                        .child(note(t.fictive)),
                ),
        )
        .child(
            a().class("hero__scroll")
                .href("#how")
                .attr("aria-label", t.scroll)
                .child(span().attr("aria-hidden", "true")),
        )
}

/// The app at work, drawn in CSS: a search is typed, five offers come in, the best
/// one is crowned. Decorative: the same example is told in words in the comparison.
fn phone(t: &Texts, lang: Lang) -> Element {
    let highest = OFFERS[OFFERS.len() - 1];
    let tab_icons = ["search", "chart", "heart", "bolt"];
    div()
        .class("phone")
        .attr("aria-hidden", "true")
        .child(div().class("phone__island"))
        .child(
            div()
                .class("phone__screen")
                .child(
                    div()
                        .class("ph-search")
                        .child(icon("search"))
                        .child(span().class("ph-type").text(t.phone_query))
                        .child(icon("scan")),
                )
                .child(
                    div()
                        .class("ph-meta")
                        .child(span().text(t.phone_offers))
                        .child(span().text(t.phone_checked)),
                )
                .child(
                    div()
                        .class("ph-best")
                        .child(small().text(t.phone_lowest))
                        .child(b().text(price(lang, OFFERS[0])))
                        .child(span().class("ph-pill").text(t.phone_best)),
                )
                .child(
                    ol().class("ph-offers")
                        .children(OFFERS.iter().enumerate().map(|(i, cents)| {
                            li().style(format!("--i:{i};--w:{}%", cents * 100 / highest))
                                .child(span().class("ph-vendor").text(format!(
                                    "{} {}",
                                    t.phone_vendor,
                                    (b'A' + i as u8) as char
                                )))
                                .child(span().class("ph-bar").child(i_tag()))
                                .child(b().text(price(lang, *cents)))
                        })),
                )
                .child(
                    div()
                        .class("ph-save")
                        .child(small().text(t.phone_saving))
                        .child(b().text(price_short(lang, highest - OFFERS[0]))),
                )
                .child(
                    span()
                        .class("ph-buy")
                        .child(icon("link"))
                        .child(span().text(t.phone_buy)),
                )
                .child(
                    div().class("ph-tabs").children(
                        tab_icons
                            .iter()
                            .zip(t.phone_tabs)
                            .enumerate()
                            .map(|(i, (name, tab))| {
                                span()
                                    .class(if i == 0 { "ph-tab is-on" } else { "ph-tab" })
                                    .child(icon(name))
                                    .child(span().text(tab))
                            }),
                    ),
                ),
        )
}

/// An empty `<i>`, for a shape drawn in CSS.
fn i_tag() -> Element {
    i()
}

/// Two rows of categories sliding in opposite directions.
fn categories(t: &Texts) -> Element {
    let row = |items: &[&'static str], reverse: bool| {
        let half = |hidden: bool| {
            let list = ul().class("marquee__half").children(
                items
                    .iter()
                    .map(|item| li().child(icon("tag")).child(span().text(*item))),
            );
            if hidden {
                list.attr("aria-hidden", "true")
            } else {
                list
            }
        };
        div()
            .class(if reverse {
                "marquee__track marquee__track--reverse"
            } else {
                "marquee__track"
            })
            .child(half(false))
            .child(half(true))
    };
    div()
        .class("marquee")
        .attr("data-live", "")
        .child(row(&t.categories[..8], false))
        .child(row(&t.categories[8..], true))
}

fn how(t: &Texts) -> Element {
    let icons = ["search", "eye", "swap", "link"];
    section_of("how", 1, &t.how).child(body([ol()
        .class("steps")
        .children(
            icons
                .iter()
                .zip(t.how_steps)
                .enumerate()
                .map(|(i, (name, (title, text)))| {
                    reveal(
                        li().class("step")
                            .child(span().class("step__num").text((i + 1).to_string()))
                            .child(span().class("step__icon").child(icon(name)))
                            .child(h3().text(title))
                            .child(p().text(text)),
                        "up",
                        i * 110,
                    )
                }),
        )
        .into()]))
}

fn search_section(t: &Texts) -> Element {
    let mode_icons = [
        "search", "star", "gear", "phone", "sliders", "barcode", "camera", "spark",
    ];
    let scan = reveal(
        article()
            .class("card demo demo--scan")
            .child(
                div()
                    .class("demo__view scanview")
                    .attr("aria-hidden", "true")
                    .child(
                        span()
                            .class("scanview__bars")
                            .children((0..22).map(|n| i().style(format!("--n:{n}")))),
                    )
                    .child(span().class("scanview__laser"))
                    .child(span().class("scanview__code").text("3 760123 456789")),
            )
            .child(h3().child(icon("barcode")).child(span().text(t.scan_title)))
            .child(p().text(t.scan_text))
            .child(
                ol().class("flow").children(
                    t.scan_steps
                        .iter()
                        .enumerate()
                        .map(|(n, step)| li().style(format!("--i:{n}")).text(*step)),
                ),
            ),
        "up",
        0,
    );
    let photo = reveal(
        article()
            .class("card demo demo--photo")
            .child(
                div()
                    .class("demo__view photoview")
                    .attr("aria-hidden", "true")
                    .child(span().class("photoview__shape"))
                    .child(span().class("photoview__focus"))
                    .children(t.photo_tags.iter().enumerate().map(|(n, tag)| {
                        span()
                            .class("photoview__tag")
                            .style(format!("--i:{n}"))
                            .text(*tag)
                    })),
            )
            .child(h3().child(icon("camera")).child(span().text(t.photo_title)))
            .child(p().text(t.photo_text))
            .child(
                div()
                    .class("row")
                    .child(chip("check", t.photo_exact))
                    .child(chip("layers", t.photo_similar)),
            ),
        "up",
        120,
    );
    let voice = reveal(
        article()
            .class("card demo demo--voice")
            .child(
                div()
                    .class("demo__view voiceview")
                    .attr("aria-hidden", "true")
                    .children((0..17).map(|n| i().style(format!("--n:{n}")))),
            )
            .child(h3().child(icon("mic")).child(span().text(t.voice_title)))
            .child(p().text(t.voice_text))
            .child(
                figure()
                    .class("quote")
                    .child(blockquote().text(t.search_quote))
                    .child(figcaption().text(t.search_quote_note)),
            ),
        "up",
        240,
    );
    section_of("search", 2, &t.search).child(body([
        ul().class("modes")
            .children(
                mode_icons
                    .iter()
                    .zip(t.search_modes)
                    .enumerate()
                    .map(|(n, (name, text))| reveal(li().child(chip(name, text)), "scale", n * 60)),
            )
            .into(),
        div()
            .class("grid grid--3")
            .child(scan)
            .child(photo)
            .child(voice)
            .into(),
    ]))
}

fn compare(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let lang = ctx.lang();
    let highest = OFFERS[OFFERS.len() - 1];
    let offer = reveal(
        article()
            .class("card offer")
            .child(
                div()
                    .class("offer__head")
                    .child(pill(t.example))
                    .child(h3().text(t.phone_query))
                    .child(
                        p().class("offer__checked")
                            .child(icon("clock"))
                            .child(span().text(t.phone_checked)),
                    ),
            )
            .child(
                ol().class("offer__list")
                    .children(OFFERS.iter().enumerate().map(|(n, cents)| {
                        let row = li()
                            .style(format!("--i:{n};--w:{}%", cents * 100 / highest))
                            .child(span().class("offer__rank").text((n + 1).to_string()))
                            .child(span().class("offer__vendor").text(format!(
                                "{} {}",
                                t.phone_vendor,
                                (b'A' + n as u8) as char
                            )))
                            .child(b().class("offer__price").text(price(lang, *cents)))
                            .child(
                                span()
                                    .class("offer__bar")
                                    .attr("aria-hidden", "true")
                                    .child(i_tag()),
                            );
                        if n == 0 {
                            row.class("is-best")
                                .child(span().class("offer__badge").text(t.phone_best))
                        } else {
                            row
                        }
                    })),
            )
            .child(
                div()
                    .class("row offer__tags")
                    .child(chip("check", t.offer_new))
                    .child(chip("box", t.offer_stock))
                    .child(chip("clock", t.offer_delivery))
                    .child(chip("truck", t.offer_free_shipping)),
            )
            .child(
                div()
                    .class("offer__foot")
                    .child(
                        p().class("offer__save")
                            .child(small().text(t.phone_saving))
                            .child(b().child(euros(lang, (highest - OFFERS[0]) / 100))),
                    )
                    .child(
                        span()
                            .class("btn btn--primary offer__buy")
                            .attr("aria-hidden", "true")
                            .child(icon("link"))
                            .child(span().text(t.phone_buy)),
                    ),
            )
            .child(note(t.fictive)),
        "left",
        0,
    );
    let fields = reveal(
        div()
            .class("card fields")
            .child(
                ul().class("checks")
                    .children(t.compare_fields.iter().enumerate().map(|(n, field)| {
                        li().style(format!("--i:{n}"))
                            .child(icon("check"))
                            .child(span().text(*field))
                    })),
            ),
        "right",
        100,
    );
    let direct = reveal(
        div()
            .class("card card--accent direct")
            .child(span().class("direct__icon").child(icon("link")))
            .child(h3().text(t.offer_link))
            .child(p().text(t.offer_link_note)),
        "right",
        200,
    );
    let filter_icons = [
        "coins", "star", "truck", "box", "refresh", "tag", "star", "bolt", "shield", "globe",
        "layers",
    ];
    section_of("compare", 3, &t.compare).child(body([
        div()
            .class("compare__grid")
            .child(offer)
            .child(div().class("compare__side").child(fields).child(direct))
            .into(),
        reveal(
            div()
                .class("filters")
                .child(
                    h3().child(icon("filter"))
                        .child(span().text(t.filters_title)),
                )
                .child(
                    ul().class("filters__list").children(
                        filter_icons
                            .iter()
                            .zip(t.filters)
                            .enumerate()
                            .map(|(n, (name, text))| {
                                li().style(format!("--i:{n}")).child(chip(name, text))
                            }),
                    ),
                ),
            "up",
            0,
        )
        .into(),
    ]))
}

fn total(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    section_of("total", 4, &t.total).child(body([div()
        .class("grid grid--split")
        .child(reveal(
            div()
                .class("card card--demo")
                .child(island("total", ctx.lang().code(), islands::total))
                .child(note(t.fictive)),
            "up",
            0,
        ))
        .child(reveal(
            div()
                .class("card")
                .child(
                    h3().child(icon("coins"))
                        .child(span().text(t.total_fees_title)),
                )
                .child(
                    ul().class("checks")
                        .children(t.total_fees.iter().enumerate().map(|(n, fee)| {
                            li().style(format!("--i:{n}"))
                                .child(icon("check"))
                                .child(span().text(*fee))
                        })),
                ),
            "up",
            120,
        ))
        .into()]))
}

fn exact(t: &Texts) -> Element {
    section_of("exact", 5, &t.exact).child(body([div()
        .class("grid grid--split")
        .child(reveal(
            div()
                .class("card exact")
                .child(
                    p().class("exact__query")
                        .child(icon("search"))
                        .child(span().text(t.exact_query)),
                )
                .child(ul().class("exact__variants").children(
                    t.exact_variants.iter().enumerate().map(|(n, variant)| {
                        li().style(format!("--i:{n}"))
                            .child(icon("box"))
                            .child(span().text(*variant))
                    }),
                ))
                .child(
                    p().class("exact__never")
                        .child(icon("shield"))
                        .child(span().text(t.exact_never)),
                ),
            "left",
            0,
        ))
        .child(reveal(
            div()
                .class("card")
                .child(
                    h3().child(icon("eye"))
                        .child(span().text(t.exact_diffs_title)),
                )
                .child(
                    ul().class("tags").children(
                        t.exact_diffs
                            .iter()
                            .enumerate()
                            .map(|(n, diff)| li().style(format!("--i:{n}")).text(*diff)),
                    ),
                )
                .child(note(t.exact_note)),
            "right",
            120,
        ))
        .into()]))
}

fn history(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let icons = ["eye", "shield", "clock"];
    section_of("history", 6, &t.history).child(body([
        reveal(
            div()
                .class("card card--demo")
                .child(island("history", ctx.lang().code(), islands::history))
                .child(note(t.fictive)),
            "up",
            0,
        )
        .into(),
        div()
            .class("grid grid--3")
            .children(icons.iter().zip(t.history_points).enumerate().map(
                |(n, (name, (title, text)))| {
                    reveal(
                        article()
                            .class("card card--point")
                            .child(span().class("card__icon").child(icon(name)))
                            .child(h3().text(title))
                            .child(p().text(text)),
                        "up",
                        n * 110,
                    )
                },
            ))
            .into(),
    ]))
}

fn alerts(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let icons = ["down", "bell", "swap", "refresh", "percent", "star"];
    section_of("alerts", 7, &t.alerts).child(body([div()
        .class("grid grid--split")
        .child(reveal(
            div().class("card card--demo").child(island(
                "alert",
                ctx.lang().code(),
                islands::alert,
            )),
            "up",
            0,
        ))
        .child(
            ul().class("bullets")
                .children(
                    icons
                        .iter()
                        .zip(t.alert_types)
                        .enumerate()
                        .map(|(n, (name, text))| {
                            reveal(
                                li().child(span().class("bullets__icon").child(icon(name)))
                                    .child(span().text(text)),
                                "right",
                                n * 80,
                            )
                        }),
                ),
        )
        .into()]))
}

fn lists(t: &Texts) -> Element {
    let icons = ["phone", "gift", "gear", "home", "camera", "heart", "bolt"];
    section_of("lists", 8, &t.lists).child(body([div()
        .class("grid grid--split")
        .child(reveal(
            ul().class("fan")
                .children(
                    icons
                        .iter()
                        .zip(t.list_names)
                        .enumerate()
                        .map(|(n, (name, text))| {
                            li().style(format!("--i:{n}"))
                                .child(span().class("fan__icon").child(icon(name)))
                                .child(span().text(text))
                                .child(icon("heart"))
                        }),
                ),
            "fade",
            0,
        ))
        .child(reveal(
            div()
                .class("card")
                .child(
                    h3().child(icon("heart"))
                        .child(span().text(t.list_fields_title)),
                )
                .child(
                    ul().class("checks")
                        .children(t.list_fields.iter().enumerate().map(|(n, field)| {
                            li().style(format!("--i:{n}"))
                                .child(icon("check"))
                                .child(span().text(*field))
                        })),
                ),
            "up",
            120,
        ))
        .into()]))
}

fn assistant(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    section_of("assistant", 9, &t.assistant).child(body([
        reveal(
            div().class("card card--demo card--ai").child(island(
                "assistant",
                ctx.lang().code(),
                islands::assistant,
            )),
            "up",
            0,
        )
        .into(),
        reveal(
            p().class("statement")
                .child(icon("spark"))
                .child(span().text(t.assistant_tagline)),
            "up",
            0,
        )
        .into(),
    ]))
}

fn alternatives(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let lang = ctx.lang();
    let highest = ALTERNATIVES[0];
    section_of("alternatives", 10, &t.alt).child(body([
        reveal(
            ol().class("ladder")
                .children(ALTERNATIVES.iter().zip(t.alt_steps).enumerate().map(
                    |(n, (cents, label))| {
                        li().style(format!("--i:{n};--w:{}%", cents * 100 / highest))
                            .child(span().class("ladder__label").text(label))
                            .child(
                                span()
                                    .class("ladder__bar")
                                    .child(b().text(price_short(lang, *cents))),
                            )
                    },
                )),
            "fade",
            0,
        )
        .into(),
        note(t.alt_note).into(),
    ]))
}

fn basket(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    section_of("basket", 11, &t.basket).child(body([div()
        .class("grid grid--split")
        .child(reveal(
            div()
                .class("card card--demo")
                .child(island("basket", ctx.lang().code(), islands::basket))
                .child(note(t.basket_goal)),
            "up",
            0,
        ))
        .child(reveal(
            div()
                .class("card")
                .child(h3().child(icon("cart")).child(span().text(t.basket.label)))
                .child(
                    ul().class("checks")
                        .children(t.basket_points.iter().enumerate().map(|(n, point)| {
                            li().style(format!("--i:{n}"))
                                .child(icon("check"))
                                .child(span().text(*point))
                        })),
                ),
            "up",
            120,
        ))
        .into()]))
}

fn deals(t: &Texts) -> Element {
    let icons = [
        "down", "percent", "clock", "bolt", "chart", "truck", "tag", "heart",
    ];
    section_of("deals", 12, &t.deals).child(body([
        ul().class("deals")
            .children(
                icons
                    .iter()
                    .zip(t.deals_items)
                    .enumerate()
                    .map(|(n, (name, text))| {
                        reveal(
                            li().class("deal")
                                .attr("data-tilt", "")
                                .child(span().class("deal__icon").child(icon(name)))
                                .child(span().text(text)),
                            "scale",
                            n * 70,
                        )
                    }),
            )
            .into(),
        note(t.deals_note).into(),
    ]))
}

fn sheet(t: &Texts) -> Element {
    section_of("sheet", 13, &t.sheet).child(body([reveal(
        ul().class("sheet")
            .children(t.sheet_items.iter().enumerate().map(|(n, item)| {
                li().style(format!("--i:{n}"))
                    .child(span().class("sheet__num").text(format!("{:02}", n + 1)))
                    .child(span().text(*item))
            })),
        "fade",
        0,
    )
    .into()]))
}

fn app(t: &Texts) -> Element {
    let icons = ["search", "chart", "heart", "bolt"];
    section_of("app", 14, &t.app).child(body([
        ul().class("tabs")
            .children(
                icons
                    .iter()
                    .zip(t.app_tabs)
                    .enumerate()
                    .map(|(n, (name, (title, text)))| {
                        reveal(
                            li().class("tab")
                                .style(format!("--i:{n}"))
                                .child(span().class("tab__icon").child(icon(name)))
                                .child(h3().text(title))
                                .child(p().text(text)),
                            "up",
                            n * 90,
                        )
                    }),
            )
            .into(),
        reveal(
            div()
                .class("card")
                .child(
                    h3().child(icon("home"))
                        .child(span().text(t.app_home_title)),
                )
                .child(
                    ul().class("tags").children(
                        t.app_home
                            .iter()
                            .enumerate()
                            .map(|(n, item)| li().style(format!("--i:{n}")).text(*item)),
                    ),
                )
                .child(
                    p().class("statement statement--sm")
                        .child(icon("phone"))
                        .child(span().text(t.app_native)),
                ),
            "up",
            0,
        )
        .into(),
    ]))
}

fn more(t: &Texts) -> Element {
    let icons = [
        "check", "star", "eye", "box", "percent", "chart", "globe", "coins", "lock", "refresh",
        "swap", "share", "widget", "bolt", "bell", "tag", "layers", "cart",
    ];
    section_of("more", 15, &t.more).child(body([ul()
        .class("bento")
        .children(
            icons
                .iter()
                .zip(t.more_items)
                .enumerate()
                .map(|(n, (name, (title, text)))| {
                    reveal(
                        li().class("bento__item")
                            .attr("data-tilt", "")
                            .child(span().class("card__icon").child(icon(name)))
                            .child(h3().text(title))
                            .child(p().text(text)),
                        "up",
                        (n % 3) * 90,
                    )
                }),
        )
        .into()]))
}

fn trust(t: &Texts) -> Element {
    section_of("trust", 16, &t.trust).child(body([
        ol().class("trust")
            .children(t.trust_items.iter().enumerate().map(|(n, item)| {
                reveal(
                    li().child(span().class("trust__check").child(icon("check")))
                        .child(span().text(*item)),
                    "up",
                    (n % 2) * 90,
                )
            }))
            .into(),
        reveal(
            div()
                .class("card card--accent")
                .child(p().child(icon("shield")).child(span().text(t.trust_note))),
            "up",
            0,
        )
        .into(),
    ]))
}

fn pricing(t: &Texts) -> Element {
    let plan = |class: &'static str,
                badge: Option<&'static str>,
                title: &'static str,
                cost: &'static str,
                sub: &'static str,
                items: &[&'static str]| {
        article()
            .class("card plan")
            .class(class)
            .child(badge.map(|text| span().class("plan__badge").text(text)))
            .child(h3().text(title))
            .child(p().class("plan__price").text(cost))
            .child(p().class("plan__note").text(sub))
            .child(
                ul().class("checks")
                    .children(items.iter().enumerate().map(|(n, item)| {
                        li().style(format!("--i:{n}"))
                            .child(icon("check"))
                            .child(span().text(*item))
                    })),
            )
    };
    section_of("pricing", 17, &t.pricing).child(body([
        div()
            .class("plans")
            .child(reveal(
                plan(
                    "plan--free",
                    None,
                    t.free_title,
                    t.free_price,
                    t.free_note,
                    &t.free_items,
                ),
                "left",
                0,
            ))
            .child(reveal(
                plan(
                    "plan--plus",
                    Some(t.plus_badge),
                    t.plus_title,
                    t.plus_price,
                    t.plus_note,
                    &t.plus_items,
                ),
                "right",
                120,
            ))
            .into(),
        reveal(
            div()
                .class("card card--accent")
                .child(
                    h3().child(icon("link"))
                        .child(span().text(t.affiliation_title)),
                )
                .child(p().text(t.affiliation)),
            "up",
            0,
        )
        .into(),
    ]))
}

fn vision(ctx: &Ctx<'_>) -> Element {
    let t = ctx.t();
    let half = |hidden: bool| {
        let list = ul().class("marquee__half").children(
            t.vision_items
                .iter()
                .map(|item| li().child(icon("check")).child(span().text(*item))),
        );
        if hidden {
            list.attr("aria-hidden", "true")
        } else {
            list
        }
    };
    section()
        .id("vision")
        .class("vision")
        .attr("data-live", "")
        .child(div().class("vision__glow").attr("aria-hidden", "true"))
        .child(
            div()
                .class("wrap")
                .child(reveal(
                    p().class("eyebrow")
                        .child(span().class("eyebrow__num").text("18"))
                        .child(span().text(t.vision_label)),
                    "up",
                    0,
                ))
                .child(
                    h2().class("vision__title")
                        .children(t.vision_lines.iter().enumerate().map(|(n, line)| {
                            reveal(span().class("vision__line").text(*line), "up", n * 140)
                        })),
                )
                .child(reveal(
                    p().class("vision__text").text(t.vision_text),
                    "up",
                    0,
                )),
        )
        .child(
            div().class("marquee marquee--soft").child(
                div()
                    .class("marquee__track marquee__track--slow")
                    .child(half(false))
                    .child(half(true)),
            ),
        )
        .child(
            div()
                .class("wrap vision__end")
                .child(reveal(
                    p().class("vision__close").text(t.vision_close),
                    "up",
                    0,
                ))
                .child(reveal(
                    div()
                        .class("hero__actions")
                        .child(store_badge(t))
                        .child(install_button(t, "btn--primary"))
                        .child(
                            external(REPOSITORY)
                                .class("btn btn--ghost")
                                .child(icon("github"))
                                .child(span().text(t.hero_secondary)),
                        ),
                    "up",
                    100,
                )),
        )
}

fn faq(t: &Texts) -> Element {
    section_of("faq", 19, &t.faq).child(body([div()
        .class("faq")
        .children(
            t.faq_items
                .iter()
                .enumerate()
                .map(|(n, (question, answer))| {
                    reveal(
                        details()
                            .class("faq__item")
                            .attr("name", "faq")
                            .child(
                                summary()
                                    .child(span().text(*question))
                                    .child(span().class("faq__plus").attr("aria-hidden", "true")),
                            )
                            .child(div().class("faq__answer").child(p().text(*answer))),
                        "up",
                        n * 60,
                    )
                }),
        )
        .into()]))
}

// ----- Legal pages --------------------------------------------------------------------

fn legal(ctx: &Ctx<'_>, page: &Legal) -> Page {
    let t = ctx.t();
    let home = ctx.page(PageKind::Home);
    let content = main().class("legal").child(
        div()
            .class("wrap wrap--narrow")
            .child(
                a().class("legal__back")
                    .href(home.clone())
                    .child(icon("arrow"))
                    .child(span().text(t.legal_back)),
            )
            .child(h1().class("legal__title").text(page.title))
            .child(p().class("legal__updated").text(t.legal_updated))
            .child(p().class("legal__intro").text(page.intro))
            .children(page.sections.iter().enumerate().map(|(n, (title, text))| {
                section()
                    .class("legal__section")
                    .style(format!("--i:{n}"))
                    .child(h2().text(*title))
                    .child(p().text(*text))
            }))
            .child(
                a().class("btn btn--ghost")
                    .href(home)
                    .child(icon("home"))
                    .child(span().text(t.legal_back)),
            ),
    );
    layout(
        ctx,
        &format!("{} · PRIXIO", page.title),
        page.intro,
        content,
    )
}

// ----- Not found ----------------------------------------------------------------------

pub fn not_found(ctx: &Ctx<'_>) -> Page {
    let t = ctx.t();
    let content = main().class("nf").child(
        div()
            .class("wrap wrap--narrow")
            .child(
                p().class("nf__code")
                    .attr("aria-hidden", "true")
                    .children(["4", "0", "4"].map(|digit| span().text(digit))),
            )
            .child(h1().class("nf__title").text(t.nf_title))
            .child(p().class("nf__text").text(t.nf_text))
            .child(
                a().class("btn btn--primary")
                    .href(ctx.page(PageKind::Home))
                    .child(icon("home"))
                    .child(span().text(t.nf_back)),
            ),
    );
    layout(ctx, &format!("404 · {}", t.meta_title), t.nf_text, content).status(404)
}

/// A string inside an inline script.
fn js_string(s: &str) -> String {
    let mut out = String::from("\"");
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '<' => out.push_str("\\u003c"),
            '\n' => out.push_str("\\n"),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

/// What a static host needs where the server would redirect by `Accept-Language`: goes
/// to `/{lang}/{target}` for the language of the address (`/es/…` on an unknown page),
/// else the browser's, else the default one. Without scripts, a `<meta>` does it.
fn language_redirect(target: &str) -> String {
    let codes: Vec<String> = Lang::ALL.iter().map(|l| js_string(l.code())).collect();
    format!(
        concat!(
            "<script>(function(){{var b={base},L=[{codes}],c=null;",
            "var s=location.pathname.slice(b.length).split('/').filter(Boolean)[0];",
            "if(L.indexOf(s)>=0)c=s;",
            "var l=navigator.languages||[navigator.language||''];",
            "for(var i=0;i<l.length&&!c;i++){{var x=String(l[i]).slice(0,2).toLowerCase();",
            "if(L.indexOf(x)>=0)c=x}}",
            "location.replace(b+'/'+(c||{fallback})+'/'+{target}+location.search+location.hash)}})()</script>",
            r#"<noscript><meta http-equiv="refresh" content="0; url={url}"/></noscript>"#,
        ),
        base = js_string(base()),
        codes = codes.join(","),
        fallback = js_string(Lang::DEFAULT.code()),
        target = js_string(target),
        url = link(&format!("/{}/{target}", Lang::DEFAULT.code())),
    )
}

/// The page a static host serves at the root (`target` empty) and for an unknown
/// address (`target` = `404/`): it goes to the visitor's language by itself and links
/// every language for the others.
pub fn language_picker(site: &Site, origin: &str, target: &str) -> Page {
    let ctx = Ctx {
        site,
        route: Route::new(Lang::DEFAULT, PageKind::NotFound),
        origin: origin.to_owned(),
    };
    let t = ctx.t();
    let content = main().class("nf").child(
        div()
            .class("wrap wrap--narrow")
            .child(h1().class("nf__title").text(t.tagline))
            .child(p().class("nf__text").text(t.slogan))
            .child(div().class("hero__actions").children(Lang::ALL.map(|l| {
                a().class("btn btn--ghost")
                    .href(link(&format!("/{}/{target}", l.code())))
                    .attr("hreflang", l.code())
                    .attr("lang", l.code())
                    .child(span().text(l.name()))
                    .child(icon("arrow"))
            }))),
    );
    layout(&ctx, t.meta_title, t.meta_description, content).head(language_redirect(target))
}

/// The page of a route.
pub fn render(ctx: &Ctx<'_>) -> Page {
    let t = ctx.t();
    match ctx.route.page {
        PageKind::Home => home(ctx),
        PageKind::Privacy => legal(ctx, &t.privacy),
        PageKind::Terms => legal(ctx, &t.terms),
        PageKind::Notice => legal(ctx, &t.notice),
        PageKind::NotFound => not_found(ctx),
    }
}

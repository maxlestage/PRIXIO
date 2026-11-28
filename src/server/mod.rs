//! The server: a `paquets::App` with the pages in three languages, the stylesheet and
//! the images (all written by the program itself), the sitemap and the installable
//! app. The browser bundle comes from `pkg/`, found by Paquets in the current directory.

pub mod assets;
pub mod export;
pub mod pages;

use std::io;
use std::sync::Arc;

use paquets::prelude::*;

use crate::i18n::{Lang, pick_lang};
use crate::prices::{self, Prices};
use crate::routes::{self, Page as PageKind, Route, base, link};

/// The colour behind the pages, also the colour of the installed app.
pub const INK: &str = "#07080f";

pub struct Site {
    /// The public address, with the base path (`SITE_URL`); `None`: taken from each
    /// request.
    pub site_url: Option<String>,
    /// The stylesheet, written once.
    pub css: String,
    /// Short hash of the stylesheet, for `?v=` in its link.
    pub css_version: String,
}

/// FNV-1a, enough to tell versions of a file apart.
pub fn version(bytes: &[u8]) -> String {
    let h = bytes.iter().fold(0xcbf2_9ce4_8422_2325_u64, |h, b| {
        (h ^ u64::from(*b)).wrapping_mul(0x0100_0000_01b3)
    });
    format!("{h:016x}")[..10].to_owned()
}

impl Site {
    /// Writes the stylesheet. Call [`routes::set_base`] before.
    pub fn load(site_url: Option<String>) -> Site {
        let css = crate::style::css();
        Site {
            site_url: site_url
                .map(|u| u.trim().trim_end_matches('/').to_owned())
                .filter(|u| !u.is_empty())
                .map(|u| {
                    if u.ends_with(base()) {
                        u
                    } else {
                        format!("{u}{}", base())
                    }
                }),
            css_version: version(css.as_bytes()),
            css,
        }
    }

    /// The public address of the site, with the base path.
    fn origin(&self, req: &Request) -> String {
        if let Some(url) = &self.site_url {
            return url.clone();
        }
        let header = |name: &str| {
            req.header(name)
                .map(|v| v.split(',').next().unwrap_or("").trim().to_owned())
        };
        let host = header("x-forwarded-host")
            .or_else(|| header("host"))
            .unwrap_or_else(|| "localhost".into());
        if host.is_empty()
            || !host
                .chars()
                .all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '-' | ':'))
        {
            return format!("http://localhost{}", base());
        }
        let proto = if header("x-forwarded-proto").as_deref() == Some("https") {
            "https"
        } else {
            "http"
        };
        format!("{proto}://{host}{}", base())
    }
}

/// `/`: the home page of the preferred language of the browser.
fn root(req: &Request) -> Response {
    let lang = pick_lang(req.header("accept-language").unwrap_or(""));
    Redirect::to(link(&format!("/{}/", lang.code())))
        .into_response()
        .header("vary", "Accept-Language")
        .header("cache-control", "no-cache")
}

/// A page of the site: `/{lang}/`, `/{lang}/privacy/`, `/{lang}/terms/`, `/{lang}/legal/`.
fn page(site: &Site, req: &Request) -> Response {
    let path = req.path();
    let Some(route) = Route::parse(path) else {
        return not_found(site, req);
    };
    if route.page == PageKind::NotFound {
        return not_found(site, req);
    }
    if !path.ends_with('/') {
        let query = req
            .uri()
            .query()
            .map(|q| format!("?{q}"))
            .unwrap_or_default();
        return Redirect::permanent(format!("{}/{query}", link(path))).into_response();
    }
    let ctx = pages::Ctx {
        site,
        route,
        origin: site.origin(req),
    };
    pages::render(&ctx)
        .into_response()
        .header("cache-control", "no-cache")
}

/// The "not found" page, in the language of the URL or of the browser.
fn not_found(site: &Site, req: &Request) -> Response {
    let lang = Route::parse(req.path()).map_or_else(
        || pick_lang(req.header("accept-language").unwrap_or("")),
        |r| r.lang,
    );
    let ctx = pages::Ctx {
        site,
        route: Route::new(lang, PageKind::NotFound),
        origin: site.origin(req),
    };
    pages::not_found(&ctx).into_response()
}

fn stylesheet(site: &Site, _req: &Request) -> Response {
    Response::new()
        .header("content-type", "text/css; charset=utf-8")
        // Its link carries its version (`?v=`).
        .header("cache-control", "public, max-age=31536000, immutable")
        .send(site.css.clone())
}

fn sitemap(site: &Site, req: &Request) -> Response {
    let origin = site.origin(req);
    let mut xml = String::from(
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\" xmlns:xhtml=\"http://www.w3.org/1999/xhtml\">\n",
    );
    for route in Route::all() {
        xml.push_str(&format!("<url><loc>{origin}{}</loc>", route.path()));
        for lang in Lang::ALL {
            xml.push_str(&format!(
                r#"<xhtml:link rel="alternate" hreflang="{}" href="{origin}{}"/>"#,
                lang.code(),
                route.with_lang(lang).path()
            ));
        }
        xml.push_str(&format!(
            r#"<xhtml:link rel="alternate" hreflang="x-default" href="{origin}{}"/></url>"#,
            route.with_lang(Lang::DEFAULT).path()
        ));
        xml.push('\n');
    }
    xml.push_str("</urlset>\n");
    Response::new()
        .header("content-type", "application/xml; charset=utf-8")
        .send(xml)
}

fn robots(site: &Site, req: &Request) -> Response {
    let origin = site.origin(req);
    Response::new()
        .header("content-type", "text/plain; charset=utf-8")
        .send(format!(
            "User-agent: *\nAllow: /\n\nSitemap: {origin}/sitemap.xml\n"
        ))
}

/// `%C3%A9` and `+` as the characters they stand for.
fn decode(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut at = 0;
    while at < bytes.len() {
        let hex = |byte: u8| char::from(byte).to_digit(16).map(|digit| digit as u8);
        match bytes[at] {
            b'+' => out.push(b' '),
            b'%' if at + 2 < bytes.len() => match (hex(bytes[at + 1]), hex(bytes[at + 2])) {
                (Some(high), Some(low)) => {
                    out.push(high * 16 + low);
                    at += 2;
                }
                _ => out.push(b'%'),
            },
            byte => out.push(byte),
        }
        at += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// The value of `name` in the query string of a request.
fn parameter(req: &Request, name: &str) -> Option<String> {
    req.uri().query()?.split('&').find_map(|pair| {
        let (key, value) = pair.split_once('=')?;
        (key == name).then(|| decode(value))
    })
}

fn json(status: u16, value: &serde_json::Value) -> Response {
    Response::new()
        .status(status)
        .header("content-type", "application/json; charset=utf-8")
        .header("cache-control", "no-store")
        .send(value.to_string())
}

/// `GET /api/prices?q=iphone+17+pro+max&stores=ldlc,leclerc`: what those stores list
/// for the request, for the iOS app (see [`crate::prices`]).
async fn prices_api(prices: Arc<Prices>, req: Request) -> Response {
    let query = parameter(&req, "q")
        .map(|q| prices::normalize(&q))
        .unwrap_or_default();
    let stores = parameter(&req, "stores").unwrap_or_default();
    let ids: Vec<&str> = stores
        .split(',')
        .map(str::trim)
        .filter(|id| !id.is_empty())
        .collect();
    if query.chars().count() < 2 || ids.is_empty() {
        return json(
            400,
            &serde_json::json!({ "error": "q (a request) and stores (their names, with commas) are needed" }),
        );
    }
    // The first pages of each store's results: one, unless more are asked (three at most).
    let pages = parameter(&req, "pages")
        .and_then(|pages| pages.parse().ok())
        .unwrap_or(1)
        .clamp(1, 3);
    let answers = prices.search(&query, &ids, pages).await;
    json(200, &prices::to_json(&query, &answers))
}

/// `GET /api/product?url=https://www.ldlc.com/fiche/…`: what the page of a product of
/// one of the stores says (its price, whether it is in stock, its delivery).
async fn product_api(prices: Arc<Prices>, req: Request) -> Response {
    let url = parameter(&req, "url").unwrap_or_default();
    if prices::stores::of_page(&url).is_none() {
        return json(
            400,
            &serde_json::json!({ "error": "url must be a page of one of the stores" }),
        );
    }
    json(200, &prices::product_json(&*prices.product(&url).await))
}

/// Routes a handler that only needs the site and the request.
fn route(app: &mut App, path: &str, site: &Arc<Site>, handler: fn(&Site, &Request) -> Response) {
    let site = site.clone();
    app.get(path, move |req: Request| {
        let site = site.clone();
        async move { handler(&site, &req) }
    });
}

/// The application, ready to run or to test.
pub fn app(site: Arc<Site>) -> App {
    let mut app = App::new();
    // Brotli or gzip for the pages, the stylesheet and the browser bundle.
    app.middleware(middleware::compress());
    app.get("/", |req: Request| async move { root(&req) });
    route(&mut app, "/assets/site.css", &site, stylesheet);
    route(&mut app, "/sitemap.xml", &site, sitemap);
    route(&mut app, "/robots.txt", &site, robots);
    for image in assets::IMAGES {
        app.get(image.path, move |_| async move {
            Response::new()
                .header("content-type", image.content_type)
                .header("cache-control", "public, max-age=604800")
                .send((image.bytes)())
        });
    }
    let reader = Arc::new(Prices::new());
    let products = reader.clone();
    app.get("/api/prices", move |req: Request| {
        prices_api(reader.clone(), req)
    });
    app.get("/api/product", move |req: Request| {
        product_api(products.clone(), req)
    });
    for path in ["/:lang", "/:lang/:page"] {
        route(&mut app, path, &site, page);
    }
    // Installable on phones and computers, readable offline: one manifest per
    // language, so the installed app opens in the language it was installed from.
    app.pwa(
        Pwa::new("PRIXIO")
            .short_name("PRIXIO")
            .description("PRIXIO — Le meilleur prix, partout.")
            .start_url("/{lang}/")
            .theme_color(INK)
            .background_color(INK)
            .categories(["shopping", "finance", "utilities"])
            .icon("/icons/icon-192.png", "192x192", "image/png")
            .icon("/icons/icon-512.png", "512x512", "image/png")
            .maskable_icon("/icons/icon-maskable-512.png", "512x512", "image/png"),
    );
    let fallback = site.clone();
    app.fallback(move |req: Request| {
        let site = fallback.clone();
        async move { not_found(&site, &req) }
    });
    app
}

/// `cargo run`: the server, on `PORT` (Heroku) or 3000.
pub fn run() -> io::Result<()> {
    routes::set_base(&std::env::var("BASE_PATH").unwrap_or_default());
    let site = Arc::new(Site::load(std::env::var("SITE_URL").ok()));
    app(site).run()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn versions_change_with_the_content() {
        assert_eq!(version(b"a").len(), 10);
        assert_ne!(version(b"a"), version(b"b"));
    }
}

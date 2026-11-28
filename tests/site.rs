//! The whole site through Paquets' in-memory test client: every page of every
//! language, the redirections, the stylesheet, the images, the sitemap and the
//! installable app.

use std::sync::Arc;

use paquets::test::TestClient;
use prixio::routes::{Lang, NAV, Page, Route};
use prixio::server::{Site, app};

async fn client() -> TestClient {
    app(Arc::new(Site::load(None))).test().await
}

#[tokio::test]
async fn every_page_renders_in_every_language() {
    let client = client().await;
    let routes = Route::all();
    assert_eq!(routes.len(), 12);
    for route in routes {
        let path = route.path();
        let res = client.get(&path).header("host", "example.com").await;
        assert_eq!(res.status(), 200, "{path}");
        let html = res.text();
        let code = route.lang.code();
        assert!(
            html.starts_with(&format!("<!DOCTYPE html><html lang=\"{code}\">")),
            "{path}"
        );
        assert!(
            html.contains(&format!(
                r#"<link rel="canonical" href="http://example.com{path}"/>"#
            )),
            "{path}"
        );
        for lang in Lang::ALL {
            let alternate = route.with_lang(lang).path();
            assert!(
                html.contains(&format!(
                    r#"hreflang="{}" href="http://example.com{alternate}""#,
                    lang.code()
                )),
                "{path}: {alternate}"
            );
        }
        // Every page has an island, so the browser bundle animates all of them.
        assert!(
            html.contains(r#"<active-island data-island="fx""#),
            "{path}"
        );
        assert!(html.contains("/assets/site.css?v="), "{path}");
        assert!(html.contains("class=\"foot\""), "{path}");
        assert!(html.contains(r#"name="viewport""#), "{path}");
        // The page's own policy allows what it writes inline, and nothing else.
        let csp = res
            .header("content-security-policy")
            .unwrap_or_default()
            .to_owned();
        assert!(csp.contains("'sha256-"), "{path}: {csp}");
        assert!(csp.contains("default-src 'self'"), "{path}: {csp}");
    }
}

#[tokio::test]
async fn the_home_page_has_every_section_and_island() {
    let client = client().await;
    for lang in Lang::ALL {
        let html = client.get(&format!("/{}/", lang.code())).await.text();
        for id in NAV {
            assert!(html.contains(&format!(r#"id="{id}""#)), "{id}");
            // The menu and the footer link each of them.
            assert!(
                html.matches(&format!("/{}/#{id}\"", lang.code())).count() >= 2,
                "{id}"
            );
        }
        for id in [
            "top",
            "search",
            "total",
            "exact",
            "lists",
            "alternatives",
            "deals",
            "sheet",
            "app",
            "more",
            "trust",
            "vision",
        ] {
            assert!(html.contains(&format!(r#"id="{id}""#)), "{id}");
        }
        for island in ["total", "history", "alert", "basket", "assistant"] {
            assert!(
                html.contains(&format!(
                    r#"<active-island data-island="{island}" data-props="{}""#,
                    lang.code()
                )),
                "{island}"
            );
        }
        let texts = lang.texts();
        assert!(html.contains(texts.slogan));
        assert!(html.contains(texts.fictive));
        assert!(html.contains(texts.footer_rights));
        // The three legal pages are one tap away.
        for page in [Page::Privacy, Page::Terms, Page::Notice] {
            assert!(html.contains(&format!("href=\"{}\"", Route::new(lang, page).path())));
        }
    }
}

#[tokio::test]
async fn each_language_has_its_own_texts() {
    let client = client().await;
    let french = client.get("/fr/").await.text();
    let english = client.get("/en/").await.text();
    let spanish = client.get("/es/").await.text();
    assert!(french.contains("Ne paye plus jamais trop cher."));
    assert!(english.contains("Never overpay again."));
    assert!(spanish.contains("No vuelvas a pagar de más."));
    assert!(!english.contains("Ne paye plus jamais trop cher."));
    assert!(!spanish.contains("Never overpay again."));
    // Prices are written the way each language writes them.
    assert!(french.contains("1\u{202f}049,00\u{a0}€"));
    assert!(english.contains("€1,049.00"));
    assert!(spanish.contains("1049,00\u{a0}€"));
}

#[tokio::test]
async fn redirections_and_missing_pages() {
    let client = client().await;
    let res = client
        .get("/")
        .header("accept-language", "es-ES,es;q=0.9,en;q=0.8")
        .await;
    assert_eq!(res.status(), 302);
    assert_eq!(res.header("location"), Some("/es/"));
    let res = client.get("/").header("accept-language", "de-DE").await;
    assert_eq!(res.header("location"), Some("/fr/"));
    let res = client.get("/en/privacy").await;
    assert_eq!(res.status(), 301);
    assert_eq!(res.header("location"), Some("/en/privacy/"));

    for (path, lang) in [("/es/nope/", "es"), ("/en/a/b/c", "en"), ("/nope", "fr")] {
        let res = client.get(path).await;
        assert_eq!(res.status(), 404, "{path}");
        let html = res.text();
        assert!(html.contains(&format!("<html lang=\"{lang}\">")), "{path}");
        assert!(html.contains(r#"content="noindex"#), "{path}");
    }
}

#[tokio::test]
async fn the_stylesheet_and_the_images_come_from_the_program() {
    let client = client().await;
    let css = client.get("/assets/site.css").await;
    assert_eq!(css.status(), 200);
    assert_eq!(css.header("content-type"), Some("text/css; charset=utf-8"));
    assert!(css.text().contains(".hero__title"));
    for (path, content_type) in [
        ("/favicon.svg", "image/svg+xml"),
        ("/favicon.ico", "image/png"),
        ("/icons/icon-192.png", "image/png"),
        ("/icons/icon-512.png", "image/png"),
        ("/icons/icon-maskable-512.png", "image/png"),
        ("/icons/apple-touch-icon.png", "image/png"),
        ("/og.png", "image/png"),
    ] {
        let res = client.get(path).await;
        assert_eq!(res.status(), 200, "{path}");
        assert_eq!(res.header("content-type"), Some(content_type), "{path}");
        assert!(res.bytes().len() > 300, "{path}");
    }
}

#[tokio::test]
async fn sitemap_and_robots() {
    let client = client().await;
    let sitemap = client
        .get("/sitemap.xml")
        .header("host", "example.com")
        .await
        .text();
    assert_eq!(sitemap.matches("<url>").count(), 12);
    assert!(sitemap.contains("<loc>http://example.com/es/legal/</loc>"));
    let robots = client
        .get("/robots.txt")
        .header("host", "example.com")
        .await
        .text();
    assert!(robots.contains("Sitemap: http://example.com/sitemap.xml"));
}

#[tokio::test]
async fn the_site_is_an_installable_app() {
    let client = client().await;
    for lang in Lang::ALL {
        let code = lang.code();
        let html = client.get(&format!("/{code}/")).await.text();
        assert!(html.contains(&format!(
            r#"<link rel="manifest" href="/{code}/manifest.webmanifest"/>"#
        )));
        let manifest = client
            .get(&format!("/{code}/manifest.webmanifest"))
            .await
            .text();
        assert!(manifest.contains(r#""name":"PRIXIO""#));
        assert!(manifest.contains(&format!(r#""start_url":"/{code}/""#)));
        assert!(manifest.contains("/icons/icon-512.png"));
        assert!(manifest.contains("maskable"));
    }
    let worker = client.get("/sw.js").await;
    assert_eq!(worker.status(), 200);
    assert!(worker.text().contains("/icons/icon-192.png"));
}

/// The prices API needs a request and stores: without them it says so, and asks no
/// store anything.
#[tokio::test]
async fn the_prices_api_needs_a_request_and_stores() {
    let client = client().await;
    for path in [
        "/api/prices",
        "/api/prices?q=a&stores=ldlc",
        "/api/prices?q=iphone+17",
    ] {
        let res = client.get(path).await;
        assert_eq!(res.status(), 400, "{path}");
        assert!(res.text().contains("\"error\""), "{path}");
    }
    // Stores that are not known are left out: nothing is asked, nothing comes back.
    let res = client
        .get("/api/prices?q=caf%C3%A9+moulu&stores=nope,leboncoin")
        .await;
    assert_eq!(res.status(), 200);
    let text = res.text();
    assert!(
        text.contains("\"query\":\"café moulu\"") && text.contains("\"stores\":[]"),
        "{text}"
    );
    // A product page is read only on a store's own site: no other address is asked.
    for path in [
        "/api/product",
        "/api/product?url=https%3A%2F%2Fevil.example%2F",
        "/api/product?url=http%3A%2F%2F127.0.0.1%2F",
    ] {
        assert_eq!(client.get(path).await.status(), 400, "{path}");
    }
}

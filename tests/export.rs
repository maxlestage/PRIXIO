//! The static export for GitHub Pages, behind the `/PRIXIO` base path.

use std::path::{Path, PathBuf};

fn files(dir: &Path, out: &mut Vec<PathBuf>) {
    for entry in std::fs::read_dir(dir).unwrap().flatten() {
        let path = entry.path();
        if path.is_dir() {
            files(&path, out);
        } else {
            out.push(path);
        }
    }
}

#[tokio::test(flavor = "multi_thread")]
async fn exports_every_page_behind_the_base_path() {
    let out = std::env::temp_dir().join(format!("prixio-export-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&out);
    let written = prixio::server::export::export(
        &out,
        "/PRIXIO",
        Some("https://maxlestage.github.io/PRIXIO".into()),
    )
    .await
    .unwrap();
    assert!(written >= 12 + 2 + 3 + 5 + 8 + 3);
    for file in [
        "index.html",
        "404.html",
        "fr/index.html",
        "en/index.html",
        "es/index.html",
        "fr/privacy/index.html",
        "en/terms/index.html",
        "es/legal/index.html",
        "fr/404/index.html",
        "assets/site.css",
        "favicon.svg",
        "icons/icon-192.png",
        "icons/icon-512.png",
        "icons/icon-maskable-512.png",
        "icons/apple-touch-icon.png",
        "og.png",
        "manifest.webmanifest",
        "fr/manifest.webmanifest",
        "sw.js",
        "sitemap.xml",
        "robots.txt",
        ".nojekyll",
    ] {
        assert!(out.join(file).is_file(), "{file} is missing");
    }

    let mut all = Vec::new();
    files(&out, &mut all);
    for file in all
        .iter()
        .filter(|f| f.extension().is_some_and(|e| e == "html"))
    {
        let html = std::fs::read_to_string(file).unwrap();
        let name = file.display();
        // Every link, stylesheet, icon and script of the site is behind the base path.
        for attribute in ["href=\"/", "src=\"/", "from \"/", "register(\"/"] {
            for (at, _) in html.match_indices(attribute) {
                let url = &html[at + attribute.len() - 1..];
                assert!(
                    url.starts_with("/PRIXIO/"),
                    "{name}: {}",
                    &url[..url.len().min(60)]
                );
            }
        }
        assert!(
            html.contains("https://maxlestage.github.io/PRIXIO/"),
            "{name}"
        );
    }

    let home = std::fs::read_to_string(out.join("fr/index.html")).unwrap();
    assert!(home.contains(r#"data-base="/PRIXIO""#));
    assert!(home.contains(r#"href="/PRIXIO/assets/site.css?v="#));
    assert!(home.contains(r#"href="/PRIXIO/fr/manifest.webmanifest""#));
    let root = std::fs::read_to_string(out.join("index.html")).unwrap();
    assert!(root.contains("location.replace"));
    assert!(root.contains(r#"url=/PRIXIO/fr/""#));
    let manifest = std::fs::read_to_string(out.join("es/manifest.webmanifest")).unwrap();
    assert!(manifest.contains(r#""start_url":"/PRIXIO/es/""#));
    assert!(manifest.contains(r#""/PRIXIO/icons/icon-192.png""#));
    let worker = std::fs::read_to_string(out.join("sw.js")).unwrap();
    assert!(worker.contains("\"/PRIXIO/icons/icon-192.png\""));
    let sitemap = std::fs::read_to_string(out.join("sitemap.xml")).unwrap();
    assert!(sitemap.contains("<loc>https://maxlestage.github.io/PRIXIO/en/</loc>"));

    let _ = std::fs::remove_dir_all(&out);
}

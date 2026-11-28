//! `cargo run`: the website on `http://localhost:3000` (`PORT` on Heroku), after
//! building the browser bundle (see `README.md`).
//!
//! `cargo run -- export dist`: the whole site as static files in `dist/`, for GitHub
//! Pages. `BASE_PATH` (e.g. `/PRIXIO`) prefixes every link, `SITE_URL` (e.g.
//! `https://maxlestage.github.io/PRIXIO`) makes the absolute URLs.

#[cfg(not(target_arch = "wasm32"))]
fn main() -> std::io::Result<()> {
    let mut args = std::env::args().skip(1);
    match args.next().as_deref() {
        Some("export") => {
            let dir = args.next().unwrap_or_else(|| "dist".into());
            let base = std::env::var("BASE_PATH").unwrap_or_default();
            let site_url = std::env::var("SITE_URL").ok();
            let runtime = tokio::runtime::Builder::new_multi_thread()
                .enable_all()
                .build()?;
            let files = runtime.block_on(prixio::server::export::export(
                std::path::Path::new(&dir),
                &base,
                site_url,
            ))?;
            println!("PRIXIO: {files} files written to {dir}");
            Ok(())
        }
        // The icon of the iOS app, for its asset catalog.
        Some("ios-icon") => {
            let path = args.next().unwrap_or_else(|| "icon-1024.png".into());
            std::fs::write(&path, prixio::server::assets::app_store_icon())?;
            println!("PRIXIO: {path} written");
            Ok(())
        }
        // What the stores list for a request:
        // `prixio prices "iphone 17 pro max" [--pages 3] [--json] [ldlc leclerc …]`
        // (every store when none is named; ten pages of results at most).
        Some("prices") => {
            let mut query = String::new();
            let mut named: Vec<String> = Vec::new();
            let (mut pages, mut as_json) = (1, false);
            while let Some(word) = args.next() {
                match word.as_str() {
                    "--json" => as_json = true,
                    "--pages" => pages = args.next().and_then(|n| n.parse().ok()).unwrap_or(1),
                    _ if query.is_empty() => query = word,
                    _ => named.push(word),
                }
            }
            let ids: Vec<&str> = if named.is_empty() {
                prixio::prices::STORES
                    .iter()
                    .map(|store| store.id)
                    .collect()
            } else {
                named.iter().map(String::as_str).collect()
            };
            let runtime = tokio::runtime::Builder::new_multi_thread()
                .enable_all()
                .build()?;
            let reader = std::sync::Arc::new(prixio::prices::Prices::new());
            let mut answers = Vec::new();
            for ids in ids.chunks(12) {
                answers.extend(runtime.block_on(reader.search(&query, ids, pages)));
            }
            if as_json {
                println!("{}", prixio::prices::to_json(&query, &answers));
                return Ok(());
            }
            for (id, answer) in answers {
                println!(
                    "{id}: {} ({} listings, {} pages{}) {}",
                    answer.status.name(),
                    answer.items.len(),
                    answer.pages,
                    if answer.next.is_some() { ", more" } else { "" },
                    answer.url
                );
                for item in &answer.items {
                    println!("  {:>10.2} €  {}", item.price, item.title);
                }
            }
            Ok(())
        }
        // What the page of a product says: `prixio product https://www.ldlc.com/fiche/….html`.
        Some("product") => {
            let url = args.next().unwrap_or_default();
            let runtime = tokio::runtime::Builder::new_multi_thread()
                .enable_all()
                .build()?;
            let reader = prixio::prices::Prices::new();
            let answer = runtime.block_on(reader.product(&url));
            println!("{}", prixio::prices::product_json(&answer));
            Ok(())
        }
        // The listings of a page saved in a file: `prixio read-page page.html https://…`.
        Some("read-page") => {
            let html = std::fs::read_to_string(args.next().unwrap_or_default())?;
            let page = prixio::prices::extract::read(&html, &args.next().unwrap_or_default());
            println!(
                "{} listings{}",
                page.items.len(),
                if page.blocked { ", refused" } else { "" }
            );
            for item in &page.items {
                println!("  {:>10.2} €  {}  {}", item.price, item.title, item.url);
            }
            if let Some(next) = &page.next {
                println!("next page: {next}");
            }
            if let Some(product) = prixio::prices::extract::product(&html) {
                println!("product: {product:?}");
            }
            Ok(())
        }
        Some(other) => {
            eprintln!(
                "unknown command {other:?}: run without arguments, `export <dir>`, `ios-icon <file>`, `prices <request> [stores]` or `product <address>`"
            );
            std::process::exit(2);
        }
        None => prixio::server::run(),
    }
}

#[cfg(target_arch = "wasm32")]
fn main() {}

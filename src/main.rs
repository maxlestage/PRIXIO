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
        Some(other) => {
            eprintln!(
                "unknown command {other:?}: run without arguments, `export <dir>` or `ios-icon <file>`"
            );
            std::process::exit(2);
        }
        None => prixio::server::run(),
    }
}

#[cfg(target_arch = "wasm32")]
fn main() {}

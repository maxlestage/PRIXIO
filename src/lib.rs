//! The presentation website of PRIXIO, written in Rust with Paquets: the texts, routes
//! and islands shared by the server and the browser, the server (native) and the
//! browser bundle (wasm32: islands and animations).

pub mod data;
pub mod i18n;
pub mod icons;
pub mod islands;
pub mod routes;

#[cfg(not(target_arch = "wasm32"))]
pub mod prices;
#[cfg(not(target_arch = "wasm32"))]
pub mod server;
#[cfg(not(target_arch = "wasm32"))]
pub mod style;

#[cfg(target_arch = "wasm32")]
mod client;

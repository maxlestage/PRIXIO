//! The icons of the site: 24 × 24 line drawings, written by hand, and the PRIXIO mark.

use paquets::prelude::*;

/// The drawing of an icon, inside its `<svg>`.
fn drawing(name: &str) -> &'static str {
    match name {
        "search" => r#"<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>"#,
        "barcode" => r#"<path d="M4 6v12M7.5 6v12M10 6v12M14 6v12M16.5 6v12M20 6v12"/>"#,
        "scan" => r#"<path d="M4 8V5h3M17 5h3v3M20 16v3h-3M7 19H4v-3M4 12h16"/>"#,
        "camera" => r#"<path d="M4 8h3l1.5-2h7L17 8h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>"#,
        "mic" => {
            r#"<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>"#
        }
        "tag" => r#"<path d="M3 12V4h8l10 10-8 8z"/><circle cx="7.5" cy="8.5" r="1.5"/>"#,
        "bell" => r#"<path d="M6 16v-5a6 6 0 1 1 12 0v5l2 2H4zM10 21h4"/>"#,
        "chart" => r#"<path d="M3 20h18M4 15l5-5 4 3 7-8"/>"#,
        "heart" => {
            r#"<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>"#
        }
        "spark" => {
            r#"<path d="m12 3 1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8zM19 16l.8 2.2 2.2.8-2.2.8L19 22l-.8-2.2-2.2-.8 2.2-.8z"/>"#
        }
        "cart" => {
            r#"<path d="M3 4h2.5l2 11h10l2-8H7"/><circle cx="9" cy="19" r="1.5"/><circle cx="17" cy="19" r="1.5"/>"#
        }
        "bolt" => r#"<path d="M13 2 5 13h6l-1 9 8-11h-6z"/>"#,
        "shield" => {
            r#"<path d="M12 3 5 6v5c0 4.500 3 8.300 7 10 4-1.700 7-5.500 7-10V6zM9 12l2 2 4-4"/>"#
        }
        "check" => r#"<path d="m5 12.500 4.500 4.500L19 7.500"/>"#,
        "arrow" => r#"<path d="M5 12h14M13 6l6 6-6 6"/>"#,
        "down" => r#"<path d="M12 5v14M6 13l6 6 6-6"/>"#,
        "up" => r#"<path d="M12 19V5M6 11l6-6 6 6"/>"#,
        "link" => {
            r#"<path d="M10 14a4 4 0 0 0 5.700 0l3-3a4 4 0 0 0-5.700-5.700l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1-1"/>"#
        }
        "globe" => {
            r#"<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3.200 3 14.800 0 18M12 3c-3 3.200-3 14.800 0 18"/>"#
        }
        "phone" => {
            r#"<rect x="7" y="2.500" width="10" height="19" rx="2.500"/><path d="M11 18.500h2"/>"#
        }
        "layers" => r#"<path d="m12 3 9 5-9 5-9-5zM3 13l9 5 9-5"/>"#,
        "filter" => r#"<path d="M4 5h16l-6 8v6l-4-2v-4z"/>"#,
        "clock" => r#"<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>"#,
        "percent" => {
            r#"<path d="M19 5 5 19"/><circle cx="7" cy="7" r="2.500"/><circle cx="17" cy="17" r="2.500"/>"#
        }
        "box" => {
            r#"<path d="m12 3 8 4.500v9L12 21l-8-4.500v-9zM4 7.500l8 4.500 8-4.500M12 12v9"/>"#
        }
        "swap" => r#"<path d="M4 8h14l-3-3M20 16H6l3 3"/>"#,
        "coins" => {
            r#"<ellipse cx="9" cy="8" rx="6" ry="3"/><path d="M3 8v4c0 1.700 2.700 3 6 3s6-1.300 6-3V8M15 11c3 .200 6 1.400 6 3 0 1.700-2.700 3-6 3s-6-1.300-6-3"/>"#
        }
        "star" => {
            r#"<path d="m12 3 2.700 5.600 6.100.900-4.400 4.300 1 6.100L12 17l-5.400 2.900 1-6.100-4.400-4.300 6.100-.900z"/>"#
        }
        "eye" => {
            r#"<path d="M2 12s3.600-7 10-7 10 7 10 7-3.600 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>"#
        }
        "share" => r#"<path d="M12 15V3M8 7l4-4 4 4M5 12v7h14v-7"/>"#,
        "widget" => {
            r#"<rect x="3" y="3" width="8" height="8" rx="2"/><rect x="13" y="3" width="8" height="8" rx="2"/><rect x="3" y="13" width="8" height="8" rx="2"/><rect x="13" y="13" width="8" height="8" rx="2"/>"#
        }
        "menu" => r#"<path d="M4 8h16M4 16h16"/>"#,
        "close" => r#"<path d="M6 6l12 12M18 6 6 18"/>"#,
        "truck" => {
            r#"<path d="M2 6h11v10H2zM13 9h5l3 3.500V16h-8z"/><circle cx="6.500" cy="17.500" r="1.800"/><circle cx="17" cy="17.500" r="1.800"/>"#
        }
        "refresh" => {
            r#"<path d="M20 11a8 8 0 0 0-14.500-4M4 4v4h4M4 13a8 8 0 0 0 14.500 4M20 20v-4h-4"/>"#
        }
        "lock" => {
            r#"<rect x="5" y="10.500" width="14" height="10" rx="2.500"/><path d="M8 10.500v-3a4 4 0 0 1 8 0v3"/>"#
        }
        "gift" => {
            r#"<rect x="4" y="10" width="16" height="10" rx="1.500"/><path d="M3 7h18v3H3zM12 7v13M12 7c-1.500-3-5-3-5-1s3 1 5 1zm0 0c1.500-3 5-3 5-1s-3 1-5 1z"/>"#
        }
        "home" => r#"<path d="m4 11 8-7 8 7v9h-5v-6H9v6H4z"/>"#,
        "wifi" => {
            r#"<path d="M5 12.500a10 10 0 0 1 14 0M8.500 16a5 5 0 0 1 7 0"/><circle cx="12" cy="19.500" r="1"/>"#
        }
        "gear" => {
            r#"<circle cx="12" cy="12" r="3.500"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.900 4.900 7 7M17 17l2.100 2.100M19.100 4.900 17 7M7 17l-2.100 2.100"/>"#
        }
        "sliders" => {
            r#"<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>"#
        }
        "download" => r#"<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>"#,
        // The GitHub mark, filled.
        "github" => {
            r#"<path fill="currentColor" stroke="none" d="M12 .5C5.370.5 0 5.780 0 12.292c0 5.211 3.438 9.630 8.205 11.188.600.111.820-.254.820-.567 0-.280-.010-1.022-.015-2.005-3.338.711-4.042-1.582-4.042-1.582-.546-1.361-1.335-1.725-1.335-1.725-1.087-.731.084-.716.084-.716 1.205.082 1.838 1.215 1.838 1.215 1.070 1.803 2.809 1.282 3.495.981.108-.763.417-1.282.760-1.577-2.665-.295-5.466-1.309-5.466-5.827 0-1.287.465-2.339 1.235-3.164-.135-.298-.540-1.497.105-3.121 0 0 1.005-.316 3.300 1.209.960-.262 1.980-.392 3-.398 1.020.006 2.040.136 3 .398 2.280-1.525 3.285-1.209 3.285-1.209.645 1.624.240 2.823.120 3.121.765.825 1.230 1.877 1.230 3.164 0 4.530-2.805 5.527-5.475 5.817.420.354.810 1.077.810 2.182 0 1.578-.015 2.846-.015 3.229 0 .309.210.678.825.560C20.565 21.917 24 17.495 24 12.292 24 5.780 18.627.5 12 .5z"/>"#
        }
        _ => r#"<circle cx="12" cy="12" r="8"/>"#,
    }
}

/// An icon, hidden from screen readers (the text next to it says what it means).
pub fn icon(name: &str) -> Element {
    svg()
        .class("ico")
        .attr("viewBox", "0 0 24 24")
        .attr("fill", "none")
        .attr("stroke", "currentColor")
        .attr("stroke-width", "1.8")
        .attr("stroke-linecap", "round")
        .attr("stroke-linejoin", "round")
        .attr("aria-hidden", "true")
        .attr("focusable", "false")
        .html(drawing(name))
}

/// The drawing of the PRIXIO mark: a geometric P and the dot of a price.
pub const MARK: &str = concat!(
    r##"<defs><linearGradient id="prixio-g" x1="0" y1="0" x2="1" y2="1">"##,
    r##"<stop offset="0" stop-color="#4f7cff"/><stop offset="1" stop-color="#8b5cf6"/></linearGradient></defs>"##,
    r##"<rect width="64" height="64" rx="15" fill="url(#prixio-g)"/>"##,
    r##"<path d="M22 47V20" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>"##,
    r##"<circle cx="32" cy="27" r="10" fill="none" stroke="#fff" stroke-width="7"/>"##,
    r##"<circle cx="45.5" cy="45.5" r="5" fill="#2ee6a6"/>"##,
);

/// The PRIXIO mark as a standalone SVG file (the favicon).
pub fn mark_svg() -> String {
    format!(r#"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">{MARK}</svg>"#)
}

/// The PRIXIO mark, inline.
pub fn mark() -> Element {
    svg()
        .class("mark")
        .attr("viewBox", "0 0 64 64")
        .attr("aria-hidden", "true")
        .attr("focusable", "false")
        .html(MARK)
}

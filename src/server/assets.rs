//! The images of the site, drawn by the program itself: the favicon (SVG), the icons
//! of the installable app and the Open Graph image (PNG). Each shape is a distance
//! function, so the same drawing is sharp at every size.

use std::sync::OnceLock;

use crate::icons::mark_svg;

/// An image served by the app and written by the static export.
pub struct Image {
    pub path: &'static str,
    pub content_type: &'static str,
    pub bytes: fn() -> Vec<u8>,
}

pub const IMAGES: [Image; 7] = [
    Image {
        path: "/favicon.svg",
        content_type: "image/svg+xml",
        bytes: || mark_svg().into_bytes(),
    },
    Image {
        path: "/favicon.ico",
        content_type: "image/png",
        bytes: || cached(&FAVICON, || icon(48, true, 1.0)),
    },
    Image {
        path: "/icons/icon-192.png",
        content_type: "image/png",
        bytes: || cached(&ICON_192, || icon(192, true, 1.0)),
    },
    Image {
        path: "/icons/icon-512.png",
        content_type: "image/png",
        bytes: || cached(&ICON_512, || icon(512, true, 1.0)),
    },
    Image {
        path: "/icons/icon-maskable-512.png",
        content_type: "image/png",
        // Full bleed, the mark inside the safe zone.
        bytes: || cached(&MASKABLE, || icon(512, false, 0.68)),
    },
    Image {
        path: "/icons/apple-touch-icon.png",
        content_type: "image/png",
        // iOS rounds the corners itself.
        bytes: || cached(&APPLE, || icon(180, false, 0.86)),
    },
    Image {
        path: "/og.png",
        content_type: "image/png",
        bytes: || cached(&OG, og_image),
    },
];

static FAVICON: OnceLock<Vec<u8>> = OnceLock::new();
static ICON_192: OnceLock<Vec<u8>> = OnceLock::new();
static ICON_512: OnceLock<Vec<u8>> = OnceLock::new();
static MASKABLE: OnceLock<Vec<u8>> = OnceLock::new();
static APPLE: OnceLock<Vec<u8>> = OnceLock::new();
static OG: OnceLock<Vec<u8>> = OnceLock::new();

fn cached(cell: &OnceLock<Vec<u8>>, draw: fn() -> Vec<u8>) -> Vec<u8> {
    cell.get_or_init(draw).clone()
}

type Rgb = [f32; 3];

const BLUE: Rgb = [79.0, 124.0, 255.0];
const VIOLET: Rgb = [139.0, 92.0, 246.0];
const MINT: Rgb = [46.0, 230.0, 166.0];
const WHITE: Rgb = [255.0, 255.0, 255.0];
const INK: Rgb = [7.0, 8.0, 15.0];

fn mix(a: Rgb, b: Rgb, t: f32) -> Rgb {
    let t = t.clamp(0.0, 1.0);
    [
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
    ]
}

/// How much of a pixel a shape covers, from its signed distance in pixels.
fn coverage(distance: f32) -> f32 {
    (0.5 - distance).clamp(0.0, 1.0)
}

fn length(x: f32, y: f32) -> f32 {
    (x * x + y * y).sqrt()
}

/// Distance to a square of half-side `half` with corners of radius `radius`.
fn rounded_square(x: f32, y: f32, half: f32, radius: f32) -> f32 {
    let (qx, qy) = (x.abs() - half + radius, y.abs() - half + radius);
    length(qx.max(0.0), qy.max(0.0)) + qx.max(qy).min(0.0) - radius
}

/// The PRIXIO mark in a 64 × 64 box centred on (0, 0): the white of the P and the
/// mint of the dot, as coverages. `unit` is the size of a pixel in that box.
fn mark_at(x: f32, y: f32, unit: f32) -> (f32, f32) {
    // The stem: a vertical capsule from (22, 20) to (22, 47), 7 wide.
    let stem = length(x + 10.0, y - y.clamp(-12.0, 15.0)) - 3.5;
    // The bowl: a ring of radius 10 around (32, 27), 7 wide.
    let bowl = (length(x, y + 5.0) - 10.0).abs() - 3.5;
    // The dot of the price, at (45.5, 45.5).
    let dot = length(x - 13.5, y - 13.5) - 5.0;
    (coverage(stem.min(bowl) / unit), coverage(dot / unit))
}

/// A square icon: the mark on its blue-to-violet gradient. `scale` shrinks the mark
/// (for the maskable icon, whose edges may be cut).
fn icon(size: u32, rounded: bool, scale: f32) -> Vec<u8> {
    png(size, size, &icon_pixels(size, rounded, scale))
}

/// The RGBA pixels of [`icon`].
fn icon_pixels(size: u32, rounded: bool, scale: f32) -> Vec<u8> {
    let unit = 64.0 / size as f32;
    let mut pixels = Vec::with_capacity((size * size * 4) as usize);
    for py in 0..size {
        for px in 0..size {
            let (x, y) = (
                (px as f32 + 0.5) * unit - 32.0,
                (py as f32 + 0.5) * unit - 32.0,
            );
            let background = mix(BLUE, VIOLET, (x + y + 64.0) / 128.0);
            let (white, mint) = mark_at(x / scale, y / scale, unit / scale);
            let colour = mix(mix(background, WHITE, white), MINT, mint);
            let alpha = if rounded {
                coverage(rounded_square(x, y, 32.0, 15.0) / unit)
            } else {
                1.0
            };
            pixels.extend([
                colour[0].round() as u8,
                colour[1].round() as u8,
                colour[2].round() as u8,
                (alpha * 255.0).round() as u8,
            ]);
        }
    }
    pixels
}

/// The icon of the iOS app on the App Store: 1024 pixels, full bleed (iOS rounds the
/// corners itself) and without an alpha channel, which App Store Connect refuses.
pub fn app_store_icon() -> Vec<u8> {
    let rgba = icon_pixels(1024, false, 0.86);
    let rgb: Vec<u8> = rgba
        .as_chunks::<4>()
        .0
        .iter()
        .flat_map(|&[r, g, b, _]| [r, g, b])
        .collect();
    encode(1024, 1024, &rgb, png::ColorType::Rgb)
}

/// The letters of PRIXIO, five dots wide and seven high.
const WORD: [[u8; 7]; 6] = [
    [
        0b11110, 0b10001, 0b10001, 0b11110, 0b10000, 0b10000, 0b10000,
    ],
    [
        0b11110, 0b10001, 0b10001, 0b11110, 0b10100, 0b10010, 0b10001,
    ],
    [
        0b11111, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b11111,
    ],
    [
        0b10001, 0b10001, 0b01010, 0b00100, 0b01010, 0b10001, 0b10001,
    ],
    [
        0b11111, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b11111,
    ],
    [
        0b01110, 0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b01110,
    ],
];

/// The image shown when the site is shared: the mark, the name in dots like a price
/// display, and five offers as bars, the best one in mint.
fn og_image() -> Vec<u8> {
    const W: u32 = 1200;
    const H: u32 = 630;
    const PITCH: f32 = 22.0;
    let mut pixels = Vec::with_capacity((W * H * 4) as usize);
    for py in 0..H {
        for px in 0..W {
            let (x, y) = (px as f32 + 0.5, py as f32 + 0.5);
            // Two soft lights on the ink.
            let blue = (1.0 - length(x - 150.0, y - 60.0) / 720.0).max(0.0);
            let violet = (1.0 - length(x - 1100.0, y - 620.0) / 640.0).max(0.0);
            let mut colour = mix(
                mix(INK, BLUE, blue * blue * 0.42),
                VIOLET,
                violet * violet * 0.38,
            );

            // The mark, 190 pixels wide, with its rounded corners.
            let unit = 64.0 / 190.0;
            let (mx, my) = ((x - 195.0) * unit, (y - 255.0) * unit);
            let tile = coverage(rounded_square(mx, my, 32.0, 15.0) / unit);
            if tile > 0.0 {
                let (white, mint) = mark_at(mx, my, unit);
                let inside = mix(
                    mix(mix(BLUE, VIOLET, (mx + my + 64.0) / 128.0), WHITE, white),
                    MINT,
                    mint,
                );
                colour = mix(colour, inside, tile);
            }

            // The name, one dot per bit.
            let (gx, gy) = ((x - 350.0) / PITCH, (y - 178.0) / PITCH);
            if gx >= 0.0 && (0.0..7.0).contains(&gy) {
                let column = gx as usize;
                let (letter, bit) = (column / 6, column % 6);
                if letter < WORD.len() && bit < 5 {
                    let lit = WORD[letter][gy as usize] >> (4 - bit) & 1 == 1;
                    let dot = length(gx.fract() - 0.5, gy.fract() - 0.5) * PITCH - 8.0;
                    let tint = if lit {
                        mix(WHITE, [214.0, 224.0, 255.0], gy / 7.0)
                    } else {
                        mix(colour, WHITE, 0.07)
                    };
                    colour = mix(colour, tint, coverage(dot));
                }
            }

            // Five offers, the cheapest first.
            for (n, width) in [300.0_f32, 372.0, 430.0, 520.0, 590.0].iter().enumerate() {
                let (cx, cy) = (350.0 + width / 2.0, 392.0 + n as f32 * 34.0);
                let (qx, qy) = ((x - cx).abs() - width / 2.0 + 9.0, (y - cy).abs());
                let bar = length(qx.max(0.0), qy) - 9.0;
                let tint = if n == 0 {
                    MINT
                } else {
                    mix(colour, WHITE, 0.16)
                };
                colour = mix(colour, tint, coverage(bar));
            }

            pixels.extend([
                colour[0].round() as u8,
                colour[1].round() as u8,
                colour[2].round() as u8,
                255,
            ]);
        }
    }
    png(W, H, &pixels)
}

/// RGBA pixels as a PNG file.
fn png(width: u32, height: u32, pixels: &[u8]) -> Vec<u8> {
    encode(width, height, pixels, png::ColorType::Rgba)
}

/// Pixels of `colour` type as a PNG file.
fn encode(width: u32, height: u32, pixels: &[u8], colour: png::ColorType) -> Vec<u8> {
    let mut file = Vec::new();
    let mut encoder = png::Encoder::new(&mut file, width, height);
    encoder.set_color(colour);
    encoder.set_depth(png::BitDepth::Eight);
    encoder.set_compression(png::Compression::High);
    // Writing to memory cannot fail, and the size given is the size of the pixels.
    let mut writer = encoder.write_header().expect("PNG header");
    writer.write_image_data(pixels).expect("PNG pixels");
    drop(writer);
    file
}

#[cfg(test)]
mod tests {
    use super::*;

    const SIGNATURE: [u8; 8] = [0x89, b'P', b'N', b'G', 0x0d, 0x0a, 0x1a, 0x0a];

    fn size(file: &[u8]) -> (u32, u32) {
        let number = |at: usize| u32::from_be_bytes(file[at..at + 4].try_into().unwrap());
        (number(16), number(20))
    }

    #[test]
    fn the_icons_are_png_files_of_the_right_size() {
        for (image, expected) in [
            (icon(192, true, 1.0), (192, 192)),
            (icon(180, false, 0.86), (180, 180)),
            (og_image(), (1200, 630)),
        ] {
            assert_eq!(image[..8], SIGNATURE);
            assert_eq!(size(&image), expected);
        }
    }

    #[test]
    fn the_app_store_icon_has_no_alpha_channel() {
        let image = app_store_icon();
        assert_eq!(image[..8], SIGNATURE);
        assert_eq!(size(&image), (1024, 1024));
        // IHDR: bit depth 8, colour type 2 (RGB, no alpha).
        assert_eq!((image[24], image[25]), (8, 2));
    }

    #[test]
    fn the_mark_is_white_on_the_stem_and_mint_on_the_dot() {
        let (white, mint) = mark_at(-10.0, 0.0, 0.1);
        assert_eq!((white, mint), (1.0, 0.0));
        let (white, mint) = mark_at(13.5, 13.5, 0.1);
        assert_eq!((white, mint), (0.0, 1.0));
        let (white, mint) = mark_at(-25.0, -25.0, 0.1);
        assert_eq!((white, mint), (0.0, 0.0));
    }
}

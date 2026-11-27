//! The stylesheet of the site, written here and served at `/assets/site.css`:
//! mobile first, one dark theme, and a lot of motion.
//!
//! - [`base`]: the colours, the type, the buttons, the cards;
//! - [`chrome`]: the header, the menu, the hero, the footer, the other pages;
//! - [`sections`]: each section of the home page and its islands;
//! - [`motion`]: what moves, and what stops moving when the visitor prefers so.

mod base;
mod chrome;
mod motion;
mod sections;

/// The whole stylesheet, without its comments and its indentation.
pub fn css() -> String {
    minify(&[base::CSS, chrome::CSS, sections::CSS, motion::CSS].concat())
}

/// Removes the comments, then the whitespace around `{`, `}` and `;` and at the start
/// of the lines. Spaces inside a rule stay as they are (`calc(a + b)` needs them).
fn minify(css: &str) -> String {
    let mut clean = String::with_capacity(css.len());
    let mut rest = css;
    while let Some(start) = rest.find("/*") {
        clean.push_str(&rest[..start]);
        rest = rest[start..]
            .find("*/")
            .map_or("", |end| &rest[start + end + 2..]);
    }
    clean.push_str(rest);

    let mut out = String::with_capacity(clean.len());
    for line in clean.lines() {
        let line = line.trim();
        if line.is_empty() {
            continue;
        }
        // A line that continues a value or a selector list keeps a space.
        if !out.is_empty() && !out.ends_with(['{', '}', ';', ',']) && !line.starts_with(['{', '}'])
        {
            out.push(' ');
        }
        out.push_str(line);
    }
    out.replace(" {", "{").replace("; ", ";").replace(";}", "}")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn minifies_without_breaking_values() {
        let css = "/* a */\n.a,\n.b {\n  width: calc(100% - 2 * var(--g));\n  color: red;\n}\n";
        assert_eq!(
            minify(css),
            ".a,.b{width: calc(100% - 2 * var(--g));color: red}"
        );
    }

    #[test]
    fn the_stylesheet_is_balanced_and_never_scrolls_sideways() {
        let css = css();
        assert_eq!(css.matches('{').count(), css.matches('}').count());
        assert!(!css.contains("/*"));
        assert!(css.contains("overflow-x: clip"));
        assert!(css.contains("prefers-reduced-motion"));
        // Nothing comes from another site.
        assert!(!css.contains("http://") && !css.contains("https://"));
    }
}

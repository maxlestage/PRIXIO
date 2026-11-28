//! What a site's `robots.txt` lets an automated reader ask for (RFC 9309).
//!
//! The rules of the group named `PRIXIO`, else those of the group `*`. The longest
//! rule that matches a path decides; between an `Allow` and a `Disallow` as long, the
//! `Allow`. `*` stands for any characters, `$` for the end of the path.

/// The name the server answers to in `robots.txt`.
pub const AGENT: &str = "prixio";

#[derive(Debug, Clone, PartialEq, Eq)]
struct Rule {
    allow: bool,
    pattern: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Rules {
    rules: Vec<Rule>,
    /// Everything is refused: the file could not be read for a reason on the site's side.
    closed: bool,
}

impl Rules {
    /// No `robots.txt` (404 and the like): everything is allowed.
    pub fn open() -> Rules {
        Rules {
            rules: Vec::new(),
            closed: false,
        }
    }

    /// The site answered with an error: nothing is asked until it answers again.
    pub fn closed() -> Rules {
        Rules {
            rules: Vec::new(),
            closed: true,
        }
    }

    /// Reads a `robots.txt`.
    pub fn parse(text: &str) -> Rules {
        // The groups: the agents named one after the other, then their rules.
        let mut groups: Vec<(Vec<String>, Vec<Rule>)> = Vec::new();
        let mut naming = false;
        for line in text.lines() {
            let line = line.split('#').next().unwrap_or("").trim();
            let Some((key, value)) = line.split_once(':') else {
                continue;
            };
            let (key, value) = (key.trim().to_ascii_lowercase(), value.trim());
            match key.as_str() {
                "user-agent" => {
                    if !naming {
                        groups.push((Vec::new(), Vec::new()));
                        naming = true;
                    }
                    if let Some(group) = groups.last_mut() {
                        group.0.push(value.to_ascii_lowercase());
                    }
                }
                "allow" | "disallow" => {
                    naming = false;
                    // An empty `Disallow` allows everything: it is no rule.
                    if let Some(group) = groups.last_mut()
                        && !value.is_empty()
                    {
                        group.1.push(Rule {
                            allow: key == "allow",
                            pattern: value.to_owned(),
                        });
                    }
                }
                _ => naming = false,
            }
        }
        let named = |name: &str| {
            groups
                .iter()
                .filter(|(agents, _)| agents.iter().any(|agent| agent == name))
                .flat_map(|(_, rules)| rules.iter().cloned())
                .collect::<Vec<_>>()
        };
        let mine = groups
            .iter()
            .any(|(agents, _)| agents.iter().any(|agent| agent == AGENT));
        Rules {
            rules: if mine { named(AGENT) } else { named("*") },
            closed: false,
        }
    }

    /// Whether `path` (with its query: `/recherche/iphone?p=2`) may be asked for.
    pub fn allows(&self, path: &str) -> bool {
        if path == "/robots.txt" {
            return true;
        }
        if self.closed {
            return false;
        }
        let mut best: Option<(usize, bool)> = None;
        for rule in &self.rules {
            if matches(&rule.pattern, path) {
                let length = rule.pattern.len();
                let better = match best {
                    None => true,
                    Some((known, allow)) => {
                        length > known || (length == known && rule.allow && !allow)
                    }
                };
                if better {
                    best = Some((length, rule.allow));
                }
            }
        }
        best.is_none_or(|(_, allow)| allow)
    }
}

/// Whether a rule matches the start of a path: `*` is any characters, a final `$` the end.
fn matches(pattern: &str, path: &str) -> bool {
    let (pattern, anchored) = match pattern.strip_suffix('$') {
        Some(rest) => (rest, true),
        None => (pattern, false),
    };
    let parts: Vec<&str> = pattern.split('*').collect();
    let Some(first) = parts.first() else {
        return true;
    };
    let Some(mut rest) = path.strip_prefix(first) else {
        return false;
    };
    let last = parts.len() - 1;
    for (index, part) in parts.iter().enumerate().skip(1) {
        if index == last && anchored {
            return rest.ends_with(part);
        }
        match rest.find(part) {
            Some(at) => rest = &rest[at + part.len()..],
            None => return false,
        }
    }
    !anchored || rest.is_empty()
}

/// The path and query of an address: `/recherche/iphone?p=2` of `https://host/recherche/iphone?p=2#x`.
pub fn path_of(url: &str) -> String {
    let rest = url.split_once("://").map_or(url, |(_, rest)| rest);
    let rest = rest.split('#').next().unwrap_or("");
    match rest.find(['/', '?']) {
        Some(at) if rest[at..].starts_with('/') => rest[at..].to_owned(),
        Some(at) => format!("/{}", &rest[at..]),
        None => "/".to_owned(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn follows_the_rules_of_the_stores() {
        // As LDLC, Leclerc and Rue du Commerce wrote them on 28 November 2026.
        let ldlc = Rules::parse(
            "User-agent: *\nDisallow: */stocks/\nDisallow: /cart/\nDisallow: /recherche/\n\nUser-agent: AhrefsBot\nDisallow: /\n",
        );
        assert!(!ldlc.allows("/recherche/iphone%2017%20pro%20max/"));
        assert!(ldlc.allows("/fiche/PB00702830.html"));
        assert!(!ldlc.allows("/informatique/stocks/1"));
        let leclerc = Rules::parse("User-agent: *\nDisallow: /recherche\n");
        assert!(!leclerc.allows("/recherche?q=iphone+17"));
        assert!(leclerc.allows("/fp/apple-iphone-17-pro-max-0195950639148"));
        // Nike: its search is allowed, its product pages are not.
        let nike = Rules::parse(
            "# just crawl it.\nUser-agent: *\n\nDisallow: */p/\nDisallow: /*.pdf$\nDisallow: */w/*-*z*z*z*z*z\n\nUser-agent: Baiduspider\nDisallow: */w?q=\nDisallow: /\n",
        );
        assert!(nike.allows("/fr/w?q=air%20force%201"));
        assert!(!nike.allows("/fr/t/air-force-1/p/CW2288"));
        assert!(!nike.allows("/guide.pdf"));
        assert!(nike.allows("/guide.pdf?v=2"));
    }

    #[test]
    fn reads_groups_and_rules_as_the_standard_says() {
        // The group named PRIXIO, rather than `*`; agents named together share rules.
        let rules = Rules::parse(
            "User-agent: *\nDisallow: /\n\nUser-agent: Googlebot\nUser-Agent: PRIXIO\nDisallow: /private\nAllow: /private/open\n",
        );
        assert!(rules.allows("/recherche"));
        assert!(!rules.allows("/private/x"));
        assert!(rules.allows("/private/open/x"));
        // The longest rule decides; as long, `Allow` wins.
        let rules = Rules::parse(
            "User-agent: *\nDisallow: /a\nAllow: /a/b\nDisallow: /a/b/c\nAllow: /x\nDisallow: /x\n",
        );
        assert!(!rules.allows("/a/z"));
        assert!(rules.allows("/a/b/z"));
        assert!(!rules.allows("/a/b/c/z"));
        assert!(rules.allows("/x"));
        // An empty `Disallow`, comments, no group for anyone: everything is allowed.
        assert!(Rules::parse("User-agent: *\nDisallow:\n").allows("/anything"));
        assert!(Rules::parse("User-agent: SomeBot # a comment\nDisallow: / # all\n").allows("/x"));
        assert!(Rules::parse("").allows("/x"));
        assert!(Rules::open().allows("/x"));
        assert!(!Rules::closed().allows("/x"));
        assert!(Rules::closed().allows("/robots.txt"));
    }

    #[test]
    fn matches_wildcards_and_ends() {
        assert!(matches("/fish", "/fish.html"));
        assert!(!matches("/fish", "/Fish.asp"));
        assert!(matches("/*.php$", "/folder/filename.php"));
        assert!(!matches("/*.php$", "/filename.php?parameters"));
        assert!(matches("/fish*.php", "/fishheads/catfish.php?parameters"));
        assert!(matches("*/p/", "/fr/t/x/p/1"));
        assert!(!matches("/$", "/x"));
        assert!(matches("/$", "/"));
    }

    #[test]
    fn takes_the_path_and_query_of_an_address() {
        assert_eq!(
            path_of("https://www.ldlc.com/recherche/iphone/?p=2#top"),
            "/recherche/iphone/?p=2"
        );
        assert_eq!(path_of("https://www.e.leclerc?q=1"), "/?q=1");
        assert_eq!(path_of("https://www.e.leclerc"), "/");
    }
}

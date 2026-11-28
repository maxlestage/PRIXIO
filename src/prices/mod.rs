//! The prices read in the stores, for the iOS app: `GET /api/prices?q=…&stores=…`,
//! and `prixio prices <request>` in a terminal.
//!
//! For a request, the store's own search page is asked for, as anyone's browser asks
//! for it, and its listings are read ([`extract`]). The app then keeps, with its
//! models, the listing that is the product asked.
//!
//! What this does, and does not:
//!
//! - it says who it is (`User-Agent: PRIXIO/… (+site)`), and never pretends to be a
//!   browser or a person;
//! - it asks for one page per store and per request, only when someone searches, and
//!   keeps the answer half an hour; it follows no link and explores nothing on its own;
//! - a store that says no (403, 429, a "are you a robot?" page) is left alone for six
//!   hours: nothing here goes around a refusal.

pub mod extract;
pub mod stores;

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use serde_json::{Value, json};
use tokio::sync::Semaphore;

pub use extract::{Listing, Page};
pub use stores::{STORES, Store};

/// Who asks: the name of the app, its version, and where to read about it.
pub const AGENT: &str = concat!(
    "PRIXIO/",
    env!("CARGO_PKG_VERSION"),
    " (+https://prixio-99b2e6292fa0.herokuapp.com/)"
);

/// How long what a store answered is kept.
const KEPT: Duration = Duration::from_secs(30 * 60);
/// How long a store that said no is left alone.
const LEFT_ALONE: Duration = Duration::from_secs(6 * 60 * 60);
/// A store is asked one page at a time, this far apart.
const APART: Duration = Duration::from_secs(2);
/// Pages asked of the stores per minute, all requests together.
const PER_MINUTE: u32 = 40;
const MAX_KEPT: usize = 600;
const MAX_BYTES: usize = 4 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Status {
    /// Listings were read.
    Ok,
    /// The page was read: it lists nothing with a price.
    Empty,
    /// The store does not let its page be read.
    Refused,
    /// The store did not answer, or not with a page.
    Error,
    /// Too many pages asked for now: later.
    Busy,
}

impl Status {
    pub fn name(self) -> &'static str {
        match self {
            Status::Ok => "ok",
            Status::Empty => "empty",
            Status::Refused => "refused",
            Status::Error => "error",
            Status::Busy => "busy",
        }
    }
}

/// What a store answered to a request.
#[derive(Debug)]
pub struct Answer {
    pub status: Status,
    pub items: Vec<Listing>,
    /// The page that was asked for.
    pub url: String,
    pub read: Instant,
}

/// The reader of the stores: its client, what it keeps, and its manners.
pub struct Prices {
    client: reqwest::Client,
    kept: Mutex<HashMap<String, Arc<Answer>>>,
    refused: Mutex<HashMap<&'static str, Instant>>,
    /// One at a time per store, and when the last page was asked.
    doors: HashMap<&'static str, tokio::sync::Mutex<Option<Instant>>>,
    together: Semaphore,
    minute: Mutex<(Instant, u32)>,
}

/// A request as it is kept: lower case, one space between words, 120 characters.
pub fn normalize(query: &str) -> String {
    let words: Vec<String> = query.split_whitespace().map(str::to_lowercase).collect();
    words.join(" ").chars().take(120).collect()
}

impl Prices {
    pub fn new() -> Prices {
        let client = reqwest::Client::builder()
            .user_agent(AGENT)
            .timeout(Duration::from_secs(12))
            .connect_timeout(Duration::from_secs(6))
            .redirect(reqwest::redirect::Policy::limited(5))
            .build()
            .expect("an HTTP client");
        Prices {
            client,
            kept: Mutex::new(HashMap::new()),
            refused: Mutex::new(HashMap::new()),
            doors: STORES
                .iter()
                .map(|store| (store.id, tokio::sync::Mutex::new(None)))
                .collect(),
            together: Semaphore::new(4),
            minute: Mutex::new((Instant::now(), 0)),
        }
    }

    fn answer(status: Status, items: Vec<Listing>, url: String) -> Arc<Answer> {
        Arc::new(Answer {
            status,
            items,
            url,
            read: Instant::now(),
        })
    }

    /// Whether one more page may be asked of the stores this minute.
    fn allowed(&self) -> bool {
        let mut minute = self.minute.lock().expect("the count of the minute");
        if minute.0.elapsed() >= Duration::from_secs(60) {
            *minute = (Instant::now(), 0);
        }
        minute.1 += 1;
        minute.1 <= PER_MINUTE
    }

    /// What `store` lists for `query`: kept for half an hour, asked for otherwise.
    pub async fn read(&self, store: &'static Store, query: &str) -> Arc<Answer> {
        let query = normalize(query);
        let Some(url) = store.search_url(&query) else {
            return Self::answer(Status::Empty, Vec::new(), String::new());
        };
        let key = format!("{}|{query}", store.id);
        let kept = |this: &Prices| {
            let kept = this.kept.lock().expect("what is kept");
            kept.get(&key)
                .filter(|answer| answer.read.elapsed() < KEPT)
                .cloned()
        };
        if let Some(answer) = kept(self) {
            return answer;
        }
        let left_alone = {
            let refused = self.refused.lock().expect("the stores that said no");
            refused
                .get(store.id)
                .is_some_and(|since| since.elapsed() < LEFT_ALONE)
        };
        if left_alone {
            return Self::answer(Status::Refused, Vec::new(), url);
        }
        // One page at a time per store: someone else may have asked the same meanwhile.
        let mut door = self.doors[store.id].lock().await;
        if let Some(answer) = kept(self) {
            return answer;
        }
        if !self.allowed() {
            return Self::answer(Status::Busy, Vec::new(), url);
        }
        if let Some(last) = *door
            && last.elapsed() < APART
        {
            tokio::time::sleep(APART - last.elapsed()).await;
        }
        let permit = self.together.acquire().await;
        let (status, items) = self.fetch(&url).await;
        drop(permit);
        *door = Some(Instant::now());
        drop(door);
        if status == Status::Refused {
            let mut refused = self.refused.lock().expect("the stores that said no");
            refused.insert(store.id, Instant::now());
        }
        let answer = Self::answer(status, items, url);
        // An error is not kept: the store may answer the next time.
        if status != Status::Error {
            let mut kept = self.kept.lock().expect("what is kept");
            if kept.len() >= MAX_KEPT {
                kept.retain(|_, answer| answer.read.elapsed() < KEPT);
                if kept.len() >= MAX_KEPT {
                    kept.clear();
                }
            }
            kept.insert(key, answer.clone());
        }
        answer
    }

    /// Asks for one page and reads it.
    async fn fetch(&self, url: &str) -> (Status, Vec<Listing>) {
        let request = self
            .client
            .get(url)
            .header("accept", "text/html,application/xhtml+xml;q=0.9,*/*;q=0.5")
            .header("accept-language", "fr-FR,fr;q=0.9");
        let Ok(mut response) = request.send().await else {
            return (Status::Error, Vec::new());
        };
        match response.status().as_u16() {
            200..=299 => {}
            401 | 403 | 429 | 451 | 503 => return (Status::Refused, Vec::new()),
            _ => return (Status::Error, Vec::new()),
        }
        let base = response.url().to_string();
        let mut bytes: Vec<u8> = Vec::new();
        loop {
            match response.chunk().await {
                Ok(Some(chunk)) if bytes.len() + chunk.len() <= MAX_BYTES => {
                    bytes.extend_from_slice(&chunk)
                }
                Ok(None) => break,
                // Too long, or cut short: not a page to read.
                _ => return (Status::Error, Vec::new()),
            }
        }
        // Reading a page takes a moment: off the threads that answer requests.
        let page = tokio::task::spawn_blocking(move || {
            extract::read(&String::from_utf8_lossy(&bytes), &base)
        })
        .await;
        match page {
            Ok(page) if page.blocked => (Status::Refused, Vec::new()),
            Ok(page) if page.items.is_empty() => (Status::Empty, Vec::new()),
            Ok(page) => (Status::Ok, page.items),
            Err(_) => (Status::Error, Vec::new()),
        }
    }

    /// What each store of `ids` lists for `query`, all asked together. Unknown stores
    /// are left out; twelve stores at most.
    pub async fn search(
        self: &Arc<Self>,
        query: &str,
        ids: &[&str],
    ) -> Vec<(&'static str, Arc<Answer>)> {
        let mut asked: Vec<&'static Store> = Vec::new();
        for id in ids {
            if let Some(store) = stores::find(id)
                && !asked.iter().any(|known| known.id == store.id)
                && asked.len() < 12
            {
                asked.push(store);
            }
        }
        let readings: Vec<_> = asked
            .iter()
            .map(|store| {
                let (this, store, query) = (self.clone(), *store, query.to_owned());
                (
                    store.id,
                    tokio::spawn(async move { this.read(store, &query).await }),
                )
            })
            .collect();
        let mut answers = Vec::new();
        for (id, reading) in readings {
            let answer = reading
                .await
                .unwrap_or_else(|_| Self::answer(Status::Error, Vec::new(), String::new()));
            answers.push((id, answer));
        }
        answers
    }
}

impl Default for Prices {
    fn default() -> Self {
        Prices::new()
    }
}

/// What the app receives:
/// `{"query":…,"stores":[{"id":…,"status":…,"age":…,"url":…,"items":[{"t":…,"p":…,"u":…}]}]}`.
/// `age` is how many seconds ago the page was read.
pub fn to_json(query: &str, answers: &[(&'static str, Arc<Answer>)]) -> Value {
    let stores: Vec<Value> = answers
        .iter()
        .map(|(id, answer)| {
            let items: Vec<Value> = answer
                .items
                .iter()
                .map(|item| json!({ "t": item.title, "p": item.price, "u": item.url }))
                .collect();
            json!({
                "id": id,
                "status": answer.status.name(),
                "age": answer.read.elapsed().as_secs(),
                "url": answer.url,
                "items": items,
            })
        })
        .collect();
    json!({ "query": normalize(query), "stores": stores })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keeps_requests_under_one_spelling() {
        assert_eq!(
            normalize("  iPhone 17\u{a0}PRO   Max "),
            "iphone 17 pro max"
        );
        assert_eq!(normalize(&"a".repeat(300)).len(), 120);
    }

    #[test]
    fn says_who_it_is() {
        assert!(AGENT.starts_with("PRIXIO/") && AGENT.contains("+https://"));
        assert!(!AGENT.contains("Mozilla"));
    }

    #[test]
    fn writes_what_the_app_reads() {
        let answer = Prices::answer(
            Status::Ok,
            vec![Listing {
                title: "iPhone 17".into(),
                price: 969.0,
                url: "https://shop.example/p".into(),
            }],
            "https://shop.example/s?q=iphone+17".into(),
        );
        let json = to_json(" iPhone  17 ", &[("ldlc", answer)]);
        assert_eq!(json["query"], "iphone 17");
        assert_eq!(json["stores"][0]["id"], "ldlc");
        assert_eq!(json["stores"][0]["status"], "ok");
        assert_eq!(json["stores"][0]["items"][0]["t"], "iPhone 17");
        assert_eq!(json["stores"][0]["items"][0]["p"], 969.0);
    }
}

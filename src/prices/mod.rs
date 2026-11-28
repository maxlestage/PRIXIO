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
//! - it asks only when someone searches: the first pages of a store's results for the
//!   request (three at most for the app, ten in a terminal) and the page of a product
//!   that was listed there, on the stores' own sites; it keeps each answer half an
//!   hour, asks a store for one page at a time, two seconds apart, and explores
//!   nothing on its own: it is not a crawler of the stores' catalogs;
//! - it follows each site's `robots.txt` ([`robots`]): a page the site keeps from
//!   automated readers is not asked for;
//! - a store that says no (403, 429, a "are you a robot?" page) is left alone for six
//!   hours: nothing here goes around a refusal.

pub mod extract;
pub mod robots;
pub mod stores;

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use serde_json::{Value, json};
use tokio::sync::Semaphore;

pub use extract::{Listing, Page, Product};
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
const PER_MINUTE: u32 = 90;
/// Pages of results read for one request in one store, at most.
pub const MAX_PAGES: usize = 10;
const MAX_KEPT: usize = 600;
const MAX_BYTES: usize = 4 * 1024 * 1024;
/// How long a site's `robots.txt` is kept (RFC 9309: a day at most).
const ROBOTS_KEPT: Duration = Duration::from_secs(24 * 60 * 60);
/// How long a site whose `robots.txt` could not be read is left alone.
const ROBOTS_RETRY: Duration = Duration::from_secs(30 * 60);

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
    /// The site's `robots.txt` keeps this page from automated readers.
    Excluded,
}

impl Status {
    pub fn name(self) -> &'static str {
        match self {
            Status::Ok => "ok",
            Status::Empty => "empty",
            Status::Refused => "refused",
            Status::Error => "error",
            Status::Busy => "busy",
            Status::Excluded => "excluded",
        }
    }
}

/// What a store answered to a request.
#[derive(Debug)]
pub struct Answer {
    pub status: Status,
    pub items: Vec<Listing>,
    /// The first page that was asked for.
    pub url: String,
    pub read: Instant,
    /// How many pages of results were read.
    pub pages: usize,
    /// The next page of results, when there is one.
    pub next: Option<String>,
}

/// What the page of a product said.
#[derive(Debug)]
pub struct ProductAnswer {
    pub status: Status,
    pub product: Option<Product>,
    pub url: String,
    pub read: Instant,
}

/// The reader of the stores: its client, what it keeps, and its manners.
pub struct Prices {
    client: reqwest::Client,
    kept: Mutex<HashMap<String, Arc<Answer>>>,
    products: Mutex<HashMap<String, Arc<ProductAnswer>>>,
    refused: Mutex<HashMap<&'static str, Instant>>,
    /// One at a time per store, and when the last page was asked.
    doors: HashMap<&'static str, tokio::sync::Mutex<Option<Instant>>>,
    together: Semaphore,
    minute: Mutex<(Instant, u32)>,
    /// The `robots.txt` of each site, and until when it is kept.
    robots: Mutex<HashMap<String, (Instant, Arc<robots::Rules>)>>,
}

/// A request as it is kept: lower case, one space between words, 120 characters.
pub fn normalize(query: &str) -> String {
    let words: Vec<String> = query.split_whitespace().map(str::to_lowercase).collect();
    words.join(" ").chars().take(120).collect()
}

/// The HTML of a page and the address it came from, or why it did not come.
type Fetched = Result<(String, String), Status>;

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
            products: Mutex::new(HashMap::new()),
            refused: Mutex::new(HashMap::new()),
            doors: STORES
                .iter()
                .map(|store| (store.id, tokio::sync::Mutex::new(None)))
                .collect(),
            together: Semaphore::new(4),
            minute: Mutex::new((Instant::now(), 0)),
            robots: Mutex::new(HashMap::new()),
        }
    }

    fn answer(status: Status, items: Vec<Listing>, url: String) -> Arc<Answer> {
        Arc::new(Answer {
            status,
            items,
            url,
            read: Instant::now(),
            pages: 0,
            next: None,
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

    fn left_alone(&self, store: &Store) -> bool {
        let refused = self.refused.lock().expect("the stores that said no");
        refused
            .get(store.id)
            .is_some_and(|since| since.elapsed() < LEFT_ALONE)
    }

    /// The rules of the site of `url`, read once a day.
    async fn rules(&self, url: &str) -> Arc<robots::Rules> {
        let Some((scheme, rest)) = url.split_once("://") else {
            return Arc::new(robots::Rules::closed());
        };
        let host = rest
            .split(['/', '?', '#'])
            .next()
            .unwrap_or("")
            .to_ascii_lowercase();
        let known = {
            let robots = self.robots.lock().expect("the robots.txt kept");
            robots
                .get(&host)
                .filter(|(until, _)| Instant::now() < *until)
                .map(|(_, rules)| rules.clone())
        };
        if let Some(rules) = known {
            return rules;
        }
        let response = self
            .client
            .get(format!("{scheme}://{host}/robots.txt"))
            .send()
            .await;
        let (rules, kept) = match response {
            Ok(response) if response.status().is_success() => match response.text().await {
                Ok(text) => (
                    robots::Rules::parse(&text.chars().take(512 * 1024).collect::<String>()),
                    ROBOTS_KEPT,
                ),
                Err(_) => (robots::Rules::closed(), ROBOTS_RETRY),
            },
            // No file: everything is allowed. An error of the site: nothing for now.
            Ok(response) if response.status().is_client_error() => {
                (robots::Rules::open(), ROBOTS_KEPT)
            }
            _ => (robots::Rules::closed(), ROBOTS_RETRY),
        };
        let rules = Arc::new(rules);
        let mut robots = self.robots.lock().expect("the robots.txt kept");
        if robots.len() >= MAX_KEPT {
            robots.clear();
        }
        robots.insert(host, (Instant::now() + kept, rules.clone()));
        rules
    }

    /// Asks `store` for one page, two seconds after the page asked of it before.
    async fn page_of(
        &self,
        store: &'static Store,
        url: &str,
        door: &mut Option<Instant>,
    ) -> Fetched {
        if !self.rules(url).await.allows(&robots::path_of(url)) {
            return Err(Status::Excluded);
        }
        if !self.allowed() {
            return Err(Status::Busy);
        }
        if let Some(last) = *door
            && last.elapsed() < APART
        {
            tokio::time::sleep(APART - last.elapsed()).await;
        }
        let permit = self.together.acquire().await;
        let page = self.fetch(url).await;
        drop(permit);
        *door = Some(Instant::now());
        if page == Err(Status::Refused) {
            let mut refused = self.refused.lock().expect("the stores that said no");
            refused.insert(store.id, Instant::now());
        }
        page
    }

    /// What `store` lists for `query`, on its first `pages` pages of results: kept for
    /// half an hour, asked for otherwise.
    pub async fn read(&self, store: &'static Store, query: &str, pages: usize) -> Arc<Answer> {
        let query = normalize(query);
        let pages = pages.clamp(1, MAX_PAGES);
        let Some(first) = store.search_url(&query) else {
            return Self::answer(Status::Empty, Vec::new(), String::new());
        };
        let key = format!("{}|{query}", store.id);
        let kept = |this: &Prices| {
            let kept = this.kept.lock().expect("what is kept");
            kept.get(&key)
                .filter(|answer| answer.read.elapsed() < KEPT)
                .cloned()
        };
        let enough = |answer: &Arc<Answer>| {
            answer.status != Status::Ok || answer.pages >= pages || answer.next.is_none()
        };
        if let Some(answer) = kept(self).filter(enough) {
            return answer;
        }
        if self.left_alone(store) {
            return Self::answer(Status::Refused, Vec::new(), first);
        }
        // One page at a time per store: someone else may have asked the same meanwhile.
        let mut door = self.doors[store.id].lock().await;
        let before = kept(self);
        if let Some(answer) = before.clone().filter(enough) {
            return answer;
        }
        // The pages read before are kept: the reading goes on from the next one.
        let (mut status, mut items, mut read, mut next) = match &before {
            Some(answer) => (
                answer.status,
                answer.items.clone(),
                answer.pages,
                answer.next.clone(),
            ),
            None => (Status::Empty, Vec::new(), 0, Some(first.clone())),
        };
        while read < pages && items.len() < 400 {
            let Some(url) = next.take() else { break };
            let page = match self.page_of(store, &url, &mut door).await {
                // Reading a page takes a moment: off the threads that answer requests.
                Ok((html, base)) => {
                    tokio::task::spawn_blocking(move || extract::read(&html, &base))
                        .await
                        .map_err(|_| Status::Error)
                }
                Err(status) => Err(status),
            };
            let page = match page {
                Ok(page) if page.blocked => Err(Status::Refused),
                other => other,
            };
            match page {
                Ok(page) => {
                    read += 1;
                    let known = items.len();
                    for item in page.items {
                        let same = |other: &Listing| {
                            other.title == item.title && other.price == item.price
                        };
                        if !items.iter().any(same) {
                            items.push(item);
                        }
                    }
                    status = if items.is_empty() {
                        Status::Empty
                    } else {
                        Status::Ok
                    };
                    // A page that brings nothing new is the end of the list.
                    next = page.next.filter(|_| items.len() > known);
                }
                // The first page says how the store answered; a later one ends the list.
                Err(why) => {
                    if read == 0 {
                        status = why;
                    }
                    break;
                }
            }
        }
        drop(door);
        let answer = Arc::new(Answer {
            status,
            items,
            url: first,
            read: before
                .as_ref()
                .map_or_else(Instant::now, |answer| answer.read),
            pages: read,
            next,
        });
        // An error is not kept: the store may answer the next time.
        if !matches!(status, Status::Error | Status::Busy) {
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

    /// What the page of a product says: its price, whether it is in stock, its
    /// delivery. Only for a page of one of the stores; kept for half an hour.
    pub async fn product(&self, url: &str) -> Arc<ProductAnswer> {
        let answer = |status: Status, product: Option<Product>| {
            Arc::new(ProductAnswer {
                status,
                product,
                url: url.to_owned(),
                read: Instant::now(),
            })
        };
        let Some(store) = stores::of_page(url).filter(|_| url.len() <= 600) else {
            return answer(Status::Error, None);
        };
        let kept = |this: &Prices| {
            let products = this.products.lock().expect("the products kept");
            products
                .get(url)
                .filter(|answer| answer.read.elapsed() < KEPT)
                .cloned()
        };
        if let Some(known) = kept(self) {
            return known;
        }
        if self.left_alone(store) {
            return answer(Status::Refused, None);
        }
        let mut door = self.doors[store.id].lock().await;
        if let Some(known) = kept(self) {
            return known;
        }
        let page = self.page_of(store, url, &mut door).await;
        drop(door);
        let read = match page {
            Ok((html, _)) => {
                match tokio::task::spawn_blocking(move || extract::product(&html)).await {
                    Ok(Some(product)) => answer(Status::Ok, Some(product)),
                    Ok(None) => answer(Status::Empty, None),
                    Err(_) => answer(Status::Error, None),
                }
            }
            Err(status) => answer(status, None),
        };
        if !matches!(read.status, Status::Error | Status::Busy) {
            let mut products = self.products.lock().expect("the products kept");
            if products.len() >= MAX_KEPT {
                products.clear();
            }
            products.insert(url.to_owned(), read.clone());
        }
        read
    }

    /// Asks for one page.
    async fn fetch(&self, url: &str) -> Fetched {
        let request = self
            .client
            .get(url)
            .header("accept", "text/html,application/xhtml+xml;q=0.9,*/*;q=0.5")
            .header("accept-language", "fr-FR,fr;q=0.9");
        let mut response = request.send().await.map_err(|_| Status::Error)?;
        match response.status().as_u16() {
            200..=299 => {}
            401 | 403 | 429 | 451 | 503 => return Err(Status::Refused),
            _ => return Err(Status::Error),
        }
        let base = response.url().to_string();
        let mut bytes: Vec<u8> = Vec::new();
        loop {
            match response.chunk().await {
                Ok(Some(chunk)) if bytes.len() + chunk.len() <= MAX_BYTES => {
                    bytes.extend_from_slice(&chunk);
                }
                Ok(None) => break,
                // Too long, or cut short: not a page to read.
                _ => return Err(Status::Error),
            }
        }
        Ok((String::from_utf8_lossy(&bytes).into_owned(), base))
    }

    /// What each store of `ids` lists for `query`, all asked together. Unknown stores
    /// are left out; twelve stores at most.
    pub async fn search(
        self: &Arc<Self>,
        query: &str,
        ids: &[&str],
        pages: usize,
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
                let reading = tokio::spawn(async move { this.read(store, &query, pages).await });
                (store.id, reading)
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

/// What the app receives: `{"query":…,"stores":[{"id":…,"status":…,"age":…,"url":…,
/// "pages":…,"more":…,"items":[{"t":…,"p":…,"u":…}]}]}`. `age` is how many seconds ago
/// the store was read, `more` whether its list goes on after the pages read.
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
                "pages": answer.pages,
                "more": answer.next.is_some(),
                "items": items,
            })
        })
        .collect();
    json!({ "query": normalize(query), "stores": stores })
}

/// `{"status":…,"age":…,"url":…,"product":{"title":…,"price":…,"available":…,"shipping":…,…}}`.
pub fn product_json(answer: &ProductAnswer) -> Value {
    let product = answer.product.as_ref().map(|product| {
        json!({
            "title": product.title,
            "price": product.price,
            "available": product.available,
            "shipping": product.shipping,
            "seller": product.seller,
            "brand": product.brand,
            "code": product.code,
            "rating": product.rating,
            "reviews": product.reviews,
        })
    });
    json!({
        "status": answer.status.name(),
        "age": answer.read.elapsed().as_secs(),
        "url": answer.url,
        "product": product,
    })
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
        assert_eq!(json["stores"][0]["more"], false);
        assert_eq!(json["stores"][0]["items"][0]["t"], "iPhone 17");
        assert_eq!(json["stores"][0]["items"][0]["p"], 969.0);

        let product = ProductAnswer {
            status: Status::Ok,
            product: Some(Product {
                title: "iPhone 17".into(),
                price: 969.0,
                available: Some(true),
                shipping: Some(0.0),
                ..Product::default()
            }),
            url: "https://shop.example/p".into(),
            read: Instant::now(),
        };
        let json = product_json(&product);
        assert_eq!(json["status"], "ok");
        assert_eq!(json["product"]["price"], 969.0);
        assert_eq!(json["product"]["available"], true);
        assert_eq!(json["product"]["shipping"], 0.0);
        assert_eq!(json["product"]["rating"], Value::Null);
    }
}

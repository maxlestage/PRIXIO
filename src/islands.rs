//! The interactive parts of the home page. The server renders them to HTML; the
//! browser bundle makes them react. Their props are the language code of the page.

use paquets::active::{IslandFn, transition_group};
use paquets::prelude::*;

use crate::data::{
    ALERT_DROP, ALERT_MAX, ALERT_MIN, ALERT_PRICE, ALERT_TARGET, BASKET, History, Store, Verdict,
    basket_at_a, basket_orders, basket_total, sorted_stores,
};
use crate::i18n::{Lang, price, price_short};
use crate::icons::{icon, mark};

/// Every island, by name: placed in the pages with `island(name, lang, f)` and
/// registered in the browser with `paquets::hydrate`.
pub const ISLANDS: [(&str, IslandFn); 6] = [
    ("fx", fx),
    ("total", total),
    ("history", history),
    ("alert", alert),
    ("basket", basket),
    ("assistant", assistant),
];

fn lang_of(props: &str) -> Lang {
    Lang::parse(props).unwrap_or(Lang::DEFAULT)
}

/// A segmented control: one button per label, a thumb sliding under the chosen one.
fn segmented(label: &'static str, labels: &[&'static str], chosen: State<usize>) -> Element {
    let count = labels.len();
    div()
        .class("seg")
        .attr("role", "group")
        .attr("aria-label", label)
        .style(format!("--n:{count}"))
        .child(
            span()
                .class("seg__thumb")
                .attr("aria-hidden", "true")
                .style_dyn("--i", move || chosen.get().to_string()),
        )
        .children(labels.iter().enumerate().map(|(i, text)| {
            button()
                .class("seg__btn")
                .attr("type", "button")
                .class_if("is-on", move || chosen.get() == i)
                .attr_dyn("aria-pressed", move || (chosen.get() == i).to_string())
                .on_click(move |_| chosen.set(i))
                .text(*text)
        }))
}

/// Nothing to see: an island on every page, so that every page loads the browser
/// bundle, which also runs the animations.
pub fn fx(_props: &str) -> Node {
    span().class("fx").attr("hidden", "").into()
}

// ----- Total price --------------------------------------------------------------------

/// Three stores, sorted by listed price or by total price: the rows slide to their new
/// rank, and the winner changes.
pub fn total(props: &str) -> Node {
    let lang = lang_of(props);
    let ui = lang.ui();
    let sort = use_state(0usize);
    let by_total = move || sort.get() == 1;
    let row = move |store: &Store| {
        let store = *store;
        let rank = move || {
            sorted_stores(by_total())
                .iter()
                .position(|s| s.letter == store.letter)
                .unwrap_or(0)
        };
        li().class("total__row")
            .class_if("is-best", move || rank() == 0)
            .child(
                span()
                    .class("total__rank")
                    .text_dyn(move || (rank() + 1).to_string()),
            )
            .child(
                span()
                    .class("total__store")
                    .child(strong().text(format!("{} {}", ui.store, store.letter)))
                    .child(span().class("total__badge").text(ui.cheapest)),
            )
            .child(
                span()
                    .class("total__cell total__cell--product")
                    .child(small().text(ui.product))
                    .child(b().text(price_short(lang, store.product))),
            )
            .child(
                span()
                    .class("total__cell total__cell--shipping")
                    .child(small().text(ui.shipping))
                    .child(b().text(if store.shipping == 0 {
                        ui.free.to_owned()
                    } else {
                        format!("+ {}", price_short(lang, store.shipping))
                    })),
            )
            .child(
                span()
                    .class("total__cell total__cell--total")
                    .child(small().text(ui.total))
                    .child(b().text(price_short(lang, store.total()))),
            )
            .into()
    };
    div()
        .class("total")
        .class_if("is-total", by_total)
        .child(segmented(
            ui.sort_label,
            &[ui.sort_price, ui.sort_total],
            sort,
        ))
        .child(ol().class("total__rows").child(transition_group(
            "flip",
            keyed(move || sorted_stores(by_total()), |s| s.letter, row),
        )))
        .child(
            p().class("total__hint")
                .attr("aria-live", "polite")
                .text_dyn(move || {
                    if by_total() {
                        ui.hint_total
                    } else {
                        ui.hint_price
                    }
                    .to_owned()
                }),
        )
        .into()
}

// ----- Price history ------------------------------------------------------------------

/// The price of the headphones over 7 days to 1 year: the line is drawn again for each
/// period, with its lowest, highest and average prices and what they say of today's.
pub fn history(props: &str) -> Node {
    let lang = lang_of(props);
    let ui = lang.ui();
    let period = use_state(1usize);
    let data = memo(move || History::of(period.get()));
    let stat = move |label: &'static str, class: &'static str, value: fn(&History) -> u32| {
        div()
            .class("hist__stat")
            .class(class)
            .child(el("dt").text(label))
            .child(el("dd").text_dyn(move || data.with(|h| price(lang, value(h)))))
    };
    div()
        .class("hist")
        .child(segmented(ui.period_label, &ui.periods, period))
        .child(
            // Rebuilt for each period, so that the line is drawn again.
            div()
                .class("hist__chart")
                .attr("role", "img")
                .attr("aria-label", ui.chart_label)
                .children_dyn(move || {
                    data.with(|h| {
                        vec![
                            svg()
                                .class("hist__svg")
                                .attr("viewBox", "0 0 320 140")
                                .attr("preserveAspectRatio", "none")
                                .attr("aria-hidden", "true")
                                .attr("focusable", "false")
                                .child(path().class("hist__area").attr("d", h.area.clone()))
                                .child(path().class("hist__line").attr("d", h.line.clone()))
                                .into(),
                            span()
                                .class("hist__dot")
                                .attr("aria-hidden", "true")
                                .style(format!("top:{}.{}%", h.last_y / 10, h.last_y % 10))
                                .into(),
                        ]
                    })
                }),
        )
        .child(
            p().class("hist__verdict")
                .attr("aria-live", "polite")
                .attr_dyn("data-verdict", move || {
                    match data.with(History::verdict) {
                        Verdict::Good => "good",
                        Verdict::Average => "mid",
                        Verdict::High => "high",
                    }
                    .to_owned()
                })
                .child(span().class("hist__led").attr("aria-hidden", "true"))
                .child(span().text_dyn(move || {
                    match data.with(History::verdict) {
                        Verdict::Good => ui.verdict_good,
                        Verdict::Average => ui.verdict_mid,
                        Verdict::High => ui.verdict_high,
                    }
                    .to_owned()
                })),
        )
        .child(
            el("dl")
                .class("hist__stats")
                .child(stat(ui.current, "hist__stat--current", |h| h.current))
                .child(stat(ui.lowest, "hist__stat--low", |h| h.lowest))
                .child(stat(ui.highest, "hist__stat--high", |h| h.highest))
                .child(stat(ui.average, "hist__stat--avg", |h| h.average)),
        )
        .into()
}

// ----- Alerts -------------------------------------------------------------------------

/// Calls `step` with the progress (0 to 1) of an animation of `ms` milliseconds, on every
/// frame. Browser only: nothing moves on the server.
#[cfg(target_arch = "wasm32")]
fn tween(ms: f64, step: impl Fn(f64) + 'static) {
    let start = std::cell::Cell::new(None::<f64>);
    crate::client::request_frame(move |now| {
        let from = start.get().unwrap_or(now);
        start.set(Some(from));
        let progress = ((now - from) / ms).clamp(0.0, 1.0);
        step(progress);
        progress < 1.0
    });
}

#[cfg(not(target_arch = "wasm32"))]
fn tween(_ms: f64, _step: impl Fn(f64) + 'static) {}

/// A price alert: choose a target, simulate a price drop, and the notification comes
/// when the price reaches the target.
pub fn alert(props: &str) -> Node {
    let lang = lang_of(props);
    let ui = lang.ui();
    let target = use_state(ALERT_TARGET);
    let current = use_state(ALERT_PRICE);
    // 0: watching, 1: the price is dropping, 2: dropped.
    let phase = use_state(0u8);
    let reached = move || phase.get() == 2 && current.get() <= target.get();
    let missed = move || phase.get() == 2 && current.get() > target.get();
    let position = |cents: u32| {
        let cents = cents.clamp(ALERT_MIN, ALERT_MAX);
        format!("{}%", (cents - ALERT_MIN) * 100 / (ALERT_MAX - ALERT_MIN))
    };
    let run = move |_| match phase.get() {
        0 => {
            phase.set(1);
            tween(2_400.0, move |t| {
                if !current.is_alive() {
                    return;
                }
                // Fast at first, slower when it gets close.
                let eased = 1.0 - (1.0 - t).powi(3);
                let drop = f64::from(ALERT_PRICE - ALERT_DROP) * eased;
                current.set(ALERT_PRICE - drop.round() as u32);
                if t >= 1.0 {
                    current.set(ALERT_DROP);
                    phase.set(2);
                }
            });
        }
        2 => {
            current.set(ALERT_PRICE);
            phase.set(0);
        }
        _ => {}
    };
    div()
        .class("alert")
        .class_if("is-dropping", move || phase.get() == 1)
        .class_if("is-reached", reached)
        .child(
            div()
                .class("alert__card")
                .child(
                    div()
                        .class("alert__top")
                        .child(span().class("alert__bell").child(icon("bell")))
                        .child(
                            div()
                                .class("alert__name")
                                .child(strong().text(ui.alert_product))
                                .child(span().attr("aria-live", "polite").text_dyn(move || {
                                    if missed() {
                                        ui.not_yet.replace("{}", &price(lang, current.get()))
                                    } else if phase.get() == 1 {
                                        ui.dropping.to_owned()
                                    } else {
                                        ui.watching.to_owned()
                                    }
                                })),
                        ),
                )
                .child(
                    div()
                        .class("alert__prices")
                        .child(
                            div().child(small().text(ui.current_price)).child(
                                b().class("alert__price")
                                    .text_dyn(move || price(lang, current.get())),
                            ),
                        )
                        .child(
                            div().child(small().text(ui.target)).child(
                                b().class("alert__goal")
                                    .text_dyn(move || price_short(lang, target.get())),
                            ),
                        ),
                )
                .child(
                    div()
                        .class("alert__gauge")
                        .attr("aria-hidden", "true")
                        .child(
                            span()
                                .class("alert__zone")
                                .style_dyn("width", move || position(target.get())),
                        )
                        .child(
                            span()
                                .class("alert__flag")
                                .style_dyn("left", move || position(target.get())),
                        )
                        .child(
                            span()
                                .class("alert__now")
                                .style_dyn("left", move || position(current.get())),
                        ),
                )
                .child(
                    label()
                        .class("alert__slider")
                        .child(span().text(ui.target))
                        .child(
                            input()
                                .attr("type", "range")
                                .attr("min", (ALERT_MIN / 100).to_string())
                                .attr("max", (ALERT_MAX / 100).to_string())
                                .attr("step", "5")
                                .attr("value", (ALERT_TARGET / 100).to_string())
                                .on_input(move |e| {
                                    if let Ok(euros) = e.value().parse::<u32>() {
                                        target.set(euros * 100);
                                    }
                                }),
                        ),
                )
                .child(
                    button()
                        .class("btn btn--primary alert__run")
                        .attr("type", "button")
                        .bool_attr("disabled", move || phase.get() == 1)
                        .on_click(run)
                        .child(icon("down"))
                        .child(span().text_dyn(move || {
                            if phase.get() == 2 {
                                ui.reset
                            } else {
                                ui.simulate
                            }
                            .to_owned()
                        })),
                ),
        )
        .child(
            div()
                .class("notif")
                .class_if("is-shown", reached)
                .attr("role", "status")
                .child(
                    div()
                        .class("notif__head")
                        .child(mark())
                        .child(strong().text("PRIXIO"))
                        .child(span().text(ui.now)),
                )
                .child(
                    p().text_dyn(move || ui.notification.replace("{}", &price(lang, ALERT_DROP))),
                )
                .child(small().text(ui.notification_tag)),
        )
        .into()
}

// ----- Basket -------------------------------------------------------------------------

/// Four products, two sellers, three ways to buy: everything at A, everything at B, or
/// each product at its cheapest seller.
pub fn basket(props: &str) -> Node {
    let lang = lang_of(props);
    let ui = lang.ui();
    let mode = use_state(0usize);
    let rows = (0..BASKET.len()).map(|row| {
        let (at_a, at_b) = BASKET[row];
        tr().child(th().attr("scope", "row").text(ui.basket_items[row]))
            .child(
                td().class("basket__cell")
                    .class_if("is-picked", move || basket_at_a(mode.get(), row))
                    .text(price_short(lang, at_a)),
            )
            .child(
                td().class("basket__cell")
                    .class_if("is-picked", move || !basket_at_a(mode.get(), row))
                    .text(price_short(lang, at_b)),
            )
    });
    let sum = |label: &'static str, class: &'static str, value: Node| {
        div()
            .class("basket__sum")
            .class(class)
            .child(small().text(label))
            .child(b().child(value))
    };
    div()
        .class("basket")
        .child(segmented(ui.basket_label, &ui.basket_modes, mode))
        .child(
            table()
                .class("basket__table")
                .child(
                    thead().child(
                        tr().child(th().attr("scope", "col").text(ui.item))
                            .child(th().attr("scope", "col").text(ui.vendor_a))
                            .child(th().attr("scope", "col").text(ui.vendor_b)),
                    ),
                )
                .child(tbody().children(rows)),
        )
        .child(
            div()
                .class("basket__sums")
                .attr("aria-live", "polite")
                .child(sum(
                    ui.total,
                    "basket__sum--total",
                    text_dyn(move || price_short(lang, basket_total(mode.get()))),
                ))
                .child(sum(
                    ui.orders,
                    "basket__sum--orders",
                    text_dyn(move || basket_orders(mode.get()).to_string()),
                ))
                .child(sum(
                    ui.saving,
                    "basket__sum--saving",
                    text_dyn(move || price_short(lang, basket_total(0) - basket_total(mode.get()))),
                )),
        )
        .child(
            p().class("basket__hint")
                .text_dyn(move || ui.basket_hints[mode.get().min(2)].to_owned()),
        )
        .into()
}

// ----- Assistant ----------------------------------------------------------------------

/// Ten example requests: touching one sends it in the conversation, and the assistant
/// lists what it would look at.
pub fn assistant(props: &str) -> Node {
    let lang = lang_of(props);
    let ui = lang.ui();
    let chosen = use_state(0usize);
    div()
        .class("ai")
        .child(div().class("ai__chat").children_dyn(move || {
            let prompt = ui.prompts[chosen.get().min(ui.prompts.len() - 1)];
            vec![
                p().class("ai__bubble ai__bubble--me").text(prompt).into(),
                div()
                    .class("ai__bubble ai__bubble--bot")
                    .child(
                        span()
                            .class("ai__typing")
                            .attr("aria-hidden", "true")
                            .children([i(), i(), i()]),
                    )
                    .child(
                        div()
                            .class("ai__answer")
                            .child(
                                p().class("ai__title")
                                    .child(icon("spark"))
                                    .child(span().text(ui.analysing)),
                            )
                            .child(ul().class("ai__criteria").children(
                                ui.criteria.iter().enumerate().map(|(n, criterion)| {
                                    li().style(format!("--i:{n}"))
                                        .child(icon("check"))
                                        .child(span().text(*criterion))
                                }),
                            )),
                    )
                    .into(),
            ]
        }))
        .child(
            div()
                .class("ai__prompts")
                .attr("role", "group")
                .attr("aria-label", ui.assistant_label)
                .children(ui.prompts.iter().enumerate().map(|(n, prompt)| {
                    button()
                        .class("chip chip--button")
                        .attr("type", "button")
                        .class_if("is-on", move || chosen.get() == n)
                        .attr_dyn("aria-pressed", move || (chosen.get() == n).to_string())
                        .on_click(move |_| chosen.set(n))
                        .text(*prompt)
                })),
        )
        .child(p().class("note").text(ui.assistant_note))
        .into()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_island_renders_in_every_language() {
        for lang in Lang::ALL {
            for (name, island) in ISLANDS {
                let html = island(lang.code()).render();
                assert!(
                    name == "fx" || html.len() > 200,
                    "{name} in {}",
                    lang.code()
                );
                assert!(!html.contains("{}"), "{name}: a placeholder is left");
            }
        }
    }

    #[test]
    fn the_total_island_starts_sorted_by_listed_price() {
        let html = total("fr").render();
        let c = html.find("Magasin C").unwrap();
        let a = html.find("Magasin A").unwrap();
        let b = html.find("Magasin B").unwrap();
        assert!(c < a && a < b);
    }
}

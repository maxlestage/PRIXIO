//! The motion of the page that needs the browser: what appears when it scrolls into
//! view, the numbers that count, the reading progress, the header, the menu, the cards
//! tilted by the pointer and the button that installs the site.

use std::cell::{Cell, RefCell};
use std::rc::Rc;

use wasm_bindgen::JsCast;
use wasm_bindgen::prelude::*;

use super::{
    all, document, later, matches, observe, on, on_passive, reduced_motion, request_frame, window,
};
use crate::routes::NAV;

pub fn init() {
    let Some(root) = document().document_element() else {
        return;
    };
    // From here on, the stylesheet may hide what waits for the scroll.
    let _ = root.class_list().add_1("motion");
    reveals();
    live_sections();
    counters();
    scrolling(&root);
    active_link();
    menu();
    install();
    if matches("(hover: hover) and (pointer: fine)") && !reduced_motion() {
        tilt();
        magnetic();
    }
}

/// `[data-reveal]` elements get `is-in` when they scroll into view, once.
fn reveals() {
    let elements = all("[data-reveal]");
    if reduced_motion() {
        for element in &elements {
            let _ = element.class_list().add_1("is-in");
        }
        return;
    }
    // What is already above the viewport (a page opened on an anchor) is simply there.
    for element in &elements {
        if element.get_bounding_client_rect().bottom() < 0.0 {
            let _ = element.class_list().add_1("is-in");
        }
    }
    observe(
        &elements,
        "0px 0px -7% 0px",
        0.08,
        |element, visible, observer| {
            if visible {
                let _ = element.class_list().add_1("is-in");
                observer.unobserve(element);
            }
        },
    );
}

/// `[data-live]` sections have `is-live` while they are near the viewport: their loops
/// are paused the rest of the time.
fn live_sections() {
    observe(
        &all("[data-live]"),
        "120px 0px 120px 0px",
        0.0,
        |element, visible, _| {
            let _ = element.class_list().toggle_with_force("is-live", visible);
        },
    );
}

/// `[data-count]` numbers count from zero when they scroll into view.
fn counters() {
    let elements = all("[data-count]");
    if reduced_motion() {
        return;
    }
    observe(
        &elements,
        "0px 0px -10% 0px",
        0.6,
        |element, visible, observer| {
            if !visible {
                return;
            }
            observer.unobserve(element);
            let attribute = |name: &str| element.get_attribute(name).unwrap_or_default();
            let Ok(target) = attribute("data-count").parse::<f64>() else {
                return;
            };
            let (prefix, suffix) = (attribute("data-prefix"), attribute("data-suffix"));
            let element = element.clone();
            let _ = element.class_list().add_1("is-counting");
            let start = Cell::new(None::<f64>);
            request_frame(move |now| {
                let from = start.get().unwrap_or(now);
                start.set(Some(from));
                let progress = ((now - from) / 1_400.0).clamp(0.0, 1.0);
                let eased = 1.0 - (1.0 - progress).powi(4);
                let value = (target * eased).round();
                element.set_text_content(Some(&format!("{prefix}{value}{suffix}")));
                if progress >= 1.0 {
                    let _ = element.class_list().remove_1("is-counting");
                }
                progress < 1.0
            });
        },
    );
}

/// The reading progress, the parallax of the hero and the header, which hides when the
/// page scrolls down and comes back when it scrolls up.
fn scrolling(root: &web_sys::Element) {
    let root: web_sys::HtmlElement = root.clone().unchecked_into();
    let header = document().query_selector(".nav").ok().flatten();
    let last = Cell::new(0.0_f64);
    let update = Rc::new(move || {
        let window = window();
        let y = window.scroll_y().unwrap_or(0.0);
        let height = window
            .inner_height()
            .ok()
            .and_then(|h| h.as_f64())
            .unwrap_or(1.0)
            .max(1.0);
        let page = f64::from(root.scroll_height()) - height;
        let style = root.style();
        let progress = if page > 0.0 {
            (y / page).clamp(0.0, 1.0)
        } else {
            0.0
        };
        let _ = style.set_property("--progress", &format!("{progress:.4}"));
        let _ = style.set_property("--scroll", &format!("{:.3}", (y / height).clamp(0.0, 1.5)));
        if let Some(header) = &header {
            let classes = header.class_list();
            let _ = classes.toggle_with_force("is-scrolled", y > 24.0);
            let delta = y - last.get();
            if delta.abs() > 6.0 {
                let _ = classes.toggle_with_force("is-hidden", delta > 0.0 && y > 520.0);
                last.set(y);
            }
        }
    });
    update();
    // At most one update per frame.
    let waiting = Rc::new(Cell::new(false));
    let on_scroll = {
        let update = update.clone();
        move |_: web_sys::Event| {
            if waiting.replace(true) {
                return;
            }
            let (update, waiting) = (update.clone(), waiting.clone());
            request_frame(move |_| {
                update();
                waiting.set(false);
                false
            });
        }
    };
    on_passive(&window(), "scroll", on_scroll.clone());
    on_passive(&window(), "resize", on_scroll);
}

/// The link of the section being read is highlighted in the header.
fn active_link() {
    let sections: Vec<web_sys::HtmlElement> = NAV
        .iter()
        .filter_map(|id| document().get_element_by_id(id)?.dyn_into().ok())
        .collect();
    observe(
        &sections,
        "-45% 0px -50% 0px",
        0.0,
        |section, visible, _| {
            if !visible {
                return;
            }
            let anchor = format!("#{}", section.id());
            for link in all(".nav__links a") {
                let current = link
                    .get_attribute("href")
                    .is_some_and(|href| href.ends_with(&anchor));
                let _ = link.class_list().toggle_with_force("is-active", current);
            }
        },
    );
}

/// The menu is a popover, opened and closed by the browser: its links close it too,
/// since they lead to a section of the page behind it.
fn menu() {
    for link in all("#menu [data-close]") {
        on(&link, "click", |_: web_sys::Event| {
            if let Some(menu) = document()
                .get_element_by_id("menu")
                .and_then(|menu| menu.dyn_into::<web_sys::HtmlElement>().ok())
            {
                let _ = menu.hide_popover();
            }
        });
    }
}

/// Where the browser offers to install the site (`beforeinstallprompt`), the install
/// buttons appear and ask for it.
fn install() {
    let prompt: Rc<RefCell<Option<JsValue>>> = Rc::default();
    let buttons = all("[data-install]");
    {
        let (prompt, buttons) = (prompt.clone(), buttons.clone());
        on(
            &window(),
            "beforeinstallprompt",
            move |event: web_sys::Event| {
                event.prevent_default();
                *prompt.borrow_mut() = Some(event.into());
                for button in &buttons {
                    button.set_hidden(false);
                }
            },
        );
    }
    {
        let buttons = buttons.clone();
        on(&window(), "appinstalled", move |_: web_sys::Event| {
            for button in &buttons {
                button.set_hidden(true);
            }
        });
    }
    for button in &buttons {
        let prompt = prompt.clone();
        on(button, "click", move |_: web_sys::Event| {
            let Some(event) = prompt.borrow_mut().take() else {
                return;
            };
            if let Ok(ask) = js_sys::Reflect::get(&event, &"prompt".into())
                && let Some(ask) = ask.dyn_ref::<js_sys::Function>()
            {
                let _ = ask.call0(&event);
            }
        });
    }
}

/// `[data-tilt]` cards lean towards the pointer.
fn tilt() {
    for card in all("[data-tilt]") {
        let target = card.clone();
        on_passive(&card, "pointermove", move |event: web_sys::PointerEvent| {
            let rect = target.get_bounding_client_rect();
            if rect.width() <= 0.0 || rect.height() <= 0.0 {
                return;
            }
            let x = (f64::from(event.client_x()) - rect.left()) / rect.width() - 0.5;
            let y = (f64::from(event.client_y()) - rect.top()) / rect.height() - 0.5;
            let style = target.style();
            let _ = style.set_property("--rx", &format!("{:.2}deg", -y * 9.0));
            let _ = style.set_property("--ry", &format!("{:.2}deg", x * 11.0));
        });
        let target = card.clone();
        on_passive(&card, "pointerleave", move |_: web_sys::PointerEvent| {
            let style = target.style();
            let _ = style.remove_property("--rx");
            let _ = style.remove_property("--ry");
        });
    }
}

/// `[data-magnetic]` buttons are attracted by the pointer.
fn magnetic() {
    for button in all("[data-magnetic]") {
        let target = button.clone();
        on_passive(
            &button,
            "pointermove",
            move |event: web_sys::PointerEvent| {
                let rect = target.get_bounding_client_rect();
                let x = f64::from(event.client_x()) - rect.left() - rect.width() / 2.0;
                let y = f64::from(event.client_y()) - rect.top() - rect.height() / 2.0;
                let _ = target
                    .style()
                    .set_property("translate", &format!("{:.1}px {:.1}px", x * 0.22, y * 0.3));
            },
        );
        let target = button.clone();
        on_passive(&button, "pointerleave", move |_: web_sys::PointerEvent| {
            let target = target.clone();
            // After the pointer has gone, not during its last move.
            later(0, move || {
                let _ = target.style().remove_property("translate");
            });
        });
    }
}

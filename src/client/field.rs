//! The background of the hero, drawn on a 2D canvas: prices drifting like a
//! constellation, linked when they come close, pushed away by the finger or the
//! pointer.

use std::cell::{Cell, RefCell};
use std::rc::Rc;

use wasm_bindgen::JsCast;

use super::{document, on_passive, reduced_motion, request_frame, window};

/// What drifts: dots, and a few signs of the trade.
const SIGNS: [&str; 4] = ["€", "%", "−", "€"];
const COLOURS: [&str; 3] = ["79, 124, 255", "139, 92, 246", "46, 230, 166"];
/// Two particles closer than this are linked, in CSS pixels.
const LINK: f64 = 118.0;

struct Particle {
    x: f64,
    y: f64,
    vx: f64,
    vy: f64,
    radius: f64,
    colour: usize,
    /// An index in [`SIGNS`], for the few that are not dots.
    sign: Option<usize>,
    phase: f64,
}

struct Field {
    canvas: web_sys::HtmlCanvasElement,
    context: web_sys::CanvasRenderingContext2d,
    width: f64,
    height: f64,
    particles: Vec<Particle>,
}

impl Field {
    /// Sizes the canvas to its box and to the screen's density, and spreads the
    /// particles in it.
    fn resize(&mut self) {
        let rect = self.canvas.get_bounding_client_rect();
        let ratio = window().device_pixel_ratio().clamp(1.0, 2.0);
        self.width = rect.width().max(1.0);
        self.height = rect.height().max(1.0);
        self.canvas.set_width((self.width * ratio) as u32);
        self.canvas.set_height((self.height * ratio) as u32);
        let _ = self.context.set_transform(ratio, 0.0, 0.0, ratio, 0.0, 0.0);
        let count = ((self.width * self.height) / 16_000.0).clamp(22.0, 70.0) as usize;
        let random = js_sys::Math::random;
        self.particles = (0..count)
            .map(|n| Particle {
                x: random() * self.width,
                y: random() * self.height,
                vx: (random() - 0.5) * 0.36,
                vy: (random() - 0.5) * 0.36,
                radius: 1.2 + random() * 2.2,
                colour: n % COLOURS.len(),
                sign: (n % 6 == 0).then_some(n / 6 % SIGNS.len()),
                phase: random() * std::f64::consts::TAU,
            })
            .collect();
    }

    /// Moves the particles by one frame; `pointer` pushes the close ones away.
    fn step(&mut self, pointer: Option<(f64, f64)>) {
        let (width, height) = (self.width, self.height);
        for p in &mut self.particles {
            if let Some((px, py)) = pointer {
                let (dx, dy) = (p.x - px, p.y - py);
                let distance = (dx * dx + dy * dy).sqrt().max(1.0);
                if distance < 130.0 {
                    let push = (130.0 - distance) / 130.0 * 0.5;
                    p.vx += dx / distance * push;
                    p.vy += dy / distance * push;
                }
            }
            // Back to a slow drift.
            p.vx *= 0.985;
            p.vy *= 0.985;
            let speed = (p.vx * p.vx + p.vy * p.vy).sqrt();
            if speed < 0.12 {
                p.vx += (js_sys::Math::random() - 0.5) * 0.05;
                p.vy += (js_sys::Math::random() - 0.5) * 0.05;
            }
            p.x += p.vx;
            p.y += p.vy;
            p.phase += 0.012;
            // Out on one side, in on the other.
            if p.x < -20.0 {
                p.x = width + 20.0;
            } else if p.x > width + 20.0 {
                p.x = -20.0;
            }
            if p.y < -20.0 {
                p.y = height + 20.0;
            } else if p.y > height + 20.0 {
                p.y = -20.0;
            }
        }
    }

    fn draw(&self) {
        let c = &self.context;
        c.clear_rect(0.0, 0.0, self.width, self.height);
        c.set_line_width(1.0);
        for (n, a) in self.particles.iter().enumerate() {
            for b in &self.particles[n + 1..] {
                let (dx, dy) = (a.x - b.x, a.y - b.y);
                let distance = (dx * dx + dy * dy).sqrt();
                if distance < LINK {
                    let alpha = (1.0 - distance / LINK) * 0.34;
                    c.set_stroke_style_str(&format!("rgba({}, {alpha:.3})", COLOURS[a.colour]));
                    c.begin_path();
                    c.move_to(a.x, a.y);
                    c.line_to(b.x, b.y);
                    c.stroke();
                }
            }
        }
        c.set_text_align("center");
        c.set_text_baseline("middle");
        for p in &self.particles {
            let glow = 0.55 + p.phase.sin() * 0.25;
            c.set_fill_style_str(&format!("rgba({}, {glow:.3})", COLOURS[p.colour]));
            match p.sign {
                Some(sign) => {
                    let size = 13.0 + p.radius * 3.0;
                    c.set_font(&format!(
                        "700 {size:.0}px -apple-system, system-ui, sans-serif"
                    ));
                    let _ = c.fill_text(SIGNS[sign], p.x, p.y + p.phase.sin() * 2.0);
                }
                None => {
                    c.begin_path();
                    let _ = c.arc(p.x, p.y, p.radius, 0.0, std::f64::consts::TAU);
                    c.fill();
                }
            }
        }
    }
}

pub fn init() {
    let Some(canvas) = document()
        .query_selector("canvas[data-field]")
        .ok()
        .flatten()
        .and_then(|canvas| canvas.dyn_into::<web_sys::HtmlCanvasElement>().ok())
    else {
        return;
    };
    let Some(context) = canvas
        .get_context("2d")
        .ok()
        .flatten()
        .and_then(|context| context.dyn_into::<web_sys::CanvasRenderingContext2d>().ok())
    else {
        return;
    };
    let Some(hero) = canvas.parent_element() else {
        return;
    };
    let field = Rc::new(RefCell::new(Field {
        canvas,
        context,
        width: 1.0,
        height: 1.0,
        particles: Vec::new(),
    }));
    field.borrow_mut().resize();
    field.borrow().draw();
    if reduced_motion() {
        return;
    }

    {
        // A phone's address bar changes the height while scrolling: only a new width
        // spreads the particles again.
        let field = field.clone();
        let width = Cell::new(field.borrow().width);
        on_passive(&window(), "resize", move |_: web_sys::Event| {
            let now = field.borrow().canvas.get_bounding_client_rect().width();
            if (now - width.get()).abs() > 1.0 {
                width.set(now);
                field.borrow_mut().resize();
            }
        });
    }

    let pointer: Rc<Cell<Option<(f64, f64)>>> = Rc::default();
    {
        let (pointer, target) = (pointer.clone(), hero.clone());
        on_passive(&hero, "pointermove", move |event: web_sys::PointerEvent| {
            let rect = target.get_bounding_client_rect();
            pointer.set(Some((
                f64::from(event.client_x()) - rect.left(),
                f64::from(event.client_y()) - rect.top(),
            )));
        });
    }
    for event in ["pointerleave", "pointerup", "pointercancel"] {
        let pointer = pointer.clone();
        on_passive(&hero, event, move |_: web_sys::PointerEvent| {
            pointer.set(None)
        });
    }

    request_frame(move |_| {
        // Nothing is drawn while the hero is out of sight or the tab in the background.
        if hero.class_list().contains("is-live") && !document().hidden() {
            let mut field = field.borrow_mut();
            field.step(pointer.get());
            field.draw();
        }
        true
    });
}

//! The colours, the type and the pieces every page uses.

pub const CSS: &str = r#"
@property --turn {
  syntax: "<angle>";
  inherits: false;
  initial-value: 0deg;
}

:root {
  --ink: #07080f;
  --surface: #0f111b;
  --surface-2: #151827;
  --line: rgba(255, 255, 255, .09);
  --line-2: rgba(255, 255, 255, .18);
  --fg: #f3f5fb;
  --muted: #a3acc2;
  --dim: #6d7590;
  --blue: #4f7cff;
  --violet: #8b5cf6;
  --mint: #2ee6a6;
  --coral: #ff5d73;
  --amber: #ffb020;
  --grad: linear-gradient(120deg, #4f7cff, #8b5cf6 55%, #2ee6a6);
  --radius: 22px;
  --radius-sm: 14px;
  --gutter: 18px;
  --ease: cubic-bezier(.2, .8, .2, 1);
  --spring: cubic-bezier(.34, 1.56, .64, 1);
  --font: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  --display: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  color-scheme: dark;
}

*,
*::before,
*::after {
  box-sizing: border-box;
}

html {
  -webkit-text-size-adjust: 100%;
  text-size-adjust: 100%;
  scroll-behavior: smooth;
  scroll-padding-top: 76px;
  overflow-x: hidden;
  overflow-x: clip;
  background: var(--ink);
}

body {
  margin: 0;
  min-width: 0;
  overflow-x: hidden;
  overflow-x: clip;
  background: var(--ink);
  color: var(--fg);
  font: 400 1rem/1.6 var(--font);
  -webkit-font-smoothing: antialiased;
  -webkit-tap-highlight-color: transparent;
  text-rendering: optimizeLegibility;
}

h1,
h2,
h3,
p,
ul,
ol,
dl,
dd,
figure,
blockquote {
  margin: 0;
}

ul,
ol {
  padding: 0;
  list-style: none;
}

h1,
h2,
h3 {
  font-family: var(--display);
  line-height: 1.08;
  letter-spacing: -.03em;
  text-wrap: balance;
  overflow-wrap: break-word;
}

p,
li,
dd,
dt,
td,
th,
figcaption,
blockquote {
  overflow-wrap: break-word;
}

a {
  color: inherit;
  text-decoration: none;
}

button {
  font: inherit;
  color: inherit;
  cursor: pointer;
}

svg,
canvas,
img {
  display: block;
  max-width: 100%;
}

b,
strong {
  font-weight: 650;
}

small {
  font-size: .78rem;
}

[hidden] {
  display: none !important;
}

:focus-visible {
  outline: 2px solid var(--mint);
  outline-offset: 3px;
  border-radius: 6px;
}

::selection {
  background: rgba(79, 124, 255, .45);
}

active-island {
  display: contents;
}

.sr {
  position: absolute;
  width: 1px;
  height: 1px;
  margin: -1px;
  overflow: hidden;
  clip-path: inset(50%);
  white-space: nowrap;
}

.skip {
  position: fixed;
  top: 10px;
  left: 10px;
  z-index: 100;
  padding: 10px 16px;
  border-radius: 999px;
  background: var(--fg);
  color: var(--ink);
  font-weight: 600;
  transform: translateY(-200%);
  transition: transform .3s var(--ease);
}

.skip:focus {
  transform: none;
}

.site {
  position: relative;
  min-width: 0;
  overflow-x: hidden;
  overflow-x: clip;
}

.wrap {
  width: min(100% - 2 * var(--gutter), 1120px);
  margin-inline: auto;
  min-width: 0;
}

.wrap--narrow {
  width: min(100% - 2 * var(--gutter), 720px);
}

.ico {
  width: 1.15em;
  height: 1.15em;
  flex: none;
}

.mark {
  width: 32px;
  height: 32px;
  flex: none;
  border-radius: 24%;
}

/* ----- Buttons ----- */

.btn {
  position: relative;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: .55em;
  min-height: 50px;
  max-width: 100%;
  padding: 12px 22px;
  border: 1px solid transparent;
  border-radius: 999px;
  font-weight: 600;
  font-size: 1rem;
  line-height: 1.2;
  text-align: center;
  isolation: isolate;
  overflow: hidden;
  transition: transform .35s var(--spring), box-shadow .35s var(--ease), border-color .3s, background-color .3s;
}

.btn:active {
  transform: scale(.96);
}

.btn--primary {
  background: linear-gradient(90deg, #4f7cff, #8b5cf6, #2ee6a6, #4f7cff);
  background-size: 300% 100%;
  color: #fff;
  box-shadow: 0 10px 34px -12px rgba(99, 102, 255, .85);
}

.btn--primary::after {
  content: "";
  position: absolute;
  inset: 0;
  z-index: -1;
  background: linear-gradient(100deg, transparent 30%, rgba(255, 255, 255, .38) 50%, transparent 70%);
  transform: translateX(-120%);
}

.btn--ghost {
  border-color: var(--line-2);
  background: rgba(255, 255, 255, .04);
  -webkit-backdrop-filter: blur(10px);
  backdrop-filter: blur(10px);
}

.btn--sm {
  min-height: 40px;
  padding: 8px 16px;
  font-size: .9rem;
}

.btn[disabled] {
  opacity: .55;
  cursor: default;
}

/* ----- Small pieces ----- */

.chip {
  display: inline-flex;
  align-items: center;
  gap: .5em;
  max-width: 100%;
  padding: 8px 14px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: rgba(255, 255, 255, .045);
  color: var(--fg);
  font-size: .9rem;
  line-height: 1.25;
}

.chip .ico {
  color: var(--mint);
}

.chip--button {
  text-align: left;
  transition: transform .3s var(--spring), border-color .3s, background-color .3s;
}

.chip--button:active {
  transform: scale(.96);
}

.chip--button.is-on {
  border-color: transparent;
  background: linear-gradient(120deg, rgba(79, 124, 255, .9), rgba(139, 92, 246, .9));
}

.pill {
  display: inline-flex;
  justify-self: start;
  align-self: flex-start;
  padding: 4px 11px;
  border-radius: 999px;
  background: rgba(255, 176, 32, .14);
  color: var(--amber);
  font-size: .74rem;
  font-weight: 650;
  letter-spacing: .04em;
  text-transform: uppercase;
}

.note {
  color: var(--dim);
  font-size: .8rem;
  line-height: 1.45;
}

.row {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.badge {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  padding: 7px 14px 7px 12px;
  border: 1px solid var(--line-2);
  border-radius: 999px;
  background: rgba(255, 255, 255, .05);
  font-size: .85rem;
  font-weight: 550;
}

.badge__dot {
  position: relative;
  width: 8px;
  height: 8px;
  flex: none;
  border-radius: 50%;
  background: var(--mint);
}

.badge__dot::after {
  content: "";
  position: absolute;
  inset: 0;
  border-radius: 50%;
  background: var(--mint);
}

.store {
  display: inline-flex;
  align-items: center;
  gap: 12px;
  padding: 10px 18px 10px 14px;
  border: 1px solid var(--line-2);
  border-radius: 16px;
  background: #000;
}

.store .ico {
  width: 26px;
  height: 26px;
}

.store__text {
  display: grid;
  line-height: 1.15;
}

.store__text small {
  color: var(--muted);
  font-size: .68rem;
}

.store__text b {
  font-size: 1.12rem;
  letter-spacing: -.01em;
}

/* ----- Sections ----- */

.sec {
  position: relative;
  padding-block: 72px;
}

.sec__head {
  display: grid;
  gap: 14px;
  max-width: 760px;
  margin-bottom: 34px;
}

.eyebrow {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  color: var(--muted);
  font-size: .8rem;
  font-weight: 650;
  letter-spacing: .12em;
  text-transform: uppercase;
}

.eyebrow__num {
  display: inline-grid;
  place-items: center;
  min-width: 34px;
  height: 24px;
  padding-inline: 8px;
  border-radius: 999px;
  background: var(--grad);
  color: #fff;
  letter-spacing: .04em;
}

.sec__title {
  font-size: clamp(1.9rem, 8.2vw, 3.5rem);
  font-weight: 750;
}

.sec__lead {
  color: var(--muted);
  font-size: clamp(1rem, 3.8vw, 1.15rem);
}

.sec__body {
  display: grid;
  gap: 18px;
}

.grid {
  display: grid;
  gap: 18px;
}

.card {
  position: relative;
  display: grid;
  align-content: start;
  gap: 14px;
  min-width: 0;
  padding: 20px;
  border: 1px solid var(--line);
  border-radius: var(--radius);
  background: linear-gradient(180deg, rgba(255, 255, 255, .055), rgba(255, 255, 255, .02));
  overflow: hidden;
}

.card h3 {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 1.15rem;
  font-weight: 650;
  letter-spacing: -.015em;
}

.card h3 .ico {
  color: var(--mint);
}

.card p {
  color: var(--muted);
}

.card--demo {
  padding: 16px;
  background: linear-gradient(180deg, rgba(79, 124, 255, .1), rgba(139, 92, 246, .04));
  border-color: rgba(120, 140, 255, .22);
}

/* A border of light turning around the card. */
.card--accent::before {
  content: "";
  position: absolute;
  inset: 0;
  padding: 1px;
  border-radius: inherit;
  background: conic-gradient(from var(--turn), transparent 0 62%, var(--mint) 78%, var(--blue) 90%, transparent);
  -webkit-mask: linear-gradient(#000 0 0) content-box, linear-gradient(#000 0 0);
  mask: linear-gradient(#000 0 0) content-box, linear-gradient(#000 0 0);
  -webkit-mask-composite: xor;
  mask-composite: exclude;
  pointer-events: none;
}

.card--accent p {
  display: flex;
  gap: 12px;
  color: var(--fg);
}

.card--accent p .ico {
  margin-top: .2em;
  color: var(--mint);
}

.card__icon {
  display: inline-grid;
  place-items: center;
  width: 44px;
  height: 44px;
  border-radius: 14px;
  background: linear-gradient(135deg, rgba(79, 124, 255, .25), rgba(46, 230, 166, .18));
  color: var(--fg);
  font-size: 1.15rem;
}

.checks {
  display: grid;
  gap: 10px;
}

.checks li {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  line-height: 1.4;
}

.checks .ico {
  margin-top: .12em;
  padding: 2px;
  border-radius: 50%;
  background: rgba(46, 230, 166, .16);
  color: var(--mint);
  stroke-width: 2.6;
}

.tags {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.tags li {
  padding: 7px 13px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: rgba(255, 255, 255, .04);
  font-size: .9rem;
  line-height: 1.25;
}

.statement {
  display: flex;
  align-items: center;
  gap: 12px;
  font: 650 clamp(1.15rem, 5vw, 1.6rem)/1.25 var(--display);
  letter-spacing: -.02em;
}

.statement .ico {
  color: var(--mint);
  font-size: 1.2em;
}

.statement--sm {
  font-size: 1rem;
  color: var(--fg) !important;
}

/* A segmented control: the thumb slides under the chosen button. */
.seg {
  position: relative;
  display: grid;
  grid-template-columns: repeat(var(--n), minmax(0, 1fr));
  padding: 4px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background: rgba(0, 0, 0, .35);
}

.seg__thumb {
  position: absolute;
  top: 4px;
  bottom: 4px;
  left: 4px;
  width: calc((100% - 8px) / var(--n));
  border-radius: 12px;
  background: var(--grad);
  box-shadow: 0 6px 18px -8px rgba(99, 102, 255, .9);
  transform: translateX(calc(var(--i, 0) * 100%));
  transition: transform .5s var(--spring);
}

.seg__btn {
  position: relative;
  min-height: 42px;
  padding: 6px 4px;
  border: 0;
  background: none;
  color: var(--muted);
  font-size: .86rem;
  font-weight: 600;
  line-height: 1.15;
  transition: color .3s;
}

.seg__btn.is-on {
  color: #fff;
}

@media (min-width: 640px) {
  :root {
    --gutter: 28px;
  }

  .sec {
    padding-block: 104px;
  }

  .card {
    padding: 26px;
  }

  .card--demo {
    padding: 24px;
  }

  .grid--3 {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .seg__btn {
    font-size: .95rem;
  }
}

@media (min-width: 900px) {
  .sec__head {
    margin-bottom: 48px;
  }

  .grid--3 {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }

  .grid--split {
    grid-template-columns: minmax(0, 1.25fr) minmax(0, 1fr);
    align-items: start;
  }
}
"#;

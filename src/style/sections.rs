//! Each section of the home page, and its islands.

pub const CSS: &str = r#"
/* ----- How it works ----- */

.steps {
  position: relative;
  display: grid;
  gap: 14px;
  counter-reset: step;
}

.step {
  position: relative;
  display: grid;
  grid-template-columns: auto 1fr;
  gap: 6px 16px;
  padding: 20px;
  border: 1px solid var(--line);
  border-radius: var(--radius);
  background: linear-gradient(180deg, rgba(255, 255, 255, .055), rgba(255, 255, 255, .02));
  overflow: hidden;
}

.step__num {
  position: absolute;
  top: -18px;
  right: 6px;
  font: 800 6.5rem/1 var(--display);
  letter-spacing: -.06em;
  color: transparent;
  -webkit-text-stroke: 1px rgba(255, 255, 255, .1);
  pointer-events: none;
}

.step__icon {
  grid-row: span 2;
  display: inline-grid;
  place-items: center;
  width: 52px;
  height: 52px;
  border-radius: 17px;
  background: var(--grad);
  font-size: 1.35rem;
  box-shadow: 0 12px 28px -12px rgba(99, 102, 255, .9);
}

.step h3 {
  align-self: end;
  font-size: 1.25rem;
}

.step p {
  color: var(--muted);
}

/* ----- Universal search ----- */

.modes {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.demo__view {
  position: relative;
  display: grid;
  place-items: center;
  height: 170px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background: radial-gradient(90% 90% at 50% 0, rgba(79, 124, 255, .2), transparent 70%), rgba(0, 0, 0, .35);
  overflow: hidden;
}

.scanview__bars {
  display: flex;
  align-items: stretch;
  gap: 3px;
  height: 78px;
}

.scanview__bars i {
  width: calc(2px + mod(var(--n) * 7, 5) * 1px);
  border-radius: 1px;
  background: var(--fg);
}

.scanview__bars i:nth-child(3n) {
  width: 2px;
}

.scanview__bars i:nth-child(4n + 1) {
  width: 5px;
}

.scanview__laser {
  position: absolute;
  left: 8%;
  right: 8%;
  top: 50%;
  height: 2px;
  border-radius: 2px;
  background: var(--coral);
  box-shadow: 0 0 18px 3px rgba(255, 93, 115, .8);
}

.scanview__code {
  position: absolute;
  bottom: 14px;
  color: var(--muted);
  font: 600 .78rem/1 ui-monospace, SFMono-Regular, Menlo, monospace;
  letter-spacing: .14em;
}

.flow {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

.flow li {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 6px 12px;
  border: 1px solid var(--line);
  border-radius: 999px;
  font-size: .84rem;
  font-weight: 600;
}

.flow li:not(:last-child)::after {
  content: "→";
  color: var(--dim);
  margin-left: 2px;
}

.photoview__shape {
  width: 96px;
  height: 96px;
  border-radius: 34% 66% 58% 42% / 46% 40% 60% 54%;
  background: linear-gradient(135deg, var(--violet), var(--blue));
  box-shadow: 0 18px 40px -14px rgba(139, 92, 246, .9);
}

.photoview__focus {
  position: absolute;
  width: 132px;
  height: 132px;
  background:
    linear-gradient(var(--mint), var(--mint)) 0 0 / 22px 3px,
    linear-gradient(var(--mint), var(--mint)) 0 0 / 3px 22px,
    linear-gradient(var(--mint), var(--mint)) 100% 0 / 22px 3px,
    linear-gradient(var(--mint), var(--mint)) 100% 0 / 3px 22px,
    linear-gradient(var(--mint), var(--mint)) 0 100% / 22px 3px,
    linear-gradient(var(--mint), var(--mint)) 0 100% / 3px 22px,
    linear-gradient(var(--mint), var(--mint)) 100% 100% / 22px 3px,
    linear-gradient(var(--mint), var(--mint)) 100% 100% / 3px 22px;
  background-repeat: no-repeat;
}

.photoview__tag {
  position: absolute;
  padding: 3px 9px;
  border-radius: 999px;
  background: rgba(7, 8, 15, .82);
  border: 1px solid var(--line-2);
  font-size: .68rem;
  font-weight: 600;
  white-space: nowrap;
}

.photoview__tag:nth-of-type(3) { top: 10%; left: 6%; }
.photoview__tag:nth-of-type(4) { top: 14%; right: 5%; }
.photoview__tag:nth-of-type(5) { top: 46%; left: 3%; }
.photoview__tag:nth-of-type(6) { bottom: 10%; right: 6%; }
.photoview__tag:nth-of-type(7) { bottom: 8%; left: 9%; }

.voiceview {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 5px;
}

.voiceview i {
  width: 5px;
  height: 68px;
  border-radius: 999px;
  background: linear-gradient(180deg, var(--mint), var(--blue));
  transform: scaleY(calc(.25 + mod(var(--n) * 5, 7) * .1));
}

.quote {
  display: grid;
  gap: 6px;
  padding: 14px 16px;
  border-left: 3px solid var(--mint);
  border-radius: 0 14px 14px 0;
  background: rgba(46, 230, 166, .07);
}

.quote blockquote {
  font-weight: 600;
  line-height: 1.35;
}

.quote figcaption {
  color: var(--muted);
  font-size: .86rem;
}

/* ----- Comparison ----- */

.compare__grid,
.compare__side {
  display: grid;
  gap: 18px;
}

.offer__head {
  display: grid;
  gap: 8px;
}

.offer__head h3 {
  font-size: 1.5rem;
}

.offer__checked {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  font-size: .84rem;
}

.offer__list {
  display: grid;
  gap: 8px;
}

.offer__list li {
  position: relative;
  display: grid;
  grid-template-columns: auto 1fr auto;
  align-items: center;
  gap: 4px 10px;
  padding: 11px 12px 16px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(0, 0, 0, .25);
  font-variant-numeric: tabular-nums;
}

.offer__rank {
  display: inline-grid;
  place-items: center;
  width: 24px;
  height: 24px;
  border-radius: 50%;
  background: rgba(255, 255, 255, .08);
  color: var(--muted);
  font-size: .76rem;
  font-weight: 700;
}

.offer__bar {
  position: absolute;
  left: 12px;
  right: 12px;
  bottom: 7px;
  height: 3px;
  border-radius: 999px;
  background: rgba(255, 255, 255, .06);
  overflow: hidden;
}

.offer__bar i {
  display: block;
  width: var(--w);
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, var(--blue), var(--violet));
  transform-origin: 0 50%;
}

.offer__list .is-best {
  border-color: rgba(46, 230, 166, .5);
  background: linear-gradient(135deg, rgba(46, 230, 166, .16), rgba(79, 124, 255, .08));
  padding-top: 34px;
}

.offer__list .is-best .offer__rank {
  background: var(--mint);
  color: #04130d;
}

.offer__list .is-best .offer__price {
  color: var(--mint);
  font-size: 1.18rem;
}

.offer__list .is-best .offer__bar i {
  background: var(--mint);
}

.offer__badge {
  position: absolute;
  top: 9px;
  left: 12px;
  padding: 2px 9px;
  border-radius: 999px;
  background: var(--mint);
  color: #04130d;
  font-size: .68rem;
  font-weight: 750;
  letter-spacing: .02em;
}

.offer__foot {
  display: grid;
  gap: 12px;
}

.offer__save {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 10px;
  flex-wrap: wrap;
}

.offer__save b {
  color: var(--mint) !important;
  font: 800 1.7rem/1 var(--display);
  letter-spacing: -.03em;
  font-variant-numeric: tabular-nums;
}

.offer__buy {
  width: 100%;
  pointer-events: none;
}

.direct__icon {
  display: inline-grid;
  place-items: center;
  width: 48px;
  height: 48px;
  border-radius: 16px;
  background: var(--grad);
  font-size: 1.3rem;
}

.direct p {
  display: block !important;
  color: var(--muted) !important;
}

.filters {
  display: grid;
  gap: 14px;
  padding: 20px;
  border: 1px dashed var(--line-2);
  border-radius: var(--radius);
}

.filters h3 {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 1.1rem;
}

.filters h3 .ico {
  color: var(--mint);
}

.filters__list {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

/* ----- Total price (island) ----- */

.total {
  display: grid;
  gap: 14px;
}

.total__rows {
  position: relative;
  display: grid;
  gap: 8px;
}

.total__row {
  display: grid;
  grid-template-columns: auto repeat(3, minmax(0, 1fr));
  grid-template-areas: "rank store store store" "rank product shipping total";
  align-items: center;
  gap: 8px 10px;
  padding: 12px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background: rgba(7, 8, 15, .7);
  font-variant-numeric: tabular-nums;
  transition: border-color .5s, background-color .5s, box-shadow .5s;
}

.total__rank {
  grid-area: rank;
  display: inline-grid;
  place-items: center;
  width: 30px;
  height: 30px;
  border-radius: 50%;
  background: rgba(255, 255, 255, .08);
  font-weight: 750;
  transition: background-color .5s, color .5s;
}

.total__store {
  grid-area: store;
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
}

.total__badge {
  padding: 2px 9px;
  border-radius: 999px;
  background: var(--amber);
  color: #1c1200;
  font-size: .68rem;
  font-weight: 750;
  opacity: 0;
  transform: scale(.6);
  transition: opacity .35s, transform .5s var(--spring), background-color .5s;
}

.total__cell {
  display: grid;
  gap: 1px;
  line-height: 1.2;
}

.total__cell small {
  color: var(--dim);
  font-size: .68rem;
}

.total__cell--product { grid-area: product; }
.total__cell--shipping { grid-area: shipping; }
.total__cell--total { grid-area: total; text-align: right; }

.total__cell--total b {
  color: var(--dim);
  transition: color .5s, font-size .5s var(--ease);
}

.total__cell--product b {
  transition: color .5s;
}

.total:not(.is-total) .total__cell--shipping {
  opacity: .35;
}

.total__cell--shipping {
  transition: opacity .5s;
}

.total__row.is-best {
  border-color: rgba(255, 176, 32, .55);
  background: rgba(255, 176, 32, .08);
}

.total__row.is-best .total__rank {
  background: var(--amber);
  color: #1c1200;
}

.total__row.is-best .total__badge {
  opacity: 1;
  transform: none;
}

.total.is-total .total__cell--total b {
  color: var(--fg);
  font-size: 1.12rem;
}

.total.is-total .total__row.is-best {
  border-color: rgba(46, 230, 166, .6);
  background: rgba(46, 230, 166, .1);
  box-shadow: 0 18px 40px -24px var(--mint);
}

.total.is-total .total__row.is-best .total__rank,
.total.is-total .total__row.is-best .total__badge {
  background: var(--mint);
  color: #04130d;
}

.total.is-total .total__row.is-best .total__cell--total b {
  color: var(--mint);
}

.total__hint {
  min-height: 2.9em;
  color: var(--muted);
  font-weight: 550;
  line-height: 1.4;
}

/* Rows sliding to their new rank. */
.flip-move {
  transition: transform .7s var(--spring);
}

/* ----- Exact product ----- */

.exact {
  justify-items: stretch;
}

.exact__query {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 12px 14px;
  border: 1px solid var(--line-2);
  border-radius: 14px;
  background: rgba(255, 255, 255, .07);
  color: var(--fg) !important;
  font-weight: 650;
}

.exact__variants {
  display: grid;
  gap: 8px;
}

.exact__variants li {
  position: relative;
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 11px 14px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(0, 0, 0, .25);
  font-weight: 600;
}

.exact__variants li::after {
  content: "≠";
  margin-left: auto;
  color: var(--coral);
  font-weight: 800;
}

.exact__variants .ico {
  color: var(--violet);
}

.exact__never {
  display: flex;
  align-items: center;
  gap: 10px;
  color: var(--mint) !important;
  font-weight: 650;
}

/* ----- Price history (island) ----- */

.hist {
  display: grid;
  gap: 14px;
}

.hist__chart {
  position: relative;
  height: 190px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background:
    linear-gradient(var(--line) 1px, transparent 1px) 0 0 / 100% 25%,
    rgba(7, 8, 15, .7);
  overflow: hidden;
}

.hist__svg {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
}

.hist__area {
  fill: rgba(46, 230, 166, .14);
}

.hist__line {
  fill: none;
  stroke: var(--mint);
  stroke-width: 2.5;
  stroke-linejoin: round;
  stroke-linecap: round;
  vector-effect: non-scaling-stroke;
}

.hist__dot {
  position: absolute;
  right: 0;
  width: 14px;
  height: 14px;
  margin: -7px -1px 0 0;
  border: 3px solid var(--ink);
  border-radius: 50%;
  background: var(--mint);
  box-shadow: 0 0 0 0 rgba(46, 230, 166, .6);
}

.hist__verdict {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 11px 14px;
  border: 1px solid var(--line);
  border-radius: 14px;
  font-weight: 650;
  line-height: 1.3;
  transition: border-color .5s, background-color .5s, color .5s;
}

.hist__led {
  width: 10px;
  height: 10px;
  flex: none;
  border-radius: 50%;
  background: currentColor;
  box-shadow: 0 0 12px currentColor;
}

.hist__verdict[data-verdict="good"] {
  border-color: rgba(46, 230, 166, .5);
  background: rgba(46, 230, 166, .1);
  color: var(--mint);
}

.hist__verdict[data-verdict="mid"] {
  border-color: rgba(255, 176, 32, .45);
  background: rgba(255, 176, 32, .08);
  color: var(--amber);
}

.hist__verdict[data-verdict="high"] {
  border-color: rgba(255, 93, 115, .5);
  background: rgba(255, 93, 115, .09);
  color: var(--coral);
}

.hist__stats {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 8px;
}

.hist__stat {
  display: grid;
  gap: 2px;
  padding: 11px 12px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(7, 8, 15, .6);
}

.hist__stat dt {
  color: var(--dim);
  font-size: .74rem;
  line-height: 1.25;
}

.hist__stat dd {
  font: 750 1.08rem/1.2 var(--display);
  font-variant-numeric: tabular-nums;
}

.hist__stat--low dd { color: var(--mint); }
.hist__stat--high dd { color: var(--coral); }

.card--point h3 {
  font-size: 1.12rem;
}

/* ----- Alerts (island) ----- */

.alert {
  position: relative;
  display: grid;
  gap: 14px;
}

.alert__card {
  display: grid;
  gap: 16px;
}

.alert__top {
  display: flex;
  align-items: center;
  gap: 12px;
}

.alert__bell {
  display: inline-grid;
  place-items: center;
  width: 46px;
  height: 46px;
  flex: none;
  border-radius: 15px;
  background: rgba(255, 255, 255, .08);
  font-size: 1.3rem;
  transform-origin: 50% 10%;
  transition: background-color .4s, color .4s;
}

.alert.is-reached .alert__bell {
  background: var(--mint);
  color: #04130d;
}

.alert__name {
  display: grid;
  gap: 2px;
  min-height: 3.9em;
  align-content: center;
}

.alert__name span {
  color: var(--muted);
  font-size: .86rem;
  line-height: 1.35;
}

.alert__prices {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 10px;
}

.alert__prices > div {
  display: grid;
  gap: 2px;
  padding: 12px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(7, 8, 15, .6);
}

.alert__prices small {
  color: var(--dim);
}

.alert__prices b {
  font: 800 clamp(1.25rem, 6.4vw, 1.7rem)/1.1 var(--display);
  letter-spacing: -.03em;
  font-variant-numeric: tabular-nums;
}

.alert__price {
  transition: color .4s;
}

.alert.is-dropping .alert__price {
  color: var(--amber);
}

.alert.is-reached .alert__price,
.alert__goal {
  color: var(--mint);
}

.alert__gauge {
  position: relative;
  height: 10px;
  margin: 6px 7px 2px;
  border-radius: 999px;
  background: linear-gradient(90deg, rgba(46, 230, 166, .25), rgba(255, 176, 32, .25), rgba(255, 93, 115, .3));
}

.alert__zone {
  position: absolute;
  inset: 0 auto 0 0;
  border-radius: 999px;
  background: rgba(46, 230, 166, .45);
}

.alert__flag,
.alert__now {
  position: absolute;
  top: 50%;
  width: 4px;
  height: 22px;
  margin: -11px 0 0 -2px;
  border-radius: 4px;
  background: var(--mint);
}

.alert__now {
  width: 16px;
  height: 16px;
  margin: -8px 0 0 -8px;
  border: 3px solid var(--ink);
  border-radius: 50%;
  background: var(--fg);
  box-shadow: 0 0 0 2px var(--fg);
}

.alert__slider {
  display: grid;
  gap: 6px;
  color: var(--muted);
  font-size: .86rem;
  font-weight: 600;
}

.alert__slider input {
  width: 100%;
  height: 36px;
  margin: 0;
  accent-color: var(--mint);
}

.alert__run {
  width: 100%;
}

/* The notification, as iOS would show it. */
.notif {
  display: grid;
  gap: 6px;
  max-height: 0;
  padding: 0 16px;
  border: 1px solid transparent;
  border-radius: 20px;
  background: rgba(40, 44, 62, .78);
  -webkit-backdrop-filter: blur(20px);
  backdrop-filter: blur(20px);
  opacity: 0;
  overflow: hidden;
  transform: translateY(-16px) scale(.94);
  transition: max-height .6s var(--ease), padding .6s var(--ease), opacity .4s, transform .6s var(--spring), border-color .4s;
}

.notif.is-shown {
  max-height: 260px;
  padding: 14px 16px;
  border-color: var(--line-2);
  opacity: 1;
  transform: none;
}

.notif__head {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: .82rem;
}

.notif__head .mark {
  width: 22px;
  height: 22px;
}

.notif__head span {
  margin-left: auto;
  color: var(--muted);
}

.notif p {
  font-weight: 550;
  line-height: 1.4;
}

.notif small {
  color: var(--amber);
  font-weight: 650;
}

.bullets {
  display: grid;
  gap: 10px;
}

.bullets li {
  display: flex;
  align-items: center;
  gap: 14px;
  padding: 13px 16px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background: rgba(255, 255, 255, .035);
  font-weight: 550;
  line-height: 1.35;
}

.bullets__icon {
  display: inline-grid;
  place-items: center;
  width: 38px;
  height: 38px;
  flex: none;
  border-radius: 12px;
  background: rgba(79, 124, 255, .18);
  color: #9db6ff;
}

/* ----- Wish lists ----- */

.fan {
  display: grid;
  gap: 8px;
}

.fan li {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 13px 16px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background: linear-gradient(120deg, rgba(139, 92, 246, .14), rgba(79, 124, 255, .05));
  font-weight: 600;
}

.fan li > .ico {
  margin-left: auto;
  color: var(--coral);
}

.fan__icon {
  display: inline-grid;
  place-items: center;
  width: 36px;
  height: 36px;
  flex: none;
  border-radius: 11px;
  background: rgba(255, 255, 255, .09);
}

/* ----- Assistant (island) ----- */

.ai {
  display: grid;
  gap: 16px;
}

.ai__chat {
  display: grid;
  gap: 10px;
  min-height: 330px;
  align-content: start;
  padding: 14px;
  border: 1px solid var(--line);
  border-radius: 18px;
  background: rgba(7, 8, 15, .7);
}

.ai__bubble {
  max-width: 94%;
  padding: 11px 15px;
  border-radius: 20px;
  line-height: 1.4;
}

.ai__bubble--me {
  justify-self: end;
  border-bottom-right-radius: 6px;
  background: linear-gradient(120deg, var(--blue), var(--violet));
  color: #fff !important;
  font-weight: 550;
}

.ai__bubble--bot {
  justify-self: start;
  display: grid;
  gap: 10px;
  border-bottom-left-radius: 6px;
  background: rgba(255, 255, 255, .08);
}

.ai__typing {
  display: none;
  gap: 5px;
  padding: 4px 2px;
}

.ai__typing i {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--muted);
}

.ai__answer {
  display: grid;
  gap: 8px;
}

.ai__title {
  display: flex;
  align-items: center;
  gap: 8px;
  color: var(--fg) !important;
  font-weight: 650;
}

.ai__title .ico {
  color: var(--mint);
}

.ai__criteria {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

.ai__criteria li {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 5px 11px 5px 8px;
  border-radius: 999px;
  background: rgba(46, 230, 166, .12);
  color: var(--fg);
  font-size: .84rem;
}

.ai__criteria .ico {
  color: var(--mint);
  stroke-width: 2.6;
}

.ai__prompts {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

/* ----- Alternatives ----- */

.ladder {
  display: grid;
  gap: 10px;
}

.ladder li {
  display: grid;
  gap: 5px;
}

.ladder__label {
  color: var(--muted);
  font-size: .9rem;
  font-weight: 600;
}

.ladder__bar {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  width: max(var(--w), 120px);
  max-width: 100%;
  min-height: 46px;
  padding-inline: 16px;
  border-radius: 14px;
  background: linear-gradient(90deg, rgba(79, 124, 255, .25), var(--blue) 60%, var(--violet));
  font: 750 1.1rem/1 var(--display);
  font-variant-numeric: tabular-nums;
  transform-origin: 0 50%;
}

.ladder li:last-child .ladder__bar {
  background: linear-gradient(90deg, rgba(46, 230, 166, .25), var(--mint));
  color: #04130d;
}

/* ----- Basket (island) ----- */

.basket {
  display: grid;
  gap: 14px;
}

.basket__table {
  width: 100%;
  border-collapse: separate;
  border-spacing: 0 6px;
  font-variant-numeric: tabular-nums;
}

.basket__table th,
.basket__table td {
  padding: 11px 10px;
  text-align: right;
}

.basket__table th:first-child {
  text-align: left;
}

.basket__table thead th {
  padding-block: 2px;
  color: var(--dim);
  font-size: .76rem;
  font-weight: 650;
  letter-spacing: .04em;
  text-transform: uppercase;
}

.basket__table tbody th {
  border-radius: 12px 0 0 12px;
  background: rgba(7, 8, 15, .6);
  font-weight: 600;
}

.basket__cell {
  background: rgba(7, 8, 15, .6);
  color: var(--dim);
  transition: color .4s, background-color .4s, box-shadow .4s, transform .5s var(--spring);
}

.basket__cell:last-child {
  border-radius: 0 12px 12px 0;
}

.basket__cell.is-picked {
  background: rgba(46, 230, 166, .16);
  box-shadow: inset 0 0 0 1px rgba(46, 230, 166, .55);
  color: var(--mint);
  font-weight: 750;
}

.basket__sums {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 8px;
}

.basket__sum {
  display: grid;
  gap: 2px;
  padding: 11px 10px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(7, 8, 15, .6);
}

.basket__sum small {
  color: var(--dim);
  font-size: .72rem;
}

.basket__sum b {
  font: 800 clamp(1.05rem, 5.2vw, 1.5rem)/1.1 var(--display);
  font-variant-numeric: tabular-nums;
}

.basket__sum--saving b {
  color: var(--mint);
}

.basket__hint {
  min-height: 4.2em;
  color: var(--muted);
  font-weight: 550;
  line-height: 1.4;
}

/* ----- Deals ----- */

.deals {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 10px;
}

.deal {
  position: relative;
  display: grid;
  gap: 12px;
  align-content: space-between;
  min-height: 124px;
  padding: 16px;
  border: 1px solid var(--line);
  border-radius: 20px;
  background: linear-gradient(150deg, rgba(255, 93, 115, .16), rgba(255, 176, 32, .05) 55%, rgba(255, 255, 255, .02));
  font-weight: 650;
  line-height: 1.25;
  overflow: hidden;
}

.deal:nth-child(even) {
  background: linear-gradient(150deg, rgba(79, 124, 255, .18), rgba(139, 92, 246, .06) 55%, rgba(255, 255, 255, .02));
}

.deal::after {
  content: "";
  position: absolute;
  inset: 0;
  background: linear-gradient(105deg, transparent 35%, rgba(255, 255, 255, .13) 50%, transparent 65%);
  transform: translateX(-120%);
  pointer-events: none;
}

.deal__icon {
  display: inline-grid;
  place-items: center;
  width: 42px;
  height: 42px;
  border-radius: 14px;
  background: rgba(255, 255, 255, .1);
  font-size: 1.2rem;
}

/* ----- Product sheet ----- */

.sheet {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 8px;
}

.sheet li {
  display: flex;
  align-items: baseline;
  gap: 8px;
  padding: 11px 12px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(255, 255, 255, .035);
  font-size: .9rem;
  font-weight: 550;
  line-height: 1.25;
}

.sheet__num {
  color: var(--violet);
  font-size: .7rem;
  font-weight: 750;
  font-variant-numeric: tabular-nums;
}

/* ----- iOS app ----- */

.tabs {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 10px;
}

.tab {
  display: grid;
  gap: 8px;
  align-content: start;
  padding: 16px;
  border: 1px solid var(--line);
  border-radius: 20px;
  background: linear-gradient(180deg, rgba(255, 255, 255, .06), rgba(255, 255, 255, .02));
}

.tab__icon {
  display: inline-grid;
  place-items: center;
  width: 46px;
  height: 46px;
  border-radius: 15px;
  background: rgba(255, 255, 255, .08);
  font-size: 1.3rem;
}

.tab h3 {
  font-size: 1.08rem;
}

.tab p {
  color: var(--muted);
  font-size: .9rem;
  line-height: 1.4;
}

/* ----- More features ----- */

.bento {
  display: grid;
  gap: 10px;
}

.bento__item {
  display: grid;
  grid-template-columns: auto 1fr;
  gap: 4px 14px;
  align-items: center;
  padding: 16px;
  border: 1px solid var(--line);
  border-radius: 20px;
  background: linear-gradient(180deg, rgba(255, 255, 255, .05), rgba(255, 255, 255, .015));
  transition: border-color .4s, transform .5s var(--ease);
}

.bento__item .card__icon {
  grid-row: span 2;
}

.bento__item h3 {
  align-self: end;
  font-size: 1.04rem;
  letter-spacing: -.01em;
}

.bento__item p {
  align-self: start;
  color: var(--muted);
  font-size: .9rem;
  line-height: 1.4;
}

/* ----- Trust ----- */

.trust {
  display: grid;
  gap: 8px;
}

.trust li {
  display: flex;
  align-items: center;
  gap: 14px;
  padding: 13px 16px;
  border: 1px solid var(--line);
  border-radius: 16px;
  background: rgba(255, 255, 255, .035);
  font-weight: 550;
  line-height: 1.35;
}

.trust__check {
  display: inline-grid;
  place-items: center;
  width: 30px;
  height: 30px;
  flex: none;
  border-radius: 50%;
  background: rgba(46, 230, 166, .16);
  color: var(--mint);
}

.trust__check .ico {
  stroke-width: 2.8;
}

/* ----- Pricing ----- */

.plans {
  display: grid;
  gap: 18px;
}

.plan {
  gap: 12px;
}

.plan h3 {
  font-size: 1.3rem;
}

.plan__price {
  color: var(--fg) !important;
  font: 800 clamp(1.5rem, 7vw, 2.2rem)/1.1 var(--display);
  letter-spacing: -.03em;
}

.plan__note {
  font-size: .9rem;
}

.plan--plus {
  border-color: transparent;
  background:
    linear-gradient(180deg, #14172a, #0e1020) padding-box,
    conic-gradient(from var(--turn), var(--blue), var(--violet), var(--mint), var(--blue)) border-box;
  box-shadow: 0 30px 70px -40px rgba(139, 92, 246, .9);
}

.plan--plus .plan__price {
  font-size: clamp(1.2rem, 5.4vw, 1.5rem);
  background: var(--grad);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent !important;
}

.plan__badge {
  justify-self: start;
  padding: 4px 12px;
  border-radius: 999px;
  background: var(--grad);
  font-size: .76rem;
  font-weight: 700;
}

/* ----- Vision ----- */

.vision {
  position: relative;
  display: grid;
  gap: 26px;
  padding-block: 84px;
  overflow: hidden;
  overflow: clip;
}

.vision__glow {
  position: absolute;
  top: 10%;
  left: 50%;
  width: min(130vw, 900px);
  aspect-ratio: 1.4;
  border-radius: 50%;
  background: radial-gradient(closest-side, rgba(139, 92, 246, .34), transparent);
  transform: translateX(-50%);
  pointer-events: none;
}

.vision .wrap {
  position: relative;
  display: grid;
  gap: 18px;
}

.vision__title {
  display: grid;
  font-size: clamp(2.3rem, 11.4vw, 5.4rem);
  font-weight: 800;
  line-height: 1;
  letter-spacing: -.045em;
}

.vision__line:nth-child(2) {
  color: #b9c6ff;
}

.vision__line:nth-child(3) {
  background: linear-gradient(90deg, #4f7cff, #8b5cf6, #2ee6a6, #4f7cff);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
  padding-bottom: .1em;
}

.vision__text {
  color: var(--muted);
  font-size: clamp(1.05rem, 4.4vw, 1.3rem);
}

.vision__close {
  font: 700 clamp(1.25rem, 5.6vw, 2rem)/1.2 var(--display);
  letter-spacing: -.025em;
  text-wrap: balance;
}

/* ----- FAQ ----- */

.faq {
  display: grid;
  gap: 10px;
}

.faq__item {
  border: 1px solid var(--line);
  border-radius: 18px;
  background: rgba(255, 255, 255, .035);
  transition: border-color .4s, background-color .4s;
}

.faq__item[open] {
  border-color: rgba(120, 140, 255, .4);
  background: rgba(79, 124, 255, .08);
}

.faq__item summary {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
  min-height: 60px;
  padding: 14px 18px;
  font-weight: 650;
  line-height: 1.3;
  cursor: pointer;
  list-style: none;
}

.faq__item summary::-webkit-details-marker {
  display: none;
}

.faq__plus {
  position: relative;
  width: 28px;
  height: 28px;
  flex: none;
  border-radius: 50%;
  background: rgba(255, 255, 255, .09);
  transition: transform .5s var(--spring), background-color .4s;
}

.faq__plus::before,
.faq__plus::after {
  content: "";
  position: absolute;
  top: 50%;
  left: 50%;
  width: 12px;
  height: 2px;
  margin: -1px 0 0 -6px;
  border-radius: 2px;
  background: currentColor;
}

.faq__plus::after {
  transform: rotate(90deg);
}

.faq__item[open] .faq__plus {
  background: var(--blue);
  transform: rotate(135deg);
}

.faq__answer {
  padding: 0 18px 18px;
  color: var(--muted);
}

@media (min-width: 640px) {
  .steps {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .total__row {
    grid-template-columns: auto minmax(0, 1.6fr) repeat(3, minmax(0, 1fr));
    grid-template-areas: "rank store product shipping total";
    padding: 14px 16px;
  }

  .hist__chart {
    height: 240px;
  }

  .hist__stats {
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }

  .deals,
  .tabs {
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }

  .sheet {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }

  .bento,
  .trust,
  .plans {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .plans {
    align-items: start;
  }
}

@media (min-width: 900px) {
  .steps {
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }

  .step {
    grid-template-columns: 1fr;
    padding: 24px;
  }

  .step__icon {
    grid-row: auto;
    margin-bottom: 10px;
  }

  .compare__grid {
    grid-template-columns: minmax(0, 1.15fr) minmax(0, 1fr);
    align-items: start;
  }

  .sheet {
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }

  .bento {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }

  .vision {
    padding-block: 130px;
  }
}
"#;

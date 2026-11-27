//! What moves. The loops below run by themselves; what waits for the scroll is under
//! `.motion`, a class the browser bundle puts on `<html>` when it starts: without it,
//! everything is simply there. Visitors who prefer less motion get none.

pub const CSS: &str = r#"
@keyframes rise {
  from { opacity: 0; transform: translateY(.7em) rotate(6deg); filter: blur(6px); }
  to { opacity: 1; transform: none; filter: none; }
}

@keyframes fade-up {
  from { opacity: 0; transform: translateY(14px); }
  to { opacity: 1; transform: none; }
}

@keyframes pop {
  from { opacity: 0; transform: scale(.4); }
  to { opacity: 1; transform: none; }
}

@keyframes grow {
  from { transform: scaleX(0); }
  to { transform: scaleX(1); }
}

@keyframes ping {
  to { transform: scale(3.2); opacity: 0; }
}

@keyframes drift-a {
  50% { transform: translate(14%, 10%) scale(1.15); }
}

@keyframes drift-b {
  50% { transform: translate(-12%, -14%) scale(.9); }
}

@keyframes pan {
  to { background-position: -300% 0; }
}

@keyframes shine {
  0%, 55% { transform: translateX(-120%); }
  100% { transform: translateX(120%); }
}

@keyframes bob {
  50% { transform: translateY(-12px) rotate(-1.5deg); }
}

@keyframes bob-2 {
  50% { transform: translateY(10px) rotate(2deg); }
}

@keyframes phone-in {
  from { opacity: 0; transform: translateY(40px) rotate(4deg) scale(.92); }
  to { opacity: 1; transform: none; }
}

@keyframes phone-sway {
  50% { transform: translateY(-8px) rotate(-.8deg); }
}

/* The phone plays one search every 12 seconds. */
@keyframes ph-type {
  0% { clip-path: inset(0 100% 0 0); animation-timing-function: steps(18, end); }
  13%, 93% { clip-path: inset(0 0 0 0); }
  100% { clip-path: inset(0 100% 0 0); }
}

@keyframes ph-row {
  0%, 15% { opacity: 0; transform: translateX(-14px); }
  21%, 93% { opacity: 1; transform: none; }
  98%, 100% { opacity: 0; transform: none; }
}

@keyframes ph-bar {
  0%, 20% { transform: scaleX(0); }
  30%, 93% { transform: scaleX(1); }
  100% { transform: scaleX(0); }
}

@keyframes ph-pop {
  0%, 36% { opacity: 0; transform: scale(.86); }
  41% { opacity: 1; transform: scale(1.04); }
  44%, 93% { opacity: 1; transform: none; }
  98%, 100% { opacity: 0; transform: none; }
}

@keyframes ph-buy {
  0%, 52% { opacity: .35; transform: none; box-shadow: 0 0 0 0 rgba(99, 102, 255, 0); }
  56% { opacity: 1; transform: scale(1.04); box-shadow: 0 0 0 0 rgba(99, 102, 255, .7); }
  64% { opacity: 1; transform: none; box-shadow: 0 0 0 14px rgba(99, 102, 255, 0); }
  93% { opacity: 1; }
  100% { opacity: .35; }
}

@keyframes ph-tab {
  0%, 20% { color: var(--fg); transform: translateY(-2px); }
  25%, 100% { color: var(--dim); transform: none; }
}

@keyframes marquee {
  to { transform: translateX(-50%); }
}

@keyframes laser {
  0%, 100% { transform: translateY(-48px); }
  50% { transform: translateY(48px); }
}

@keyframes blink {
  50% { opacity: .35; }
}

@keyframes focus {
  0%, 100% { transform: scale(1.16); opacity: .5; }
  40%, 70% { transform: scale(1); opacity: 1; }
}

@keyframes morph {
  33% { border-radius: 62% 38% 42% 58% / 52% 62% 38% 48%; transform: rotate(8deg); }
  66% { border-radius: 44% 56% 64% 36% / 38% 48% 52% 62%; transform: rotate(-6deg); }
}

@keyframes tag-pop {
  0%, 30% { opacity: 0; transform: scale(.5); }
  40%, 88% { opacity: 1; transform: none; }
  96%, 100% { opacity: 0; transform: scale(.8); }
}

@keyframes wave {
  0%, 100% { transform: scaleY(.2); }
  50% { transform: scaleY(1); }
}

@keyframes step-on {
  0%, 22% { border-color: var(--mint); background: rgba(46, 230, 166, .16); color: var(--mint); }
  28%, 100% { border-color: var(--line); background: transparent; color: var(--fg); }
}

@keyframes turn {
  to { --turn: 360deg; }
}

@keyframes halo {
  0%, 100% { box-shadow: 0 12px 28px -12px rgba(99, 102, 255, .9); }
  50% { box-shadow: 0 12px 38px -6px rgba(46, 230, 166, .8); }
}

@keyframes chip-on {
  0%, 10% { border-color: var(--mint); background: rgba(46, 230, 166, .16); transform: translateY(-3px); }
  16%, 100% { border-color: var(--line); background: rgba(255, 255, 255, .045); transform: none; }
}

@keyframes variant {
  0%, 12% { border-color: var(--violet); background: rgba(139, 92, 246, .2); transform: translateX(6px); }
  20%, 100% { border-color: var(--line); background: rgba(0, 0, 0, .25); transform: none; }
}

@keyframes wipe {
  from { clip-path: inset(0 100% 0 0); }
  to { clip-path: inset(0 0 0 0); }
}

@keyframes dot-ping {
  0% { box-shadow: 0 0 0 0 rgba(46, 230, 166, .7); }
  100% { box-shadow: 0 0 0 16px rgba(46, 230, 166, 0); }
}

@keyframes ring {
  0%, 100% { transform: rotate(0); }
  10%, 50% { transform: rotate(16deg); }
  30%, 70% { transform: rotate(-14deg); }
  85% { transform: rotate(6deg); }
}

@keyframes shake {
  25% { transform: translateX(-1.5px); }
  75% { transform: translateX(1.5px); }
}

@keyframes bubble {
  from { opacity: 0; transform: translateY(14px) scale(.92); }
  to { opacity: 1; transform: none; }
}

@keyframes typing {
  0%, 60%, 100% { transform: none; opacity: .4; }
  30% { transform: translateY(-5px); opacity: 1; }
}

@keyframes typing-out {
  to { height: 0; padding: 0; opacity: 0; }
}

@keyframes picked {
  40% { transform: scale(1.08); }
}

@keyframes heart {
  0%, 100% { transform: none; }
  12% { transform: scale(1.35); }
  24% { transform: scale(.95); }
  36% { transform: scale(1.18); }
}

@keyframes tab-on {
  0%, 20% { border-color: rgba(120, 140, 255, .6); background: linear-gradient(180deg, rgba(79, 124, 255, .24), rgba(139, 92, 246, .08)); transform: translateY(-6px); }
  26%, 100% { border-color: var(--line); background: linear-gradient(180deg, rgba(255, 255, 255, .06), rgba(255, 255, 255, .02)); transform: none; }
}

@keyframes tab-icon {
  0%, 20% { background: var(--grad); transform: rotate(-8deg) scale(1.08); }
  26%, 100% { background: rgba(255, 255, 255, .08); transform: none; }
}

@keyframes glow-breathe {
  50% { opacity: .55; transform: translateX(-50%) scale(1.12); }
}

@keyframes scroll-hint {
  0% { transform: none; opacity: 1; }
  80%, 100% { transform: translateY(16px); opacity: 0; }
}

@keyframes digit {
  0%, 100% { transform: none; }
  30% { transform: translateY(-14%) rotate(-6deg); }
  60% { transform: translateY(4%) rotate(3deg); }
}

@keyframes legal-in {
  from { opacity: 0; transform: translateY(22px); }
  to { opacity: 1; transform: none; }
}

@keyframes faq-open {
  from { opacity: 0; transform: translateY(-8px); }
  to { opacity: 1; transform: none; }
}

/* ----- Always on ----- */

.badge__dot::after {
  animation: ping 1.8s var(--ease) infinite;
}

.hero__glow--a {
  animation: drift-a 16s ease-in-out infinite;
}

.hero__glow--b {
  animation: drift-b 19s ease-in-out infinite;
}

.split__ch {
  animation: rise .9s var(--ease) calc(var(--i) * 26ms + 120ms) both;
}

.hero__line--grad .split__ch {
  animation: rise .9s var(--ease) calc(var(--i) * 26ms + 120ms) both, pan 9s linear calc(var(--i) * -.28s) infinite;
}

.hero .badge {
  animation: fade-up .8s var(--ease) both;
}

.hero__slogan {
  animation: fade-up .8s var(--ease) .75s both;
}

.hero__lead {
  animation: fade-up .8s var(--ease) .87s both;
}

.hero__copy .hero__actions {
  animation: fade-up .8s var(--ease) .99s both;
}

.hero__copy .store {
  animation: fade-up .8s var(--ease) 1.11s both;
}

.hero__points {
  animation: fade-up .8s var(--ease) 1.23s both;
}

.hero__visual .note {
  animation: fade-up .8s var(--ease) 1.4s both;
}

.btn--primary::after {
  animation: shine 4.6s var(--ease) infinite;
}

.btn--primary {
  animation: pan 14s linear infinite;
}

.phone {
  animation: phone-in 1.2s var(--ease) .35s both, phone-sway 7s ease-in-out 1.6s infinite;
}

.ph-type {
  animation: ph-type 12s linear infinite;
}

.ph-offers li {
  animation: ph-row 12s var(--ease) calc(var(--i) * 180ms) infinite both;
}

.ph-bar i {
  animation: ph-bar 12s var(--ease) calc(var(--i) * 180ms) infinite both;
}

.ph-best {
  animation: ph-pop 12s var(--ease) infinite both;
}

.ph-save {
  animation: ph-pop 12s var(--ease) .7s infinite both;
}

.ph-buy {
  animation: ph-buy 12s var(--ease) infinite both;
}

.ph-tab {
  animation: ph-tab 12s linear infinite;
}

.ph-tab:nth-child(1) { animation-delay: 0s; }
.ph-tab:nth-child(2) { animation-delay: 3s; }
.ph-tab:nth-child(3) { animation-delay: 6s; }
.ph-tab:nth-child(4) { animation-delay: 9s; }

.ph-tab.is-on {
  color: var(--dim);
}

.float {
  animation: pop .8s var(--spring) both, bob 6s ease-in-out infinite;
}

.float--1 { animation-delay: 1.5s, 2.3s; }
.float--2 { animation: pop .8s var(--spring) 1.8s both, bob-2 7s ease-in-out 2.6s infinite; }
.float--3 { animation-delay: 2.1s, 2.9s; animation-duration: .8s, 8s; }

.hero__scroll span {
  animation: scroll-hint 1.8s var(--ease) infinite;
}

.marquee__track {
  animation: marquee 38s linear infinite;
}

.marquee__track--reverse {
  animation-direction: reverse;
  animation-duration: 44s;
}

.marquee__track--slow {
  animation-duration: 70s;
}

.foot__track {
  animation: marquee 30s linear infinite;
}

.step__icon {
  animation: halo 5s ease-in-out calc(var(--d, 0ms) * 4) infinite;
}

.scanview__laser {
  animation: laser 2.6s ease-in-out infinite;
}

.scanview__code {
  animation: blink 1.3s steps(2, jump-none) infinite;
}

.photoview__focus {
  animation: focus 4.5s var(--ease) infinite;
}

.photoview__shape {
  animation: morph 9s ease-in-out infinite;
}

.photoview__tag {
  animation: tag-pop 4.5s var(--spring) calc(var(--i) * 220ms) infinite both;
}

.voiceview i {
  animation: wave 1.1s ease-in-out calc(var(--n) * -137ms) infinite;
}

.flow li {
  animation: step-on 5.6s var(--ease) calc(var(--i) * 1.4s) infinite;
}

.card--accent::before,
.plan--plus {
  animation: turn 6s linear infinite;
}

.filters__list li .chip {
  animation: chip-on 9.9s var(--ease) calc(var(--i) * .9s) infinite;
}

.exact__variants li {
  animation: variant 7.5s var(--ease) calc(var(--i) * 1.5s) infinite;
}

.hist__svg {
  animation: wipe 1.3s var(--ease) both;
}

.hist__dot {
  animation: pop .5s var(--spring) 1.1s both, dot-ping 1.8s ease-out 1.6s infinite;
}

.alert.is-reached .alert__bell {
  animation: ring 1s var(--ease) 2;
}

.alert.is-dropping .alert__price {
  animation: shake .16s linear infinite;
}

.ai__bubble--me {
  animation: bubble .45s var(--spring) both;
}

.ai__bubble--bot {
  animation: bubble .45s var(--spring) .35s both;
}

.ai__typing {
  display: flex;
  height: 22px;
  overflow: hidden;
  animation: typing-out .3s var(--ease) 1.25s forwards;
}

.ai__typing i {
  animation: typing 1s ease-in-out infinite;
}

.ai__typing i:nth-child(2) { animation-delay: .15s; }
.ai__typing i:nth-child(3) { animation-delay: .3s; }

.ai__answer {
  animation: fade-up .5s var(--ease) 1.45s both;
}

.ai__criteria li {
  animation: pop .45s var(--spring) calc(var(--i) * 90ms + 1.6s) both;
}

.basket__cell.is-picked {
  animation: picked .5s var(--spring);
}

.fan li > .ico {
  animation: heart 7s var(--ease) calc(var(--i) * 1s) infinite;
}

.deal::after {
  animation: shine 6s var(--ease) calc(var(--d, 0ms) * 6) infinite;
}

.tab {
  animation: tab-on 8s var(--ease) calc(var(--i) * 2s) infinite;
}

.tab__icon {
  animation: tab-icon 8s var(--ease) calc(var(--i) * 2s) infinite;
}

.vision__glow {
  animation: glow-breathe 9s ease-in-out infinite;
}

.vision__line:nth-child(3) {
  background-size: 300% 100%;
  animation: pan 8s linear infinite;
}

.nf__code span {
  display: inline-block;
  animation: digit 3.2s var(--ease) infinite;
}

.nf__code span:nth-child(2) { animation-delay: .25s; }
.nf__code span:nth-child(3) { animation-delay: .5s; }

.legal__back,
.legal__title,
.legal__updated,
.legal__intro,
.nf__title,
.nf__text {
  animation: legal-in .8s var(--ease) both;
}

.legal__title,
.nf__title { animation-delay: .08s; }
.legal__updated,
.nf__text { animation-delay: .16s; }
.legal__intro { animation-delay: .24s; }

.legal__section {
  animation: legal-in .8s var(--ease) calc(var(--i) * 90ms + .32s) both;
}

.faq__item[open] .faq__answer {
  animation: faq-open .45s var(--ease) both;
}

.menu:popover-open .menu__links a {
  animation: fade-up .55s var(--ease) calc(var(--i) * 45ms + 120ms) both;
}

.menu:popover-open .menu__foot {
  animation: fade-up .55s var(--ease) .55s both;
}

/* Press and hover. */
.card,
.step,
.bullets li,
.trust li,
.fan li,
.sheet li {
  transition: border-color .4s, translate .5s var(--ease), opacity .7s var(--ease), scale .7s var(--ease), box-shadow .4s;
}

@media (hover: hover) {
  .btn:hover {
    transform: translateY(-2px);
  }

  .btn--primary:hover {
    box-shadow: 0 16px 40px -10px rgba(99, 102, 255, .95);
  }

  .btn--ghost:hover {
    border-color: var(--fg);
  }

  .chip--button:hover {
    border-color: var(--line-2);
    transform: translateY(-2px);
  }

  .card:hover,
  .step:hover,
  .bullets li:hover,
  .trust li:hover,
  .fan li:hover,
  .sheet li:hover,
  .bento__item:hover,
  .deal:hover {
    border-color: rgba(140, 160, 255, .45);
  }

  .nav__burger:hover {
    background: rgba(255, 255, 255, .14);
  }

  .langs__link:hover {
    color: var(--fg);
  }
}

/* Tilted by the pointer (the browser bundle sets the angles). */
[data-tilt] {
  transform: perspective(700px) rotateX(var(--rx, 0deg)) rotateY(var(--ry, 0deg));
  transition: transform .5s var(--ease), border-color .4s;
}

[data-parallax] {
  translate: 0 calc(var(--scroll, 0) * -46px);
}

.hero__glow--b,
.hero__canvas {
  translate: 0 calc(var(--scroll, 0) * 70px);
}

/* ----- With the browser bundle: what waits for the scroll ----- */

.motion [data-reveal] {
  opacity: 0;
  translate: 0 30px;
  transition: opacity .8s var(--ease) var(--d, 0ms), translate .9s var(--ease) var(--d, 0ms), scale .9s var(--spring) var(--d, 0ms), border-color .4s, box-shadow .4s;
}

.motion [data-reveal="left"] {
  translate: -26px 0;
}

.motion [data-reveal="right"] {
  translate: 26px 0;
}

.motion [data-reveal="scale"] {
  translate: 0 0;
  scale: .82;
}

.motion [data-reveal="fade"] {
  translate: 0 0;
}

.motion [data-reveal].is-in {
  opacity: 1;
  translate: 0 0;
  scale: 1;
}

.motion [data-reveal] :is(.checks, .tags, .filters__list, .exact__variants, .offer__list) > li,
.motion :is(.sheet, .fan, .ladder)[data-reveal] > li {
  opacity: 0;
}

.motion [data-reveal].is-in :is(.checks, .tags, .filters__list, .offer__list) > li,
.motion :is(.sheet, .fan, .ladder)[data-reveal].is-in > li {
  animation: fade-up .6s var(--ease) calc(var(--i, 0) * 50ms + 180ms) both;
}

.motion [data-reveal].is-in .exact__variants > li {
  animation: fade-up .6s var(--ease) calc(var(--i, 0) * 50ms + 180ms) both, variant 7.5s var(--ease) calc(var(--i) * 1.5s + 1s) infinite;
}

.motion [data-reveal].is-in .checks .ico {
  animation: pop .5s var(--spring) calc(var(--i, 0) * 50ms + 320ms) both;
}

.motion [data-reveal] .offer__bar i,
.motion .ladder[data-reveal] .ladder__bar {
  transform: scaleX(0);
}

.motion [data-reveal].is-in .offer__bar i,
.motion .ladder[data-reveal].is-in .ladder__bar {
  animation: grow 1.1s var(--ease) calc(var(--i, 0) * 110ms + 420ms) both;
}

.motion [data-reveal].is-in .offer__badge {
  animation: pop .6s var(--spring) .9s both;
}

.motion .trust [data-reveal].is-in .trust__check {
  animation: pop .6s var(--spring) calc(var(--d, 0ms) + 250ms) both;
}

.motion .count.is-counting {
  display: inline-block;
  animation: shake .2s linear 6;
}

/* Sections out of sight stop their loops. */
.motion [data-live]:not(.is-live) *,
.motion [data-live]:not(.is-live) *::before,
.motion [data-live]:not(.is-live) *::after {
  animation-play-state: paused !important;
}

/* From one page to the next. */
::view-transition-old(root),
::view-transition-new(root) {
  animation-duration: .4s;
  animation-timing-function: cubic-bezier(.2, .8, .2, 1);
}

@media (prefers-reduced-motion: reduce) {
  html {
    scroll-behavior: auto;
  }

  *,
  *::before,
  *::after {
    animation: none !important;
    transition: none !important;
  }

  .motion [data-reveal],
  .motion [data-reveal] li,
  .motion [data-reveal] :is(.offer__bar i, .ladder__bar) {
    opacity: 1 !important;
    translate: 0 0 !important;
    scale: 1 !important;
    transform: none !important;
  }

  .ai__typing {
    display: none;
  }

  [data-parallax],
  .hero__glow--b,
  .hero__canvas {
    translate: 0 0;
  }

  .ph-tab.is-on {
    color: var(--fg);
  }
}
"#;

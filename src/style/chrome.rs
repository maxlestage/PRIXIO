//! Around the content: the header, the menu, the hero, the footer and the other pages.

pub const CSS: &str = r#"
/* ----- Reading progress ----- */

.progress {
  position: fixed;
  inset: 0 0 auto 0;
  z-index: 60;
  height: 3px;
  background: var(--grad);
  transform: scaleX(var(--progress, 0));
  transform-origin: 0 50%;
  pointer-events: none;
}

/* ----- Header ----- */

.nav {
  position: fixed;
  inset: 0 0 auto 0;
  z-index: 50;
  padding: 10px var(--gutter);
  transition: transform .5s var(--ease);
}

.nav.is-hidden {
  transform: translateY(-110%);
}

.nav__inner {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  width: min(100%, 1120px);
  min-height: 54px;
  margin-inline: auto;
  padding: 6px 8px 6px 14px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: rgba(10, 12, 20, .62);
  -webkit-backdrop-filter: blur(18px) saturate(1.5);
  backdrop-filter: blur(18px) saturate(1.5);
  transition: background-color .4s, border-color .4s, box-shadow .4s;
}

.nav.is-scrolled .nav__inner {
  border-color: var(--line-2);
  background: rgba(10, 12, 20, .86);
  box-shadow: 0 14px 40px -18px #000;
}

.brand {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  font: 800 1.12rem/1 var(--display);
  letter-spacing: .02em;
}

.brand .mark {
  transition: transform .6s var(--spring);
}

.brand:hover .mark,
.brand:active .mark {
  transform: rotate(-10deg) scale(1.08);
}

.nav__links {
  display: none;
}

.nav__tools {
  display: flex;
  align-items: center;
  gap: 8px;
}

.nav__cta,
.langs--nav {
  display: none;
}

.nav__burger {
  display: inline-grid;
  place-items: center;
  width: 44px;
  height: 44px;
  padding: 0;
  border: 1px solid var(--line);
  border-radius: 50%;
  background: rgba(255, 255, 255, .06);
  font-size: 1.15rem;
  transition: transform .35s var(--spring), background-color .3s;
}

.nav__burger:active {
  transform: scale(.9);
}

.langs {
  display: inline-flex;
  padding: 3px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: rgba(255, 255, 255, .04);
}

.langs__link {
  display: inline-grid;
  place-items: center;
  min-width: 40px;
  min-height: 36px;
  padding-inline: 10px;
  border-radius: 999px;
  color: var(--muted);
  font-size: .8rem;
  font-weight: 650;
  letter-spacing: .05em;
  transition: color .3s, background-color .3s;
}

.langs__link.is-current {
  background: rgba(255, 255, 255, .13);
  color: var(--fg);
}

/* ----- Menu (a popover) ----- */

.menu {
  position: fixed;
  inset: 0;
  width: 100%;
  height: 100%;
  max-width: none;
  max-height: none;
  margin: 0;
  padding: 10px var(--gutter) 28px;
  border: 0;
  background: rgba(7, 8, 15, .9);
  -webkit-backdrop-filter: blur(26px);
  backdrop-filter: blur(26px);
  color: var(--fg);
  overflow: hidden auto;
  overscroll-behavior: contain;
  opacity: 0;
  transform: translateY(-14px) scale(.985);
  transition: opacity .35s var(--ease), transform .45s var(--ease), overlay .45s allow-discrete, display .45s allow-discrete;
}

.menu:popover-open {
  display: grid;
  grid-template-rows: auto 1fr auto;
  gap: 18px;
  opacity: 1;
  transform: none;
}

@starting-style {
  .menu:popover-open {
    opacity: 0;
    transform: translateY(-14px) scale(.985);
  }
}

.menu::backdrop {
  background: transparent;
}

.menu__head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 56px;
  padding: 6px 8px 6px 14px;
}

.menu__links {
  display: grid;
  align-content: center;
  gap: 2px;
}

.menu__links a {
  display: grid;
  grid-template-columns: auto 1fr auto;
  align-items: center;
  gap: 14px;
  padding: 13px 10px;
  border-bottom: 1px solid var(--line);
  font: 700 clamp(1.5rem, 7.4vw, 2.2rem)/1.1 var(--display);
  letter-spacing: -.03em;
}

.menu__links .ico {
  color: var(--dim);
  font-size: 1.1rem;
  transition: transform .4s var(--spring), color .3s;
}

.menu__links a:active .ico {
  transform: translateX(6px);
  color: var(--mint);
}

.menu__num {
  color: var(--dim);
  font: 600 .78rem/1 var(--font);
  letter-spacing: .08em;
}

.menu__foot {
  display: grid;
  justify-items: start;
  gap: 14px;
  padding-inline: 10px;
}

.menu__slogan {
  color: var(--muted);
  font-size: .95rem;
}

/* ----- Hero ----- */

.hero {
  position: relative;
  padding: 108px 0 56px;
  overflow: hidden;
  overflow: clip;
}

.hero__canvas {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  opacity: .9;
  pointer-events: none;
}

.hero__glow {
  position: absolute;
  width: 78vw;
  max-width: 620px;
  aspect-ratio: 1;
  border-radius: 50%;
  filter: blur(70px);
  opacity: .5;
  pointer-events: none;
}

.hero__glow--a {
  top: -18%;
  left: -24%;
  background: radial-gradient(circle, var(--blue), transparent 68%);
}

.hero__glow--b {
  right: -30%;
  bottom: 4%;
  background: radial-gradient(circle, var(--violet), transparent 68%);
}

.hero__inner {
  position: relative;
  display: grid;
  gap: 44px;
}

.hero__copy {
  display: grid;
  justify-items: start;
  gap: 18px;
}

.hero__title {
  font-size: clamp(2.7rem, 12.4vw, 5.6rem);
  font-weight: 800;
  line-height: .98;
  letter-spacing: -.045em;
}

.hero__line {
  display: block;
}

.split__word {
  display: inline-block;
  white-space: nowrap;
}

.split__ch {
  display: inline-block;
}

.hero__line--grad .split__ch {
  background: linear-gradient(90deg, #7aa0ff, #b79bff, #2ee6a6, #7aa0ff);
  background-size: 300% 100%;
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
  padding-bottom: .12em;
}

.hero__slogan {
  font: 650 clamp(1.15rem, 5.4vw, 1.7rem)/1.2 var(--display);
  letter-spacing: -.02em;
}

.hero__lead {
  max-width: 34rem;
  color: var(--muted);
  font-size: clamp(1rem, 4vw, 1.14rem);
}

.hero__actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 12px;
}

.hero__points {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 18px;
  color: var(--muted);
  font-size: .92rem;
}

.hero__points li {
  display: inline-flex;
  align-items: center;
  gap: 7px;
}

.hero__points .ico {
  color: var(--mint);
  stroke-width: 2.6;
}

.hero__visual {
  position: relative;
  display: grid;
  justify-items: center;
  gap: 18px;
  padding-inline: 4px;
}

.hero__visual .note {
  text-align: center;
}

.hero__scroll {
  display: none;
}

/* The phone, drawn in CSS. */
.phone {
  position: relative;
  width: min(100%, 300px);
  padding: 10px;
  border: 1px solid rgba(255, 255, 255, .2);
  border-radius: 46px;
  background: linear-gradient(160deg, #262a3d, #0c0e17 55%);
  box-shadow: 0 40px 90px -30px rgba(79, 124, 255, .75), 0 0 0 1px #000 inset, 0 2px 0 rgba(255, 255, 255, .18) inset;
}

.phone__island {
  position: absolute;
  top: 20px;
  left: 50%;
  z-index: 2;
  width: 84px;
  height: 24px;
  border-radius: 999px;
  background: #000;
  transform: translateX(-50%);
}

.phone__screen {
  display: grid;
  gap: 10px;
  padding: 46px 12px 10px;
  border-radius: 37px;
  background: radial-gradient(120% 60% at 50% 0, rgba(79, 124, 255, .28), transparent 70%), #0b0d16;
  font-size: .78rem;
  overflow: hidden;
}

.ph-search {
  display: flex;
  align-items: center;
  gap: 8px;
  min-height: 38px;
  padding: 8px 12px;
  border: 1px solid var(--line-2);
  border-radius: 14px;
  background: rgba(255, 255, 255, .08);
  font-weight: 600;
}

.ph-search .ico {
  color: var(--muted);
}

.ph-type {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.ph-meta {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  color: var(--dim);
  font-size: .66rem;
}

.ph-best {
  position: relative;
  display: grid;
  gap: 2px;
  padding: 12px;
  border-radius: 16px;
  background: linear-gradient(135deg, rgba(46, 230, 166, .22), rgba(79, 124, 255, .16));
  border: 1px solid rgba(46, 230, 166, .4);
}

.ph-best small {
  color: var(--muted);
  font-size: .66rem;
}

.ph-best b {
  font: 800 1.5rem/1.1 var(--display);
  letter-spacing: -.03em;
  font-variant-numeric: tabular-nums;
}

.ph-pill {
  position: absolute;
  top: 10px;
  right: 10px;
  padding: 3px 8px;
  border-radius: 999px;
  background: var(--mint);
  color: #04130d;
  font-size: .6rem;
  font-weight: 750;
}

.ph-offers {
  display: grid;
  gap: 6px;
}

.ph-offers li {
  display: grid;
  grid-template-columns: auto 1fr auto;
  align-items: center;
  gap: 8px;
  font-variant-numeric: tabular-nums;
}

.ph-vendor {
  color: var(--muted);
}

.ph-bar {
  height: 6px;
  border-radius: 999px;
  background: rgba(255, 255, 255, .07);
  overflow: hidden;
}

.ph-bar i {
  display: block;
  width: var(--w);
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, var(--blue), var(--violet));
  transform-origin: 0 50%;
}

.ph-offers li:first-child .ph-bar i {
  background: var(--mint);
}

.ph-offers li:first-child b {
  color: var(--mint);
}

.ph-save {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
  padding: 8px 12px;
  border-radius: 12px;
  background: rgba(255, 255, 255, .06);
}

.ph-save small {
  color: var(--muted);
  font-size: .68rem;
}

.ph-save b {
  color: var(--mint);
  font-size: 1rem;
}

.ph-buy {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 7px;
  min-height: 38px;
  border-radius: 13px;
  background: var(--grad);
  font-weight: 650;
}

.ph-tabs {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 2px;
  padding-top: 8px;
  border-top: 1px solid var(--line);
}

.ph-tab {
  display: grid;
  justify-items: center;
  gap: 2px;
  color: var(--dim);
  font-size: .56rem;
  white-space: nowrap;
}

.ph-tab .ico {
  font-size: .95rem;
}

.ph-tab.is-on {
  color: var(--fg);
}

/* What floats around the phone: under it on a phone, around it with more room. */
.hero__floats {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 14px 12px;
}

.float {
  z-index: 3;
  display: inline-flex;
  align-items: center;
  gap: 7px;
  padding: 8px 12px;
  border: 1px solid var(--line-2);
  border-radius: 14px;
  background: rgba(16, 19, 32, .82);
  -webkit-backdrop-filter: blur(12px);
  backdrop-filter: blur(12px);
  box-shadow: 0 16px 34px -16px #000;
  font-size: .76rem;
  font-weight: 600;
  line-height: 1.2;
}

.float .ico {
  color: var(--mint);
}


/* ----- Marquee ----- */

.marquee {
  display: grid;
  gap: 12px;
  padding-block: 22px;
  overflow: hidden;
  -webkit-mask-image: linear-gradient(90deg, transparent, #000 12%, #000 88%, transparent);
  mask-image: linear-gradient(90deg, transparent, #000 12%, #000 88%, transparent);
}

.marquee__track {
  display: flex;
  width: max-content;
}

.marquee__half {
  display: flex;
  flex: none;
  gap: 12px;
  padding-right: 12px;
}

.marquee__half li {
  display: inline-flex;
  align-items: center;
  gap: 9px;
  padding: 10px 18px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: rgba(255, 255, 255, .04);
  font-weight: 550;
  white-space: nowrap;
}

.marquee__half .ico {
  color: var(--violet);
}

.marquee--soft .marquee__half .ico {
  color: var(--mint);
}

/* ----- Footer ----- */

.foot {
  position: relative;
  margin-top: 40px;
  padding-bottom: 28px;
  border-top: 1px solid var(--line);
  background: linear-gradient(180deg, rgba(79, 124, 255, .07), transparent 320px);
  overflow: hidden;
  overflow: clip;
}

.foot__word {
  padding-block: 18px 6px;
  overflow: hidden;
  -webkit-mask-image: linear-gradient(90deg, transparent, #000 15%, #000 85%, transparent);
  mask-image: linear-gradient(90deg, transparent, #000 15%, #000 85%, transparent);
}

.foot__track {
  display: flex;
  width: max-content;
  gap: .3em;
  font: 800 clamp(4.5rem, 24vw, 12rem)/.9 var(--display);
  letter-spacing: -.05em;
  color: transparent;
  -webkit-text-stroke: 1px rgba(255, 255, 255, .2);
}

.foot__track span {
  padding-right: .3em;
}

.foot__top {
  display: grid;
  gap: 28px;
  padding-block: 28px;
}

.foot__brand {
  display: grid;
  justify-items: start;
  gap: 12px;
}

.foot__slogan {
  font: 700 1.3rem/1.2 var(--display);
  letter-spacing: -.02em;
}

.foot__about {
  max-width: 30rem;
  color: var(--muted);
}

.foot__status {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  color: var(--muted);
  font-size: .86rem;
}

.foot__app {
  display: grid;
  justify-items: start;
  gap: 12px;
  padding: 20px;
  border: 1px solid var(--line);
  border-radius: var(--radius);
  background: rgba(255, 255, 255, .035);
}

.foot__app h3,
.foot__col h3 {
  color: var(--dim);
  font: 650 .78rem/1.2 var(--font);
  letter-spacing: .12em;
  text-transform: uppercase;
}

.foot__app p {
  color: var(--muted);
}

.foot__hint {
  font-size: .82rem;
}

.foot__cols {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 30px 18px;
  padding-block: 28px;
  border-top: 1px solid var(--line);
}

.foot__col {
  display: grid;
  align-content: start;
  gap: 14px;
}

.foot__col ul {
  display: grid;
  gap: 2px;
}

.foot__col a {
  display: inline-block;
  padding-block: 7px;
  color: var(--muted);
  line-height: 1.3;
  background: linear-gradient(currentColor, currentColor) 0 calc(100% - 4px) / 0 1px no-repeat;
  transition: color .3s, background-size .45s var(--ease);
}

.foot__col a:hover,
.foot__col a:focus-visible,
.foot__col a[aria-current] {
  color: var(--fg);
  background-size: 100% 1px;
}

.foot__badges {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  padding-block: 22px;
  border-top: 1px solid var(--line);
}

.foot__notes {
  display: grid;
  gap: 10px;
  padding-block: 22px;
  border-top: 1px solid var(--line);
}

.foot__note {
  color: var(--dim);
  font-size: .78rem;
  line-height: 1.5;
}

.foot__bottom {
  display: grid;
  gap: 12px;
  padding-top: 22px;
  border-top: 1px solid var(--line);
  color: var(--muted);
  font-size: .86rem;
}

.foot__made a {
  text-decoration: underline;
  text-decoration-color: var(--line-2);
  text-underline-offset: 4px;
}

.foot__up {
  display: inline-flex;
  align-items: center;
  justify-self: start;
  gap: 8px;
  min-height: 44px;
  padding: 8px 16px;
  border: 1px solid var(--line-2);
  border-radius: 999px;
  color: var(--fg);
  font-weight: 600;
}

/* ----- Legal pages ----- */

.legal,
.nf {
  position: relative;
  min-height: 78vh;
  padding: 120px 0 60px;
}

.legal::before,
.nf::before {
  content: "";
  position: absolute;
  top: -120px;
  left: 50%;
  width: min(120vw, 760px);
  aspect-ratio: 1;
  border-radius: 50%;
  background: radial-gradient(circle, rgba(79, 124, 255, .3), transparent 65%);
  transform: translateX(-50%);
  pointer-events: none;
}

.legal .wrap,
.nf .wrap {
  position: relative;
  display: grid;
  justify-items: start;
  gap: 18px;
}

.legal__back {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  min-height: 44px;
  color: var(--muted);
  font-weight: 600;
}

.legal__back .ico {
  transform: rotate(180deg);
}

.legal__title {
  font-size: clamp(2rem, 9vw, 3.4rem);
  font-weight: 800;
}

.legal__updated {
  color: var(--dim);
  font-size: .86rem;
}

.legal__intro {
  color: var(--muted);
  font-size: 1.1rem;
}

.legal__section {
  display: grid;
  gap: 8px;
  width: 100%;
  padding: 20px;
  border: 1px solid var(--line);
  border-radius: var(--radius);
  background: rgba(255, 255, 255, .035);
}

.legal__section h2 {
  font-size: 1.2rem;
  letter-spacing: -.015em;
}

.legal__section p {
  color: var(--muted);
}

/* ----- Not found ----- */

.nf .wrap {
  justify-items: center;
  text-align: center;
}

.nf__code {
  display: flex;
  gap: .04em;
  font: 800 clamp(6rem, 34vw, 13rem)/.9 var(--display);
  letter-spacing: -.06em;
}

.nf__code span {
  background: var(--grad);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
}

.nf__title {
  font-size: clamp(1.6rem, 7vw, 2.6rem);
}

.nf__text {
  color: var(--muted);
}

.nf .hero__actions {
  justify-content: center;
}

@media (min-width: 480px) {
  .langs--nav {
    display: inline-flex;
  }
}

@media (min-width: 640px) {
  .nav__cta {
    display: inline-flex;
  }

  .phone {
    width: 320px;
  }

  .hero__floats {
    display: contents;
  }

  .float {
    position: absolute;
    font-size: .86rem;
  }

  .float--1 {
    top: -2%;
    left: calc(50% - 250px);
  }

  .float--2 {
    top: 13%;
    right: calc(50% - 262px);
  }

  .float--3 {
    bottom: 13%;
    left: calc(50% - 268px);
  }

  .foot__top {
    grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr);
    align-items: start;
  }

  .foot__cols {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }

  .foot__bottom {
    grid-template-columns: 1fr auto auto;
    align-items: center;
  }
}

@media (min-width: 1000px) {
  .nav__links {
    display: flex;
    gap: 4px;
  }

  .nav__links a {
    padding: 9px 12px;
    border-radius: 999px;
    color: var(--muted);
    font-size: .92rem;
    font-weight: 550;
    transition: color .3s, background-color .3s;
  }

  .nav__links a:hover,
  .nav__links a.is-active {
    background: rgba(255, 255, 255, .08);
    color: var(--fg);
  }

  .nav__burger {
    display: none;
  }

  .menu__head .nav__burger {
    display: inline-grid;
  }

  .hero {
    padding: 150px 0 90px;
  }

  .hero__inner {
    grid-template-columns: minmax(0, 1.15fr) minmax(0, .85fr);
    align-items: center;
  }

  .hero__scroll {
    position: absolute;
    bottom: 22px;
    left: 50%;
    display: block;
    width: 26px;
    height: 42px;
    border: 1px solid var(--line-2);
    border-radius: 999px;
    transform: translateX(-50%);
  }

  .hero__scroll span {
    position: absolute;
    top: 8px;
    left: 50%;
    width: 4px;
    height: 8px;
    margin-left: -2px;
    border-radius: 999px;
    background: var(--fg);
  }

  .foot__cols {
    grid-template-columns: repeat(5, minmax(0, 1fr));
  }
}
"#;

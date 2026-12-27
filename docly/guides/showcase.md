---
title: Showcase
description: Four R packages with a look of their own, and the CSS behind each one.
layout: landing
---

These four sites are made with the same program, from the usual files of an R package. What sets them apart is a home page and one CSS file each. khisr, cancerscreening and kpp2019 are moving to these designs, so their live sites may still have the old one.

## khisr: DHIS2 data in R

Every question to DHIS2 has a what, a when and a where. Each has its own colour, in the banner and on the rest of the page.

![The home page of khisr, with a call to get_analytics() and the table it returns](/images/showcase/khisr-light.webp#light)
![The home page of khisr, with a call to get_analytics() and the table it returns](/images/showcase/khisr-dark.webp#dark)

:::facts
- **Its colours** The cream and blue of the package's logo
- **Its letters** A serif for headings, from fonts that readers already have
- **Its picture** An SVG drawing of one function call and its table
:::

[Visit the site](https://khisr.damurka.com)

:::details See its CSS
```css title="docly/theme.css"
/* khisr: the logo's cream and blue, with a serif for its headings.
   What, when and where have a colour each, the same in the banner and below it. */
:root {
  --accent: #23689f; --bg: #fffdfa; --text: #1c2b3a; --band: #fff7ec; --border: #ece0d0;
  --what: #23689f; --when: #a8480a; --where: #2f6f3e;
  --display: "Sitka Heading", "Iowan Old Style", Charter, Georgia, serif;
  --h1-size: 40px; --home-h2-size: 32px; --heading-weight: 700; --brand-size: 19px;
  --hero-bg: radial-gradient(circle at 85% 20%, #ffe9cc, transparent 55%), #fff3e2; --hero-text: #1c2b3a; --hero-link: #1c2b3a;
  --hero-button: #23689f; --hero-button-text: #fff; --hero-size: clamp(38px, 4.4vw, 56px);
}
:root[data-theme="dark"] {
  --accent: #7ab8ea; --bg: #131a22; --text: #f1ece4; --band: #18212b; --border: #2b3947;
  --what: #7ab8ea; --when: #f3a567; --where: #86cf98;
  --hero-bg: radial-gradient(circle at 85% 20%, #22364a, transparent 55%), #17222e; --hero-text: #fff7ec; --hero-link: #fff7ec;
  --hero-button: #7ab8ea; --hero-button-text: #0d1720;
}
.brand img { height: 32px; }

/* the picture in the banner has a card of its own */
.hero-top .hero-art img { border: 0; border-radius: 0; box-shadow: none; background: none; }

/* what, when and where */
.full-page .facts strong { font-size: 24px; }
.full-page .fact { border-top-width: 4px; }
.full-page .fact:nth-child(1) { border-color: var(--what); } .full-page .fact:nth-child(1) strong { color: var(--what); }
.full-page .fact:nth-child(2) { border-color: var(--when); } .full-page .fact:nth-child(2) strong { color: var(--when); }
.full-page .fact:nth-child(3) { border-color: var(--where); } .full-page .fact:nth-child(3) strong { color: var(--where); }
```
:::

## cancerscreening: Kenya's cancer screening data

Teal, pink and blue stand for the three cancers in the package's charts. The site uses them the same way.

![The home page of cancerscreening, with a chart of how many people to screen each year](/images/showcase/cancerscreening-light.webp#light)
![The home page of cancerscreening, with a chart of how many people to screen each year](/images/showcase/cancerscreening-dark.webp#dark)

:::facts
- **Its colours** Lavender for all cancers, and one colour for each
- **Its banner** A gradient, with a line of three colours under it
- **Its chart** Real targets, worked out by the package's own functions
:::

[Visit the site](https://cancerscreening.damurka.com)

:::details See its CSS
```css title="docly/theme.css"
/* cancerscreening: the ribbon's lavender, for all cancers.
   Cervical is teal, breast is pink and colorectal is blue, as in the package's charts. */
:root {
  --accent: #6a42b8; --bg: #fff; --text: #221833; --band: var(--bg);
  --cervical: #1c7a6f; --breast: #c2255c; --colorectal: #1d6fa5;
  --h1-size: 40px; --home-h2-size: 32px; --heading-weight: 750; --brand-size: 18px;
  --hero-bg: linear-gradient(120deg, #2c1a4f, #54309a); --hero-text: #fff; --hero-link: #fff;
  --hero-button: #fff; --hero-button-text: #3b2173; --hero-size: clamp(38px, 4.4vw, 56px);
}
:root[data-theme="dark"] {
  --accent: #b79bf2; --bg: #15111d; --cervical: #5cc9bb; --breast: #f783ac; --colorectal: #74bdeb;
  --hero-bg: linear-gradient(120deg, #1c1230, #3a2270);
}
.brand img { height: 34px; }

/* a line in the three colours under the banner */
.hero-top { position: relative; }
.hero-top::after {
  content: ""; position: absolute; left: calc(50% - 50vw); width: 100vw; bottom: 0; height: 6px;
  background: linear-gradient(90deg, var(--cervical) 0 33.4%, var(--breast) 0 66.7%, var(--colorectal) 0);
}

/* the picture sits on the banner, without a frame */
.hero-top .hero-art img { border: 0; border-radius: 0; box-shadow: none; background: none; }

/* the three figures, each in its cancer's colour */
.full-page .facts strong { display: block; font-size: 34px; font-weight: 750; line-height: 1.15; }
.full-page .fact { border-top-width: 5px; }
.full-page .fact:nth-child(1) { border-color: var(--cervical); } .full-page .fact:nth-child(1) strong { color: var(--cervical); }
.full-page .fact:nth-child(2) { border-color: var(--breast); } .full-page .fact:nth-child(2) strong { color: var(--breast); }
.full-page .fact:nth-child(3) { border-color: var(--colorectal); } .full-page .fact:nth-child(3) strong { color: var(--colorectal); }
```
:::

## kpp2019: Kenya's population projections

The data has a story, so the home page tells it: big figures, a chart by age, then code to ask your own questions.

![The home page of kpp2019, with a bar chart of Kenya's population from 2020 to 2045](/images/showcase/kpp2019-light.webp#light)
![The home page of kpp2019, with a bar chart of Kenya's population from 2020 to 2045](/images/showcase/kpp2019-dark.webp#dark)

:::facts
- **Its colours** Black, red, white and green, from Kenya's flag
- **Its header** The flag's stripes along the top of every page
- **Its answers** Tabs that hold a question, its code and its result
:::

[Visit the site](https://kpp2019.damurka.com)

:::details See its CSS
```css title="docly/theme.css"
/* Kenya's flag: black, red, white and green, as in the package's logo. */
:root {
  --accent: #0a6b3b; --bg: #fff; --text: #141414;
  --red: #b9151f; --band: var(--bg);
  --h1-size: 40px; --home-h2-size: 32px; --heading-weight: 750; --brand-size: 18px;
  --hero-bg: #141414; --hero-text: #fff; --hero-link: #fff; --hero-button: #c81d28; --hero-button-text: #fff;
  --hero-size: clamp(38px, 4.6vw, 60px);
}
:root[data-theme="dark"] { --bg: #111412; --hero-bg: #0a0c0b; }

/* the flag's stripes along the top of the page */
.header::before {
  content: ""; position: absolute; inset: 0 0 auto; height: 5px;
  background: linear-gradient(90deg, #141414 0 32%, #fff 0 34%, var(--red) 0 66%, #fff 0 68%, #0a6b3b 0);
}
:root[data-theme="dark"] .header::before { background: linear-gradient(90deg, #000 0 32%, #fff 0 34%, var(--red) 0 66%, #fff 0 68%, #0a6b3b 0); }
.brand img { height: 34px; }

/* the year in the banner's title is underlined in red */
.hero-top h1 strong { font-weight: inherit; box-shadow: inset 0 -.16em #c81d28; }
/* the growing bars sit on the banner, without a frame */
.hero-top .hero-art img { border: 0; border-radius: 0; box-shadow: none; background: none; }

/* the three figures */
.full-page .facts strong { display: block; color: var(--link); font-size: 34px; font-weight: 750; line-height: 1.15; }

/* notes in green rather than blue */
.callout { --c: var(--accent); }
```
:::

## quire: a report builder for Shiny apps

A tool is best shown, so its picture takes the full width, like a sheet of paper on a desk.

![The home page of quire, with the report builder open on a page with a chart](/images/showcase/quire-light.webp#light)
![The home page of quire, with the report builder open on a page with a chart](/images/showcase/quire-dark.webp#dark)

:::facts
- **Its colours** Paper, ink and the builder's own red
- **Its letters** The fonts that come with the package
- **Its banner** Text in the middle, with the picture under it
:::

[See the package](https://github.com/damurka/quire-r)

:::details See its CSS
```css title="docly/theme.css"
/* quire: paper and ink, with the builder's own fonts and its red. */
@font-face { font-family: "Source Sans"; src: url(/fonts/source-sans-3-400-latin.woff2) format("woff2"); font-weight: 400; font-display: swap; }
@font-face { font-family: "Source Sans"; src: url(/fonts/source-sans-3-600-latin.woff2) format("woff2"); font-weight: 600; font-display: swap; }
@font-face { font-family: "Source Sans"; src: url(/fonts/source-sans-3-700-latin.woff2) format("woff2"); font-weight: 700; font-display: swap; }
@font-face { font-family: "Source Serif"; src: url(/fonts/source-serif-4-600-latin.woff2) format("woff2"); font-weight: 600 800; font-display: swap; }

:root {
  --accent: #8f3f46; --bg: #fffefc; --text: #23201d; --band: #fffefc; --border: #e6e0d8;
  --font: "Source Sans", "Segoe UI", system-ui, sans-serif;
  --display: "Source Serif", Georgia, serif;
  --text-size: 17px; --h1-size: 42px; --home-h2-size: 34px; --heading-weight: 600; --brand-size: 21px;
  --hero-bg: linear-gradient(#f1ece4 0 72%, var(--bg) 72%); --hero-text: #23201d; --hero-link: #23201d;
  --hero-button: #8f3f46; --hero-button-text: #fff; --hero-size: clamp(40px, 5vw, 64px);
}
:root[data-theme="dark"] {
  --accent: #e3a0a5; --bg: #191715; --text: #f3eee7; --band: #191715; --border: #36312c;
  --hero-text: #f3eee7; --hero-link: #f3eee7; --hero-bg: linear-gradient(#24201d 0 72%, var(--bg) 72%);
  --hero-button: #e3a0a5; --hero-button-text: #2a1113;
}

/* the banner: words in the middle, and the builder under them like a sheet on a desk */
.hero-top.hero-top { grid-template-columns: minmax(0, 1fr); gap: 40px; padding-bottom: 24px; }
.hero-top .hero-text { max-width: 760px; margin: 0 auto; text-align: center; }
.hero-top .hero-text .buttons { justify-content: center; }
.hero-top .hero-art img { border: 1px solid var(--border); border-radius: 12px; box-shadow: 0 24px 60px -20px rgb(60 30 20 / .35); }
.hero-top h1 strong { font-weight: inherit; color: var(--accent); }
```
:::

## Make one like these

:::steps
### Start your settings
```r
docly::init_site()
```

### Name your CSS file and your pages
```yaml title="_docly.yml"
customCss: docly/theme.css
guides: docly/guides
publicDir: docly/public
```

### Choose three colours
```css title="docly/theme.css"
:root {
  --accent: #23689f;
  --bg: #fffdfa;
  --text: #1c2b3a;
}
```

Docly works out the rest, with a dark theme too.

### Look at it while you change it
```r
docly::preview_site()
```
:::

:::cards
- [Change the look](articles/look.md): Themes, a logo, fonts and colours.
- [Your own home page](articles/pages.md): Banners, figures, steps and cards.
- :icon[github] [Show us yours](https://github.com/damurka/docly-r/issues): Send a link, and it can be added here.
:::

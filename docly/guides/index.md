---
title: Documentation websites for R packages
sidebar_label: Docly for R
description: Docly for R is a free package that turns your help pages, vignettes, README and NEWS into a documentation website.
---

:::hero A website from the package you **already have**
Docly turns your help pages, vignettes, README and NEWS into a fast, searchable site. You don't leave R.

:::buttons
- [Get started](articles/docly.md)
- [See the functions](reference/index.md)
:::

![An R help page on a site made with Docly, with its usage and arguments](/images/r-help-light.webp#light)
![An R help page on a site made with Docly, with its usage and arguments](/images/r-help-dark.webp#dark)
:::

## Start in a minute

:::steps
### Install it
```r
install.packages("docly", repos = c(
  "https://damurka.r-universe.dev",
  "https://cloud.r-project.org"
))

# The program that makes the sites. You do this once.
docly::install_docly()
```

### Build your site
In your package's folder:

```r
docly::build_site()
```

The site opens in your browser, and its files are in the `dist` folder.
:::

## If you know pkgdown, you know Docly

The functions have the same names, and the groups in your `_pkgdown.yml` are used.

| To do this | Use |
|---|---|
| Build the whole site | `build_site()` |
| See it change while you write | `preview_site()` |
| Find broken links and other problems | `check_site()` |
| Start `_docly.yml`, for the theme and other settings | `init_site()` |

[Move from pkgdown](articles/pkgdown.md)

## What you get

:::facts
- :icon[play] **Real results** The code in your vignettes runs, so readers see its results and plots.
- :icon[search] **Found in one key** Press `/` to search every help page and article.
- :icon[refresh] **A live preview** Save a file, and the page reloads.
- :icon[palette] **Yours to style** Seven themes in light and dark, or your own fonts and colours.
- :icon[sparkle] **Ready for AI tools** Every page is also Markdown, listed in `llms.txt`.
- :icon[heart] **Free** At work too. There's no account, and you host the site yourself.
:::

## Go further

:::cards
- [Results and plots](articles/results.md): See a vignette that ran, with its plot and table.
- [Preview and check](articles/preview.md): Watch your site change, and find broken links.
- [Group your pages](articles/organise.md): Sort functions and articles so people find them.
- [Change the look](articles/look.md): Themes, a logo, links and your own colours.
- [Your own pages](articles/pages.md): A home page like this one.
- :icon[star] [Showcase](showcase.md): Four packages, each with its own look.
- [Publish it](articles/publish.md): GitHub Pages, or any web host.
:::

:::tip
This site is built with Docly, from [the package's own files](https://github.com/damurka/docly-r). For APIs, Markdown sites and every setting, see [Docly's documentation](https://docly.damurka.com).
:::

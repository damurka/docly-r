# Docly for R

[![R-universe version](https://damurka.r-universe.dev/docly/badges/version)](https://damurka.r-universe.dev/docly)

Turn your R package into a documentation website, from the files it already has. The functions have the same names as in pkgdown, and the groups in your `_pkgdown.yml` are used. You don't need Node.js.

## Install

```r
install.packages("docly", repos = c(
  "https://damurka.r-universe.dev",
  "https://cloud.r-project.org"
))

# The program that makes the sites, once
docly::install_docly()
```

## Use

In your package's folder:

```r
library(docly)

build_site()     # the whole site, in the dist folder
preview_site()   # see it change while you write
check_site()     # find broken links and other problems
init_site()      # start _docly.yml, for the theme and other settings
```

[Get started](https://docly-r.damurka.com/articles/docly/) shows the rest, and [docly.damurka.com](https://docly.damurka.com) has every setting.

## All Docly packages

| Package | For | Code and issues |
|---|---|---|
| [`@damurka/docly`](https://www.npmjs.com/package/@damurka/docly) | The command line, Node.js and static sites | [docly-js](https://github.com/damurka/docly-js) |
| [`Docly.AspNetCore`](https://www.nuget.org/packages/Docly.AspNetCore) | ASP.NET Core | [docly-dotnet](https://github.com/damurka/docly-dotnet) |
| [Docly for R](https://docly-r.damurka.com) | R packages | [docly-r](https://github.com/damurka/docly-r) |

## Help and contributing

Report a problem or suggest a change in [issues](https://github.com/damurka/docly-r/issues). To send a change, read [the contributing guide](.github/CONTRIBUTING.md). Everyone here follows the [code of conduct](.github/CODE_OF_CONDUCT.md).

## Licence

This package has the MIT licence. The Docly program that `install_docly()` downloads has the [Elastic License 2.0](https://github.com/damurka/docly-js/blob/main/LICENSE).

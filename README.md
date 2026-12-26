# Docly for R

Turn your R package into a documentation website, from the files it already has. The functions have the same names as in pkgdown, and the groups in your `_pkgdown.yml` are used. You don't need Node.js.

## Install

```r
# install.packages("pak")
pak::pak("damurka/docly-r")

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

## Licence

This package has the MIT licence. The Docly program that `install_docly()` downloads has the [Elastic License 2.0](https://github.com/damurka/docly-js/blob/main/LICENSE).

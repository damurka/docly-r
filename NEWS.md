# docly 0.1.4

These need Docly 0.9.0. To get it, run `install_docly(force = TRUE)`.

* `development: auto` in `_docly.yml` puts the site of a version in development in `/dev/`, beside the released one.
* Also from Docly 0.9.0: a blog, videos, versions of your guides, pages in Arabic, and search that forgives typing mistakes.
* A guide to the PDF book.

# docly 0.1.3

* `lastUpdated: true` in `_docly.yml` shows when each help page, vignette and other page last changed, from Git. This needs Docly 0.6.8.

# docly 0.1.2

These need Docly 0.6.7.

* The changelog shows the day each version came out on CRAN.
* R code in the text of help pages (`\Sexpr`) runs, and the site shows what it gives.
* Examples in `\dontrun{}` have the title "Not run", also among examples that ran.
* Source links are right when the package is in a folder of its repository.
* Also from Docly 0.6.7: source links, links in code, tabs, citations, and redirects from your old pkgdown addresses.

# docly 0.1.1

* The version in `DESCRIPTION` is beside the package's name, and the logo in `man/figures` is in the header. Both need Docly 0.6.3.
* The About page links to your package on CRAN, when it is there. This needs Docly 0.6.4.
* The line at the bottom of each page links to the code of conduct. This needs Docly 0.6.4.
* To update Docly itself, run `install_docly(force = TRUE)`.

# docly 0.1.0

First version.

* `install_docly()` downloads the Docly program. You need neither Node.js nor npm.
* `build_site()` builds a site from an R package, an OpenAPI document or Markdown files. `build_reference()`, `build_articles()`, `build_home()` and `build_news()` build one part.
* The code in vignettes and the examples of help pages are run, so the site shows their results, plots and tables.
* The site has pages for the authors, the citation, the license, the contributing guide and the code of conduct, and links to the source code.
* `preview_site()` shows the site while you write, and knits a vignette again when you save it.
* `check_site()` finds problems.
* `_docly.yml` has all the settings: the look, the links, and the groups of functions and articles. `init_site()` starts one. The groups in `_pkgdown.yml` are used when it has none.

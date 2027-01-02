#' Build a documentation site
#'
#' Makes the whole site as files that any web host can serve. In an R package,
#' the README becomes the home page, `man/` the reference, `vignettes/` the
#' articles and `NEWS.md` the changelog. The authors, citation and license get
#' pages too. The look, the links and the groups of
#' functions come from `_docly.yml`, which [init_site()] makes. The groups in
#' `_pkgdown.yml` are used when `_docly.yml` has none.
#'
#' Run `devtools::document()` first when you use roxygen2, because the help
#' pages are read from `man/`.
#'
#' @section Vignettes:
#' The code in `.Rmd` and `.qmd` vignettes is run with 'knitr', so that the site
#' shows its results and plots. This happens in a temporary copy of the package,
#' and each vignette has an R process of its own. In the same session, only the
#' vignettes that changed are run again.
#'
#' * A vignette uses your package as it is in the folder when 'pkgload' is
#'   installed, and the installed package otherwise.
#' * When a vignette's code fails, you get a warning, and the site shows the code
#'   without results.
#' * A vignette with a knitted `.md` file of your own beside it isn't run: that
#'   file is used.
#'
#' @section Examples:
#' The examples of your help pages are run in the same way, so that the site
#' shows what they give. As in `R CMD check`, code in `\dontrun{}` isn't run, and
#' code in `\dontshow{}` is run but not shown. The examples in `\donttest{}` are
#' run. When an example fails, you get a warning, and its page shows only the
#' code.
#'
#' R code in the text of a help page (`\Sexpr{}`) is run too, unless both `knit`
#' and `examples` are `FALSE`.
#'
#' @section CRAN:
#' When your package is on CRAN, the site's About page links to it there. To find
#' out, a build asks cran.r-project.org for the package of that name, and compares
#' its web and email addresses with yours. The changelog then shows the day CRAN
#' had each version, from crandb.r-pkg.org. Without internet, there is neither. To
#' turn this off, use `options(docly.cran = FALSE)`.
#'
#' @section Options:
#' Name an option of Docly in `...`, with `_` in place of `-`. A path is
#' relative to `path`. These are the most useful:
#'
#' * `out`: the folder to write. The default is `"dist"`.
#' * `base`: the path the site is served from, such as `"/mypackage"` on GitHub
#'   Pages.
#' * `site_url`: the site's address, such as `"https://example.com"`. It is
#'   needed for `sitemap.xml`.
#' * `title`: the site's title.
#' * `spec`: an OpenAPI document to add, as a file or an address.
#' * `guides`: a folder of Markdown files to add.
#' * `strict = TRUE`: stop when a link leads nowhere.
#'
#' Settings such as the theme go in a file: see [init_site()], and
#' <https://docly.damurka.com> for all of them.
#'
#' @param path The folder of the package or project.
#' @param preview Open the site in the browser afterwards? This starts
#'   [preview_site()]. `NA`, the default, does so in an interactive session.
#' @param knit Run the code in the vignettes, to show its results? Use `FALSE`
#'   for a faster build that shows only the code.
#' @param examples Run the examples of the help pages, to show their results? Use
#'   `FALSE` when they are slow, or need something that isn't there.
#' @param ... Options for Docly. See below.
#' @return The folder with the site, invisibly.
#' @seealso [build_reference()] and the others to build one part,
#'   [check_site()] to find problems.
#' @export
#' @examplesIf docly::docly_is_installed()
#' # A small package to try it on
#' pkg <- file.path(tempdir(), "mypackage")
#' dir.create(pkg)
#' writeLines(
#'   c("Package: mypackage", "Title: An Example", "Version: 0.1.0"),
#'   file.path(pkg, "DESCRIPTION")
#' )
#' writeLines(c("# mypackage", "", "Hello."), file.path(pkg, "README.md"))
#'
#' site <- build_site(pkg, preview = FALSE)
#' list.files(site)
#'
#' unlink(pkg, recursive = TRUE)
build_site <- function(path = ".", preview = NA, knit = TRUE, examples = TRUE, ...) {
  if (!is.logical(preview) || length(preview) != 1) {
    abort("{.arg preview} must be {.code TRUE}, {.code FALSE} or {.code NA}.")
  }
  path <- check_path(path)
  built <- run_build(path, list(...), knit_what(knit, examples))
  report(built)
  cli::cli_alert_success("Wrote {built$pages} page{?s} to {.path {built$out}}")
  if (is.na(preview)) preview <- interactive()
  if (preview) preview_site(path, knit = knit, examples = examples, ...)
  invisible(built$out)
}

#' Build one part of a site
#'
#' These write only some of the pages, into the folder of an earlier
#' [build_site()]:
#'
#' * `build_reference()`: the help pages
#' * `build_articles()`: the vignettes
#' * `build_home()`: the home page, from the README
#' * `build_news()`: the changelog, from `NEWS.md`
#'
#' The other pages stay as they are, so their menus don't show pages you added
#' since. Run [build_site()] before you publish.
#'
#' @inheritParams build_site
#' @param ... Options for Docly, as in [build_site()]. Use the same ones.
#' @return The folder with the site, invisibly.
#' @name build_parts
#' @examplesIf docly::docly_is_installed()
#' pkg <- file.path(tempdir(), "mypackage")
#' dir.create(pkg)
#' writeLines(
#'   c("Package: mypackage", "Title: An Example", "Version: 0.1.0"),
#'   file.path(pkg, "DESCRIPTION")
#' )
#' writeLines(c("# mypackage 0.1.0", "", "* First version."), file.path(pkg, "NEWS.md"))
#'
#' build_home(pkg)
#' build_news(pkg)
#'
#' unlink(pkg, recursive = TRUE)
NULL

#' @rdname build_parts
#' @export
build_reference <- function(path = ".", examples = TRUE, ...) {
  build_part(path, "reference", "No help pages were found in {.path man}.", list(...), knit_what(FALSE, examples))
}

#' @rdname build_parts
#' @export
build_articles <- function(path = ".", knit = TRUE, ...) {
  build_part(path, "articles", "No vignettes were found in {.path vignettes}.", list(...), knit_what(knit, FALSE))
}

#' @rdname build_parts
#' @export
build_home <- function(path = ".", ...) {
  build_part(path, "", "Docly made no home page.", list(...))
}

#' @rdname build_parts
#' @export
build_news <- function(path = ".", ...) {
  build_part(path, "changelog", "There is no {.path NEWS.md}.", list(...))
}

run_build <- function(path, options, knit = NULL) {
  check_docly()
  options <- with_knitted(path, options, "build", knit)
  result <- run_docly(site_args("build", path, options), path)
  if (result$status != 0) stop_with("Docly couldn't build the site.", failure(result))
  built <- read_output(result)
  # Knitting has already said which vignettes have no results, and why.
  if ("vignettes" %in% knit) built$notes <- without_knit_note(built$notes)
  built
}

without_knit_note <- function(notes) notes[!grepl("Docly doesn't run R", notes, fixed = TRUE)]

check_flag <- function(flag, name = deparse(substitute(flag))) {
  if (!is.logical(flag) || length(flag) != 1 || is.na(flag)) {
    abort("{.arg {name}} must be {.code TRUE} or {.code FALSE}.")
  }
  flag
}

report <- function(built) {
  for (note in built$notes) cli::cli_alert_warning("{note}")
  if (length(built$links)) {
    cli::cli_alert_warning("Links that lead nowhere:")
    for (link in built$links) cli::cli_li("{link}")
  }
}

# Every page's menu lists the whole site, so all of it is built, elsewhere, and
# only the asked part is kept.
build_part <- function(path, part, none, options, knit = NULL) {
  path <- check_path(path)
  out <- output_folder(path, options)
  check_docly()
  options <- with_knitted(path, options, "build", knit)
  options$out <- withr::local_tempdir("docly-site-")
  built <- run_build(path, options)
  if (length(knit)) built$notes <- without_knit_note(built$notes)

  # The site of a version in development is in a folder of its own.
  site <- if (is.na(built$out)) options$out else built$out
  if (identical(basename(site), "dev") && !file.exists(file.path(options$out, "index.html"))) out <- file.path(out, "dev")

  page <- find_page(site, part)
  if (is.null(page)) abort(none)
  # The part's own files, then what every page needs.
  own <- if (nzchar(part)) c(page, paste0(page, ".md")) else c("index.html", "index.md")
  copy_into(site, out, c(own, "_assets", "specs", "search.json", "man", "vignettes"))
  report(built)

  pages <- if (nzchar(part)) length(html_pages(file.path(options$out, page))) else 1L
  cli::cli_alert_success("Wrote {pages} page{?s} to {.path {out}}")
  invisible(out)
}

html_pages <- function(folder) list.files(folder, "^index\\.html$", recursive = TRUE)

# Where a part is in the site: "reference", or "guides/reference" when
# `guidesRoute` puts the pages in a folder. NULL when there is none.
find_page <- function(site, part) {
  files <- html_pages(site)
  if (!nzchar(part)) return(if ("index.html" %in% files) "." else NULL)
  found <- files[endsWith(paste0("/", files), paste0("/", part, "/index.html"))]
  if (length(found)) dirname(found[[which.min(nchar(found))]]) else NULL
}

copy_into <- function(from, to, files) {
  for (file in files[file.exists(file.path(from, files))]) {
    target <- dirname(file.path(to, file))
    dir.create(target, recursive = TRUE, showWarnings = FALSE)
    file.copy(file.path(from, file), target, recursive = TRUE, overwrite = TRUE)
  }
}

# The folder Docly would write: from the options, or the settings file.
output_folder <- function(path, options) {
  out <- options$out
  config <- if (is.null(options$config)) find_config(path) else options$config
  if (is.null(out) && !is.null(config) && grepl("\\.(json|ya?ml)$", config)) {
    lines <- withr::with_dir(path, readLines(config, warn = FALSE, encoding = "UTF-8"))
    text <- paste(lines, collapse = "\n")
    pattern <- if (grepl("json$", config)) {
      '"out"\\s*:\\s*"([^"\\\\]+)"'
    } else {
      '(?m)^out:[ \\t]+["\']?([^"\'#\\n]*[^"\'#\\s])'
    }
    found <- regmatches(text, regexec(pattern, text, perl = TRUE))[[1]]
    if (length(found)) out <- found[[2]]
  }
  if (is.null(out)) out <- "dist"
  absolute_path(out, path)
}

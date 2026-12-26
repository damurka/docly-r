#' Start a settings file for a site
#'
#' Creates `_docly.yml`, where the site's settings go: its theme, address, links
#' at the top, and the groups of its functions. You need it only to change
#' something. The other functions find it by themselves.
#'
#' In an R package, the file starts with a link to its GitHub repository when
#' `DESCRIPTION` has one. The groups in your `_pkgdown.yml` are used until
#' `_docly.yml` has groups of its own. The settings file, and the `docly` and
#' `dist` folders, are also added to `.Rbuildignore`, so that they stay out of
#' the built package. Put your logo and pages in the `docly` folder.
#'
#' Elsewhere, the file is for the OpenAPI document in the folder, such as
#' `openapi.json`.
#'
#' A site whose settings are in `docly/docly.config.json` or `docly.config.json`
#' works too. `_docly.yml` is used when there are both.
#'
#' @inheritParams build_site
#' @return The path of the new file, invisibly.
#' @seealso <https://docly.damurka.com> for every setting.
#' @export
#' @examples
#' pkg <- file.path(tempdir(), "mypackage")
#' dir.create(pkg)
#' writeLines(
#'   c("Package: mypackage", "URL: https://github.com/me/mypackage"),
#'   file.path(pkg, "DESCRIPTION")
#' )
#'
#' settings <- init_site(pkg)
#' writeLines(readLines(settings))
#'
#' unlink(pkg, recursive = TRUE)
init_site <- function(path = ".") {
  path <- check_path(path)
  existing <- find_config(path)
  if (!is.null(existing)) {
    abort("This site already has a settings file: {.path {file.path(path, existing)}}")
  }

  lines <- c("# Every setting: https://docly.damurka.com/configure/options/", "")
  if (is_r_package(path)) {
    lines <- c(lines, "themePreset: default", github_link(path), group_example(path))
  } else {
    specs <- c("openapi.json", "openapi.yaml", "openapi.yml", "swagger.json", "swagger.yaml", "swagger.yml")
    spec <- specs[file.exists(file.path(path, specs))]
    if (!length(spec)) {
      abort(c(
        "{.path {path}} is neither an R package nor a folder with an OpenAPI document.",
        i = "Docly looks for a {.path DESCRIPTION} file, or for {.path openapi.json} or {.path openapi.yaml}."
      ))
    }
    lines <- c(lines, paste("spec:", spec[[1]]), "themePreset: default")
  }

  file <- file.path(path, "_docly.yml")
  write_lines(lines, file)
  cli::cli_alert_success("Created {.path {file}}")
  if (is_r_package(path)) ignore_in_build(path)
  cli::cli_alert_info("See every setting at {.url https://docly.damurka.com/configure/options/}")
  invisible(file)
}

# The groups, ready to uncomment. Not when _pkgdown.yml may have them.
group_example <- function(path) {
  if (any(file.exists(file.path(path, c("_pkgdown.yml", "_pkgdown.yaml", "pkgdown", "inst/_pkgdown.yml"))))) {
    return(c("", "# The groups of your functions come from _pkgdown.yml. To move them, copy its", "# reference and articles here."))
  }
  c(
    "",
    "# Put your functions in groups. Without this, they are in one list.",
    "# reference:",
    "#   - title: Get data",
    "#     contents:",
    "#       - starts_with(\"get_\")"
  )
}

# The package's GitHub repository as a link for the top of the page, or NULL.
github_link <- function(path) {
  fields <- read.dcf(file.path(path, "DESCRIPTION"), fields = c("URL", "BugReports"))
  urls <- unlist(strsplit(fields[!is.na(fields)], "[,[:space:]]+"))
  repository <- grep("^https?://github\\.com/[^/]+/[^/#]+", urls, value = TRUE)
  if (!length(repository)) return(NULL)
  url <- sub("^(https?://github\\.com/[^/]+/[^/#]+).*$", "\\1", repository[[1]])
  c("", "headerLinks:", "  - text: GitHub", paste("    url:", url), "    icon: github")
}

ignore_in_build <- function(path) {
  file <- file.path(path, ".Rbuildignore")
  have <- if (file.exists(file)) readLines(file, warn = FALSE) else character()
  missing <- setdiff(c("^_docly\\.yml$", "^docly$", "^dist$"), have)
  if (!length(missing)) return(invisible())
  write_lines(c(have, missing), file)
  cli::cli_alert_success("Added {.val {missing}} to {.path .Rbuildignore}")
}

# The same line ends on every system.
write_lines <- function(lines, file) {
  connection <- file(file, open = "wb")
  on.exit(close(connection))
  writeLines(enc2utf8(lines), connection, sep = "\n", useBytes = TRUE)
}

#' Start an options file for a site
#'
#' Creates `docly/docly.config.json`, where the site's settings go: its theme,
#' address, links at the top, and more. You need it only to change something. The
#' other functions find it by themselves.
#'
#' In an R package, the file is for that package, with a link to its GitHub
#' repository when `DESCRIPTION` has one. The `docly` and `dist` folders are
#' also added to `.Rbuildignore`, so that they stay out of the built package.
#' Elsewhere, the file is for the OpenAPI document in the folder, such as
#' `openapi.json`.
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
#' config <- init_site(pkg)
#' writeLines(readLines(config))
#'
#' unlink(pkg, recursive = TRUE)
init_site <- function(path = ".") {
  path <- check_path(path)
  existing <- find_config(path)
  if (!is.null(existing)) {
    abort("This site already has an options file: {.path {file.path(path, existing)}}")
  }

  if (is_r_package(path)) {
    settings <- c(rPackage = json_string(".."), headerLinks = github_link(path))
  } else {
    specs <- c("openapi.json", "openapi.yaml", "openapi.yml", "swagger.json", "swagger.yaml", "swagger.yml")
    spec <- specs[file.exists(file.path(path, specs))]
    if (!length(spec)) {
      abort(c(
        "{.path {path}} is neither an R package nor a folder with an OpenAPI document.",
        i = "Docly looks for a {.path DESCRIPTION} file, or for {.path openapi.json} or {.path openapi.yaml}."
      ))
    }
    settings <- c(spec = json_string(paste0("../", spec[[1]])))
  }
  settings <- c(settings, themePreset = json_string("default"))

  dir.create(file.path(path, "docly"), showWarnings = FALSE)
  file <- file.path(path, "docly", "docly.config.json")
  lines <- paste0("  ", json_string(names(settings)), ": ", settings)
  write_lines(c("{", paste0(lines, c(rep(",", length(lines) - 1), "")), "}"), file)
  cli::cli_alert_success("Created {.path {file}}")

  if (is_r_package(path)) ignore_in_build(path)
  cli::cli_alert_info("See every setting at {.url https://docly.damurka.com/configure/options/}")
  invisible(file)
}

json_string <- function(x) {
  x <- gsub("\\", "\\\\", x, fixed = TRUE)
  paste0('"', gsub('"', '\\"', x, fixed = TRUE), '"')
}

# The package's GitHub repository as a link for the top of the page, or NULL.
github_link <- function(path) {
  fields <- read.dcf(file.path(path, "DESCRIPTION"), fields = c("URL", "BugReports"))
  urls <- unlist(strsplit(fields[!is.na(fields)], "[,[:space:]]+"))
  repository <- grep("^https?://github\\.com/[^/]+/[^/#]+", urls, value = TRUE)
  if (!length(repository)) return(NULL)
  url <- sub("^(https?://github\\.com/[^/]+/[^/#]+).*$", "\\1", repository[[1]])
  sprintf('[{ "text": "GitHub", "url": %s, "icon": "github" }]', json_string(url))
}

ignore_in_build <- function(path) {
  file <- file.path(path, ".Rbuildignore")
  have <- if (file.exists(file)) readLines(file, warn = FALSE) else character()
  missing <- setdiff(c("^docly$", "^dist$"), have)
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

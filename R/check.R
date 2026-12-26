#' Find problems in a site
#'
#' Checks the files a site is made from, and builds the site in a temporary
#' folder to follow its links. Your files aren't changed, and the code in your
#' vignettes and examples isn't run.
#'
#' @section What is checked:
#' * `"settings"`: the groups in `_docly.yml` or `_pkgdown.yml` name help pages
#'   and vignettes that exist, and the file can be read.
#' * `"rd"`: the `.Rd` files in `man/`, with [tools::checkRd()].
#' * `"link"`: links that lead nowhere. After the first 30, only their number is
#'   given.
#' * `"site"`: other problems, such as a missing image, or a site that can't be
#'   built.
#'
#' @inheritParams build_site
#' @param ... Options for Docly, as in [build_site()].
#' @return A data frame with a row for each problem, and no rows when there are
#'   none. Its columns are:
#'   * `type`: the kind of problem, as above
#'   * `file`: the file, or the page for a link
#'   * `line`: the line in the file, or `NA`
#'   * `problem`: what is wrong
#' @export
#' @examplesIf docly::docly_is_installed()
#' pkg <- file.path(tempdir(), "mypackage")
#' dir.create(pkg)
#' writeLines(
#'   c("Package: mypackage", "Title: An Example", "Version: 0.1.0"),
#'   file.path(pkg, "DESCRIPTION")
#' )
#' writeLines("See [the guide](guide.md).", file.path(pkg, "README.md"))
#'
#' check_site(pkg)
#'
#' unlink(pkg, recursive = TRUE)
check_site <- function(path = ".", ...) {
  path <- check_path(path)
  check_docly()
  found <- rbind(
    check_rd_files(path),
    check_built_site(path, list(...))
  )
  rownames(found) <- NULL
  if (nrow(found)) {
    cli::cli_alert_warning("Found {nrow(found)} problem{?s}.")
  } else {
    cli::cli_alert_success("No problems found.")
  }
  found
}

problems <- function(type = character(), file = character(), line = NA_integer_, problem = character()) {
  n <- length(problem)
  data.frame(
    type = rep_len(type, n), file = rep_len(file, n),
    line = rep_len(as.integer(line), n), problem = problem,
    stringsAsFactors = FALSE
  )
}

one_line <- function(text) trimws(gsub("\\s+", " ", paste(cli::ansi_strip(text), collapse = " ")))

check_rd_files <- function(path) {
  files <- list.files(file.path(path, "man"), "\\.[Rr]d$", full.names = TRUE)
  do.call(rbind, c(list(problems()), lapply(files, check_rd_file)))
}

check_rd_file <- function(file) {
  # A file that can't be read gives warnings, and then sometimes an error.
  text <- character()
  tryCatch(
    withCallingHandlers(
      text <- c(text, as.character(tools::checkRd(file))),
      warning = function(w) {
        text <<- c(text, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) text <<- c(text, conditionMessage(e))
  )
  text <- unique(vapply(text, one_line, "", USE.NAMES = FALSE))
  text <- sub("^checkRd: (\\(-?\\d+\\) )?", "", text[nzchar(text)], perl = TRUE)
  # "name.Rd:12-14: what is wrong"
  parts <- regmatches(text, regexec("^.*?\\.[Rr]d:(\\d+)(?:-\\d+)?: (.*)$", text, perl = TRUE))
  has_line <- lengths(parts) > 0
  line <- rep(NA_integer_, length(text))
  line[has_line] <- as.integer(vapply(parts[has_line], `[[`, "", 2))
  text[has_line] <- vapply(parts[has_line], `[[`, "", 3)
  problems("rd", paste0("man/", basename(file)), line, text)
}

check_built_site <- function(path, options) {
  options$out <- withr::local_tempdir("docly-check-")
  options$strict <- NULL
  result <- run_docly(site_args("build", path, options), path)
  if (result$status != 0) {
    return(problems("site", NA_character_, problem = one_line(failure(result))))
  }
  built <- read_output(result)
  # The vignettes aren't knitted here, so this is no problem.
  notes <- without_knit_note(built$notes)
  rbind(site_problems(notes), link_problems(built$links))
}

first_group <- function(pattern, text) {
  parts <- regmatches(text, regexec(pattern, text, perl = TRUE))
  vapply(parts, function(p) if (length(p)) p[[2]] else NA_character_, "")
}

settings_files <- c("_docly.yml", "_docly.yaml", "_pkgdown.yml", "_pkgdown.yaml")

# "README.md: the image x.png wasn't found."
site_problems <- function(notes) {
  file <- first_group("^([^ :]+\\.\\w+)\\b", notes)
  type <- ifelse(basename(file) %in% settings_files, "settings", "site")
  problems(type, file, problem = notes)
}

# "index.md and 2 more: /guide  (the page has no such heading)", and perhaps "and 5 more"
link_problems <- function(links) {
  file <- first_group("^(.+?): ", links)
  url <- ifelse(is.na(file), links, substring(links, nchar(file) + 3))
  problems("link", file, problem = sprintf("This link leads nowhere: %s", url))
}

# What Docly can't know from the package's files. DESCRIPTION doesn't say whether a
# package is on CRAN, so it is looked up there: Docly then adds "View on CRAN" to
# the About page, and the day of each release to the changelog. The third is the
# package's folder in its repository, and the fourth the package that a copy is
# of, where the dates of its pages are. Older programs ignore these.
docly_environment <- function(args, path) {
  package <- sub("^--r-package=", "", grep("^--r-package=", args, value = TRUE))
  if (!length(package)) return(NULL)
  package <- absolute_path(package[[1]], path)
  original <- copied_from(package)
  about <- c(
    if (is_on_cran(package)) c(DOCLY_ON_CRAN = "true", DOCLY_CRAN_RELEASES = cran_releases(package)),
    DOCLY_SOURCE_FOLDER = source_folder(original),
    if (original != package) c(DOCLY_SOURCE_PACKAGE = original)
  )
  if (length(about)) c("current", about)
}

# The folder below the one with .git: "." when it is the same, and NULL without.
source_folder <- function(package) {
  package <- normalizePath(package, winslash = "/", mustWork = FALSE)
  folder <- package
  while (!file.exists(file.path(folder, ".git"))) {
    if (dirname(folder) == folder) return(NULL)
    folder <- dirname(folder)
  }
  if (folder == package) "." else substring(package, nchar(sub("/$", "", folder)) + 2)
}

# The answers for this session, so that each package is looked up once.
on_cran <- new.env(parent = emptyenv())

is_on_cran <- function(package) {
  file <- file.path(package, "DESCRIPTION")
  ours <- tryCatch(read.dcf(file), error = function(e) NULL)
  if (isFALSE(getOption("docly.cran")) || is.null(ours) || !"Package" %in% colnames(ours)) return(FALSE)
  # Another package can have the same name, so its people or addresses must be
  # the same too. Without any there is nothing to compare, and nothing is asked.
  marks <- package_marks(ours)
  if (!length(marks)) return(FALSE)
  key <- paste(c(ours[1, "Package"], marks), collapse = " ")
  if (is.null(on_cran[[key]])) {
    theirs <- cran_description(ours[1, "Package"])
    # No internet: the next build asks again.
    if (is.null(theirs)) return(FALSE)
    on_cran[[key]] <- any(marks %in% package_marks(theirs))
  }
  on_cran[[key]]
}

# When CRAN had each version, as "1.0.0=2026-01-31,1.1.0=2026-03-01". NULL when
# there is no changelog to put them in, or they can't be had.
cran_releases <- function(package) {
  if (!file.exists(file.path(package, "NEWS.md"))) return(NULL)
  name <- read.dcf(file.path(package, "DESCRIPTION"), "Package")[[1]]
  key <- paste("releases", name)
  if (is.null(on_cran[[key]])) on_cran[[key]] <- read_timeline(cran_timeline(name))
  on_cran[[key]]
}

# From {"timeline":{"1.0.0":"2026-01-31T10:00:00+00:00"}}
read_timeline <- function(text) {
  timeline <- regmatches(text, regexpr('"timeline":\\{[^}]*\\}', text))
  found <- unlist(regmatches(timeline, gregexpr('"[0-9][0-9.-]*":"[0-9]{4}-[0-9]{2}-[0-9]{2}', timeline)))
  if (length(found)) paste(gsub('"', "", sub('":"', "=", found)), collapse = ",")
}

# R-hub's list of CRAN's releases: CRAN itself has only a page to read.
cran_timeline <- function(name) {
  withr::local_options(timeout = 5)
  file <- withr::local_tempfile()
  tryCatch(
    {
      utils::download.file(paste0("https://crandb.r-pkg.org/", name, "/all"), file, quiet = TRUE, mode = "wb")
      paste(readLines(file, warn = FALSE, encoding = "UTF-8"), collapse = "")
    },
    error = function(e) character(), warning = function(w) character()
  )
}

# The email addresses and the web addresses in a DESCRIPTION, in small letters.
package_marks <- function(description) {
  fields <- intersect(c("Authors@R", "Maintainer", "URL", "BugReports"), colnames(description))
  text <- tolower(paste(description[1, fields], collapse = " "))
  found <- unlist(regmatches(text, gregexpr("[a-z0-9._%+-]+@[a-z0-9.-]+\\.[a-z]+|https?://[^][[:space:],<>()\"']+", text)))
  unique(sub("/+$", "", sub("/issues/*$", "", found[!grepl("cran\\.r-project\\.org", found)])))
}

# CRAN's copy: an empty one when the package isn't there, and NULL when CRAN
# can't be reached.
cran_description <- function(name) {
  withr::local_options(timeout = 5)
  file <- withr::local_tempfile()
  problem <- NULL
  keep <- function(condition) {
    problem <<- c(problem, conditionMessage(condition))
    if (inherits(condition, "warning")) invokeRestart("muffleWarning")
  }
  address <- paste0("https://cran.r-project.org/web/packages/", name, "/DESCRIPTION")
  try(withCallingHandlers(
    utils::download.file(address, file, quiet = TRUE, mode = "wb"),
    warning = keep, error = keep
  ), silent = TRUE)
  if (any(grepl("404", problem))) return(matrix(character(), 1, 0))
  if (length(problem)) return(NULL)
  tryCatch(read.dcf(file), error = function(e) NULL)
}

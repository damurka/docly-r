# DESCRIPTION doesn't say whether a package is on CRAN, so it is looked up there.
# Docly then adds "View on CRAN" to the About page. Older programs ignore this.
docly_environment <- function(args, path) {
  package <- sub("^--r-package=", "", grep("^--r-package=", args, value = TRUE))
  if (!length(package)) return(NULL)
  if (is_on_cran(absolute_path(package[[1]], path))) c("current", DOCLY_ON_CRAN = "true")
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

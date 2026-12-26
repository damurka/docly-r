# A package in a temporary folder, deleted when the test ends.
local_package <- function(files = list(), env = parent.frame()) {
  path <- normalizePath(withr::local_tempdir("docly-test-", .local_envir = env), winslash = "/")
  defaults <- list(
    "DESCRIPTION" = c(
      "Package: mypackage", "Title: An Example", "Version: 0.1.0",
      "URL: https://github.com/me/mypackage"
    ),
    "README.md" = c("# mypackage", "", "Hello, see `add()`."),
    "NEWS.md" = c("# mypackage 0.1.0", "", "* First version."),
    "man/add.Rd" = c(
      "\\name{add}", "\\alias{add}", "\\title{Add two numbers}",
      "\\description{Adds them.}", "\\usage{add(x, y)}",
      "\\arguments{\\item{x, y}{Numbers.}}"
    ),
    "vignettes/start.Rmd" = c("---", "title: Start here", "---", "", "Some text.")
  )
  files <- utils::modifyList(defaults, files)
  for (name in names(files)) {
    dir.create(dirname(file.path(path, name)), recursive = TRUE, showWarnings = FALSE)
    writeLines(files[[name]], file.path(path, name))
  }
  path
}

# No program anywhere: not named, not downloaded, not on the PATH.
local_no_docly <- function(env = parent.frame()) {
  withr::local_envvar(
    DOCLY_PATH = NA, PATH = "",
    R_USER_CACHE_DIR = withr::local_tempdir(.local_envir = env),
    .local_envir = env
  )
}

# _docly.yml, and the check of its groups, came in 0.6.2.
skip_if_no_yml <- function() {
  skip_if_not(docly_is_installed())
  version <- package_version(binary_version(find_docly()), strict = FALSE)
  skip_if(is.na(version) || version < "0.6.2", "Docly is older than 0.6.2")
}

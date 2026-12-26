#' Install the Docly program
#'
#' Downloads the Docly command line program for your computer. You need it once,
#' before the first site. It is about 80 MB, needs no 'Node.js', and is kept in
#' this package's cache folder, `tools::R_user_dir("docly", "cache")`. Nothing
#' is downloaded until you call this function.
#'
#' The program comes from the releases of
#' <https://github.com/damurka/docly-js>. Its checksum is compared with the
#' published one before it is used.
#'
#' @section Use a program you already have:
#' The other functions look for Docly in this order:
#'
#' 1. the file named by the `DOCLY_PATH` environment variable
#' 2. the program that `install_docly()` downloaded
#' 3. a `docly` command on the `PATH`, such as the one from
#'    `npm install -g @damurka/docly`
#'
#' @section Remove it:
#' Delete the folder: `unlink(tools::R_user_dir("docly", "cache"), recursive = TRUE)`.
#'
#' @param version The version to install, such as `"0.6.2"`, or `"latest"`.
#' @param force Download again when a version is already installed? Use it to
#'   update to the latest version.
#' @return The path of the program, invisibly.
#' @seealso [docly_version()] and [docly_is_installed()]
#' @export
#' @examples
#' \dontrun{
#' install_docly()
#'
#' # Later, to update
#' install_docly(force = TRUE)
#' }
install_docly <- function(version = "latest", force = FALSE) {
  if (!is.character(version) || length(version) != 1 || !grepl("^(latest|v?\\d+\\.\\d+\\.\\d+)$", version)) {
    abort("{.arg version} must be {.val latest} or a version such as {.val 0.6.2}.")
  }
  version <- sub("^v", "", version)
  target <- cached_binary()

  if (file.exists(target) && !isTRUE(force)) {
    have <- binary_version(target)
    if (!is.na(have) && version %in% c("latest", have)) {
      cli::cli_alert_success("Docly {have} is already installed.")
      if (version == "latest") cli::cli_alert_info("To update it, run {.code install_docly(force = TRUE)}.")
      return(invisible(target))
    }
  }

  folder <- withr::local_tempdir("docly-install-")
  asset <- paste0("docly-", platform(), ".zip")
  zip <- file.path(folder, asset)
  url <- paste0(release_url(version), "/", asset)
  cli::cli_alert_info("Downloading Docly from {.url {url}}")
  download(paste0(url, ".sha256"), paste0(zip, ".sha256"))
  download(url, zip)

  expected <- trimws(readLines(paste0(zip, ".sha256"), n = 1, warn = FALSE))
  if (!identical(tolower(expected), cli::hash_file_sha256(zip))) {
    abort(c("The download is damaged: its checksum is wrong.", i = "Run {.run docly::install_docly()} again."))
  }

  utils::unzip(zip, exdir = folder)
  binary <- file.path(folder, basename(target))
  Sys.chmod(binary, "0755")
  installed <- binary_version(binary)
  if (is.na(installed)) abort("The downloaded program doesn't run on this computer.")

  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  # A program that is running can't be replaced on Windows.
  if (!suppressWarnings(file.copy(binary, target, overwrite = TRUE, copy.mode = TRUE))) {
    abort(c(
      "Can't write {.path {target}}.",
      i = "If a preview is running, stop it with {.run docly::stop_preview()}."
    ))
  }
  cli::cli_alert_success("Installed Docly {installed} in {.path {dirname(target)}}")
  invisible(target)
}

#' The version of the Docly program
#'
#' The version of the program that does the work, not of this package. For that
#' one, use `packageVersion("docly")`.
#'
#' @return A [package_version()], or `NA` for a program from before version 0.6.2,
#'   which can't say.
#' @export
#' @examplesIf docly::docly_is_installed()
#' docly_version()
docly_version <- function() {
  binary <- check_docly()
  version <- binary_version(binary)
  if (is.na(version)) {
    cli::cli_alert_warning("{.path {binary}} doesn't say which version it is.")
    cli::cli_alert_info("Versions before 0.6.2 can't. To get a newer one, run {.run docly::install_docly()}.")
  }
  package_version(version, strict = FALSE)
}

#' Is the Docly program installed?
#'
#' @return `TRUE` when the program is on this computer, or `FALSE`.
#' @seealso [install_docly()], which also says where Docly is looked for.
#' @export
#' @examples
#' docly_is_installed()
docly_is_installed <- function() !is.null(find_docly())

# The program's path, or an error that says how to get it.
check_docly <- function() {
  binary <- find_docly()
  if (!is.null(binary)) return(binary)
  given <- Sys.getenv("DOCLY_PATH")
  if (nzchar(given)) {
    abort(c(
      "The {.envvar DOCLY_PATH} environment variable names a file that doesn't exist: {.path {given}}",
      i = "Correct it, or remove it and run {.run docly::install_docly()}."
    ))
  }
  abort(c(
    "The Docly program isn't installed.",
    i = "To download it, run {.run docly::install_docly()}. You do this once."
  ))
}

find_docly <- function() {
  given <- Sys.getenv("DOCLY_PATH")
  # A wrong path is a mistake to show, not a reason to use another program.
  if (nzchar(given)) return(if (is_file(given)) normalizePath(given, winslash = "/") else NULL)
  cached <- cached_binary()
  if (is_file(cached)) return(cached)
  on_path <- unname(Sys.which("docly"))
  if (nzchar(on_path)) on_path else NULL
}

is_file <- function(path) file.exists(path) && !dir.exists(path)

is_windows <- function() identical(.Platform$OS.type, "windows")

cached_binary <- function() {
  file.path(tools::R_user_dir("docly", "cache"), if (is_windows()) "docly.exe" else "docly")
}

# The version a program reports, or NA.
binary_version <- function(binary) {
  result <- tryCatch(
    processx::run(binary, "--version", error_on_status = FALSE, timeout = 60),
    error = function(e) NULL
  )
  version <- if (is.null(result)) "" else trimws(result$stdout)
  if (grepl("^\\d+\\.\\d+\\.\\d+$", version)) version else NA_character_
}

platform <- function(system = Sys.info()[["sysname"]], machine = Sys.info()[["machine"]]) {
  processor <- switch(tolower(machine),
    "x86_64" = , "x86-64" = , "amd64" = "x64",
    "arm64" = , "aarch64" = "arm64"
  )
  # Windows on ARM runs programs for x64.
  if (system == "Windows") return("windows-x64")
  name <- c(Darwin = "macos", Linux = "linux")[system]
  if (is.na(name) || is.null(processor)) {
    abort(c(
      "There is no Docly program for {system} on {machine}.",
      i = "With Node.js, run {.code npm install -g @damurka/docly} instead."
    ))
  }
  paste0(name, "-", processor)
}

release_url <- function(version) {
  base <- "https://github.com/damurka/docly-js/releases"
  if (version == "latest") paste0(base, "/latest/download") else paste0(base, "/download/v", version)
}

download <- function(url, to) {
  # R's limit of a minute is short for this file on a slow connection.
  withr::local_options(timeout = max(1800, getOption("timeout")))
  status <- tryCatch(
    suppressWarnings(utils::download.file(url, to, mode = "wb", quiet = !interactive())),
    error = function(e) 1L
  )
  if (!identical(as.integer(status), 0L)) {
    abort(c(
      "Couldn't download {.url {url}}",
      i = "Check your internet connection, and that the version exists.",
      i = "With Node.js, you can run {.code npm install -g @damurka/docly} instead."
    ))
  }
}

# Stops with a message in cli's markup. cli::cli_abort() would need rlang.
abort <- function(message, .envir = parent.frame()) {
  stop(cli::format_error(message, .envir = .envir), call. = FALSE)
}

# Text from elsewhere, safe inside cli's markup, as a list with `bullet`s.
as_bullets <- function(x, bullet) {
  x <- gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)
  names(x) <- rep(bullet, length(x))
  x
}

check_path <- function(path) {
  if (!is.character(path) || length(path) != 1 || is.na(path)) {
    abort("{.arg path} must be one folder.")
  }
  if (!dir.exists(path)) abort("There is no folder {.path {path}}.")
  normalizePath(path, winslash = "/")
}

# `file` as it is seen from the folder `from`.
absolute_path <- function(file, from) {
  file <- path.expand(file)
  if (grepl("^([/\\\\]|[A-Za-z]:)", file)) file else file.path(from, file)
}

is_r_package <- function(path) file.exists(file.path(path, "DESCRIPTION"))

config_names <- c("docly.config.json", "docly.config.mjs", "docly.config.js")

# The site's settings file, relative to `path`. Docly itself looks only beside
# the package, not in its docly folder.
find_config <- function(path) {
  files <- c("_docly.yml", "_docly.yaml", file.path("docly", config_names), config_names)
  found <- files[file.exists(file.path(path, files))]
  if (length(found)) found[[1]] else NULL
}

# `site_url = "x", strict = TRUE` as `--site-url=x --strict`.
cli_options <- function(options) {
  if (!length(options)) return(character())
  if (is.null(names(options)) || any(names(options) == "")) {
    abort("Options for Docly need a name, such as {.code site_url = \"https://example.com\"}.")
  }
  args <- character()
  for (name in names(options)) {
    value <- options[[name]]
    flag <- paste0("--", gsub("_", "-", name, fixed = TRUE))
    if (is.null(value) || identical(value, FALSE)) next
    if (length(value) != 1 || !is.atomic(value) || is.na(value)) {
      abort("{.arg {name}} must be one value.")
    }
    args <- c(args, if (isTRUE(value)) flag else paste0(flag, "=", format(value, scientific = FALSE)))
  }
  args
}

# The command line for a site in `path`, which Docly is run from.
site_args <- function(command, path, options = list()) {
  if (is.null(options$config)) options$config <- find_config(path)
  if (is.null(options$r_package) && is_r_package(path)) options$r_package <- "."
  c(command, cli_options(options))
}

# Older programs can't read _docly.yml, and don't say so in a helpful way.
check_reads <- function(binary, args) {
  if (!any(grepl("^--config=.*\\.ya?ml$", args))) return(invisible())
  version <- package_version(binary_version(binary), strict = FALSE)
  if (is.na(version) || version < "0.6.2") {
    abort(c(
      "Reading {.path _docly.yml} needs Docly 0.6.2 or later.",
      i = "To get it, run {.run docly::install_docly(force = TRUE)}. With npm, run {.code npm install -g @damurka/docly}."
    ))
  }
}

run_docly <- function(args, path = ".") {
  binary <- check_docly()
  check_reads(binary, args)
  withr::with_dir(path, processx::run(
    binary, args,
    env = docly_environment(args, path), error_on_status = FALSE, encoding = "UTF-8"
  ))
}

output_lines <- function(text) {
  if (is.null(text) || !nzchar(text)) return(character())
  strsplit(cli::ansi_strip(text), "\r?\n")[[1]]
}

# What went wrong, without Docly's name in front.
failure <- function(result) {
  lines <- output_lines(result$stderr)
  lines <- sub("^docly: ", "", lines[nzchar(trimws(lines))])
  if (length(lines)) lines else paste("Docly stopped with status", result$status)
}

stop_with <- function(title, lines) {
  abort(c(title, as_bullets(lines[1], "x"), as_bullets(lines[-1], " ")))
}

# What Docly said about a finished build.
read_output <- function(result) {
  out <- output_lines(result$stdout)
  err <- output_lines(result$stderr)

  wrote <- regmatches(out, regexec("^Docly: wrote (\\d+) pages to (.+)$", out))
  wrote <- wrote[lengths(wrote) == 3]

  start <- grep("^docly: \\d+ links? leads? nowhere:$", err)
  links <- character()
  if (length(start)) {
    rest <- err[-seq_len(start[[1]])]
    links <- trimws(rest[cumsum(!startsWith(rest, "    ")) == 0])
  }
  notes <- trimws(sub("^  note: ", "", err[startsWith(err, "  note: ")]))
  other <- sub("^docly: ", "", err[startsWith(err, "docly: ") & !seq_along(err) %in% start])

  list(
    pages = if (length(wrote)) as.integer(wrote[[1]][[2]]) else NA_integer_,
    out = if (length(wrote)) normalizePath(wrote[[1]][[3]], winslash = "/", mustWork = FALSE) else NA_character_,
    notes = c(notes, other),
    links = links
  )
}

# Docly shows a vignette's results when its knitted .md is beside it. To keep
# those files out of the package, it is copied to a temporary folder, knitted
# there, and the site is made from the copy. The copy is kept for the session, so
# only what changed is knitted the next time.

# The options for Docly, with the knitted copy as the package. `purpose` is
# "build" or "preview": a preview updates its copy while you may be building.
with_knitted <- function(path, options, purpose) {
  package <- options$r_package
  package <- if (is.null(package)) path else absolute_path(package, path)
  if (!is_r_package(package) || !length(vignettes_to_knit(package))) return(options)
  if (!requireNamespace("knitr", quietly = TRUE)) {
    cli::cli_alert_info("Install {.pkg knitr} to show the results of the code in your vignettes.")
    return(options)
  }
  package <- normalizePath(package, winslash = "/")
  folder <- copy_folder(package, purpose)
  if (purpose == "preview" && !dir.exists(folder)) start_from_build(package, folder)

  failed <- update_copy(package, folder, skip = output_folder(path, options), say = TRUE)
  for (file in names(failed)) {
    cli::cli_alert_warning("{.path {file}} couldn't be knitted, so its code is shown without results: {failed[[file]]}")
  }
  options$r_package <- file.path(folder, "package")
  options
}

copy_folder <- function(package, purpose) {
  file.path(normalizePath(tempdir(), winslash = "/"), "docly-knitted", cli::hash_md5(package), purpose)
}

# What the last build knitted needn't be knitted again for the preview.
start_from_build <- function(package, folder) {
  built <- copy_folder(package, "build")
  if (!dir.exists(built)) return(invisible())
  dir.create(folder, recursive = TRUE)
  file.copy(list.files(built, full.names = TRUE), folder, recursive = TRUE, copy.date = TRUE)
}

# Vignettes that have no .md of your own beside them, relative to the package.
vignettes_to_knit <- function(package) {
  files <- list.files(file.path(package, "vignettes"), "\\.([Rr]md|qmd)$", recursive = TRUE)
  files <- files[!grepl("(^|/)[._]", files)]
  files <- if (length(files)) file.path("vignettes", files) else character()
  files[!file.exists(file.path(package, as_md(files)))]
}

as_md <- function(files) sub("\\.\\w+$", ".md", files)

# Every file of the package, with what tells whether it changed.
package_files <- function(package, skip = NULL) {
  top <- list.files(package)
  top <- top[!grepl("^(node_modules|renv|packrat|revdep|dist|doc|Meta|docly)$|\\.Rcheck$|\\.tar\\.gz$", top)]
  if (!is.null(skip)) top <- top[file.path(package, top) != skip]
  folders <- dir.exists(file.path(package, top))
  inside <- lapply(top[folders], function(folder) {
    files <- list.files(file.path(package, folder), recursive = TRUE, all.files = TRUE)
    if (length(files)) file.path(folder, files)
  })
  # The contributing guide and the code of conduct are often in here.
  hidden <- list.files(file.path(package, ".github"), "\\.md$", ignore.case = TRUE)
  if (length(hidden)) hidden <- file.path(".github", hidden)
  files <- c(top[!folders], unlist(inside), hidden)
  info <- file.info(file.path(package, files), extra_cols = FALSE)
  stats::setNames(paste(as.numeric(info$mtime), info$size), files)
}

# Brings the copy up to date and knits what needs it. Returns the vignettes that
# failed, with their errors. `explain` also puts the error on the page.
update_copy <- function(package, folder, skip = NULL, explain = FALSE, say = FALSE) {
  copy <- file.path(folder, "package")
  state_file <- file.path(folder, "state.rds")
  state <- if (file.exists(state_file)) readRDS(state_file) else list(files = character(), failed = list())

  files <- package_files(package, skip)
  changed <- names(files)[is.na(match(paste(names(files), files), paste(names(state$files), state$files)))]
  removed <- setdiff(names(state$files), names(files))
  if (length(state$files) && !length(changed) && !length(removed) && (explain || !length(state$failed))) {
    return(state$failed)
  }

  sources <- grepl("^vignettes/.*\\.([Rr]md|qmd)$", removed)
  unlink(file.path(copy, c(removed, as_md(removed[sources]))))
  for (target in unique(dirname(file.path(copy, changed)))) {
    dir.create(target, recursive = TRUE, showWarnings = FALSE)
  }
  file.copy(file.path(package, changed), file.path(copy, changed), overwrite = TRUE, copy.date = TRUE)

  vignettes <- vignettes_to_knit(package)
  # A vignette can use the package's code and data, and the files beside it.
  shared <- setdiff(c(changed, removed), vignettes)
  if (any(grepl("^((R|src|data|inst|vignettes)/|(DESCRIPTION|NAMESPACE)$)", shared))) {
    todo <- vignettes
  } else {
    todo <- intersect(vignettes, c(changed, names(state$failed)))
  }

  failed <- state$failed[setdiff(intersect(names(state$failed), vignettes), todo)]
  for (file in todo) {
    if (say) cli::cli_alert_info("Knitting {.path {file}}")
    error <- knit_vignette(copy, file)
    if (is.null(error)) next
    failed[[file]] <- error
    md <- file.path(copy, as_md(file))
    if (explain) write_lines(with_error(file.path(copy, file), error), md) else unlink(md)
  }
  saveRDS(list(files = files, failed = failed), state_file)
  failed
}

# The error's text, or NULL when all went well.
knit_vignette <- function(package, file) {
  result <- processx::run(
    file.path(R.home("bin"), "Rscript"),
    c("--no-init-file", system.file("knit.R", package = "docly"), package, file),
    env = r_environment(), error_on_status = FALSE, encoding = "UTF-8"
  )
  if (result$status == 0) return(NULL)
  lines <- output_lines(result$stderr)
  start <- match("docly-knit-error:", lines)
  one_line(if (is.na(start)) utils::tail(lines, 5) else lines[-seq_len(start)])
}

# R CMD check sets R_TESTS, which stops other R processes from starting.
r_environment <- function() {
  c("current", R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep), R_TESTS = "")
}

# The vignette as it is, with the error under its header.
with_error <- function(file, error) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  marks <- grep("^---\\s*$", lines)
  header <- if (length(marks) > 1 && marks[[1]] == 1) seq_len(marks[[2]]) else integer()
  body <- lines[setdiff(seq_along(lines), header)]
  c(lines[header], "", ":::danger This vignette couldn't be knitted", "```text", error, "```", ":::", "", body)
}

# Runs beside a preview, until the server with this process ID stops.
start_watcher <- function(package, folder, skip, server) {
  handle <- server$as_ps_handle()
  arguments <- file.path(folder, "watch.rds")
  saveRDS(list(
    package = package, folder = folder, skip = skip,
    pid = ps::ps_pid(handle), started = ps::ps_create_time(handle)
  ), arguments)
  home <- getNamespaceInfo("docly", "path")
  # In development, docly itself isn't installed.
  load <- if (!dir.exists(file.path(home, "Meta"))) sprintf("pkgload::load_all('%s', quiet = TRUE)", home)
  # A file, because Rscript -e leaves one of its own behind when it is stopped.
  script <- file.path(folder, "watch.R")
  write_lines(c(load, sprintf("docly:::watch_copy('%s')", arguments)), script)
  processx::process$new(
    file.path(R.home("bin"), "Rscript"),
    c("--no-init-file", script),
    env = r_environment(), stdout = NULL, stderr = NULL, cleanup = TRUE, cleanup_tree = TRUE
  )
}

watch_copy <- function(arguments) {
  this <- readRDS(arguments)
  repeat {
    Sys.sleep(1)
    running <- tryCatch(ps::ps_is_running(ps::ps_handle(this$pid, this$started)), error = function(e) FALSE)
    if (!running) break
    # A file can be missing for a moment while an editor saves it.
    try(update_copy(this$package, this$folder, this$skip, explain = TRUE), silent = TRUE)
  }
}

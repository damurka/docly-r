# Docly shows a vignette's results when its knitted .md is beside it, and those of
# a help page's examples in the same way. To keep those files out of the package,
# it is copied to a temporary folder, knitted there, and the site is made from
# the copy. The copy is kept for the session, so only what changed is knitted the
# next time.

# The options for Docly, with the knitted copy as the package. `what` is
# "vignettes", "examples", both or neither. `purpose` is "build" or "preview": a
# preview updates its copy while you may be building.
with_knitted <- function(path, options, purpose, what) {
  package <- options$r_package
  package <- if (is.null(package)) path else absolute_path(package, path)
  if (!is_r_package(package) || !length(what)) return(options)
  if (!length(c(unlist(to_knit(package)[what]), pages_with_code(package)))) return(options)
  if (!requireNamespace("knitr", quietly = TRUE)) {
    cli::cli_alert_info("Install {.pkg knitr} to show the results of the code in your vignettes and examples.")
    return(options)
  }
  package <- normalizePath(package, winslash = "/")
  folder <- copy_folder(package, purpose)
  if (purpose == "preview" && !dir.exists(folder)) start_from_build(package, folder)

  failed <- update_copy(package, folder, skip = output_folder(path, options), say = TRUE, what = what)
  for (file in names(failed)) {
    cli::cli_alert_warning("{.path {file}} couldn't be knitted, so its code is shown without results: {failed[[file]]}")
  }
  options$r_package <- file.path(folder, "package")
  copies[[options$r_package]] <- package
  options
}

# The package that each copy is of.
copies <- new.env(parent = emptyenv())
copied_from <- function(package) {
  if (is.null(copies[[package]])) package else copies[[package]]
}

# What the arguments of build_site() and others ask for.
knit_what <- function(knit, examples) {
  c(if (check_flag(knit)) "vignettes", if (check_flag(examples)) "examples")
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

# Help pages with examples, but for internal ones, which aren't on the site.
examples_to_run <- function(package) {
  files <- list.files(file.path(package, "man"), "\\.[Rr]d$")
  files <- if (length(files)) file.path("man", files) else character()
  files <- files[!file.exists(file.path(package, as_md(files)))]
  Filter(function(file) {
    lines <- readLines(file.path(package, file), warn = FALSE)
    any(grepl("^\\\\examples\\s*\\{", lines, useBytes = TRUE)) &&
      !any(grepl("^\\\\keyword\\{\\s*internal\\s*\\}", lines, useBytes = TRUE))
  }, files)
}

# Help pages with R code in their text (\Sexpr). Docly itself shows the badges of
# 'lifecycle'.
pages_with_code <- function(package) {
  files <- list.files(file.path(package, "man"), "\\.[Rr]d$")
  files <- if (length(files)) file.path("man", files) else character()
  Filter(function(file) {
    lines <- readLines(file.path(package, file), warn = FALSE)
    any(grepl("\\Sexpr", lines, fixed = TRUE, useBytes = TRUE) & !grepl("lifecycle::badge", lines, fixed = TRUE, useBytes = TRUE))
  }, files)
}

to_knit <- function(package) {
  list(vignettes = vignettes_to_knit(package), examples = examples_to_run(package))
}

as_md <- function(files) sub("\\.\\w+$", ".md", files)
as_error <- function(files) sub("\\.\\w+$", ".error", files)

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

# Brings the copy up to date and knits what needs it. Returns what failed, with
# the errors. `explain` also puts the error on the page.
update_copy <- function(package, folder, skip = NULL, explain = FALSE, say = FALSE,
                        what = c("vignettes", "examples")) {
  copy <- file.path(folder, "package")
  state_file <- file.path(folder, "state.rds")
  state <- if (file.exists(state_file)) {
    readRDS(state_file)
  } else {
    list(files = character(), failed = list(), stale = character())
  }

  files <- package_files(package, skip)
  changed <- names(files)[is.na(match(paste(names(files), files), paste(names(state$files), state$files)))]
  removed <- setdiff(names(state$files), names(files))
  sources <- to_knit(package)
  all <- unlist(sources, use.names = FALSE)
  wanted <- unlist(sources[what], use.names = FALSE)
  # Results that weren't asked for this time.
  extra <- setdiff(all, c(wanted, state$stale))
  again <- if (!explain) intersect(names(state$failed), wanted)
  if (length(state$files) && !length(c(changed, removed, extra, again, intersect(wanted, state$stale)))) {
    return(state$failed[intersect(names(state$failed), wanted)])
  }

  # What was knitted from a file goes with it, but not an .md of your own.
  old <- grep("^(vignettes/.*\\.([Rr]md|qmd)|man/.*\\.[Rr]d)$", c(changed, removed, extra), value = TRUE)
  old <- as_md(old)
  unlink(file.path(copy, c(removed, old[!file.exists(file.path(package, old))])))
  for (target in unique(dirname(file.path(copy, changed)))) {
    dir.create(target, recursive = TRUE, showWarnings = FALSE)
  }
  file.copy(file.path(package, changed), file.path(copy, changed), overwrite = TRUE, copy.date = TRUE)

  # What the code in the text of help pages gives, in a .sexpr file beside each.
  unlink(list.files(file.path(copy, "man"), "\\.sexpr$", full.names = TRUE))
  pages <- pages_with_code(package)
  if (length(pages)) run_knitr(copy, pages, "--sexpr")

  # Both use the package's code and data. A vignette can use the files beside it.
  shared <- setdiff(c(changed, removed), all)
  code <- any(grepl("^((R|src|data|inst)/|(DESCRIPTION|NAMESPACE)$)", shared))
  beside <- any(grepl("^vignettes/", shared))
  stale <- c(state$stale, changed, extra, if (code) all, if (beside) sources$vignettes)
  todo <- intersect(wanted, c(stale, names(state$failed)))

  vignettes <- intersect(todo, sources$vignettes)
  errors <- lapply(stats::setNames(vignettes, vignettes), function(file) {
    if (say) cli::cli_alert_info("Knitting {.path {file}}")
    knit_vignette(copy, file)
  })
  examples <- intersect(todo, sources$examples)
  if (say && length(examples)) cli::cli_alert_info("Running the examples of {length(examples)} help page{?s}")
  errors <- c(errors, run_examples(copy, examples))
  errors <- errors[lengths(errors) > 0]
  for (file in names(errors)) {
    md <- file.path(copy, as_md(file))
    if (explain) write_lines(with_error(file.path(copy, file), errors[[file]]), md) else unlink(md)
  }

  failed <- c(state$failed[setdiff(intersect(names(state$failed), all), todo)], errors)
  saveRDS(list(files = files, failed = failed, stale = setdiff(intersect(all, stale), todo)), state_file)
  failed[intersect(names(failed), wanted)]
}

run_knitr <- function(package, files, how = NULL) {
  if (is.null(how)) unlink(file.path(package, c(as_md(files), as_error(files))))
  processx::run(
    file.path(R.home("bin"), "Rscript"),
    c("--no-init-file", system.file("knit.R", package = "docly"), package, how, files),
    env = r_environment(), error_on_status = FALSE, encoding = "UTF-8"
  )
}

# The error's text, or NULL when all went well.
knit_vignette <- function(package, file) {
  result <- run_knitr(package, file)
  knit_error(package, file, result)
}

knit_error <- function(package, file, result) {
  error <- file.path(package, as_error(file))
  if (file.exists(error)) {
    on.exit(unlink(error))
    return(one_line(readLines(error, warn = FALSE, encoding = "UTF-8")))
  }
  if (file.exists(file.path(package, as_md(file)))) return(NULL)
  # R itself stopped.
  one_line(c("R stopped.", utils::tail(output_lines(result$stderr), 5)))
}

# Runs the examples of help pages in one R process, because starting it and
# loading the package takes longest. Returns the errors.
run_examples <- function(package, files) {
  errors <- list()
  while (length(files)) {
    # A command can only be so long on Windows.
    batch <- utils::head(files, 100)
    result <- run_knitr(package, batch)
    done <- file.exists(file.path(package, as_md(batch))) | file.exists(file.path(package, as_error(batch)))
    # When an example stops R, the pages after it still have their turn.
    count <- if (all(done)) length(batch) else which(!done)[[1]]
    for (file in batch[seq_len(count)]) errors[[file]] <- knit_error(package, file, result)
    files <- files[-seq_len(count)]
  }
  pages <- file.path(package, as_md(names(errors)))
  unlink(pages)
  errors
}

# R CMD check sets R_TESTS, which stops other R processes from starting.
r_environment <- function() {
  c("current", R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep), R_TESTS = "")
}

# The vignette as it is, with the error under its header. For a help page this is
# only the error: the page has the code already.
with_error <- function(file, error) {
  if (grepl("\\.[Rr]d$", file)) {
    return(c(":::danger These examples couldn't be run", "```text", error, "```", ":::"))
  }
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  marks <- grep("^---\\s*$", lines)
  header <- if (length(marks) > 1 && marks[[1]] == 1) seq_len(marks[[2]]) else integer()
  body <- lines[setdiff(seq_along(lines), header)]
  c(lines[header], "", ":::danger This vignette couldn't be knitted", "```text", error, "```", ":::", "", body)
}

# Runs beside a preview, until the server with this process ID stops.
start_watcher <- function(package, folder, skip, server, what) {
  handle <- server$as_ps_handle()
  arguments <- file.path(folder, "watch.rds")
  saveRDS(list(
    package = package, folder = folder, skip = skip, what = what,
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
    try(update_copy(this$package, this$folder, this$skip, explain = TRUE, what = this$what), silent = TRUE)
  }
}

# Knits a vignette, or the examples of help pages, to Markdown beside each file:
#   Rscript knit.R <package folder> <files, relative to it>
# What went wrong is in a file too, with ".error" in place of the extension.
# With --sexpr before the files, it runs the R code in the text of help pages
# instead, and writes what that gives to a ".sexpr" file beside each.
args <- commandArgs(trailingOnly = TRUE)
docly_run <- list(package = normalizePath(args[[1]]), files = args[-1])
rm(args)

# The package as it is in the folder. Without pkgload, or when the package
# can't be loaded, the installed one is used.
if (requireNamespace("pkgload", quietly = TRUE)) {
  try(suppressMessages(suppressWarnings(pkgload::load_all(
    docly_run$package, export_all = FALSE, helpers = FALSE, attach_testthat = FALSE, quiet = TRUE
  ))), silent = TRUE)
}
knitr::opts_knit$set(progress = FALSE)

docly_run$stem <- function(file) sub("\\.\\w+$", "", basename(file))

# The path of R's temporary folder has your name in it on many computers, and
# differs each time. On the page it is "/tmp/Rtmp".
docly_run$hide_folder <- function(file) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  folder <- unique(c(tempdir(), normalizePath(tempdir()), normalizePath(tempdir(), winslash = "/")))
  folder <- unique(c(gsub("\\", "\\\\", folder, fixed = TRUE), folder, gsub("\\", "/", folder, fixed = TRUE)))
  for (path in folder[order(-nchar(folder))]) lines <- gsub(path, "/tmp/Rtmp", lines, fixed = TRUE)
  writeLines(enc2utf8(lines), file, useBytes = TRUE)
}

# knitr gives a plot that has fig.alt but no fig.cap a caption of its own, such
# as "plot of chunk unnamed-chunk-3", which means nothing to a reader.
docly_run$drop_captions <- function(file) {
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  made_up <- grepl('^<p class="caption">plot of chunk .*</p>$', lines) & grepl("^<img src=", c("", lines[-length(lines)]))
  if (any(made_up)) writeLines(enc2utf8(lines[!made_up]), file, useBytes = TRUE)
}

# Writes the Markdown, or the error, beside the file.
docly_run$knit <- function(file, input, figures, envir) {
  stem <- docly_run$stem(file)
  setwd(file.path(docly_run$package, dirname(file)))
  # Names of their own for the plots of each file, because chunks without a name
  # are numbered alike.
  knitr::opts_chunk$set(error = FALSE, dpi = 96, fig.path = figures)
  failed <- tryCatch(
    {
      knitr::knit(input, paste0(stem, ".md"), quiet = TRUE, envir = envir)
      NULL
    },
    error = conditionMessage
  )
  if (is.null(failed)) {
    docly_run$hide_folder(paste0(stem, ".md"))
    docly_run$drop_captions(paste0(stem, ".md"))
  }
  if (!is.null(failed)) writeLines(enc2utf8(failed), paste0(stem, ".error"), useBytes = TRUE)
}

docly_run$safe_name <- function(file) gsub("[^A-Za-z0-9_-]+", "-", docly_run$stem(file))

# The examples of a help page as R Markdown, or NULL when none of them run.
# Rd2ex() says which parts aren't run (\dontrun) and which aren't shown
# (\dontshow).
docly_run$examples <- function(file) {
  code <- tempfile(fileext = ".R")
  on.exit(unlink(code))
  tools::Rd2ex(file, code, outputEncoding = "UTF-8")
  if (!file.exists(code)) return(NULL)
  lines <- readLines(code, warn = FALSE, encoding = "UTF-8")
  lines <- lines[-seq_len(match("### ** Examples", lines, nomatch = 0))]

  fence <- strrep("`", max(3, nchar(unlist(regmatches(lines, gregexpr("`+", lines))))) + 1)
  out <- character()
  runs <- FALSE
  part <- character()
  kind <- "show"
  only_if <- FALSE # inside @examplesIf
  chunk <- function(code, options) out <<- c(out, paste0(fence, "{r", options, "}"), code, fence, "")
  end <- function(following) {
    if (any(nzchar(trimws(part)))) {
      when <- if (only_if) ", eval=.docly_if" else ""
      text <- paste(part, collapse = "\n")
      if (kind == "skip") {
        out <<- c(out, "<!-- docly: not run -->", "") # Docly gives the block a title
        chunk(part, ", eval=FALSE")
      } else if (kind == "show") {
        chunk(part, when)
        runs <<- TRUE
      } else if (grepl("\\{ # examplesIf\\s*$", text)) {
        # if (condition) (if (getRversion() >= "3.4") withAutoprint else force)({ # examplesIf
        condition <- parse(text = paste0(text, "\n})"), keep.source = FALSE)[[1]][[2]]
        chunk(c(".docly_if <- isTRUE(", deparse(condition), ")"), ", include=FALSE")
        only_if <<- TRUE
      } else if (grepl("^\\s*\\}\\) # examplesIf\\s*$", text)) {
        only_if <<- FALSE
      } else {
        chunk(part, paste0(", include=FALSE", when))
      }
    }
    part <<- character()
    kind <<- following
  }
  for (line in lines) {
    if (grepl("^## Not run: \\S", line)) { # \dontrun{} on one line
      end("skip")
      part <- sub("^## Not run: ", "", line)
      end("show")
    } else if (grepl("^## Not run: *$", line)) {
      end("skip")
    } else if (grepl("^## Don't show: *$", line)) {
      end("hide")
    } else if (grepl("^## End\\((Not run|Don't show)\\)$", line)) {
      end("show")
    } else if (!grepl("^## (No test: *|End\\(No test\\))$", line)) {
      part <- c(part, if (kind == "skip") sub("^##D ?", "", line) else line)
    }
  }
  end("show")
  if (runs) out
}

# Each page starts afresh, in an empty folder, as in R CMD check.
docly_run$help_page <- function(file) {
  options <- options()
  attached <- search()
  folder <- tempfile("docly-examples-")
  dir.create(folder)
  input <- tempfile(fileext = ".Rmd")
  on.exit({
    grDevices::graphics.off()
    for (name in setdiff(search(), attached)) try(detach(name, character.only = TRUE), silent = TRUE)
    base::options(options)
    setwd(docly_run$package)
    unlink(c(folder, input), recursive = TRUE)
  })
  text <- docly_run$examples(file.path(docly_run$package, file))
  if (is.null(text)) {
    # An empty file: there was nothing to run.
    file.create(file.path(docly_run$package, dirname(file), paste0(docly_run$stem(file), ".md")))
    return(invisible())
  }
  writeLines(enc2utf8(text), input, useBytes = TRUE)
  set.seed(1)
  knitr::opts_knit$set(root.dir = folder)
  docly_run$knit(file, input, paste0("examples/", docly_run$safe_name(file), "-"), new.env(parent = globalenv()))
}

# \Sexpr{}: each piece of code on a line of its own, with the Rd it gave below.
docly_run$sexpr <- function(file) {
  escape <- function(text) gsub("([\\%{}])", "\\\\\\1", text)
  out <- character()
  envir <- new.env(parent = globalenv())
  run <- function(code, options) {
    results <- sub("^.*results *= *\"?([a-z]+).*$", "\\1", options)
    if (!grepl("results *=", options)) results <- "text"
    if (results == "verbatim") {
      printed <- utils::capture.output(for (e in parse(text = code)) {
        value <- withVisible(eval(e, envir))
        if (value$visible) print(value$value)
      })
      return(paste0("\\preformatted{", escape(paste(printed, collapse = "\n")), "}"))
    }
    value <- eval(parse(text = code), envir)
    value <- if (results == "hide") "" else paste(as.character(value), collapse = "\n")
    if (results == "rd") value else escape(value)
  }
  visit <- function(node) {
    if (identical(attr(node, "Rd_tag"), "\\Sexpr")) {
      code <- paste(unlist(node), collapse = "")
      if (grepl("lifecycle::badge|^tools:::Rd_expr", code)) return()
      # Docly points out the ones that aren't here.
      result <- try(run(code, paste(attr(node, "Rd_option"), collapse = " ")), silent = TRUE)
      if (!inherits(result, "try-error")) out <<- c(out, paste("%% docly:", gsub("\\s+", " ", code)), result)
    } else if (is.list(node)) {
      for (part in node) visit(part)
    }
  }
  setwd(docly_run$package)
  page <- try(suppressWarnings(tools::parse_Rd(file)), silent = TRUE)
  if (!inherits(page, "try-error")) visit(page)
  output <- paste0(sub("\\.\\w+$", "", file), ".sexpr")
  writeLines(enc2utf8(out), output, useBytes = TRUE)
  docly_run$hide_folder(output)
}

if (docly_run$files[[1]] == "--sexpr") {
  for (docly_file in docly_run$files[-1]) docly_run$sexpr(docly_file)
} else if (grepl("\\.[Rr]d$", docly_run$files[[1]])) {
  for (docly_file in docly_run$files) docly_run$help_page(docly_file)
} else {
  # `params:` in the vignette's header
  setwd(file.path(docly_run$package, dirname(docly_run$files)))
  docly_given <- try(knitr::knit_params(readLines(basename(docly_run$files), warn = FALSE, encoding = "UTF-8")), silent = TRUE)
  if (!inherits(docly_given, "try-error") && length(docly_given)) params <- lapply(docly_given, `[[`, "value")
  rm(docly_given)
  docly_run$knit(
    docly_run$files, basename(docly_run$files),
    paste0("figure/", docly_run$safe_name(docly_run$files), "/"), globalenv()
  )
}

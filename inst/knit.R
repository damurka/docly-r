# Knits one vignette to Markdown, in an R process of its own:
#   Rscript knit.R <package folder> <vignette, relative to it>
# The error, if there is one, goes to stderr.
args <- commandArgs(trailingOnly = TRUE)
package <- normalizePath(args[[1]])
file <- args[[2]]
name <- basename(file)
stem <- sub("\\.\\w+$", "", name)

# The package as it is in the folder. Without pkgload, or when the package
# can't be loaded, the vignette uses the installed one.
if (requireNamespace("pkgload", quietly = TRUE)) {
  try(suppressMessages(suppressWarnings(pkgload::load_all(
    package, export_all = FALSE, helpers = FALSE, attach_testthat = FALSE, quiet = TRUE
  ))), silent = TRUE)
}

setwd(file.path(package, dirname(file)))
knitr::opts_knit$set(progress = FALSE)
# A folder for each vignette, because chunks without a name are numbered alike.
figures <- file.path("figure", gsub("[^A-Za-z0-9_-]+", "-", stem))
knitr::opts_chunk$set(error = FALSE, dpi = 96, fig.path = paste0(figures, "/"))

# `params:` in the vignette's header
given <- try(knitr::knit_params(readLines(name, warn = FALSE, encoding = "UTF-8")), silent = TRUE)
if (!inherits(given, "try-error") && length(given)) params <- lapply(given, `[[`, "value")
rm(given, figures, package, file, args)

failed <- tryCatch(
  {
    knitr::knit(name, paste0(stem, ".md"), quiet = TRUE, envir = globalenv())
    NULL
  },
  error = conditionMessage
)
if (!is.null(failed)) {
  writeLines(c("docly-knit-error:", failed), stderr())
  quit(status = 1)
}

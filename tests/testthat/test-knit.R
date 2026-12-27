fence <- strrep("`", 3)
chunk <- function(..., options = "") c(paste0(fence, "{r", options, "}"), ..., fence, "")
vignette <- function(title, ...) c("---", paste("title:", title), "---", "", ...)

read_page <- function(out, page) {
  paste(readLines(file.path(out, page, "index.html"), warn = FALSE), collapse = "\n")
}

# Knits without Docly, in the copy that a build would use.
update <- function(path, ...) {
  folder <- copy_folder(path, "build")
  failed <- update_copy(path, folder, ...)
  list(failed = failed, copy = file.path(folder, "package"))
}

test_that("vignettes that need knitting are found", {
  path <- local_package(list(
    "vignettes/more/deep.qmd" = "x", "vignettes/_child.Rmd" = "x",
    "vignettes/done.Rmd" = "x", "vignettes/done.md" = "x"
  ))
  expect_setequal(vignettes_to_knit(path), c("vignettes/start.Rmd", "vignettes/more/deep.qmd"))
  expect_equal(vignettes_to_knit(withr::local_tempdir()), character())
})

test_that("what isn't part of the package isn't copied", {
  path <- local_package(list("node_modules/a.js" = "x", "dist/index.html" = "x", "site/index.html" = "x", "R/a.R" = "1"))
  files <- names(package_files(path, skip = file.path(path, "site")))
  expect_true(all(c("DESCRIPTION", "R/a.R", "man/add.Rd", "vignettes/start.Rmd") %in% files))
  expect_false(any(grepl("node_modules|dist|site", files)))
})

test_that("guides in .github are copied, and nothing else from there", {
  path <- local_package(list(".github/CONTRIBUTING.md" = "Hello", ".github/workflows/check.yml" = "on: push"))
  expect_equal(grep("github", names(package_files(path)), value = TRUE), ".github/CONTRIBUTING.md")
})

test_that("only what changed is knitted again, and the package isn't touched", {
  skip_if_not_installed("knitr")
  path <- local_package(list(
    "vignettes/start.Rmd" = vignette("Start", chunk("6 * 7")),
    "vignettes/other.Rmd" = vignette("Other", chunk("8 * 8"))
  ))
  before <- list.files(path, recursive = TRUE)
  knitted <- character()
  real <- knit_vignette
  local_mocked_bindings(knit_vignette = function(package, file) {
    knitted <<- c(knitted, file)
    real(package, file)
  })

  result <- update(path)
  expect_length(result$failed, 0)
  expect_setequal(knitted, c("vignettes/start.Rmd", "vignettes/other.Rmd"))
  expect_match(readLines(file.path(result$copy, "vignettes/start.md")), "42", all = FALSE)
  expect_equal(list.files(path, recursive = TRUE), before)

  knitted <- character()
  update(path)
  expect_equal(knitted, character())

  writeLines("# Changed, and longer than before", file.path(path, "README.md"))
  update(path)
  expect_equal(knitted, character())

  writeLines(vignette("Start", chunk("100 + 23")), file.path(path, "vignettes/start.Rmd"))
  update(path)
  expect_equal(knitted, "vignettes/start.Rmd")
  expect_match(readLines(file.path(result$copy, "vignettes/start.md")), "123", all = FALSE)

  knitted <- character()
  writeLines("a,b", file.path(path, "vignettes/numbers.csv"))
  update(path)
  expect_length(knitted, 2)

  unlink(file.path(path, "vignettes/other.Rmd"))
  update(path)
  expect_false(any(file.exists(file.path(result$copy, c("vignettes/other.Rmd", "vignettes/other.md")))))
})

test_that("a vignette that fails is reported, and tried again", {
  skip_if_not_installed("knitr")
  path <- local_package(list("vignettes/start.Rmd" = vignette("Start", chunk("stop('no {luck}')"))))
  result <- update(path)
  expect_named(result$failed, "vignettes/start.Rmd")
  expect_match(result$failed[[1]], "no {luck}", fixed = TRUE)
  expect_false(file.exists(file.path(result$copy, "vignettes/start.md")))
  expect_length(update(path)$failed, 1)

  text <- with_error(file.path(path, "vignettes/start.Rmd"), "no luck")
  expect_equal(text[1:3], c("---", "title: Start", "---"))
  expect_true("no luck" %in% text)

  writeLines(vignette("Start", chunk("'much better'")), file.path(path, "vignettes/start.Rmd"))
  expect_length(update(path)$failed, 0)
})

test_that("a vignette uses the package in the folder", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("pkgload")
  path <- local_package(list(
    "NAMESPACE" = "export(add)", "R/add.R" = "add <- function(x, y) x + y",
    "vignettes/start.Rmd" = vignette("Start", chunk("library(mypackage)", "add(40, 2)"))
  ))
  result <- update(path)
  expect_length(result$failed, 0)
  expect_match(readLines(file.path(result$copy, "vignettes/start.md")), "42", all = FALSE)
})

test_that("the site shows results and plots", {
  skip_if_not(docly_is_installed())
  skip_if_not_installed("knitr")
  path <- local_package(list(
    "vignettes/start.Rmd" = vignette("Start", chunk("6 * 7"), chunk("plot(1)")),
    "vignettes/other.Rmd" = vignette("Other", chunk("plot(2)")),
    "vignettes/bad.Rmd" = vignette("Bad", chunk("stop('oh no')"))
  ))
  suppressMessages(expect_message(out <- build_site(path, preview = FALSE), "oh no"))
  expect_match(read_page(out, "articles/start"), "[1] 42", fixed = TRUE)
  # Chunks without a name have the same number in both.
  expect_true(all(file.exists(file.path(out, "vignettes/figure", c("start", "other"), "unnamed-chunk-1-1.png")) == c(FALSE, TRUE)))
  expect_true(file.exists(file.path(out, "vignettes/figure/start/unnamed-chunk-2-1.png")))
  expect_match(read_page(out, "articles/bad"), "oh no")

  suppressMessages(out <- build_site(path, preview = FALSE, knit = FALSE, out = "plain"))
  expect_no_match(read_page(out, "articles/start"), "[1] 42", fixed = TRUE)
  suppressMessages(out <- build_articles(path, out = "part"))
  expect_match(read_page(out, "articles/start"), "[1] 42", fixed = TRUE)
  expect_error(build_site(path, knit = NA), "knit")
})

test_that("a preview knits again after a save", {
  skip_on_cran()
  skip_if_not(docly_is_installed())
  skip_if_not_installed("knitr")
  local_mocked_bindings(open_browser = function(url) opened <<- url)
  opened <- NULL
  withr::defer(suppressMessages(stop_preview()))
  path <- local_package(list("vignettes/start.Rmd" = vignette("Start", chunk("6 * 7"))))

  suppressMessages(site <- preview_site(path, port = 48223))
  page <- function() paste(readLines(paste0(opened, "articles/start"), warn = FALSE), collapse = "\n")
  shows <- function(text) {
    for (i in 1:150) if (grepl(text, page())) return(TRUE) else Sys.sleep(0.2)
    FALSE
  }
  expect_true(shows("42"))
  writeLines(vignette("Start", chunk("1000 + 234")), file.path(path, "vignettes/start.Rmd"))
  expect_true(shows("1234"))
  writeLines(vignette("Start", chunk("stop('it broke')")), file.path(path, "vignettes/start.Rmd"))
  expect_true(shows("knitted"))

  # The helper stops by itself when only the server is stopped.
  watcher <- previews[[path]]$watcher
  expect_true(watcher$is_alive())
  site$kill()
  watcher$wait(15000)
  expect_false(watcher$is_alive())
})

rd <- function(name, examples, ...) {
  c(paste0("\\name{", name, "}"), paste0("\\title{", name, "}"), ..., "\\examples{", examples, "}")
}

test_that("the examples of help pages give their results", {
  skip_if_not_installed("knitr")
  path <- local_package(list(
    "man/add.Rd" = rd("add", c(
      "\\dontshow{secret <- 40}", "secret + 2", "plot(1)",
      "\\dontrun{stop('never')}", "\\donttest{", "\"50\\%\"", "}"
    )),
    "man/when.Rd" = rd("when", c(
      "\\dontshow{if (1 > 2) withAutoprint(\\{ # examplesIf}", "stop('not now')", "\\dontshow{\\}) # examplesIf}", "8 * 8"
    )),
    "man/quiet.Rd" = rd("quiet", "\\dontrun{stop('no')}"),
    "man/hidden.Rd" = rd("hidden", "1", "\\keyword{internal}"),
    "man/none.Rd" = c("\\name{none}", "\\title{None}")
  ))
  expect_setequal(examples_to_run(path), paste0("man/", c("add", "when", "quiet"), ".Rd"))
  before <- list.files(path, recursive = TRUE)
  result <- update(path)
  expect_length(result$failed, 0)
  expect_equal(list.files(path, recursive = TRUE), before)

  add <- readLines(file.path(result$copy, "man/add.md"))
  expect_true(all(c("## [1] 42", '## [1] "50%"', "stop('never')") %in% add))
  expect_false(any(grepl("dontshow|<- 40|Error", add)))
  expect_true(any(grepl("examples/add-.*png", add)))
  expect_length(list.files(file.path(result$copy, "man/examples")), 1)
  when <- readLines(file.path(result$copy, "man/when.md"))
  expect_true(all(c("stop('not now')", "## [1] 64") %in% when))
  expect_false(any(grepl("examplesIf|docly_if", when)))
  expect_equal(file.size(file.path(result$copy, "man/quiet.md")), 0)
})

test_that("an example that fails, or stops R, leaves the others alone", {
  skip_if_not_installed("knitr")
  path <- local_package(list(
    "man/add.Rd" = rd("add", "stop('no {luck}')"),
    "man/bye.Rd" = rd("bye", "quit(status = 3)"),
    "man/fine.Rd" = rd("fine", c("6 * 7", "file.path(tempdir(), 'a')"))
  ))
  result <- update(path)
  expect_setequal(names(result$failed), c("man/add.Rd", "man/bye.Rd"))
  expect_match(result$failed[["man/add.Rd"]], "no {luck}", fixed = TRUE)
  expect_match(result$failed[["man/bye.Rd"]], "R stopped")
  expect_true(all(c("## [1] 42", '## [1] "/tmp/Rtmp/a"') %in% gsub("\\\\+", "/", readLines(file.path(result$copy, "man/fine.md")))))
  expect_false(any(file.exists(file.path(result$copy, c("man/add.md", "man/bye.md")))))
  expect_true("no luck" %in% with_error("man/add.Rd", "no luck"))
})

test_that("only the help pages that changed run again, and only when asked", {
  skip_if_not_installed("knitr")
  path <- local_package(list("man/add.Rd" = rd("add", "6 * 7"), "man/sum.Rd" = rd("sum", "8 * 8")))
  ran <- character()
  real <- run_examples
  local_mocked_bindings(run_examples = function(package, files) {
    ran <<- c(ran, files)
    real(package, files)
  })
  copy <- update(path, what = "vignettes")$copy
  expect_length(ran, 0)
  update(path)
  expect_setequal(ran, c("man/add.Rd", "man/sum.Rd"))
  ran <- character()
  update(path)
  expect_length(ran, 0)

  writeLines(rd("add", "100 + 23"), file.path(path, "man/add.Rd"))
  update(path)
  expect_equal(ran, "man/add.Rd")
  expect_true("## [1] 123" %in% readLines(file.path(copy, "man/add.md")))

  # Not asked for: the results go, and come back later.
  update(path, what = "vignettes")
  expect_false(file.exists(file.path(copy, "man/add.md")))
  update(path)
  expect_true(file.exists(file.path(copy, "man/add.md")))

  # No examples any more
  writeLines(c("\\name{add}", "\\title{Add}"), file.path(path, "man/add.Rd"))
  update(path)
  expect_false(file.exists(file.path(copy, "man/add.md")))
})

test_that("the site shows the results of examples, unless told not to", {
  skip_if_not(docly_is_installed())
  skip_if_not_installed("knitr")
  path <- local_package(list("man/add.Rd" = rd("add", c("6 * 7", "plot(1)"))))
  out <- suppressMessages(build_site(path, preview = FALSE))
  expect_match(read_page(out, "reference/add"), "[1] 42", fixed = TRUE)
  expect_length(list.files(file.path(out, "man/examples"), "^add-.*png$"), 1)
  out <- suppressMessages(build_site(path, preview = FALSE, examples = FALSE))
  expect_no_match(read_page(out, "reference/add"), "[1] 42", fixed = TRUE)
  expect_error(build_site(path, examples = NA), "examples")
})

test_that("a plot with alternative text has no made-up caption", {
  skip_if_not_installed("knitr")
  path <- local_package(list("vignettes/start.Rmd" = vignette("Start",
    chunk("plot(1)", options = ", fig.alt=\"One dot\""),
    chunk("plot(2)", options = ", fig.alt=\"Two\", fig.cap=\"A caption\"")
  )))
  suppressMessages(result <- knit_vignette(path, "vignettes/start.Rmd"))
  text <- paste(readLines(file.path(path, "vignettes/start.md")), collapse = "\n")
  expect_match(text, 'alt="One dot"', fixed = TRUE)
  expect_no_match(text, "plot of chunk", fixed = TRUE)
  expect_match(text, "A caption", fixed = TRUE)
})

test_that("the R code in the text of help pages is run", {
  skip_if_not_installed("knitr")
  page <- function(name, ...) c(paste0("\\name{", name, "}"), paste0("\\title{", name, "}"), "\\description{", ..., "}")
  path <- local_package(list(
    "man/facts.Rd" = page(
      "facts", "Six times seven is \\Sexpr{x <- 6 * 7; x}, 100\\% sure. \\Sexpr[results=hide]{y <- 1}",
      "\\Sexpr[results=rd,stage=render]{paste0(\"\\\\\\\\emph{\", x, \"}\")}",
      "\\Sexpr[results=verbatim]{x + y}", "\\Sexpr{\"50\\% {a}\"}", "\\Sexpr{stop(\"no\")}", "\\doi{10.1/x}"
    ),
    "man/badge.Rd" = page("badge", "\\Sexpr[results=rd, stage=render]{lifecycle::badge(\"stable\")}")
  ))
  expect_equal(pages_with_code(path), "man/facts.Rd")
  result <- update(path)
  expect_equal(readLines(file.path(result$copy, "man/facts.sexpr")), c(
    "%% docly: x <- 6 * 7; x", "42",
    "%% docly: y <- 1", "",
    "%% docly: paste0(\"\\\\emph{\", x, \"}\")", "\\emph{42}",
    "%% docly: x + y", "\\preformatted{[1] 43}",
    "%% docly: \"50% {a}\"", "50\\% \\{a\\}"
  ))
  expect_false(file.exists(file.path(result$copy, "man/badge.sexpr")))
  expect_false(file.exists(file.path(path, "man/facts.sexpr")))
})

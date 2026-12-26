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

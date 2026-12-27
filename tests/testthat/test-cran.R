description <- function(...) {
  fields <- c(Package = "mypackage", ...)
  matrix(fields, 1, dimnames = list(NULL, names(fields)))
}

# CRAN's answer, without asking CRAN. Counts how often it is asked.
local_cran <- function(answer, env = parent.frame()) {
  rm(list = ls(on_cran, all.names = TRUE), envir = on_cran)
  withr::local_options(docly.cran = NULL, .local_envir = env)
  asked <- new.env()
  asked$times <- 0
  local_mocked_bindings(cran_description = function(name) {
    asked$times <- asked$times + 1
    answer
  }, .env = env)
  asked
}

test_that("a package on CRAN is found, and is looked up once", {
  path <- local_package()
  asked <- local_cran(description(URL = "https://mypackage.test, https://github.com/Me/mypackage/"))
  expect_true(is_on_cran(path))
  expect_true(is_on_cran(path))
  expect_equal(asked$times, 1)
  local_mocked_bindings(cran_timeline = function(name) character())
  expect_equal(docly_environment("--r-package=.", path), c("current", DOCLY_ON_CRAN = "true"))
  expect_null(docly_environment("--spec=api.yaml", path))
})

test_that("the same address for problems or the same email is enough", {
  path <- local_package()
  local_cran(description(BugReports = "https://github.com/me/mypackage/issues"))
  expect_true(is_on_cran(path))

  writeLines(c("Package: mypackage", "Authors@R: person(\"Ann\", email = \"ann@me.test\")"), file.path(path, "DESCRIPTION"))
  local_cran(description(Maintainer = "Ann Lee <Ann@me.test>"))
  expect_true(is_on_cran(path))
})

test_that("someone else's package with the same name isn't yours", {
  path <- local_package()
  local_cran(description(Maintainer = "Bo Berg <bo@other.test>", URL = "https://github.com/other/mypackage"))
  expect_false(is_on_cran(path))
  expect_null(docly_environment("--r-package=.", path))
})

test_that("a package that isn't on CRAN has no link", {
  asked <- local_cran(matrix(character(), 1, 0))
  path <- local_package()
  expect_false(is_on_cran(path))
  expect_false(is_on_cran(path))
  expect_equal(asked$times, 1)
})

test_that("without internet there is no link, and the next build asks again", {
  path <- local_package()
  asked <- local_cran(NULL)
  expect_false(is_on_cran(path))
  expect_false(is_on_cran(path))
  expect_equal(asked$times, 2)
})

test_that("CRAN isn't asked when there is nothing to compare, or when it is turned off", {
  path <- local_package()
  asked <- local_cran(description(URL = "https://github.com/me/mypackage"))
  withr::with_options(list(docly.cran = FALSE), expect_false(is_on_cran(path)))
  writeLines(c("Package: mypackage", "Title: An Example"), file.path(path, "DESCRIPTION"))
  expect_false(is_on_cran(path))
  expect_false(is_on_cran(withr::local_tempdir()))
  expect_equal(asked$times, 0)
})

test_that("the changelog gets the days of CRAN's releases", {
  path <- local_package()
  local_cran(description(URL = "https://github.com/me/mypackage"))
  asked <- 0
  local_mocked_bindings(cran_timeline = function(name) {
    asked <<- asked + 1
    '{"name":"x","timeline":{"0.0.9":"2025-12-01T09:00:00+00:00","0.1.0":"2026-01-31T10:00:00+00:00"},"other":{"1":"2"}}'
  })
  for (n in 1:2) expect_equal(docly_environment("--r-package=.", path)[["DOCLY_CRAN_RELEASES"]], "0.0.9=2025-12-01,0.1.0=2026-01-31")
  expect_equal(asked, 1)
  file.remove(file.path(path, "NEWS.md"))
  expect_equal(docly_environment("--r-package=.", path), c("current", DOCLY_ON_CRAN = "true"))
  expect_null(read_timeline(character()))
  expect_null(read_timeline('{"error":"not found"}'))
})

test_that("the package's folder in its repository is known, also for a copy", {
  root <- normalizePath(withr::local_tempdir(), winslash = "/")
  dir.create(file.path(root, ".git"))
  dir.create(file.path(root, "packages", "r"), recursive = TRUE)
  expect_equal(source_folder(root), ".")
  expect_equal(source_folder(file.path(root, "packages", "r")), "packages/r")
  copies[["a-copy"]] <- file.path(root, "packages", "r")
  withr::defer(rm("a-copy", envir = copies))
  expect_equal(source_folder(copied_from("a-copy")), "packages/r")
})

test_that("a copy says which package it is of", {
  local_cran(matrix(character(), 1, 0))
  original <- local_package()
  copy <- local_package()
  expect_null(docly_environment("--r-package=.", original))
  copies[[copy]] <- original
  withr::defer(rm(list = copy, envir = copies))
  expect_equal(docly_environment(paste0("--r-package=", copy), original), c("current", DOCLY_SOURCE_PACKAGE = original))
})

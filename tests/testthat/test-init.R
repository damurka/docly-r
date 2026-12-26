test_that("a package gets a settings file", {
  path <- local_package()
  suppressMessages(file <- init_site(path))
  expect_equal(basename(file), "_docly.yml")
  lines <- readLines(file)
  expect_equal(lines[3:8], c(
    "themePreset: default", "",
    "headerLinks:", "  - text: GitHub", "    url: https://github.com/me/mypackage", "    icon: github"
  ))
  expect_match(lines, "^# reference:", all = FALSE)
  expect_equal(readLines(file.path(path, ".Rbuildignore")), c("^_docly\\.yml$", "^docly$", "^dist$"))
  expect_error(init_site(path), "already has")
})

test_that("groups that are in _pkgdown.yml aren't suggested again", {
  path <- local_package(list("_pkgdown.yml" = "reference:"))
  suppressMessages(file <- init_site(path))
  expect_match(readLines(file), "come from _pkgdown.yml", all = FALSE)
  expect_no_match(readLines(file), "starts_with")
})

test_that(".Rbuildignore keeps its lines", {
  path <- local_package(list(".Rbuildignore" = c("^docs$", "^dist$")))
  suppressMessages(init_site(path))
  expect_equal(readLines(file.path(path, ".Rbuildignore")), c("^docs$", "^dist$", "^_docly\\.yml$", "^docly$"))
})

test_that("the link is to the repository itself", {
  path <- local_package(list("DESCRIPTION" = c("Package: x", "BugReports: https://github.com/me/x/issues")))
  expect_true("    url: https://github.com/me/x" %in% github_link(path))
  path <- local_package(list("DESCRIPTION" = c("Package: x", "URL: https://example.com")))
  expect_null(github_link(path))
})

test_that("an OpenAPI document gets one too", {
  path <- withr::local_tempdir()
  expect_error(init_site(path), "neither")
  writeLines("openapi: 3.1.0", file.path(path, "openapi.yaml"))
  suppressMessages(file <- init_site(path))
  expect_true("spec: openapi.yaml" %in% readLines(file))
  expect_false(file.exists(file.path(path, ".Rbuildignore")))
})

test_that("Docly reads the new file", {
  skip_if_no_yml()
  path <- local_package()
  suppressMessages({
    init_site(path)
    out <- build_site(path, preview = FALSE)
  })
  expect_match(readLines(file.path(out, "index.html"), warn = FALSE), "github.com/me/mypackage", all = FALSE)

  # Every comment is right too: uncommented, it groups the functions.
  file <- file.path(path, "_docly.yml")
  lines <- sub("^# (?=(reference| ))", "", readLines(file), perl = TRUE)
  writeLines(sub("get_", "add", lines, fixed = TRUE), file)
  suppressMessages(out <- build_site(path, preview = FALSE))
  expect_true(dir.exists(file.path(out, "reference", "get-data")))
})

test_that("an old program is told apart", {
  local_mocked_bindings(binary_version = function(binary) "0.6.1")
  expect_error(check_reads("docly", "--config=_docly.yml"), "0.6.2")
  expect_silent(check_reads("docly", "--config=docly.config.json"))
  local_mocked_bindings(binary_version = function(binary) NA_character_)
  expect_error(check_reads("docly", "--config=_docly.yml"), "0.6.2")
  local_mocked_bindings(binary_version = function(binary) "0.7.0")
  expect_silent(check_reads("docly", "--config=_docly.yml"))
})

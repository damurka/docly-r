test_that("a package gets an options file", {
  path <- local_package()
  suppressMessages(file <- init_site(path))
  expect_equal(readLines(file), c(
    "{",
    '  "rPackage": "..",',
    '  "headerLinks": [{ "text": "GitHub", "url": "https://github.com/me/mypackage", "icon": "github" }],',
    '  "themePreset": "default"',
    "}"
  ))
  expect_equal(readLines(file.path(path, ".Rbuildignore")), c("^docly$", "^dist$"))
  expect_error(init_site(path), "already has")
})

test_that(".Rbuildignore keeps its lines", {
  path <- local_package(list(".Rbuildignore" = c("^docs$", "^dist$")))
  suppressMessages(init_site(path))
  expect_equal(readLines(file.path(path, ".Rbuildignore")), c("^docs$", "^dist$", "^docly$"))
})

test_that("the link is to the repository itself", {
  path <- local_package(list("DESCRIPTION" = c("Package: x", "BugReports: https://github.com/me/x/issues")))
  expect_match(github_link(path), '"https://github.com/me/x"', fixed = TRUE)
  path <- local_package(list("DESCRIPTION" = c("Package: x", "URL: https://example.com")))
  expect_null(github_link(path))
})

test_that("an OpenAPI document gets one too", {
  path <- withr::local_tempdir()
  expect_error(init_site(path), "neither")
  writeLines("openapi: 3.1.0", file.path(path, "openapi.yaml"))
  suppressMessages(file <- init_site(path))
  expect_match(readLines(file), '"spec": "../openapi.yaml"', fixed = TRUE, all = FALSE)
  expect_false(file.exists(file.path(path, ".Rbuildignore")))
})

test_that("text is safe in JSON", {
  expect_equal(json_string('a "b" \\c'), '"a \\"b\\" \\\\c"')
})

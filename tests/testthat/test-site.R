# These run the program itself.

test_that("a whole site is built", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  expect_message(out <- build_site(path, preview = FALSE), "Wrote \\d+ pages")
  expect_equal(normalizePath(out, winslash = "/"), file.path(path, "dist"))
  pages <- html_pages(out)
  expect_true(all(c(
    "index.html", "reference/index.html", "reference/add/index.html",
    "articles/start/index.html", "changelog/index.html"
  ) %in% pages))
})

test_that("the site says who wrote the package and how to cite it", {
  skip_if_no_yml()
  path <- local_package(list(
    "DESCRIPTION" = c(
      "Package: mypackage", "Title: An Example", "Version: 0.1.0",
      "Authors@R: person(\"Ann\", \"Lee\", role = c(\"aut\", \"cre\"))",
      "License: MIT + file LICENSE", "BugReports: https://github.com/me/mypackage/issues"
    ),
    "LICENSE" = c("YEAR: 2025", "COPYRIGHT HOLDER: Ann Lee"),
    ".github/CODE_OF_CONDUCT.md" = c("# Code of conduct", "", "Be kind.")
  ))
  out <- suppressMessages(build_site(path, preview = FALSE))
  page <- function(name) paste(readLines(file.path(out, "about", name, "index.html"), warn = FALSE), collapse = "\n")
  expect_match(page("authors"), "Ann Lee")
  expect_match(page("citation"), "@Manual", fixed = TRUE)
  expect_match(page("license"), "Permission is hereby granted")
  expect_match(page("code-of-conduct"), "Be kind")
  expect_match(page("license"), "https://github.com/me/mypackage/issues", fixed = TRUE)
})

test_that("options and the options file are used", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  suppressMessages(init_site(path))
  suppressMessages(build_site(path, preview = FALSE, out = "site", base = "/mypackage", site_url = "https://me.test"))
  home <- paste(readLines(file.path(path, "site", "index.html"), warn = FALSE), collapse = "\n")
  expect_match(home, "https://github.com/me/mypackage", fixed = TRUE)
  expect_match(home, "/mypackage/_assets/", fixed = TRUE)
  expect_true(file.exists(file.path(path, "site", "sitemap.xml")))
})

test_that("each part is built alone", {
  skip_if_not(docly_is_installed())
  parts <- list(
    list(build_reference, c("reference/add/index.html", "reference/index.html")),
    list(build_articles, c("articles/index.html", "articles/start/index.html")),
    list(build_home, "index.html"),
    list(build_news, "changelog/index.html")
  )
  for (part in parts) {
    path <- local_package()
    suppressMessages(out <- part[[1]](path))
    expect_setequal(html_pages(out), part[[2]])
    expect_true(dir.exists(file.path(out, "_assets")))
  }
})

test_that("a part leaves the other pages alone", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  suppressMessages(out <- build_site(path, preview = FALSE))
  before <- list.files(out, recursive = TRUE)
  writeLines(c("# mypackage 0.2.0", "", "* Something newer."), file.path(path, "NEWS.md"))
  writeLines(c("# mypackage", "", "Another text."), file.path(path, "README.md"))
  suppressMessages(build_news(path))
  read <- function(file) paste(readLines(file.path(out, file), warn = FALSE), collapse = "\n")
  expect_match(read("changelog/index.html"), "Something newer")
  expect_no_match(read("index.html"), "Another text")
  expect_equal(list.files(out, recursive = TRUE), before)
})

test_that("a part that isn't there is an error", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  unlink(file.path(path, c("NEWS.md", "vignettes", "man")), recursive = TRUE)
  expect_error(build_news(path), "NEWS.md")
  expect_error(build_articles(path), "vignettes")
  expect_error(build_reference(path), "man")
  expect_false(dir.exists(file.path(path, "dist")))
})

test_that("Docly's errors are shown", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  expect_error(build_site(path, preview = FALSE, wat = "x"), "unknown option --wat")
  expect_error(build_site(path, preview = FALSE, guides = "nope"), "guides folder not found")
  expect_error(build_site(withr::local_tempdir(), preview = FALSE), "nothing to make docs from")
})

test_that("a good package has no problems", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  expect_message(found <- check_site(path), "No problems")
  expect_equal(nrow(found), 0)
  expect_named(found, c("type", "file", "line", "problem"))
  expect_false(dir.exists(file.path(path, "dist")))
})

test_that("problems are found", {
  skip_if_not(docly_is_installed())
  path <- local_package(list(
    "README.md" = c("# mypackage", "", "See [this](nothing.md) and ![](lost.png)."),
    "man/add.Rd" = c("\\name{add}", "\\alias{add}", "\\title{Add}", "\\description{Adds.}", "\\nonsense{x}")
  ))
  expect_message(found <- check_site(path), "problem")
  expect_setequal(unique(found$type), c("rd", "site", "link"))
  expect_equal(found$file[found$type == "site"], "README.md")
  expect_match(found$problem[found$type == "link"], "nothing.md")
  expect_true(5L %in% found$line[found$type == "rd"])
})

test_that("the names in the groups are checked", {
  skip_if_no_yml()
  groups <- c("reference:", "- title: All", "  contents:", "  - add", "  - subtract", "  - divide")
  for (file in c("_docly.yml", "_pkgdown.yml")) {
    path <- local_package(stats::setNames(list(groups), file))
    suppressMessages(found <- check_site(path))
    expect_equal(found$type, c("settings", "settings"))
    expect_equal(found$file, c(file, file))
    expect_match(found$problem[[1]], "subtract")

    writeLines(groups[1:4], file.path(path, file))
    suppressMessages(found <- check_site(path))
    expect_equal(nrow(found), 0)
  }
})

test_that("a site that can't be built is a problem", {
  skip_if_not(docly_is_installed())
  path <- local_package()
  suppressMessages(found <- check_site(path, guides = "nope"))
  expect_equal(found$type, "site")
  expect_match(found$problem, "guides folder not found")
})

test_that("a preview runs in the background until it is stopped", {
  skip_on_cran()
  skip_if_not(docly_is_installed())
  opened <- NULL
  local_mocked_bindings(open_browser = function(url) opened <<- url)
  withr::defer(suppressMessages(stop_preview()))
  path <- local_package()

  suppressMessages(site <- preview_site(path, port = 48123))
  expect_true(site$is_alive())
  expect_match(opened, "^http://localhost:\\d+/$")
  page <- function() paste(readLines(opened, warn = FALSE), collapse = "\n")
  expect_match(page(), "mypackage")

  writeLines(c("# mypackage", "", "Changed while it runs."), file.path(path, "README.md"))
  for (i in 1:50) if (grepl("Changed while it runs", page())) break else Sys.sleep(0.1)
  expect_match(page(), "Changed while it runs")

  # A second one for the same folder takes its place.
  suppressMessages(again <- build_site(path, preview = TRUE))
  expect_false(site$is_alive())
  expect_message(count <- stop_preview(), "Stopped 1 preview")
  expect_equal(count, 1L)
  expect_message(stop_preview(), "No preview")
})

test_that("a preview that can't start is explained", {
  skip_on_cran()
  skip_if_not(docly_is_installed())
  expect_error(preview_site(local_package(), guides = "nope"), "guides folder not found")
})

test_that("a version in development has its own place", {
  skip_if_no_yml()
  skip_if(package_version(binary_version(find_docly()), strict = FALSE) < "0.9.0", "Docly is older than 0.9.0")
  path <- local_package(list(
    "DESCRIPTION" = c("Package: mypackage", "Title: An Example", "Version: 0.1.0.9000"),
    "_docly.yml" = "development: auto"
  ))
  out <- suppressMessages(build_site(path, preview = FALSE))
  expect_equal(basename(out), "dev")
  page <- paste(readLines(file.path(out, "reference", "add", "index.html"), warn = FALSE), collapse = "\n")
  expect_match(page, "version in development")
  expect_match(page, "noindex")
  expect_match(page, 'href="/dev/reference/"', fixed = TRUE)
  expect_false(file.exists(file.path(path, "dist", "index.html")))

  unlink(file.path(path, "dist"), recursive = TRUE)
  suppressMessages(build_news(path))
  expect_true(file.exists(file.path(path, "dist", "dev", "changelog", "index.html")))

  writeLines(c("Package: mypackage", "Title: An Example", "Version: 0.1.0"), file.path(path, "DESCRIPTION"))
  expect_equal(basename(suppressMessages(build_site(path, preview = FALSE))), "dist")
})

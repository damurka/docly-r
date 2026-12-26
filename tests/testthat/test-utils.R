test_that("options become the command line's", {
  expect_equal(cli_options(list()), character())
  expect_equal(
    cli_options(list(site_url = "https://x.test", strict = TRUE, base = NULL, port = 3000L)),
    c("--site-url=https://x.test", "--strict", "--port=3000")
  )
  expect_equal(cli_options(list(strict = FALSE)), character())
  expect_equal(cli_options(list(port = 100000)), "--port=100000")
  expect_error(cli_options(list("x")), "need a name")
  expect_error(cli_options(list(title = c("a", "b"))), "title")
  expect_error(cli_options(list(title = NA)), "title")
})

test_that("the package and its options file are found", {
  path <- local_package()
  expect_equal(site_args("build", path), c("build", "--r-package=."))
  writeLines("{}", file.path(path, "docly.config.json"))
  expect_equal(find_config(path), "docly.config.json")
  dir.create(file.path(path, "docly"))
  writeLines("{}", file.path(path, "docly", "docly.config.json"))
  expect_equal(find_config(path), "docly/docly.config.json")
  writeLines("themePreset: ocean", file.path(path, "_docly.yml"))
  expect_equal(find_config(path), "_docly.yml")
  expect_equal(site_args("build", path), c("build", "--config=_docly.yml", "--r-package=."))
  expect_equal(site_args("dev", withr::local_tempdir()), "dev")
})

test_that("the folder for the site is Docly's own choice", {
  path <- local_package()
  expect_equal(output_folder(path, list()), file.path(path, "dist"))
  expect_equal(output_folder(path, list(out = "/srv/site")), "/srv/site")
  writeLines('{ "out": "public" }', file.path(path, "docly.config.json"))
  expect_equal(output_folder(path, list()), file.path(path, "public"))
  expect_equal(output_folder(path, list(out = "site")), file.path(path, "site"))

  yml <- file.path(path, "_docly.yml")
  for (line in c("out: my site", "out: 'my site'", 'out: "my site"  # here', "out: my site # here")) {
    writeLines(c("title: x", line, "theme: dark"), yml)
    expect_equal(output_folder(path, list()), file.path(path, "my site"))
  }
  writeLines(c("# out: no", "title: about: out"), yml)
  expect_equal(output_folder(path, list()), file.path(path, "dist"))
})

test_that("Docly's answers are understood", {
  folder <- normalizePath(withr::local_tempdir("my site "), winslash = "/")
  built <- read_output(list(
    stdout = paste0("Docly: wrote 12 pages to ", folder, "\n  R package: x 1.0\n"),
    stderr = paste0(
      "docly: something odd\n  note:      README.md: the image a.png wasn't found.\n",
      "\ndocly: 2 links lead nowhere:\n    index.md and 3 more: /a\n    news.md: #b  (the page has no such heading)\n",
      "  Use --strict to stop the build when this happens.\n"
    )
  ))
  expect_equal(built$pages, 12L)
  expect_equal(built$out, folder)
  expect_equal(built$notes, c("README.md: the image a.png wasn't found.", "something odd"))
  expect_equal(built$links, c("index.md and 3 more: /a", "news.md: #b  (the page has no such heading)"))

  links <- link_problems(built$links)
  expect_equal(links$file, c("index.md and 3 more", "news.md"))
  expect_match(links$problem[[1]], "/a$")
  expect_equal(site_problems(built$notes)$file, c("README.md", NA))
  expect_equal(nrow(link_problems(character())), 0)
  expect_equal(nrow(site_problems(character())), 0)
})

test_that("messages show braces as they are", {
  expect_error(stop_with("It failed.", c("bad {thing}", "at {x}")), "bad {thing}", fixed = TRUE)
})

test_that("a wrong folder is an error", {
  expect_error(build_site(file.path(tempdir(), "nothing-here")), "no folder")
  expect_error(build_site(c("a", "b")), "path")
  expect_error(build_site(tempdir(), preview = "yes"), "preview")
  expect_error(preview_site(tempdir(), port = 0), "port")
  expect_error(preview_site(tempdir(), port = "3000"), "port")
})

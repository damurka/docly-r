test_that("a missing program is explained", {
  local_no_docly()
  expect_false(docly_is_installed())
  expect_error(docly_version(), "install_docly")
  path <- local_package()
  expect_error(build_site(path, preview = FALSE), "install_docly")
  expect_error(build_reference(path), "install_docly")
  expect_error(check_site(path), "install_docly")
  expect_error(preview_site(path), "install_docly")
})

test_that("DOCLY_PATH comes first, then the cache, then the PATH", {
  local_no_docly()
  name <- if (is_windows()) "docly.exe" else "docly"
  add_program <- function(folder) {
    dir.create(folder, recursive = TRUE, showWarnings = FALSE)
    file <- file.path(folder, name)
    writeLines("", file)
    Sys.chmod(file, "0755")
    normalizePath(file, winslash = "/")
  }
  same <- function(x, y) expect_equal(normalizePath(x, winslash = "/"), y)

  folder <- withr::local_tempdir()
  # Sys.which() itself needs a tool on the PATH outside Windows.
  if (is_windows()) {
    on_path <- add_program(folder)
    withr::local_envvar(PATH = folder)
    same(find_docly(), on_path)
  }

  cached <- add_program(dirname(cached_binary()))
  same(find_docly(), cached)

  given <- add_program(withr::local_tempdir())
  withr::local_envvar(DOCLY_PATH = given)
  same(find_docly(), given)
})

test_that("a wrong DOCLY_PATH is an error, not ignored", {
  local_no_docly()
  withr::local_envvar(DOCLY_PATH = file.path(tempdir(), "nothing-here"))
  expect_false(docly_is_installed())
  expect_error(check_docly(), "DOCLY_PATH")
})

test_that("each computer gets its program", {
  expect_equal(platform("Windows", "x86-64"), "windows-x64")
  expect_equal(platform("Windows", "aarch64"), "windows-x64")
  expect_equal(platform("Darwin", "arm64"), "macos-arm64")
  expect_equal(platform("Darwin", "x86_64"), "macos-x64")
  expect_equal(platform("Linux", "x86_64"), "linux-x64")
  expect_equal(platform("Linux", "aarch64"), "linux-arm64")
  expect_error(platform("SunOS", "sun4v"), "npm install")
  expect_error(platform("Linux", "riscv64"), "npm install")
})

test_that("versions have their own address", {
  expect_match(release_url("latest"), "/releases/latest/download$")
  expect_match(release_url("0.6.2"), "/releases/download/v0.6.2$")
  expect_error(install_docly("newest"), "version")
})

# A release in a folder, so that nothing is downloaded from the internet.
local_release <- function(checksum = NULL, env = parent.frame()) {
  folder <- withr::local_tempdir(.local_envir = env)
  name <- if (is_windows()) "docly.exe" else "docly"
  zip <- file.path(folder, paste0("docly-", platform(), ".zip"))
  withr::with_dir(folder, {
    writeLines("a program", name)
    utils::zip(zip, name, flags = "-q")
  })
  if (is.null(checksum)) checksum <- cli::hash_file_sha256(zip)
  writeLines(checksum, paste0(zip, ".sha256"))
  url <- paste0("file://", if (is_windows()) "/", normalizePath(folder, winslash = "/"))
  local_mocked_bindings(
    release_url = function(version) url,
    binary_version = function(binary) if (file.exists(binary)) "9.8.7" else NA_character_,
    .env = env
  )
}

test_that("the program is downloaded once", {
  skip_if(Sys.which("zip") == "", "zip isn't installed")
  local_release()
  withr::local_envvar(DOCLY_PATH = NA, R_USER_CACHE_DIR = withr::local_tempdir())

  expect_message(expect_message(path <- install_docly(), "Downloading"), "Installed Docly 9.8.7")
  expect_true(file.exists(path))
  expect_equal(find_docly(), path)
  expect_equal(docly_version(), package_version("9.8.7"))

  expect_message(expect_message(install_docly(), "already installed"), "force = TRUE")
  expect_message(install_docly("9.8.7"), "already installed")
  suppressMessages(expect_message(install_docly(force = TRUE), "Installed"))
})

test_that("a program that can't say its version gives NA", {
  local_mocked_bindings(check_docly = function() "docly", binary_version = function(binary) NA_character_)
  suppressMessages(expect_message(version <- docly_version(), "doesn't say"))
  expect_s3_class(version, "package_version")
  expect_true(is.na(version))
})

test_that("a damaged download isn't used", {
  skip_if(Sys.which("zip") == "", "zip isn't installed")
  local_release(checksum = strrep("0", 64))
  withr::local_envvar(DOCLY_PATH = NA, R_USER_CACHE_DIR = withr::local_tempdir())
  suppressMessages(expect_error(install_docly(), "checksum"))
  expect_false(file.exists(cached_binary()))
})

test_that("a failed download is explained", {
  local_mocked_bindings(release_url = function(version) "file:///nothing/here")
  withr::local_envvar(DOCLY_PATH = NA, R_USER_CACHE_DIR = withr::local_tempdir())
  suppressMessages(expect_error(install_docly(), "Couldn't download"))
})

#' Preview a site while you write
#'
#' Starts the site on this computer and opens it in the browser. A page reloads
#' when you save a file it is made from. The preview runs in the background, so
#' you can go on using R.
#'
#' The preview stops when you close R, when you start another one for the same
#' folder, or with `stop_preview()`.
#'
#' @inheritParams build_site
#' @param port The port to use. The default is 3000, or the next free one.
#' @param ... Options for Docly, as in [build_site()].
#' @return `preview_site()` returns the running process, a [processx::process],
#'   invisibly. Stop it with its `$kill()` method, or with `stop_preview()`.
#'   `stop_preview()` returns the number of previews it stopped, invisibly.
#' @export
#' @examples
#' \dontrun{
#' site <- preview_site()
#'
#' # When you are done
#' site$kill()
#' }
preview_site <- function(path = ".", port = NULL, ...) {
  path <- check_path(path)
  options <- list(...)
  if (!is.null(port)) {
    if (!is.numeric(port) || length(port) != 1 || is.na(port) || port != round(port) || port < 1 || port > 65535) {
      abort("{.arg port} must be a whole number from 1 to 65535.")
    }
    options$port <- as.integer(port)
  }
  binary <- check_docly()
  stop_previews(path)

  # A file, because a full pipe that nobody reads would stop the server.
  log <- tempfile("docly-preview-", fileext = ".log")
  process <- withr::with_dir(path, processx::process$new(
    binary, site_args("dev", path, options),
    stdout = log, stderr = "2>&1", cleanup = TRUE, cleanup_tree = TRUE
  ))
  url <- wait_for_url(process, log)
  # Kept here too: processx stops a process that nothing refers to.
  previews[[path]] <- process

  for (note in preview_notes(log)) cli::cli_alert_warning("{note}")
  cli::cli_alert_success("Preview at {.url {url}}")
  cli::cli_alert_info("Pages reload when you save a file. To stop, run {.run docly::stop_preview()}.")
  open_browser(url)
  invisible(process)
}

#' @rdname preview_site
#' @export
stop_preview <- function() {
  count <- stop_previews()
  if (count) {
    cli::cli_alert_success("Stopped {count} preview{?s}.")
  } else {
    cli::cli_alert_info("No preview is running.")
  }
  invisible(count)
}

previews <- new.env(parent = emptyenv())

stop_previews <- function(paths = ls(previews, all.names = TRUE)) {
  count <- 0L
  for (path in paths) {
    process <- previews[[path]]
    if (is.null(process)) next
    if (process$is_alive()) {
      process$kill_tree()
      process$wait(5000)
      count <- count + 1L
    }
    rm(list = path, envir = previews)
  }
  count
}

read_log <- function(log) {
  if (!file.exists(log)) return(character())
  output_lines(paste(readLines(log, warn = FALSE, encoding = "UTF-8"), collapse = "\n"))
}

preview_notes <- function(log) {
  lines <- read_log(log)
  trimws(sub("^  note: ", "", lines[startsWith(lines, "  note: ")]))
}

# Docly prints the address when the site is ready.
wait_for_url <- function(process, log, seconds = 60) {
  end <- Sys.time() + seconds
  repeat {
    alive <- process$is_alive()
    lines <- read_log(log)
    url <- grep("^Docly: http", lines, value = TRUE)
    if (length(url)) return(sub("^Docly: ", "", url[[1]]))
    if (!alive) {
      result <- list(stderr = paste(lines, collapse = "\n"), status = process$get_exit_status())
      stop_with("Docly couldn't start the preview.", failure(result))
    }
    if (Sys.time() > end) {
      process$kill_tree()
      abort("The preview didn't start in {seconds} seconds. Try again.")
    }
    Sys.sleep(0.1)
  }
}

open_browser <- function(url) utils::browseURL(url)

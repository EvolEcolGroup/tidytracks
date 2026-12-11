# Internal environment tracking active local documentation web servers
.site_servers <- new.env(parent = emptyenv())
reg.finalizer(
  .site_servers,
  function(env) {
    folders <- ls(env)
    for (folder in folders) {
      entry <- env[[folder]]
      if (!is.null(entry) && entry$server$isRunning()) {
        try(entry$server$stop(), silent = TRUE)
      }
      rm(list = folder, envir = env)
    }
  },
  onexit = TRUE
)

#' Browse the local bundled package website
#'
#' Serves the offline 'pkgdown' website bundled inside the installed
#' `tidytracks` package from a local web server on `127.0.0.1` and opens it in
#' the default web browser.
#'
#' @details
#' The website is served from a local HTTP server on `127.0.0.1` (reachable
#' only from this computer) rather than opened directly from `file://` paths,
#' because browsers block the interactive search index (`search.json`) on
#' `file://` pages.
#'
#' The server runs in the background of the R session on a thread of 'httpuv'
#' and keeps working while R is busy. Calling `tt_browse_site()` again reuses
#' the running server instead of starting a duplicate. Use [tt_stop_site()] to
#' stop the server manually; it also stops automatically when the R session
#' ends.
#'
#' @param browse Logical scalar. If `TRUE` (the default in interactive
#'   sessions), open the website in the web browser via [utils::browseURL()].
#' @param quiet Logical scalar. If `TRUE`, suppress informational messages.
#' @return The URL of the local website, invisibly.
#' @seealso [tt_stop_site()] to stop the local web server.
#' @export
#' @examples
#' \dontrun{
#' # Open the bundled offline documentation website
#' tt_browse_site()
#'
#' # Stop the local web server when finished
#' tt_stop_site()
#' }
tt_browse_site <- function(browse = interactive(), quiet = FALSE) {
  site_dir <- system.file("site", package = "tidytracks")
  .serve_local_site(site_dir = site_dir, browse = browse, quiet = quiet)
}

#' Stop local bundled package website servers
#'
#' Stops any background 'httpuv' web servers started by [tt_browse_site()].
#' Servers also stop automatically when the R session ends.
#'
#' @return The number of servers stopped, invisibly.
#' @seealso [tt_browse_site()]
#' @export
#' @examples
#' tt_stop_site()
tt_stop_site <- function() {
  folders <- ls(.site_servers)
  stopped <- 0L
  for (folder in folders) {
    entry <- .site_servers[[folder]]
    if (!is.null(entry) && entry$server$isRunning()) {
      entry$server$stop()
      stopped <- stopped + 1L
    }
    rm(list = folder, envir = .site_servers)
  }
  invisible(stopped)
}

#' Serve a local website directory on 127.0.0.1
#'
#' Internal helper backing [tt_browse_site()] so tests can exercise server
#' startup, reuse, and shutdown against a temporary directory.
#'
#' @param site_dir Path to the built website directory containing `index.html`.
#' @param browse Logical scalar; whether to open the URL in a browser.
#' @param quiet Logical scalar; whether to suppress informational messages.
#' @return The local server URL, invisibly.
#' @keywords internal
#' @noRd
.serve_local_site <- function(site_dir, browse = interactive(), quiet = FALSE) {
  if (!is.logical(browse) || length(browse) != 1L || is.na(browse)) {
    cli::cli_abort("{.arg browse} must be a single logical value.")
  }
  if (!is.logical(quiet) || length(quiet) != 1L || is.na(quiet)) {
    cli::cli_abort("{.arg quiet} must be a single logical value.")
  }

  # Verify that a built website is present in the target folder
  if (
    !is.character(site_dir) ||
      length(site_dir) != 1L ||
      !nzchar(site_dir) ||
      !file.exists(file.path(site_dir, "index.html"))
  ) {
    cli::cli_abort(c(
      "No local bundled website found in {.pkg tidytracks}.",
      "i" = paste(
        "Build the site into {.path inst/site} with",
        "{.file data-raw/build_local_site.R} before installing."
      )
    ))
  }

  site_dir <- normalizePath(site_dir, winslash = "/", mustWork = TRUE)

  # Reuse an existing server for this directory if one is still running
  running <- .site_servers[[site_dir]]
  if (!is.null(running) && running$server$isRunning()) {
    url <- running$url
  } else {
    # Bind only to loopback so the site is reachable solely from this machine
    port <- httpuv::randomPort(host = "127.0.0.1")
    app <- list(
      call = function(req) {
        list(
          status = 404L,
          headers = list("Content-Type" = "text/plain"),
          body = "Not found"
        )
      },
      staticPaths = list(
        "/" = httpuv::staticPath(site_dir, indexhtml = TRUE)
      )
    )
    server <- httpuv::startServer("127.0.0.1", port, app)
    url <- paste0("http://127.0.0.1:", port, "/")
    assign(site_dir, list(server = server, url = url), envir = .site_servers)
  }

  if (!quiet) {
    cli::cli_inform(c(
      "i" = "Serving local {.pkg tidytracks} website at {.url {url}}",
      "i" = "Run {.fn tidytracks::tt_stop_site} to stop the local server."
    ))
  }

  if (isTRUE(browse)) {
    utils::browseURL(url)
  }

  invisible(url)
}

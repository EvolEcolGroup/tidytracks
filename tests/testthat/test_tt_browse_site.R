test_that(".serve_local_site() errors cleanly when index.html is missing", {
  empty_dir <- tempfile("empty_site_")
  dir.create(empty_dir)
  on.exit(unlink(empty_dir, recursive = TRUE), add = TRUE)

  expect_error(
    .serve_local_site(empty_dir, browse = FALSE, quiet = TRUE),
    "No local bundled website found"
  )
  expect_error(
    .serve_local_site("", browse = FALSE, quiet = TRUE),
    "No local bundled website found"
  )
})

test_that(".serve_local_site() validates arguments", {
  expect_error(
    .serve_local_site(".", browse = NA, quiet = TRUE),
    "browse"
  )
  expect_error(
    .serve_local_site(".", browse = FALSE, quiet = "yes"),
    "quiet"
  )
})

test_that(".serve_local_site() serves, reuses, and stops a local website", {
  site_dir <- tempfile("mock_site_")
  dir.create(site_dir)
  writeLines(
    "<html><body><h1>tidytracks local test</h1></body></html>",
    file.path(site_dir, "index.html")
  )
  on.exit(
    {
      tt_stop_site()
      unlink(site_dir, recursive = TRUE)
    },
    add = TRUE
  )

  # Ensure a clean starting state
  tt_stop_site()

  url1 <- .serve_local_site(site_dir, browse = FALSE, quiet = TRUE)
  expect_match(url1, "^http://127\\.0\\.0\\.1:[0-9]+/$")

  # Calling again for the same folder reuses the running server
  url2 <- .serve_local_site(site_dir, browse = FALSE, quiet = TRUE)
  expect_identical(url1, url2)

  # Served HTML is actually reachable over loopback HTTP
  html <- paste(readLines(url1, warn = FALSE), collapse = "\n")
  expect_match(html, "tidytracks local test")

  # Stopping shuts down the server and reports count
  expect_equal(tt_stop_site(), 1L)
  expect_equal(tt_stop_site(), 0L)
})

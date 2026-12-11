# Build the offline pkgdown website into inst/site/ so it is bundled with the
# installed package and can be opened locally via tidytracks::tt_browse_site().
#
# Run from the package root:
#   Rscript data-raw/build_local_site.R

if (!file.exists("DESCRIPTION") || !file.exists("_pkgdown.yml")) {
  stop("Run this script from the tidytracks package root directory.", call. = FALSE)
}

for (pkg in c("pkgdown", "yaml")) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop("Package '", pkg, "' is required to build the local website.", call. = FALSE)
  }
}

site_dir <- file.path("inst", "site")

# Remove any previous build so stale pages/assets are not carried over
if (dir.exists(site_dir)) {
  unlink(site_dir, recursive = TRUE)
}

# Build a pkgdown config object with offline-safe overrides without modifying
# the tracked _pkgdown.yml file (keeps merges with main conflict-free)
cfg <- yaml::read_yaml("_pkgdown.yml")
pkg <- pkgdown::as_pkgdown(
  override = list(
    destination = site_dir,
    url = NULL,
    development = list(mode = "release")
  )
)

# Ensure the local-site functions appear in the Reference index when
# _pkgdown.yml defines a custom reference section
local_topics <- c("tt_browse_site", "tt_stop_site")
if (!is.null(pkg$meta$reference)) {
  listed <- unlist(lapply(pkg$meta$reference, function(sec) sec$contents))
  missing_topics <- setdiff(local_topics, listed)
  if (length(missing_topics) > 0L) {
    local_section <- list(
      title = "Local documentation",
      desc = "Browse the offline package website bundled with tidytracks.",
      contents = missing_topics
    )
    titles <- vapply(
      pkg$meta$reference,
      function(sec) if (is.null(sec$title)) "" else as.character(sec$title),
      character(1)
    )
    internal_idx <- which(tolower(titles) == "internal")
    if (length(internal_idx) > 0L) {
      idx <- internal_idx[1L]
      pkg$meta$reference <- c(
        pkg$meta$reference[seq_len(idx - 1L)],
        list(local_section),
        pkg$meta$reference[seq(idx, length(pkg$meta$reference))]
      )
    } else {
      pkg$meta$reference <- c(pkg$meta$reference, list(local_section))
    }
  }
}

message("Building offline pkgdown site into ", site_dir, " ...")
pkgdown::build_site(
  pkg = pkg,
  new_process = TRUE,
  preview = FALSE
)

# Drop web-deployment-only files that are not useful in a local package bundle
drop_files <- file.path(site_dir, c("CNAME", "robots.txt", "sitemap.xml"))
existing_drop <- drop_files[file.exists(drop_files)]
if (length(existing_drop) > 0L) {
  unlink(existing_drop)
}

# Defensive check: rewrite any absolute URLs in search.json to root-relative
# paths so the offline search box always points at the local server
search_files <- list.files(
  site_dir,
  pattern = "^search\\.json$",
  recursive = TRUE,
  full.names = TRUE
)
if (!is.null(cfg$url) && nzchar(cfg$url)) {
  base_url <- paste0(sub("/+$", "", cfg$url), "/")
  for (sf_path in search_files) {
    txt <- readLines(sf_path, warn = FALSE, encoding = "UTF-8")
    updated <- gsub(
      paste0("\"path\":\"", base_url),
      "\"path\":\"/",
      txt,
      fixed = TRUE
    )
    if (!identical(txt, updated)) {
      writeLines(updated, sf_path, useBytes = TRUE)
    }
  }
}

# Print summary of built site size
all_files <- list.files(site_dir, recursive = TRUE, full.names = TRUE)
total_mb <- sum(file.info(all_files)$size, na.rm = TRUE) / (1024^2)
message(
  sprintf(
    "Built %d files in %s (%.2f MB total).",
    length(all_files),
    site_dir,
    total_mb
  )
)

# Helpful reminder for anonymisation: check if repository links appear in HTML
html_files <- list.files(
  site_dir,
  pattern = "\\.(html|json)$",
  recursive = TRUE,
  full.names = TRUE
)
gh_hits <- vapply(
  html_files,
  function(f) any(grepl("evolecolgroup", readLines(f, warn = FALSE), ignore.case = TRUE)),
  logical(1)
)
if (any(gh_hits)) {
  message(
    "Note: ", sum(gh_hits), " HTML/JSON file(s) still reference 'evolecolgroup' ",
    "(from DESCRIPTION / README.md). Re-run this script after anonymising those files."
  )
}

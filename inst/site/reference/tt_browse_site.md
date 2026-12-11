# Browse the local bundled package website

Serves the offline 'pkgdown' website bundled inside the installed
`tidytracks` package from a local web server on `127.0.0.1` and opens it
in the default web browser.

## Usage

``` r
tt_browse_site(browse = interactive(), quiet = FALSE)
```

## Arguments

- browse:

  Logical scalar. If `TRUE` (the default in interactive sessions), open
  the website in the web browser via
  [`utils::browseURL()`](https://rdrr.io/r/utils/browseURL.html).

- quiet:

  Logical scalar. If `TRUE`, suppress informational messages.

## Value

The URL of the local website, invisibly.

## Details

The website is served from a local HTTP server on `127.0.0.1` (reachable
only from this computer) rather than opened directly from `file://`
paths, because browsers block the interactive search index
(`search.json`) on `file://` pages.

The server runs in the background of the R session on a thread of
'httpuv' and keeps working while R is busy. Calling `tt_browse_site()`
again reuses the running server instead of starting a duplicate. Use
[`tt_stop_site()`](tt_stop_site.md) to stop the server manually; it also
stops automatically when the R session ends.

## See also

[`tt_stop_site()`](tt_stop_site.md) to stop the local web server.

## Examples

``` r
if (FALSE) { # \dontrun{
# Open the bundled offline documentation website
tt_browse_site()

# Stop the local web server when finished
tt_stop_site()
} # }
```

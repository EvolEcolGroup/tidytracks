# tidytracks <a href="https://evolecolgroup.github.io/tidytracks/"><img src="man/figures/logo.png" align="right" height="138" alt="tidytracks website" /></a>

<!-- badges: start -->

[![codecov](https://codecov.io/gh/EvolEcolGroup/tidytracks/graph/badge.svg?token=SP8LM10YB3)](https://app.codecov.io/gh/EvolEcolGroup/tidytracks)
[![R-CMD-check](https://github.com/EvolEcolGroup/tidytracks/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/EvolEcolGroup/tidytracks/actions/workflows/R-CMD-check.yaml)

<!-- badges: end -->
`tidytracks` is a tidyverse-friendly R package that provides a coherent and
expressive grammar for processing, analysing and visualising animal tracking data.

Movement ecology has been transformed by the availability of high-resolution
tracking data, creating demand for tools that support fast, readable and
reproducible analytical workflows.

Built on the modern [`sf`](https://r-spatial.github.io/sf/) spatial
infrastructure and leveraging the [`move2`](https://bartk.gitlab.io/move2/)
object class, `tidytracks` organises data into efficient, relational tables
that link
spatiotemporal tracks with animal- and deployment-level metadata. It
provides a consistent and expressive set of verbs for working with tracking
data, allowing complex analytical workflows to be written as a sequence
of intuitive operations.

Rather than requiring users to combine multiple packages with different
interfaces and data structures, tidytracks brings common movement-analysis
tasks into a unified framework. The package includes tools for speed
filtering, trip splitting, summary statistics, home-range estimation
and visualisation, all designed to work together through the same grammar.

By providing an expressive grammar for movement-data analysis, `tidytracks`
simplifies and standardises workflows, improves code readability and
reproducibility, and facilitates the integration of tracking analyses
within the wider tidyverse ecosystem.

## Installation

The easiest way to install tidytracks is from
[r-universe](https://evolecolgroup.r-universe.dev/tidytracks), which provides
pre-compiled binaries for Windows and macOS (so no compiler is needed):

``` r
install.packages("tidytracks",
  repos = c(
    "https://evolecolgroup.r-universe.dev",
    "https://cloud.r-project.org"
  )
)
```

Alternatively, you can install it from source from
[GitHub](https://github.com/) with:

``` r
# install.packages("pak")
pak::pak("EvolEcolGroup/tidytracks")
```

and the development version, from the `dev` branch, with:

``` r
pak::pak("EvolEcolGroup/tidytracks@dev")
```

A few functions (the wrappers of `move2utils` methods, such as
`event_flag_outliers()` and `hr_tt_dbbmm()`) need the suggested package
`move2utils`, which is also on GitHub:

``` r
pak::pak("move2universe/move2utils")
```

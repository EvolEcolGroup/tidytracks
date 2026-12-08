# Find the isopleth level of each event in a UD (wraps [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

This function returns, for each event, the level of the smallest
isopleth of a utilisation distribution (UD) that contains its location,
i.e. the proportion of the UD in the cells with a density at least as
high as the cell of the event. Values near 0 indicate events in the core
of the UD; values near 1 indicate events in its periphery (e.g. an event
with a value of 0.6 lies outside the 50% home range but inside the 95%
one). It is a wrapper around
[`move2utils::ud_outer_probability()`](https://move2universe.github.io/move2utils/reference/ud_outer_probability.html),
which requires the suggested package `move2utils` (install it with
`remotes::install_github("move2universe/move2utils")`).

## Usage

``` r
event_ud_level(x, ud)
```

## Arguments

- x:

  A `move2` object.

- ud:

  A UD, either as a
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  (with a layer named `ud`, or a single layer), or as a tibble of class
  `hr_tt_ud_tbl`.

## Value

A numeric vector with one value per event of `x`, between 0 and 1.

## Details

`ud` can be a single UD, used for all events, or a tibble of UDs (of
class `hr_tt_ud_tbl`, as returned by e.g.
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
or
[`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)).
With a tibble, the level of each event is computed in the UD of its own
row, matching the columns that identify the UDs (the columns before
`method`, i.e. the track id or the grouping variables used to estimate
them, or else the first column of the tibble) to the columns of `x` with
the same names; a tibble with a single row is used for all events.

Events are reprojected to the coordinate reference system of the UD if
needed. Events without a location, outside the grid of the UD, or
without a matching UD get `NA`.

## References

Kranstauber, B., Safi, K. & Scharf, A. (2026) move2utils: a utility
toolkit for the move2 ecosystem. bioRxiv preprint.
[doi:10.64898/2026.07.07.736908](https://doi.org/10.64898/2026.07.07.736908)

## Examples

``` r
# project example_tt (in longitude/latitude) to an equal-area projection
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
ud <- hr_tt_kde(example_proj)
# the level of each event in the UD of its own track
event_ud_level(example_proj, ud)
#>  [1] 0.36620505 0.24500373 0.02611749 0.20587146 0.46259481 0.12042182
#>  [7] 0.04158761 0.56386364 0.49870044 0.22902179 0.50908283 0.07830208
#> [13] 0.04173945 0.04173945 0.52448797
# the level of each event in the UD of track "a"
event_ud_level(example_proj, ud$ud[["a"]])
#>  [1] 0.36620505 0.24500373 0.02611749 0.20587146 0.46259481 0.99993012
#>  [7] 0.99755235 1.00000000 0.81920858 0.98640446 0.94044527 1.00000000
#> [13] 1.00000000 1.00000000 1.00000000
```

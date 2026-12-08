# Quantify the home range using dynamic Brownian bridges (wraps [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

These functions estimate the utilisation distribution (UD) of each track
with a dynamic Brownian bridge movement model (dBBMM, Kranstauber et al.
2012) or a dynamic bivariate Gaussian bridge (dBGB, Kranstauber et al.
2014). Unlike
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
which treats locations as independent, bridges model the movement
between consecutive locations, with a motion variance estimated along
the track in a sliding window (so that, e.g., resting and travelling
contribute differently). dBGB further splits the motion variance into
components parallel and orthogonal to the direction of movement. They
are wrappers around
[`move2utils::mt_dbbmm_variance()`](https://move2universe.github.io/move2utils/reference/mt_dbbmm_variance.html)
and
[`move2utils::mt_dbbmm_ud()`](https://move2universe.github.io/move2utils/reference/mt_dbbmm_ud.html)
(or
[`move2utils::mt_dbgb_variance()`](https://move2universe.github.io/move2utils/reference/mt_dbgb_variance.html)
and
[`move2utils::mt_dbgb_ud()`](https://move2universe.github.io/move2utils/reference/mt_dbgb_ud.html)),
which require the suggested package `move2utils` (install it with
`remotes::install_github("move2universe/move2utils")`).

## Usage

``` r
hr_tt_dbbmm(
  x,
  location_error = NULL,
  window_size = 31,
  margin = 11,
  bbox = NULL,
  res = NULL,
  time_step = NULL,
  levels = NULL,
  ...
)

hr_tt_dbgb(
  x,
  location_error = NULL,
  window_size = 31,
  margin = 15,
  bbox = NULL,
  res = NULL,
  time_step = NULL,
  levels = NULL,
  ...
)
```

## Arguments

- x:

  A `move2` object with a projected coordinate reference system in
  metres, either ungrouped or grouped by its track id column.

- location_error:

  The error of the locations (the standard deviation of the position).
  Either a `units` object (e.g. `as_units(20, "m")`) with one value for
  all events or one value per event, the name of a column of `x` with
  the errors (as a `units` object), or `NULL` (the default) to treat
  locations as exact. Missing values are replaced by the median error of
  their track, as in `move2utils`.

- window_size:

  The number of events in the sliding window used to estimate the motion
  variance (an odd number). It is a number of events rather than a
  duration: with an event every 2 minutes, a window of 15 events covers
  30 minutes.

- margin:

  The number of events at each end of the window that are not considered
  as breakpoints when looking for changes in the motion variance (an odd
  number).

- bbox:

  A named vector of four elements (`xmin`, `ymin`, `xmax`, `ymax`), in
  the coordinates of `x`, defining the grid shared by all tracks. If
  `NULL`, the grid covers all the bridges (see Details).

- res:

  The resolution of the grid, as a `units` object (e.g.
  `as_units(50, "m")`). If `NULL`, it is chosen from the width of the
  bridges (see Details).

- time_step:

  The time step used to integrate the bridges, as a `units` object (e.g.
  `as_units(10, "s")`). If `NULL`, the default of `move2utils` is used
  (a fraction of the shortest interval between events).

- levels:

  A vector of levels for the isopleths, as numbers between 0 and 1. If
  `NULL` (the default), the full UDs are returned.

- ...:

  Further arguments passed to
  [`move2utils::mt_dbbmm_variance()`](https://move2universe.github.io/move2utils/reference/mt_dbbmm_variance.html)
  or
  [`move2utils::mt_dbgb_variance()`](https://move2universe.github.io/move2utils/reference/mt_dbgb_variance.html)
  (e.g. `parallel` and `cores`).

## Value

Either a `tibble` of class `hr_tt_ud_tbl`, or, if `levels` is not
`NULL`, an `sf` tibble of class `hr_tt_poly_tbl` (as returned by
[`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)),
with columns:

- the track id column of `x`: the ids of the tracks (with their own
  type, e.g. a factor), in the order of the metadata (see
  [`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md))
  if `x` is not grouped, or else in the order of
  [`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html)
  (i.e. sorted by track id)

- `method`: the method used to estimate the home range (`"dbbmm"` or
  `"dbgb"`)

- `window_size` and `margin`: the values used for the sliding window

- `xmin`, `ymin`, `xmax`, `ymax` and `res`: the extent and resolution of
  the grid (in metres), with `res` as a `units` object

- `ud` (if `levels` is `NULL`): the UDs, as a list of
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  objects with a layer named `ud` whose values sum to 1

- `level`, `area` and `geometry` (if `levels` is set): the isopleths,
  see
  [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md).
  The tracks with fewer locations than `window_size`, which have no UD,
  are left out of the UDs (with a warning); with `levels`, they get an
  empty geometry and an `NA` area for each level (with a warning).

## Details

Bridges link consecutive events within a track, so the UD is estimated
for each track: `x` must be either ungrouped, or grouped by its track id
column only. `x` must be ordered by time within each track (see
[`tt_order_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_order_time.md)),
and have a projected coordinate reference system in metres (see
[`sf::st_transform()`](https://r-spatial.github.io/sf/reference/st_transform.html)),
as the bridges are computed in metres, ideally an equal-area one (e.g. a
Lambert azimuthal equal-area projection centred on the data,
`"+proj=laea +lon_0=<longitude> +lat_0=<latitude>"`), so that the
density of the UD is a density per unit of area. Events with an empty
geometry (i.e. no location) are ignored. Tracks with fewer events than
`window_size` are skipped by `move2utils` (with a warning), and are not
included in the output.

**The grid.** The UDs of all tracks are estimated on a shared grid,
which must contain the whole of every bridge: bridges can extend well
beyond the locations (e.g. across long gaps between events, when the
motion variance is high). The motion variance is therefore estimated
first, and used to compute the extent of each bridge (up to five
standard deviations from its mean path). If `bbox` is `NULL` (the
default), the grid covers the extent of all the bridges, plus five cells
on each side. If `bbox` is given and does not contain all the bridges
(with a margin of two cells), an error is given, reporting the extent
needed.

The grid must also be fine relative to the width of the bridges, as the
densities are evaluated at the centres of the cells: bridges much
narrower than the cells (e.g. with frequent, accurate locations) can
fall between them, giving a patchy UD (or an error, if no density is
left). If `res` is `NULL` (the default), the cells are as wide as the
median width of the bridges (their standard deviation half way between
consecutive events), but no smaller than needed for the longest side of
the grid (the extent of the bridges, or `bbox` if given) to have 500
cells. A warning is given if the cells are more than ten times wider
than the median width of the bridges.

Note that these defaults differ from the grid used by
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
(the extent of the locations, expanded by 100% of the range on each
side, with about 1000 cells). To compare the UDs from different methods
(e.g. with
[`hr_tt_ud_overlap()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_overlap.md)),
estimate them on the same grid, e.g. by passing the grid of the bridges
(columns `xmin`, `ymin`, `xmax`, `ymax` and `res` of the output) as
`bbox` and `res` to
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md).

If `levels` is set, the isopleths for the specified levels are returned
instead of the full UDs, as in
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md).

## Order of the results

If `x` is not grouped, the results are in the order of the tracks in the
metadata (see
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md)).
If `x` is grouped by the user (with
[`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html)
or
[`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)),
they are in the order of the groups, as given by
[`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html):
sorted by the grouping variables, i.e. alphabetically for characters, by
level for factors, and in increasing order for numbers. This applies
even when `x` is grouped by its track id column, which gives the same
groups as no grouping: the tracks are then sorted by track id, rather
than in the order of the metadata. To keep the order of the metadata, do
not group by track id, or reorder the results afterwards (e.g. with
[`dplyr::arrange()`](https://dplyr.tidyverse.org/reference/arrange.html)
or by joining them to the metadata). Per-group arguments (e.g. a
bandwidth per group) are matched to the groups in the same order.

The `track_*` functions ignore any grouping: they always return one
value per track, in the order of the metadata.
[`ctmm_tt_fit()`](https://evolecolgroup.github.io/tidytracks/dev/reference/ctmm_tt_fit.md)
accepts `x` grouped by its track id column only, and drops that
grouping, so it also returns the tracks in the order of the metadata. A
tibble of UDs grouped by the user (e.g. for
[`hr_tt_ud_sum()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_sum.md)
or
[`hr_tt_akde_pop()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde_pop.md))
gives one result per group, in the order of its groups, as
[`dplyr::group_modify()`](https://dplyr.tidyverse.org/reference/group_map.html)
does.

## References

Kranstauber, B., Kays, R., LaPoint, S. D., Wikelski, M. & Safi, K.
(2012). A dynamic Brownian bridge movement model to estimate utilization
distributions for heterogeneous animal movement. *Journal of Animal
Ecology*, 81, 738-746.
[doi:10.1111/j.1365-2656.2012.01955.x](https://doi.org/10.1111/j.1365-2656.2012.01955.x)

Kranstauber, B., Safi, K. & Bartumeus, F. (2014). Bivariate Gaussian
bridges: directional factorization of diffusion in Brownian bridge
models. *Movement Ecology*, 2, 5.
[doi:10.1186/2051-3933-2-5](https://doi.org/10.1186/2051-3933-2-5)

Kranstauber, B., Safi, K. & Scharf, A. (2026) move2utils: a utility
toolkit for the move2 ecosystem. bioRxiv preprint.
[doi:10.64898/2026.07.07.736908](https://doi.org/10.64898/2026.07.07.736908)

## Examples

``` r
# project the data to an equal-area projection in metres, centred on them
x <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
ud_dbbmm <- hr_tt_dbbmm(
  x,
  location_error = as_units(1000, "m"),
  window_size = 3,
  margin = 1
)
ud_dbbmm
#> # A tibble: 3 × 10
#>   track_id method window_size margin      xmin      ymin     xmax    ymax    res
#>   <fct>    <chr>        <dbl>  <dbl>     <dbl>     <dbl>    <dbl>   <dbl>    [m]
#> 1 a        dbbmm            3      1 -1494743. -1297929. 1717771.  1.72e6 97349.
#> 2 b        dbbmm            3      1 -1494743. -1297929. 1717771.  1.72e6 97349.
#> 3 c        dbbmm            3      1 -1494743. -1297929. 1717771.  1.72e6 97349.
#> # ℹ 1 more variable: ud <named list>
# estimate kernel UDs on the same grid, to compare them (the res column is
# a distance with units, as the res argument of hr_tt_kde() must be)
ud_kde <- hr_tt_kde(
  x,
  bbox = unlist(ud_dbbmm[1, c("xmin", "ymin", "xmax", "ymax")]),
  res = ud_dbbmm$res[1]
)
hr_tt_ud_overlap(ud_dbbmm$ud[[1]], ud_kde$ud[[1]])
#> [1] 0.752157
```

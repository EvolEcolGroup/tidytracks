# Quantify the home range using kernel density estimation

This function estimates the home range of an animal using kernel density
estimation (KDE, Worton 1989). The home range is estimated for each
group in `x`, which can be defined by grouping `x` by one or more
variables. If `x` is not grouped, the track ID is used as grouping
variable, and the home range is estimated for each track separately.

## Usage

``` r
hr_tt_kde(
  x,
  h = "h_ref_mean",
  bbox = NULL,
  res = NULL,
  levels = NULL,
  method = c("binned", "exact")
)
```

## Arguments

- x:

  A move2 object, in a projected coordinate reference system, ideally an
  equal-area one (not longitude/latitude; see Details); if explicitly
  grouped, the home range is estimated for each group, pooling the
  locations of all the tracks within each group into a single kernel
  density (see Details). Otherwise, the track id is used as grouping
  variable. Every group must have events, so groupings with empty groups
  (e.g. from grouping by a factor with unused levels with
  `.drop = FALSE`) give an error.

- h:

  The bandwidth for the kernel density estimation (the standard
  deviation of the Gaussian kernel, a distance). Either a `units` object
  (e.g. `as_units(500, "m")`), with a single value or one value per
  group, or "h_ref_indiv" for using the reference bandwidth for each
  individual, or "h_ref_mean" for using the mean bandwidth for all
  individuals (the default). The reference bandwidth cannot be computed
  for groups with fewer than two distinct locations: such groups are
  left out of the mean for "h_ref_mean", and cause an error with
  "h_ref_indiv". A bandwidth with units is converted to the units of the
  coordinates of `x` (see Details).

- bbox:

  A named vector of four elements (`xmin`, `ymin`, `xmax`, `ymax`)
  defining a grid shared by all groups, or a list of one such vector per
  group. If `NULL`, a shared grid is created from the extent of all
  points in `x`, expanded by 100% of the range on each side.

- res:

  The resolution of the grid (the side of its square cells), as a
  `units` object (e.g. `as_units(50, "m")`), which is converted to the
  units of the coordinates of `x` (see Details). Supply one value for a
  shared resolution or one value per group when `bbox` contains one grid
  per group. If `NULL`, each grid is assigned a resolution that produces
  approximately 1000 cells.

  Per-group values of `h`, `bbox` and `res` are matched to the groups in
  the order in which they are returned: the order of the tracks in the
  metadata (see
  [`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md))
  if `x` is not grouped, or else the order of
  [`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html)
  (i.e. sorted by the grouping variables), not the order in which the
  groups appear in `x`.

- levels:

  A vector of levels for the isopleths (i.e. contour lines), as numbers
  between 0 and 1. If set to NULL (the default), the full utilisation
  distribution is returned; otherwise just the isopleths are returned.
  It is possible to specify more than two levels, e.g. `c(0.5, 0.95)`
  corresponds to the 50% and 95% home ranges. An isopleth that cannot be
  drawn (e.g. on a grid that is coarse relative to the UD) is returned
  with an empty geometry and an `NA` area, with a warning (see
  [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)).

- method:

  The method used to estimate the UD on the grid: `"binned"` (the
  default), which bins the locations onto the grid before smoothing
  them, or `"exact"`, which evaluates the kernel of every location at
  every cell. See Details.

## Value

Either a `tibble` of class `hr_tt_ud_tbl`, or, if `levels` is not NULL,
an `sf` tibble of class `hr_tt_poly_tbl` (as returned by
[`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)),
with columns:

- the grouping variables of `x` (the track id if `x` is not grouped),
  one column per variable, with the keys of the groups (with their own
  types, e.g. a factor, or an `sfc` column of locations from
  [`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)),
  in the order of the tracks in the metadata if `x` is not grouped, or
  else in the order of
  [`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html)

- `method`: the method used to estimate the home range (`"kde"`)

- `h`: the bandwidth used for the KDE, as a `units` object in the units
  of the coordinates of `x`

- `xmin`, `ymin`, `xmax`, `ymax`: the bounding box used for the KDE

- `res`: the resolution used for the KDE, as a `units` object in the
  units of the coordinates of `x`

If `levels` is NULL:

- `ud`: the full utilisation distribution is returned as a list-column
  of
  [`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  objects

Else, if `levels` is not NULL, there is one row per group and level, and
the following columns are added:

- `level`: the level of the isopleth

- `area`: the area of the home range at this level (in the units of the
  projection of `x`, e.g. m^2 for a projection in metres)

- `geometry`: an `sfc` column containing the multipolygons representing
  the isopleth for the appropriate level

## Details

Events with an empty geometry (i.e. no location) are ignored.

**Grouping.** If `x` is grouped with
[`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html)
(or
[`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)),
the locations of all the tracks in each group are pooled, and a single
kernel density is estimated from them, as if they came from one track:
tracks with more locations weigh more in the UD of their group, and the
reference bandwidth (for `h = "h_ref_indiv"`, and before averaging for
`"h_ref_mean"`) is computed from the pooled locations of each group. To
estimate instead one UD per track and then combine them per group, so
that each track weighs the same, run `hr_tt_kde()` on the ungrouped `x`
(which estimates one UD per track, grouping by the track id column),
then group the result (e.g. after joining the metadata with
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md))
and sum the UDs of each group with
[`hr_tt_ud_sum()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_sum.md)
(see its examples). The UDs must then share a grid, as they do with the
default `bbox` and `res`.

The kernel is computed on the plane of the coordinates, so `x` must be
projected, ideally with an equal-area projection (e.g. a Lambert
azimuthal equal-area projection centred on the data,
`"+proj=laea +lon_0=<longitude> +lat_0=<latitude>"`, or the projection
suggested by
[`crstools::suggest_crs()`](https://evolecolgroup.github.io/crstools/reference/suggest_crs.html)),
so that the density of the UD is a density per unit of area everywhere
on the grid. Longitude/latitude data give an error: in degrees, the
kernel and the UD would be distorted, increasingly so away from the
equator (a degree of longitude is half as long at 60 degrees of latitude
as at the equator).

The UD is estimated on a grid of cells, with one of two methods:

- `"exact"` evaluates the kernel of every location at the centre of
  every cell (with
  [`MASS::kde2d()`](https://rdrr.io/pkg/MASS/man/kde2d.html)), so the
  time it takes grows with the number of locations times the number of
  cells.

- `"binned"` (the default) first bins the locations onto the grid, i.e.
  splits each location between the four cells whose centres surround it,
  in proportion to how close it is to each of them (linear binning, Wand
  1994, as in
  [`KernSmooth::bkde2D()`](https://rdrr.io/pkg/KernSmooth/man/bkde2D.html)),
  and then smooths the bin counts with the kernel. As the Gaussian
  kernel is separable, the smoothing is computed along one axis of the
  grid and then along the other, over the cells within reach of the
  kernel only, so the time it takes grows with the number of cells times
  the width of the kernel (in cells), whatever the number of locations:
  it is much faster than the exact method, except for groups with only a
  few locations, for which both are fast. Binning moves each location by
  less than a cell, so the UD is very close to the exact one when the
  bandwidth spans several cells. The kernel is truncated at 3.4
  bandwidths from each location, beyond which it is negligible.

By default, the full UD is returned. If `levels` is set, the isopleths
for the specified levels are returned instead, along with their area.
This option is useful to reduce memory use, but has the drawback that
the full UD is not returned, which can be useful for some applications
(e.g. to compute overlap between home ranges). If `levels` is set, the
area of the isopleths is computed using
[`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html),
which returns the area in the units of the projection of `x` (e.g. m^2
for a projection in metres).

**Units of `h` and `res`.** The bandwidth `h` is the standard deviation
of the Gaussian kernel: a location at a distance \\d\\ from the centre
of a cell adds \\\exp(-d^2 / (2 h^2)) / (2 \pi h^2)\\ to its density, so
`h`, like \\d\\, is a distance in the units of the coordinates of `x`.
So are the resolution `res` (the side of the cells) and the reference
bandwidth (Silverman 1986; Worton 1989: the standard deviation of the
coordinates times \\n^{-1/6}\\, with \\n\\ the number of locations). A
plain number would be read in the units of the coordinates (e.g. metres
or feet, depending on the projection), so that a bandwidth of 5 meant in
kilometres would give a kernel 1000 times too narrow on data in metres.
`h` and `res` must therefore be given as `units` objects (e.g.
`as_units(500, "m")` or `as_units(0.5, "km")`), which are converted to
the units of the coordinate reference system of `x`; they are returned
in those units (columns `h` and `res`).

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

Worton, B.J. (1989) Kernel methods for estimating the utilization
distribution in home-range studies. Ecology, 70, 164-168.

Silverman, B.W. (1986) Density Estimation for Statistics and Data
Analysis. Chapman and Hall, London.

Wand, M.P. (1994) Fast computation of multivariate kernel estimators.
Journal of Computational and Graphical Statistics, 3, 433-445.

## Examples

``` r
# example_tt is in longitude/latitude: project it first, to an equal-area
# projection centred on the data (Lambert azimuthal equal-area)
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
example_kde <- hr_tt_kde(example_proj)
example_kde
#> # A tibble: 3 × 9
#>   track_id method       h    xmin    ymin   xmax   ymax    res ud               
#>   <fct>    <chr>      [m]   <dbl>   <dbl>  <dbl>  <dbl>    [m] <named list>     
#> 1 a        kde    117935. -1.73e6 -8.20e5 2.03e6 1.06e6 81775. <SpatRstr[,46,1]>
#> 2 b        kde    117935. -1.73e6 -8.20e5 2.03e6 1.06e6 81775. <SpatRstr[,46,1]>
#> 3 c        kde    117935. -1.73e6 -8.20e5 2.03e6 1.06e6 81775. <SpatRstr[,46,1]>
library(ggplot2)
autoplot(example_kde)

# compute the isopleths for the 50% and 95% home range
example_iso <- hr_tt_kde(example_proj, levels = c(0.5, 0.95))
ggplot(example_iso) +
  geom_sf(aes(fill = track_id), alpha = 0.7)

# the same isopleths, evaluating the kernel of every location at every cell
example_iso_exact <- hr_tt_kde(
  example_proj,
  levels = c(0.5, 0.95),
  method = "exact"
)
# h and res are distances with units: in a projection in metres, they can
# be given in any units of length
hr_tt_kde(
  example_proj,
  h = as_units(50, "km"),
  res = as_units(10, "km")
)
#> # A tibble: 3 × 9
#>   track_id method     h      xmin    ymin   xmax   ymax   res ud                
#>   <fct>    <chr>    [m]     <dbl>   <dbl>  <dbl>  <dbl>   [m] <named list>      
#> 1 a        kde    50000 -1728872. -8.20e5 1.96e6 1.00e6 10000 <SpatRstr[,369,1]>
#> 2 b        kde    50000 -1728872. -8.20e5 1.96e6 1.00e6 10000 <SpatRstr[,369,1]>
#> 3 c        kde    50000 -1728872. -8.20e5 1.96e6 1.00e6 10000 <SpatRstr[,369,1]>
```

# Quantify the home range using local convex hulls (LoCoH)

This function estimates the home range of an animal using the local
convex hull (LoCoH) method of Getz & Wilmers (2004) and Getz et al.
(2007). A convex hull is built around each location and a set of its
neighbours; the hulls are then sorted from the smallest to the largest,
and the home range for a given level is the union of the smallest hulls
that, between them, contain that proportion of the locations. Unlike the
minimum convex polygon
([`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)),
LoCoH home ranges can have several parts, holes and concave edges, so
they can exclude areas that are never visited.

## Usage

``` r
hr_tt_locoh(
  x,
  n = 10,
  type = c("k", "r", "a"),
  levels = c(0.5, 0.95),
  buffer = NULL
)
```

## Arguments

- x:

  A move2 object, in a projected coordinate reference system, ideally an
  equal-area one (not longitude/latitude; see Details); if explicitly
  grouped, the home range is estimated for each group, combining all
  tracks within each group. Otherwise, the track id is used as grouping
  variable. Every group must have events, so groupings with empty groups
  (e.g. from grouping by a factor with unused levels with
  `.drop = FALSE`) give an error.

- n:

  The parameter of the LoCoH, whose meaning depends on `type`: the
  number of nearest neighbours for `"k"` (a whole number of at least 2),
  the radius for `"r"`, or the maximum sum of the distances for `"a"`
  (both distances with units, e.g. `as_units(500, "m")`, see Details).
  The default, 10, is for type `"k"`. Either a single value, or a vector
  with one value per group, matched to the groups in the order in which
  they are returned: the order of the tracks in the metadata (see
  [`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md))
  if `x` is not grouped, or else the order of
  [`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html)
  (i.e. sorted by the grouping variables).

- type:

  The type of LoCoH: `"k"` (the default), `"r"` or `"a"` (see Details).

- levels:

  A vector of levels (proportions of locations) for the home ranges, as
  numbers between 0 and 1. The default is `c(0.5, 0.95)`, which
  corresponds to the 50% and 95% home ranges.

- buffer:

  The distance by which the home ranges are buffered, as a non-negative
  `units` object (e.g. `as_units(10, "m")`, see Details). The default,
  `NULL`, leaves them as they are; a small positive distance (e.g.
  `as_units(1e-5, "m")`, as in
  [`amt::hr_locoh()`](https://rdrr.io/pkg/amt/man/hrest.html)) also
  includes the hulls with no area (see Details).

## Value

An `sf` tibble of subclass `hr_tt_poly_tbl` of results, with one row per
group and level (with the tracks in the order of the metadata if `x` is
not grouped, or else with the groups in the order of
[`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html),
i.e. sorted by the grouping variables), and columns:

- the grouping variables of `x` (the track id if `x` is not grouped),
  one column per variable, with the keys of the groups (with their own
  types, e.g. a factor, or an `sfc` column of locations from
  [`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md))

- `method`: the method used to estimate the home range (`"locoh"`)

- `type`: the type of LoCoH (`"k"`, `"r"` or `"a"`)

- `n`: the parameter of the LoCoH (for types `"r"` and `"a"`, a `units`
  object in the units of the coordinates of `x`)

- `level`: the level of the home range

- `area`: the area of the home range (as computed by
  [`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html))

- `geometry`: the geometry of the home range as sf multipolygons; the
  multipolygon is empty, and its area is `NA` (with a warning), if the
  hulls within the level have no area (their locations are at the same
  place or on a line), without a buffer

## Details

Events with an empty geometry (i.e. no location) are ignored.

Three ways of choosing the neighbours of each location are available,
depending on `type`:

- `"k"` (fixed number of neighbours): each hull is built from a location
  and its `n` nearest neighbours. Note that
  [`adehabitatHR::LoCoH.k()`](https://rdrr.io/pkg/adehabitatHR/man/LoCoH.html)
  uses `k - 1` neighbours, so `n = k - 1` gives the same hulls.

- `"r"` (fixed radius): each hull is built from all the locations within
  a distance `n` of a location.

- `"a"` (adaptive): each hull is built from the locations closest to a
  location such that the sum of their distances to it is at most `n`.
  Getz et al. (2007) suggest using the largest distance between any two
  locations as a starting value for `n`.

For types `"r"` and `"a"`, `n` is a distance, and so is `buffer`: they
must be given as `units` objects (e.g. `as_units(500, "m")` or
`as_units(0.5, "km")`), which are converted to the units of the
coordinates of `x` (see below). For type `"k"`, `n` is a number of
neighbours, a plain number.

The neighbour search, the hulls, their areas and the number of hulls
needed for each level are computed in C++ (with a k-d tree for the
neighbour search). Without a buffer, the union of the hulls is also
computed in C++, taking advantage of the hulls being convex (with exact
geometric predicates, and the same formula as GEOS for the points where
the edges of two hulls cross), which is much faster than with GEOS; with
a buffer, it is computed with
[`sf::st_union()`](https://r-spatial.github.io/sf/reference/geos_combine.html).
The union is also computed with
[`sf::st_union()`](https://r-spatial.github.io/sf/reference/geos_combine.html)
where it would take longer in C++ (with hundreds of neighbours per
location), and in the rare cases where it cannot be computed reliably in
C++, or where rounding makes an isopleth from C++ invalid (unless the
isopleth from
[`sf::st_union()`](https://r-spatial.github.io/sf/reference/geos_combine.html)
is invalid too).

The rules follow
[`amt::hr_locoh()`](https://rdrr.io/pkg/amt/man/hrest.html): each level
is matched to the union of hulls whose coverage (the proportion of
locations in the hulls) is closest to it, so the actual coverage can be
a little above or below the requested level. A hull with no area (when
all its locations lie on a line, or are at the same place, as it may be
the case for locations at the den or nest) counts towards the coverage,
but only becomes part of the isopleth if `buffer` is positive.
[`amt::hr_locoh()`](https://rdrr.io/pkg/amt/man/hrest.html) buffers
every hull by 1e-5 in the units of the coordinates (its `rand_buffer`);
setting `buffer` to the same distance here (e.g. `as_units(1e-5, "m")`
for a projection in metres) gives the same isopleths.

Distances are computed in the units of the projection of `x`, and hulls
are built and merged on a plane, so `x` must be projected, ideally with
an equal-area projection (e.g. a Lambert azimuthal equal-area projection
centred on the data,
`"+proj=laea +lon_0=<longitude> +lat_0=<latitude>"`, or the projection
suggested by
[`crstools::suggest_crs()`](https://evolecolgroup.github.io/crstools/reference/suggest_crs.html)).
Longitude/latitude data give an error: in degrees, the neighbourhoods
and the hulls would be distorted, increasingly so away from the equator
(a degree of longitude is half as long at 60 degrees of latitude as at
the equator). Areas are computed with
[`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html),
in the units of the projection of `x` (e.g. m^2 for a projection in
metres).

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

Getz, W. M., & Wilmers, C. C. (2004). A local nearest-neighbor
convex-hull construction of home ranges and utilization distributions.
Ecography, 27(4), 489-505.

Getz, W. M., Fortmann-Roe, S., Cross, P. C., Lyons, A. J., Ryan, S. J.,
& Wilmers, C. C. (2007). LoCoH: nonparameteric kernel methods for
constructing home ranges and utilization distributions. PLoS ONE, 2(2),
e207.

## Examples

``` r
# example_tt is in longitude/latitude: project it first, to an equal-area
# projection centred on the data (Lambert azimuthal equal-area)
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
# the tracks in example_tt are short (5 locations each), so each hull is
# built from a location and its 3 nearest neighbours
example_locoh <- hr_tt_locoh(example_proj, n = 3)
example_locoh
#> Simple feature collection with 6 features and 6 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -500871.4 ymin: -214848.9 xmax: 727129 ymax: 390207.6
#> Projected CRS: +proj=laea +lon_0=-1 +lat_0=0
#> # A tibble: 6 × 7
#>   track_id method type      n level          area                       geometry
#> * <fct>    <chr>  <chr> <dbl> <dbl>         [m^2]             <MULTIPOLYGON [m]>
#> 1 a        locoh  k         3  0.95 121783161703. (((512930.9 261570.2, 727129 …
#> 2 a        locoh  k         3  0.5   52504447290. (((512930.9 261570.2, 263919.…
#> 3 b        locoh  k         3  0.95  19875678752. (((-83000.51 -145195.1, 81228…
#> 4 b        locoh  k         3  0.5   12920413247. (((4662.987 -173441.8, -47512…
#> 5 c        locoh  k         3  0.95  12693976187. (((-312439.3 142647.7, 23988.…
#> 6 c        locoh  k         3  0.5    6192415665. (((-312439.3 142647.7, -26827…
library(ggplot2)
ggplot(example_locoh) +
  geom_sf(aes(fill = track_id), alpha = 0.7)

# with types "r" and "a", n is a distance with units, as is buffer (here
# in metres, the units of the projection, but any units of length work)
hr_tt_locoh(
  example_proj,
  n = as_units(1500, "km"),
  type = "a",
  buffer = as_units(10, "km")
)
#> Simple feature collection with 6 features and 6 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -510870.9 ymin: -224847.6 xmax: 737129 ymax: 400204.8
#> Projected CRS: +proj=laea +lon_0=-1 +lat_0=0
#> # A tibble: 6 × 7
#>   track_id method type        n level          area                     geometry
#> * <fct>    <chr>  <chr>     [m] <dbl>         [m^2]           <MULTIPOLYGON [m]>
#> 1 a        locoh  a     1500000  0.95 137645302349. (((735482.2 -58396.4, 73576…
#> 2 a        locoh  a     1500000  0.5   63465342009. (((245419.6 399246.4, 51720…
#> 3 b        locoh  a     1500000  0.95  42978449583. (((-266274.7 -76667.07, 798…
#> 4 b        locoh  a     1500000  0.5   42978449583. (((-266274.7 -76667.07, 798…
#> 5 c        locoh  a     1500000  0.95  49211797914. (((-342865 108477.9, -34335…
#> 6 c        locoh  a     1500000  0.5   15626633042. (((-346165.3 125217.7, -319…
```

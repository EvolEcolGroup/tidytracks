# Quantify the home range using minimum convex polygon (MCP)

This function estimates the home range of an animal using the minimum
convex polygon (MCP) method. Events with an empty geometry (i.e. no
location) are ignored.

## Usage

``` r
hr_tt_mcp(x, levels = c(0.5, 0.95))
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

- levels:

  A vector of levels for the contour lines. The default is
  `c(0.5, 0.95)`, which corresponds to the 50% and 95% home ranges.

## Value

An `sf` tibble of subclass `hr_tt_poly_tbl` of results, with one row per
group and level (with the tracks in the order of the metadata, see
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md),
if `x` is not grouped, or else with the groups in the order of
[`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html),
i.e. sorted by the grouping variables), and columns:

- the grouping variables of `x` (the track id if `x` is not grouped),
  one column per variable, with the keys of the groups (with their own
  types, e.g. a factor, or an `sfc` column of locations from
  [`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md))

- `method`: the method used to estimate the home range (`"mcp"`)

- `level`: the level of the contour line

- `area`: the area of the home range (as computed by
  [`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html),
  in the squared units of the projection of `x`, e.g. m^2 for a
  projection in metres)

- `geometry`: the geometry of the home range as sf polygons; the polygon
  is empty, and its area is `NA` (with a warning), if the locations
  within the level are fewer than three, or are on a line (e.g. for
  small levels or groups with few locations)

## Details

The MCP of a group at a level is the convex hull of the proportion
`level` of its locations that are closest to their centroid (the mean of
their coordinates): the locations whose squared distance from the
centroid is at most the `level` quantile of these squared distances (as
computed by
[`stats::quantile()`](https://rdrr.io/r/stats/quantile.html)) are kept.
A level of 1 gives the convex hull of all the locations (Mohr 1947).
This is the rule of
[`amt::hr_mcp()`](https://rdrr.io/pkg/amt/man/hrest.html);
[`adehabitatHR::mcp()`](https://rdrr.io/pkg/adehabitatHR/man/mcp.html)
uses the quantile of the distances rather than of their squares, which
can keep a different set of locations when the quantile falls between
two of them.

The distances from the centroid and the hulls are computed on the plane
of the coordinates, so `x` must be projected, ideally with an equal-area
projection (e.g. a Lambert azimuthal equal-area projection centred on
the data, `"+proj=laea +lon_0=<longitude> +lat_0=<latitude>"`, or the
projection suggested by
[`crstools::suggest_crs()`](https://evolecolgroup.github.io/crstools/reference/suggest_crs.html)),
so that the areas of the home ranges are not distorted.
Longitude/latitude data give an error: in degrees, the distances from
the centroid (and so the locations kept at each level) and the hulls
would be distorted, increasingly so away from the equator (a degree of
longitude is half as long at 60 degrees of latitude as at the equator).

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

Mohr, C. O. (1947). Table of equivalent populations of North American
small mammals. *American Midland Naturalist*, 37, 223-249.
[doi:10.2307/2421652](https://doi.org/10.2307/2421652)

## Examples

``` r
# example_tt is in longitude/latitude: project it first, to an equal-area
# projection centred on the data (Lambert azimuthal equal-area)
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
example_mcp <- hr_tt_mcp(example_proj)
example_mcp
#> Simple feature collection with 6 features and 4 fields
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -500871.4 ymin: -214848.9 xmax: 512930.9 ymax: 390207.6
#> Projected CRS: +proj=laea +lon_0=-1 +lat_0=0
#> # A tibble: 6 × 5
#>   track_id method level         area                                    geometry
#> * <fct>    <chr>  <dbl>        [m^2]                               <POLYGON [m]>
#> 1 a        mcp     0.95 52504447290. ((263919.6 -6934.491, 241141.6 390207.6, 5…
#> 2 a        mcp     0.5  14031793069. ((263919.6 -6934.491, 356759.4 205873.1, 5…
#> 3 b        mcp     0.95 13082287826. ((4662.987 -173441.8, -47512.99 -214848.9,…
#> 4 b        mcp     0.5   2853511918. ((-47512.99 -214848.9, -160295.1 -194972.9…
#> 5 c        mcp     0.95  6192415665. ((-312439.3 142647.7, -268272.8 91552.9, -…
#> 6 c        mcp     0.5   1236135891. ((-268272.8 91552.9, -339396.2 117857.1, -…
library(ggplot2)
ggplot(example_mcp) +
  geom_sf(aes(fill = track_id), alpha = 0.7)
```

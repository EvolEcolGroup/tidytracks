# Create isopleths from utilisation distributions

This method can be applied to a whole tibble of UDs, or to an individual
UD.

## Usage

``` r
hr_tt_ud_iso(x, levels = c(0.5, 0.95), ci_level = 0.95)

# S3 method for class 'tbl_df'
hr_tt_ud_iso(x, levels = c(0.5, 0.95), ci_level = 0.95)

# S3 method for class 'SpatRaster'
hr_tt_ud_iso(x, levels = c(0.5, 0.95), ci_level = 0.95)
```

## Arguments

- x:

  either a tibble of class `hr_tt_ud_tbl`, as created by
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
  or a `SpatRaster` object from the `ud` column of a `hr_tt_ud_tbl`
  tibble.

- levels:

  numeric vector of isopleth levels to create. Default is
  `c(0.50, 0.95)`, which will create 50% and 95% isopleths. Levels
  should be between 0 and 1.

- ci_level:

  The confidence level of the confidence intervals of the areas of the
  isopleths, which are computed for the UDs estimated with `ctmm` (i.e.
  a table with a `ud_ctmm` column, as returned by
  [`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md)
  and
  [`hr_tt_akde_pop()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde_pop.md));
  it is ignored for other UDs. Default is 0.95.

## Value

If `x` is a `SpatRaster`, an `sf` object with one row per level and
columns `level`, `area` (the area of the isopleth) and `geometry` (a
`MULTIPOLYGON` for the isopleth, empty if it cannot be drawn on the
grid, see Details). If `x` is a tibble, an `sf` tibble of class
`hr_tt_poly_tbl` with the columns of `x` (except `ud` and `ud_ctmm`)
and, for each UD, one row per level with these three columns. For the
UDs estimated with `ctmm`, the columns `area_low` and `area_high` (the
confidence interval of the home range area at each level, as estimated
by `ctmm`) are added after `area` (in a table that combines them with
other UDs, e.g. from
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
the other UDs get `NA`).

## Details

Each UD has one row per level: an isopleth that cannot be drawn is
returned with an empty geometry and an `NA` area, with a warning that
says why, and what to do about it. The most common case is an isopleth
at a level that is smaller than the share of the UD held by the cells
with its highest value (e.g. a 50% isopleth of a UD with 90% of it in a
single cell), which has no cell within it. This happens for UDs
estimated on grids that are coarse relative to the UD (e.g. a kernel
bandwidth that is small relative to the cells, or an animal that spends
most of its time at one place): use a finer grid. More generally, the
isopleths are drawn between the centres of the cells, so they are only
accurate on grids that are fine relative to the UD. Other cases are a 0%
isopleth, and UDs without values (e.g. all `NA`) or with infinite
values.

## See also

Other home_range:
[`hr_tt_ud_sum()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_sum.md)

## Examples

``` r
# project example_tt (in longitude/latitude) to an equal-area projection
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
example_kde <- hr_tt_kde(example_proj)
example_iso <- hr_tt_ud_iso(example_kde)
example_iso
#> Simple feature collection with 6 features and 10 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -739670.7 ymin: -487172.1 xmax: 985527.3 ymax: 650103.9
#> Projected CRS: PROJCRS["unknown",
#>     BASEGEOGCRS["unknown",
#>         DATUM["World Geodetic System 1984",
#>             ELLIPSOID["WGS 84",6378137,298.257223563,
#>                 LENGTHUNIT["metre",1]],
#>             ID["EPSG",6326]],
#>         PRIMEM["Greenwich",0,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8901]]],
#>     CONVERSION["unknown",
#>         METHOD["Lambert Azimuthal Equal Area",
#>             ID["EPSG",9820]],
#>         PARAMETER["Latitude of natural origin",0,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8801]],
#>         PARAMETER["Longitude of natural origin",-1,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8802]],
#>         PARAMETER["False easting",0,
#>             LENGTHUNIT["metre",1],
#>             ID["EPSG",8806]],
#>         PARAMETER["False northing",0,
#>             LENGTHUNIT["metre",1],
#>             ID["EPSG",8807]]],
#>     CS[Cartesian,2],
#>         AXIS["(E)",east,
#>             ORDER[1],
#>             LENGTHUNIT["metre",1,
#>                 ID["EPSG",9001]]],
#>         AXIS["(N)",north,
#>             ORDER[2],
#>             LENGTHUNIT["metre",1,
#>                 ID["EPSG",9001]]]]
#> # A tibble: 6 × 11
#>   track_id method       h      xmin     ymin    xmax   ymax    res level    area
#> * <fct>    <chr>      [m]     <dbl>    <dbl>   <dbl>  <dbl>    [m] <dbl>   [m^2]
#> 1 a        kde    117935. -1728872. -819905.  2.03e6 1.06e6 81775.  0.5  1.70e11
#> 2 a        kde    117935. -1728872. -819905.  2.03e6 1.06e6 81775.  0.95 6.83e11
#> 3 b        kde    117935. -1728872. -819905.  2.03e6 1.06e6 81775.  0.5  9.92e10
#> 4 b        kde    117935. -1728872. -819905.  2.03e6 1.06e6 81775.  0.95 4.35e11
#> 5 c        kde    117935. -1728872. -819905.  2.03e6 1.06e6 81775.  0.5  1.19e11
#> 6 c        kde    117935. -1728872. -819905.  2.03e6 1.06e6 81775.  0.95 5.28e11
#> # ℹ 1 more variable: geometry <MULTIPOLYGON [m]>

# now plot the isopleths
library(ggplot2)
ggplot(example_iso) +
  geom_sf(aes(fill = track_id), alpha = 0.7)
```

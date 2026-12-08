# Compute the normalised sum of multiple UDs

This function takes a tibble of UDs and computes the normalised sum of
the UDs. The normalised sum is computed by summing the UDs and then
dividing by the number of UDs so that the resulting UD integrates (sums)
to 1 (since each input UD sums to 1). This is equivalent to dividing by
the sum of values in the combined UDs.

## Usage

``` r
hr_tt_ud_sum(x)

# S3 method for class 'list'
hr_tt_ud_sum(x)

# S3 method for class 'tbl_df'
hr_tt_ud_sum(x)

# S3 method for class 'grouped_df'
hr_tt_ud_sum(x)
```

## Arguments

- x:

  A tibble of UDs (potentially grouped), where each row is a UD in the
  column named "ud", or a list of SpatRaster objects representing UDs.

## Value

either a tibble of UDs with the number of rows equal to the number of
groups in `x` (or just one row for an ungrouped tibble), or a single
SpatRaster if `x` is a list of SpatRaster objects. The UDs must be on
the same grid; the parameters of the method (e.g. `h` for
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md))
are kept if they are the same for all the summed UDs, and are `NA`
otherwise.

## Details

Summing the UDs of the tracks of a group gives each track the same
weight in the UD of the group, whatever its number of locations. This
differs from estimating the UD of a grouped `move2` object directly
(e.g.
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
on `x` grouped with
[`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html)),
which pools the locations of all the tracks of each group into a single
kernel density, so that tracks with more locations weigh more. To sum
per group, estimate one UD per track (the default of
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
on an ungrouped `x`), add the grouping variables (e.g. from the metadata
with
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md)),
group the tibble of UDs, and sum it (see the examples).

## See also

[`hr_tt_akde_pop()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde_pop.md)
to combine UDs estimated with
[`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md)
into population UDs with the methods of `ctmm` (with confidence
intervals of the population home range areas).

Other home_range:
[`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)

## Examples

``` r
# project example_tt (in longitude/latitude) to an equal-area projection
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
example_kde <- hr_tt_kde(example_proj)
# sum the UDs for all tracks in the tibble
hr_tt_ud_sum(example_kde)
#> # A tibble: 1 × 8
#>   method       h      xmin     ymin     xmax     ymax    res ud               
#>   <chr>      [m]     <dbl>    <dbl>    <dbl>    <dbl>    [m] <list>           
#> 1 kde    117935. -1728872. -819905. 2032760. 1060911. 81775. <SpatRstr[,46,1]>
# add sex info from metadata and use it to group the UDs
library(dplyr)
#> 
#> Attaching package: ‘dplyr’
#> The following objects are masked from ‘package:stats’:
#> 
#>     filter, lag
#> The following objects are masked from ‘package:base’:
#> 
#>     intersect, setdiff, setequal, union
example_kde_grouped <- example_kde %>%
  left_join(show_meta(example_tt)) %>%
  group_by(sex)
#> Joining with `by = join_by(track_id)`
hr_tt_ud_sum(example_kde_grouped)
#> # A tibble: 2 × 9
#> # Groups:   sex [2]
#>   sex    method       h      xmin    ymin   xmax   ymax    res ud               
#>   <chr>  <chr>      [m]     <dbl>   <dbl>  <dbl>  <dbl>    [m] <list>           
#> 1 female kde    117935. -1728872. -8.20e5 2.03e6 1.06e6 81775. <SpatRstr[,46,1]>
#> 2 male   kde    117935. -1728872. -8.20e5 2.03e6 1.06e6 81775. <SpatRstr[,46,1]>
```

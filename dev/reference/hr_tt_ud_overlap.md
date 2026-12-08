# Compute overlap for utilisation distributions

This function computes the overlap between pairs of utilisation
distributions (UDs) using various methods. If `x` is a `SpatRaster`, it
computes the overlap between `x` and `y`. If `x` is an `hr_tt_ud_tbl`,
it computes the overlap for all unique pairs of UDs in the table. If
`cond_level` is set, it computes the conditional overlap for the
specified level, which is the overlap between the UDs estimated within a
given isopleth level (e.g. 50%) of the UD, rather than the full UD. This
can be useful for comparing the core areas of the UDs.

## Usage

``` r
hr_tt_ud_overlap(
  x,
  ...,
  method = c("ba", "vi", "udoi", "earth_mover", "earth_mover_sinkhorn")
)

# S3 method for class 'SpatRaster'
hr_tt_ud_overlap(
  x,
  y,
  ...,
  method = c("ba", "vi", "udoi", "earth_mover", "earth_mover_sinkhorn"),
  cond_level = NULL
)

# S3 method for class 'hr_tt_ud_tbl'
hr_tt_ud_overlap(
  x,
  ...,
  method = c("ba", "vi", "udoi", "earth_mover", "earth_mover_sinkhorn"),
  cond_level = NULL
)
```

## Arguments

- x:

  A SpatRaster of the utilisation distribution (with a layer `ud`), or a
  tibble of UDs of class `hr_tt_ud_tbl` (e.g. as created with
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)),
  whose rows are identified by the columns before `method` (the grouping
  variables used to estimate the UDs), or else by the first column.

- ...:

  Additional arguments (not currently used)

- method:

  A character string specifying the method to use for overlap
  calculation. Options are `"ba"` (Bhattacharyya's Affinity), `"vi"`
  (Volume of Intersection), `"udoi"` (Utilisation Distribution Overlap
  Index, see details), `"earth_mover"` (Earth Mover's Distance, Rubner
  et al. 2000; Kranstauber et al. 2017) and `"earth_mover_sinkhorn"` (a
  fast approximation of the Earth Mover's Distance). The Earth Mover's
  Distances are distances, in the units of the projection of the UDs,
  where zero indicates identical UDs. `"earth_mover"` computes the exact
  distance with the suggested package `emdist`. `"earth_mover_sinkhorn"`
  uses the entropy-regularised Sinkhorn algorithm of
  [`move2utils::emd()`](https://move2universe.github.io/move2utils/reference/emd.html),
  which is much faster for large grids, with values typically within a
  few percent of the exact distance; it requires the suggested package
  `move2utils` (install it with
  `remotes::install_github("move2universe/move2utils")`). Default is
  `"ba"`.

- y:

  A SpatRaster of the utilisation distribution, if `x` is a single UD.
  Else, if `x` is tibble of UDs, `y` is not used.

- cond_level:

  Optional, the level for which the the conditional overlap is computed.

## Value

A numeric value representing the overlap between the two UDs according
to the specified method, or a matrix of such values if `x` is a tibble
of multiple UDs, with the ids of the UDs as row and column names (the
values of the columns that identify them, separated by "\_", with
locations written as WKT).

## Details

When `x` is an `hr_tt_ud_tbl`, each UD is validated, converted to cell
values, and conditionally masked once before all pairwise comparisons
are calculated. This avoids repeated raster reads and
cumulative-distribution calculations for UDs that occur in multiple
pairs.

The UDOI is computed as defined by Fieberg & Kochanny (2005), as
\\A\_{1,2} \int\int UD_1(x,y) UD_2(x,y) dx dy\\, where \\A\_{1,2}\\ is
the area of overlap between the home ranges of the two animals. The home
ranges are the `cond_level` isopleths of the UDs or, if `cond_level` is
`NULL`, their 95% isopleths (as in
[`adehabitatHR::kerneloverlaphr()`](https://rdrr.io/pkg/adehabitatHR/man/kerneloverlap.html)).
The UDOI is 0 for UDs that do not overlap and 1 for two identical,
uniformly distributed UDs, and can be larger than 1 for non-uniform UDs
that overlap considerably. Unlike the other indices, the UDOI of a UD
with itself is therefore not 1, and it is reported on the diagonal of
the matrix returned for a table of UDs.

The isopleths used with `cond_level`, and for the UDOI, must contain at
least one cell of the grid: an error is given if a single cell holds
more than `cond_level` (or, for the UDOI with `cond_level = NULL`, 95%)
of a UD, as can happen on a grid that is coarse relative to the UD.

## References

Fieberg, J. & Kochanny, C.O. (2005) Quantifying home-range overlap: the
importance of the utilization distribution. Journal of Wildlife
Management, 69, 1346-1359.

Rubner, Y., Tomasi, C. & Guibas, L.J. (2000) The Earth Mover's Distance
as a metric for image retrieval. International Journal of Computer
Vision, 40, 99-121.

Kranstauber, B., Smolla, M. & Safi, K. (2017) Similarity in spatial
utilization distributions measured by the earth mover's distance.
Methods in Ecology and Evolution, 8, 155-160.

Kranstauber, B., Safi, K. & Scharf, A. (2026) move2utils: a utility
toolkit for the move2 ecosystem. bioRxiv preprint.
[doi:10.64898/2026.07.07.736908](https://doi.org/10.64898/2026.07.07.736908)

## Examples

``` r
# project example_tt (in longitude/latitude) to an equal-area projection
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
example_kde <- hr_tt_kde(example_proj)
hr_tt_ud_overlap(example_kde)
#>           a         b         c
#> a 1.0000000 0.2311143 0.1655788
#> b 0.2311143 1.0000000 0.5509592
#> c 0.1655788 0.5509592 1.0000000
```

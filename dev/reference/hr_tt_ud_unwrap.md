# Unwrap utilisation distributions after loading

Converts the `ud` column of an `hr_tt_ud_tbl` from a wrapped
`PackedSpatRaster_list` to the standard plain list of
[`terra::SpatRaster`](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
objects. This is needed after loading a file created with
[`hr_tt_ud_saveRDS()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_saveRDS.md).
Functions that operate on `hr_tt_ud_tbl` objects unwrap their input
automatically, but explicitly unwrapping avoids repeating that work
across multiple operations.

## Usage

``` r
hr_tt_ud_unwrap(x)
```

## Arguments

- x:

  An `hr_tt_ud_tbl` with a `ud` list-column.

## Value

A copy of `x` with an unwrapped `ud` column.

## Examples

``` r
# project example_tt (in longitude/latitude) to an equal-area projection
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
example_kde <- hr_tt_kde(example_proj)
unwrapped_kde <- hr_tt_ud_unwrap(hr_tt_ud_wrap(example_kde))
```

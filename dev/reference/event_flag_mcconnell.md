# Clean data based on speed

This function uses the algorithm by McConnell et al. (1992) to clean
data based on speed. This is a port of
[`trip::speedfilter()`](https://trackage.github.io/trip/reference/speedfilter.html)
from the package
[trip](https://trackage.github.io/trip/reference/trip-package.html)
(Sumner et al. 2009), with an optional endpoint check.

## Usage

``` r
event_flag_mcconnell(x, max_speed = NULL, check_first_last = FALSE)
```

## Arguments

- x:

  A move2 object.

- max_speed:

  Speed, provided as a `units` object, e.g. `as_units(50, "m/s")`.

- check_first_last:

  Logical. If `TRUE`, also evaluate the first and last currently valid
  point of each track using the endpoint RMS described above. If either
  endpoint is removed, the McConnell filter is rerun on the reduced
  track until the result is stable. It defaults to `FALSE` to maintain
  the original behaviour of the McConnell algorithm.

## Value

A logical vector of the same length as the number of events in `x`,
indicating which points are valid (`TRUE`), and which are flagged by the
filter or have no location (`FALSE`).

## Details

When `check_first_last = TRUE`, the function also evaluates the first
and last currently valid point of each track using an endpoint Root Mean
Square (RMS):

- first point: RMS of speed(1,2) and speed(1,3)

- last point: RMS of speed(n-1,n) and speed(n-2,n)

If an endpoint is removed, the McConnell filter is rerun on the reduced
track, and the endpoint check is repeated until the result is stable.

Speeds are computed between consecutive events of each track in time
order, whatever the order in which the events are stored in `x`. Events
with an empty geometry (i.e. no location, e.g. failed fixes) are left
out of the filter, and flagged as not valid (`FALSE`):
[`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
then removes them, or interpolates their location, together with the
events flagged by the filter. Consecutive events at the same location
are treated as having zero speed, even when they share the same
timestamp (e.g. duplicated records).

## References

McConnell, B.J., Chambers, C. & Fedak, M.A. (1992) Foraging ecology of
southern elephant seals in relation to the bathymetry and productivity
of the Southern Ocean. Antarctic Science, 4, 393-398.

Sumner, M.D., Wotherspoon, S.J. & Hindell, M.A. (2009) Bayesian
estimation of animal movement from archival and satellite tags. PLoS
ONE, 4, e7324.

## Examples

``` r
event_flag_mcconnell(example_tt, max_speed = as_units(50, "m/s"))
#>  [1]  TRUE  TRUE FALSE  TRUE  TRUE  TRUE  TRUE FALSE  TRUE  TRUE  TRUE  TRUE
#> [13] FALSE  TRUE  TRUE
```

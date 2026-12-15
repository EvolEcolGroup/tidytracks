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

  Logical. If `TRUE`, also check the first two and last two locations of
  each track, with the speeds of the steps that they have (see Details).
  It defaults to `FALSE`, the original McConnell algorithm, which does
  not check them.

## Value

A logical vector of the same length as the number of events in `x`,
indicating which points are valid (`TRUE`), and which are flagged by the
filter or have no location (`FALSE`).

## Details

The filter computes, for each location, the root mean square (RMS) of
the speeds of four steps: from the previous location and to the next
one, and from the location two before and to the location two after it.
In each run of consecutive locations whose RMS exceeds `max_speed`, the
location with the largest RMS is flagged, and the filter is run again on
the remaining locations, as long as a run had more than one such
location. As in the original algorithm, the first two and last two
locations of each track, which do not have two locations on each side,
are not checked: an outlier among them is not flagged, and makes the
filter flag good locations next to it instead (with an outlier second or
second to last, possibly many of them, until the speeds to the outlier
fall below `max_speed`).

When `check_first_last = TRUE`, these four locations are also checked,
with the RMS of the speeds of those of the four steps that they have (at
least two, so tracks with fewer than three locations are not checked):

- first location: steps to the next location and to the one after it;

- second location: steps from the first location, and to the next two;

- second-to-last and last locations: the same, from the end.

These locations then compete with the others in the same passes of the
filter, so that an outlier among them is flagged rather than the good
locations next to it.

With `check_first_last = FALSE`, the flags are the same as those of
[`trip::speedfilter()`](https://trackage.github.io/trip/reference/speedfilter.html)
(version 1.10.1 or later), with projected coordinates as with longitudes
and latitudes. With longitudes and latitudes, earlier versions of `trip`
measured the steps between locations two apart with the distance of a
single step (from the first of the two locations to the next one), so
their flags can differ.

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

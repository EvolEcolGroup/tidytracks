# Remove duplicated events

This function removes, within each track, the events that duplicate
another event with the same time stamp. By default, it removes the
events that are an exact copy or a subset of another event (an event
whose values are the same as those of the other event, or missing); the
other criteria keep one event per time stamp. See
[`event_flag_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_duplicates.md)
for details, and to flag the duplicated events without removing them.

## Usage

``` r
tt_remove_duplicates(
  x,
  criterion = c("subsets", "first", "last", "sample"),
  additional_columns = NULL
)
```

## Arguments

- x:

  A `move2` object.

- criterion:

  How to choose which of the events with the same time stamp are
  duplicates: one of "subsets" (the default), "first", "last" or
  "sample" (see Details).

- additional_columns:

  \<[`tidy-select`](https://dplyr.tidyverse.org/reference/dplyr_tidy_select.html)\>
  Columns of the events whose values must also be the same for events to
  be duplicated, e.g. the type of sensor, so that the records of
  different sensors at the same time are not duplicates. By default,
  `NULL`, only the track and the time stamp are used.

## Value

The `move2` object `x` without the duplicated events.

## Examples

``` r
# example_tt has no duplicated time stamps: add copies of its second and
# fourth events, and a column with a different value for each event
x <- example_tt[c(1:5, 2, 4), ]
x$n_satellites <- c(8, 7, 9, 6, 8, NA, 5)
# remove the copy of the second event, which is a subset of it; both
# records of the fourth event are kept, as they differ (with a warning)
tt_remove_duplicates(x)
#> Warning: 1 time stamp(s) still have more than one event, as their events differ (and none is a subset of another). Look at these events, and run the function again with another `criterion` (e.g. "first") to choose which one to keep.
#> A <move2> with `track_id_column` "track_id" and `time_column` "date_time"
#> Containing 1 track lasting 1.33 hours in a
#> Simple feature collection with 6 features and 3 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 1.1694 ymin: -0.5769 xmax: 5.5357 ymax: 3.5288
#> Geodetic CRS:  WGS 84
#>     track_id           date_time               geometry n_satellites
#> 1          a 2024-01-01 12:00:00  POINT (1.371 -0.0627)            8
#> 2          a 2024-01-01 12:20:00  POINT (1.1694 3.5288)            7
#> 3          a 2024-01-01 12:40:00  POINT (2.2065 1.8612)            9
#> 4          a 2024-01-01 13:00:00  POINT (3.6119 2.3638)            6
#> 5          a 2024-01-01 13:20:00 POINT (5.5357 -0.5769)            8
#> 4.1        a 2024-01-01 13:00:00  POINT (3.6119 2.3638)            5
#> Track features:
#>   track_id  sex nest_lon nest_lat
#> 1        a male     1.37     0.06
# keep only the first event of each time stamp
tt_remove_duplicates(x, criterion = "first")
#> A <move2> with `track_id_column` "track_id" and `time_column` "date_time"
#> Containing 1 track lasting 1.33 hours in a
#> Simple feature collection with 5 features and 3 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 1.1694 ymin: -0.5769 xmax: 5.5357 ymax: 3.5288
#> Geodetic CRS:  WGS 84
#>   track_id           date_time               geometry n_satellites
#> 1        a 2024-01-01 12:00:00  POINT (1.371 -0.0627)            8
#> 2        a 2024-01-01 12:20:00  POINT (1.1694 3.5288)            7
#> 3        a 2024-01-01 12:40:00  POINT (2.2065 1.8612)            9
#> 4        a 2024-01-01 13:00:00  POINT (3.6119 2.3638)            6
#> 5        a 2024-01-01 13:20:00 POINT (5.5357 -0.5769)            8
#> Track features:
#>   track_id  sex nest_lon nest_lat
#> 1        a male     1.37     0.06
```

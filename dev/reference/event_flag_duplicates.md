# Flag duplicated events

This function flags, within each track, the events that duplicate
another event with the same time stamp: these are the events that
[`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md)
removes. Note that, unlike the flags of the cleaning functions (e.g.
[`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
or
[`event_flag_thin_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_thin_time.md)),
which are `TRUE` for the events to keep, `TRUE` here marks the
duplicates, i.e. the events to remove: use
`filter(x, !event_flag_duplicates(x))` to keep the other events. `x`
does not need to be ordered by time.

## Usage

``` r
event_flag_duplicates(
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

A logical vector with one value per event of `x`, `TRUE` for the
duplicated events, i.e. the events to remove.

## Details

Events are duplicated when they belong to the same track and have the
same time stamp (and the same values of `additional_columns`, if given).
Events with a location always take priority over events without one (see
below). Which of the duplicates are flagged depends on `criterion`:

- `"subsets"` (the default) flags the events that are an exact copy of
  another event (the first copy is not flagged), or a subset of another
  event: an event whose every value is either the same as that of the
  other event or missing (e.g. a record that was first transmitted with
  fewer columns). All the columns of the events are compared, except the
  track id. Events that differ in at least one value that is not missing
  are not flagged, so their time stamp is still duplicated, and a
  warning says how many such time stamps are left: look at their events
  (see the examples) to understand why they differ, then run the
  function again with one of the other criteria to choose which of the
  events to keep.

- `"first"` and `"last"` keep the first or the last of the events with
  the same time stamp, in the order of the rows of `x`, and flag the
  others.

- `"sample"` keeps one of the events with the same time stamp at random,
  and flags the others (call
  [`set.seed()`](https://rdrr.io/r/base/Random.html) first for
  reproducible results).

An empty location counts as a missing value: an event without a location
is a subset of an event with a location at the same time stamp and with
the same values otherwise, and `"first"`, `"last"` and `"sample"` always
keep an event with a location, if the time stamp has one. Events without
a location are not flagged if their time stamp is not duplicated.

The criteria are those of
[`move2::mt_unique()`](https://bartk.gitlab.io/move2/reference/mt_filter_unique.html),
and so are the results (but with the opposite meaning of `TRUE`) for
data without empty locations: `event_flag_duplicates(x, criterion)`
gives `!mt_unique(x, criterion)` for `"subsets"`, `"first"` and `"last"`
(for `"sample"`, the events that are kept for a given seed differ). This
function only compares the events whose time stamp is duplicated, and is
much faster: on a million events, 1% of them duplicated, it takes 0.04 s
instead of 11.5 s with `"subsets"`.
[`move2::mt_unique()`](https://bartk.gitlab.io/move2/reference/mt_filter_unique.html)
also offers `criterion = "subsets_equal"`, which compares numbers with a
tolerance.

## See also

[`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md)
to remove the duplicated events;
[`move2::mt_has_unique_location_time_records()`](https://bartk.gitlab.io/move2/reference/assertions.html)
to check whether a track has duplicated time stamps.

## Examples

``` r
# example_tt has no duplicated time stamps: add copies of its second and
# fourth events, and a column with a different value for each event
x <- example_tt[c(1:5, 2, 4), ]
x$n_satellites <- c(8, 7, 9, 6, 8, NA, 5)
# the copy of the second event is a subset of it (it has a missing number
# of satellites), and is flagged; the copy of the fourth event has a
# different number of satellites, and neither event is flagged (with a
# warning)
event_flag_duplicates(x)
#> Warning: 1 time stamp(s) still have more than one event, as their events differ (and none is a subset of another). Look at these events, and run the function again with another `criterion` (e.g. "first") to choose which one to keep.
#> [1] FALSE FALSE FALSE FALSE FALSE  TRUE FALSE
# keep the first of the events with the same time stamp
event_flag_duplicates(x, criterion = "first")
#> [1] FALSE FALSE FALSE FALSE FALSE  TRUE  TRUE
# look at the events whose time stamp is duplicated, with the flags
x %>%
  dplyr::mutate(
    duplicate = event_flag_duplicates(., criterion = "first")
  ) %>%
  dplyr::group_by(track_id, date_time) %>%
  dplyr::filter(dplyr::n() > 1)
#> A <move2> with `track_id_column` "track_id" and `time_column` "date_time"
#> Containing 1 track lasting 40 mins in a
#> Simple feature collection with 4 features and 4 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 1.1694 ymin: 2.3638 xmax: 3.6119 ymax: 3.5288
#> Geodetic CRS:  WGS 84
#> # A tibble: 4 × 5
#> # Groups:   track_id, date_time [2]
#>   track_id date_time                  geometry n_satellites duplicate
#> * <fct>    <dttm>                  <POINT [°]>        <dbl> <lgl>    
#> 1 a        2024-01-01 12:20:00 (1.1694 3.5288)            7 FALSE    
#> 2 a        2024-01-01 13:00:00 (3.6119 2.3638)            6 FALSE    
#> 3 a        2024-01-01 12:20:00 (1.1694 3.5288)           NA TRUE     
#> 4 a        2024-01-01 13:00:00 (3.6119 2.3638)            5 TRUE     
#> Track features:
#>   track_id  sex nest_lon nest_lat
#> 1        a male     1.37     0.06
# keep only the events that are not duplicates
dplyr::filter(x, !event_flag_duplicates(x, criterion = "first"))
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

# tidytracks (development version)

## New features

* New interface to the package `ctmm`, to fit continuous-time movement models
  to tibbles of tracks (see the new article "Movement models with ctmm").
  This includes the new functions: `mt_as_telemetry()`, `ctmm_tt_fit()`,
  `ctmm_tt_summary()`, `hr_tt_akde()`, and `hr_tt_akde_pop()`
* `hr_tt_ud_sum()` now works with tables of UDs from methods other than
  `hr_tt_kde()`, such as `hr_tt_akde()` and `hr_tt_dbbmm()` (it previously
  required the column `h`), and keeps the parameters of the method (e.g.
  `window_size` and `margin`).
* `hr_tt_locoh()`, a fast implementation to estimate home ranges with local
  convex hulls (LoCoH).
* `hr_tt_kde()` gains a `method` argument. Its new default, `"binned"`, bins
  the locations onto the grid and then
  smooths them with the kernel, which is much faster
  for many locations (see the article "Benchmark of home range estimators").
* new `group_by_meta()` groups the events by variables of the metadata,
  including `sfc` columns, which it moves to the events (#92)
* new `colname_track_id()` and `colname_time()` return the names of the track
  id and time columns (#92)
* `geom_event_point()` and `geom_event_path()` can use the columns of the
  metadata in `aes()` and to facet the plot (e.g. `aes(color = sex)`); their
  new `meta_columns` argument restricts which columns are added (#92)
* `tt_split_trips()` moves the original track id column to the metadata
  (group the trips by it with `group_by_meta()`), so that the only column in
  both the events and the metadata is the track id (#92)
* `tt_read_data()` no longer leaves a column of the metadata in the events
  (when the values are the same) or in both tables (when they differ, the
  version in the metadata is renamed with a `.meta` suffix) (#92)
* `tt_read_data()` auto-detects ISO 8601 date-times with a `T` separator
  (e.g. `2024-01-15T13:45:30Z`, also in lower case, with a comma before the
  fractions of a second, or in the basic format `20240115T134530Z`), and
  reads date-times that end with `Z`, `UTC` or an offset from UTC (e.g.
  `+02:00`) as the instants they give, whatever `time_zone`
* `tt_read_data()` auto-detects dates with dots (day.month.year, e.g.
  `15.01.2024 13:45:30`)
* new help page `?datetime_formats` describes how `tt_read_data()` reads
  date-times: the formats detected, offsets from UTC, clock changes, and
  what a `format_date_time` must give
* `tt_read_data()` reads a date alone among auto-detected date-times as
  midnight, as R (>= 4.3.0) writes midnight with `write.csv()`
* `tt_read_data()` gives examples of the date-times that it cannot read when
  no format is detected, and why (e.g. no format, a mix of formats, or an
  impossible date, time or offset)
* `tt_read_data()` warns about local times that do not exist in `time_zone`
  (skipped when the clocks go forward), a sign that `time_zone` is wrong
* `tt_read_data()` reads local times that happen twice in `time_zone` (when
  the clocks go back) as the first of the two, with a warning; their offset
  depended on the platform and on the date-time before
* `as_event_column()` and `as_meta_column()` no longer duplicate a column
  that is already in both the events and the metadata (#92)
* `show_meta<-` removes from the events a column of the new metadata with the
  same values, and renames the metadata version `.meta` (with a warning) when
  the values differ (#92)
* `.keep = TRUE` in `as_event_column()` and `as_meta_column()` is deprecated,
  as it leaves the columns in both the events and the metadata (#92)
* the `hr_tt_*()` functions return the grouping variables with their own
  types (e.g. factors, or `sfc` columns of locations), one column each,
  rather than as text in a single `group_id` column; `hr_tt_ud_overlap()`,
  `event_ud_level()` and `autoplot()` identify the UDs by all of them (#92)
* New `track_tot_distance()` to compute the total distance travelled along each
  track, with a `units` argument to choose the output units.
* `tt_split_trips()` gains a `boundary_events` argument, to include in each
  trip its first location back within `buffer_trip` (`"return"`, as the
  trips of `tripSplit()` in the `track2KBA` package do), its last location
  within `buffer_trip` before leaving (`"departure"`), or both
  (`"both"`). The default, `"none"`, keeps the previous behaviour.
* `tt_split_trips()` classification of complete trips is updated to be more
  consistent in its use of `buffer_complete`: the first trip of a track is
  classified as incomplete if the track starts beyond `buffer_complete` (before,
  beyond `buffer_trip`), as it does for the last trip at the end of the 
  track. This only changes the results when `buffer_complete` is larger than
  `buffer_trip`.
* `tt_split_trips` documentation is updated with more details.
* `tt_split_trips()` arguments are renamed to better describe what they do:
  `buffer_outbound` is now `buffer_trip` (the distance from the centre that
  delimits trips, both when the animal leaves and when it returns), and `buffer_inbound` is now `buffer_complete` (the
  distance within which a track can start or end during a trip and that trip
  still be complete). The old names still work for backwards compatibility,
  but they issue a warning and will be removed in a future release. Giving
  both the old and the new name for the same buffer is an error.
* tidytracks can now use the methods of `move2utils`, a suggested package
  installed from GitHub with
  `remotes::install_github("move2universe/move2utils")`, through wrappers
  that follow the tidytracks conventions: physical quantities are given as
  `units` objects, and events without a location are allowed. Projected
  coordinates must be in metres, as `move2utils` assumes.
  * `track_suggest_max_speed()` suggests a maximum speed for each track from
    a break in the distribution of the speeds of its steps.
  * `event_flag_outliers()` and `tt_clean_outliers()` detect outliers with
    the methods of `move2utils` (its combined `mt_clean_track()` by default,
    or its speed cap, detour, Brownian bridge or probability methods), most
    of which choose their thresholds from the data. `tt_clean_outliers()`
    removes the outliers, or sets or interpolates their location, as
    `tt_clean_mcconnell()` does.
  * `event_flag_thin_time()` and `tt_thin_time()` thin tracks to a time
    interval (within a tolerance), keeping as many of the original events as
    possible.
  * `event_flag_thin_distance()` and `tt_thin_distance()` thin tracks by the
    distance travelled along them.
  * `event_flag_corridor()` flags the steps that are part of movement
    corridors (fast movement in a consistent direction).
  * `hr_tt_dbbmm()` and `hr_tt_dbgb()` estimate the utilisation distribution
    of each track with a dynamic Brownian bridge movement model or a dynamic
    bivariate Gaussian bridge, returning an `hr_tt_ud_tbl` that works with the
    other `hr_tt_ud_*()` functions. They require data in a projected
    coordinate reference system in metres. By default, the grid is chosen
    from the extent and width of the bridges (and differs from the grid of
    `hr_tt_kde()`); a given grid is checked to contain all the bridges.
  * `event_ud_level()` returns the isopleth level of each event in a
    utilisation distribution (e.g. in the UD of its own track).
  * `hr_tt_ud_overlap(method = "earth_mover_sinkhorn")` computes a fast
    approximation of the Earth Mover's Distance.
  * The new article "Using move2utils with tidytracks", on the package
    website, shows these functions in use.
  * `hr_tt_kde()`, `hr_tt_mcp()`, `hr_tt_locoh()`, `hr_tt_akde()`,
    `hr_tt_dbbmm()` and `hr_tt_dbgb()`:
    Ungrouped data return the tracks in the order of the metadata.
    Per-group values (h, bbox, res, n) are matched in that same order.
    Before, they were matched in the order of the sorted track ids.
    Grouped data return the groups in the order of their keys.
  * `event_azimuth()` returns degrees by default, as documented.
  * `track_summary_health()`:
    It returns the sampling interval and the duration as units, in seconds,
    and it does not count events without a location.
  * `event_speed()` gives an error for events not ordered by time, pointing to
    `tt_order_time()`.
  * `sf` metadata:
    It is stored as a plain table, with its geometry kept as an sfc column.
    A metadata column called like the geometry of the events is renamed, e.g.
    to geometry.meta.
  * Some invalid inputs that were silently accepted now give an error, e.g.
duplicated track ids in the metadata.
* Speed improvements (same results) for `hr_tt_mcp()`, `hr_tt_kde()` and
  `hr_tt_ud_iso()`.
* `tt_read_data()` reads date-times faster when it detects their format (same
  results; e.g. 1.1 rather than 5.0 seconds for a million date-times in UTC)

## Bug fixes

* `hr_tt_mcp()`: fix an error from s2 ("duplicate vertex") with longitudes
  and latitudes when locations are duplicated, e.g. with rounded coordinates
* `hr_tt_mcp()`: give a clear error for infinite coordinates
* fix isopleths that could not be drawn (e.g. a 50% isopleth when one cell
  holds most of the UD) being dropped silently; the `hr_tt_*()` functions now
  return them with an empty geometry and an `NA` area, with a warning that
  says why and what to do, and skipped `hr_tt_dbbmm()` tracks get such rows
  with `levels` (#82)
* `hr_tt_ud_iso()`: fix levels such as `1/3` being returned rounded
* `lwgeom` is now imported rather than suggested. `event_azimuth()` always
  needs it (through `move2::mt_azimuth()`), and `event_distance()`,
  `track_tot_distance()`, `event_speed()` and `track_summary_stats()` need it
  for coordinates in longitude and latitude when s2 is switched off (through
  `sf::st_distance()`); without it they failed with "there is no package
  called 'lwgeom'".
* When `buffer_complete` is smaller than `buffer_trip` (very unlikely): 
  `tt_split_trips()` no longer classifies the last trip of a track as
  incomplete when the track ends after the animal is back within
  `buffer_trip` but still outside `buffer_complete` (which can only happen 
  when `buffer_complete` is smaller than `buffer_trip`). A trip is now only
  incomplete if the track starts or ends during it.
* Cells with exactly the same UD value (as in symmetric UDs, e.g. of a
  single location at the centre of a cell) are now either all within an
  isopleth or all outside it, in `hr_tt_kde()`, `hr_tt_ud_iso()` and the
  `cond_level` of `hr_tt_ud_overlap()`: they share the mean of the
  cumulative UDs they would have in any order. They were split between the
  inside and the outside of the isopleth in the order of the cells of the
  grid, which made the isopleths of a symmetric UD asymmetric. The UDs of
  real tracks, whose cells hardly ever have the same value, are not
  affected.
* `event_flag_mcconnell()` and `event_flag_outliers()` now flag events without
  a location, so `tt_clean_mcconnell()` and `tt_clean_outliers()` remove them
  or interpolate their location (#81)
* `tt_read_data()`: fix auto-detected date-times ignoring their offset from UTC
  (e.g. `2024-01-15 13:45:30+02:00`, as written by Python)
* `tt_read_data()`: fix auto-detected times of the 12-hour clock being read
  without their `PM` (`1/15/2024 1:45:30 PM` was read as 01:45:30)
* `tt_read_data()`: fix auto-detection ignoring anything after the time (e.g.
  a time zone name such as `CEST`), which now gives an error
* `tt_read_data()`: numeric date-times give an error; they were read as
  seconds since 1970 (e.g. Excel dates became times on 1 January 1970)
* `tt_read_data()`: fix `POSIXlt` date-times being moved when their time zone
  was not `time_zone` (their clock times were read in `time_zone`)
* `tt_read_data()`: an unknown `time_zone` (e.g. a misspelt one) gives an
  error; the date-times were read in UTC
* `tt_read_data()`: fix `format_date_time = ""` reading every date-time as
  the current date; a `format_date_time` that is not a single string, or
  that has no year, month or day (taken from the current date), or that has
  `%s` (can be misread outside UTC) or `%W` (Sundays read a week early),
  gives an error
* `tt_read_data()`: fix separate date and time columns silently replacing a
  column of the events called `date_time`, which now gives an error
* `tt_read_data()`: fix `Date` columns being read as midnight UTC rather than
  midnight in `time_zone`

## Documentation

* New article, "Benchmark of common track operations", which compares the time
  taken by tidytracks, move2, amt, trip and track2KBA to compute step
  distances, run the McConnell speed filter and split tracks into trips, on up
  to 30 million simulated locations, and checks that they give the same
  results.
* New article, "Benchmark of home range estimators", which compares the time
  taken by the MCP, KDE and LoCoH estimators of tidytracks, amt and
  adehabitatHR on tracks simulated with amt (and copies of them), and checks
  that they give the same home ranges.
* The new article "Reading and cleaning data", on the package website, shows
  how to read tracking data (including date-times in different formats), and
  how to clean them step by step: removing locations at null island,
  duplicated records and outliers, interpolating missing locations, and
  resampling tracks to a regular interval.

## Attribution and licences

* the internal distance helper is rewritten: its argument checks were taken
  from `trip::trackDistance()` (GPL-3 only), which conflicted with the
  package licence, GPL (>= 3)
* the MCPs of `hr_tt_mcp()` are computed by new code (the previous code was
  taken from `amt::hr_mcp()`, GPL-3 only), 15% faster on many tracks and
  with the same results; its documentation now describes the rule for the
  levels, with a reference
* the code adapted from `gganimate::shadow_wake()` (MIT licence) for the
  animations now keeps the copyright and permission notice of gganimate (in
  the new file `inst/COPYRIGHTS`), and its author is credited in
  `DESCRIPTION`
* the point-in-polygon test used by `hr_tt_locoh()` (W. R. Franklin's PNPOLY)
  now keeps its copyright notice and licence
* the intersection of two segments in `hr_tt_locoh()`, adapted from GEOS (and
  JTS), now gives their copyright notices and licences
* the authors of `move2`, from which `filter_by_meta()` and the tidytracks
  printing of `move2` objects are adapted, are credited in `DESCRIPTION`
* the convex hulls of `hr_tt_locoh()` are computed by new code (the previous
  code was adapted from Wikibooks, under CC BY-SA), which also uses much less
  memory, e.g. 0.8 GB instead of 7.1 GB for a radius LoCoH of 100,000
  locations, with the same results

# tidytracks 0.2.1

## Bug fixes

* `hr_tt_kde(h = "h_ref_indiv")` no longer assigns the bandwidths to the wrong
  groups when the tracks are not stored in the order of the groups.
* `tt_split_trips()` no longer uses the centre of another track, or mislabels
  events, when the events are not in the same track order as the metadata, are
  interleaved, or are not ordered by time.
* `event_flag_mcconnell()` and `tt_clean_mcconnell()` no longer run forever
  when a track contains a duplicated record or an event without a location.
* `tt_read_data()` reads dates with 2-digit years correctly (e.g. `15/01/24`
  was read as 24 January of year 15), and joins metadata with numeric track
  ids.
* `hr_tt_ud_overlap(method = "udoi")` computes the UDOI of Fieberg & Kochanny
  (2005), as `adehabitatHR` does; the previous values depended on the
  resolution of the grid.
* `hr_tt_ud_overlap()` gives an error, instead of an overlap of 0, when the
  isopleth used with `cond_level` (or for the UDOI) contains no cells of the
  grid, i.e. when a single cell holds more than that proportion of a UD.
* `hr_tt_ud_iso()` keeps holes in isopleths instead of filling them in.
* `hr_tt_kde()` and `hr_tt_mcp()` give an informative error for a grouping
  with groups without events (e.g. from grouping by a factor with unused levels
  with `.drop = FALSE`), showing how to remove them; `hr_tt_kde()` failed with
  "subscript out of bounds", and `hr_tt_mcp()` ignored them.
* `hr_tt_kde()` returns isopleths (when `levels` is set) of class
  `hr_tt_poly_tbl`, as `hr_tt_ud_iso()` does.
* `track_duration()` and `track_summary_health()` return the tracks in the
  order of the metadata.
* Functions work with geometry columns that are not called `geometry`.
* `tt_split_trips()`, `hr_tt_kde()` and `hr_tt_mcp()` handle events without a
  location, and `hr_tt_kde()` and `hr_tt_mcp()` handle groups with few
  locations.
* `tt_regular_time()` places interpolated points of projected tracks
  correctly, keeps the type of track ids and non-syntactic column names, and
  gives non-numeric columns the value of the observation at the last time.
* `tt_write_data()` writes times in UTC, with fractional seconds, so that they
  are not shifted when read back with `tt_read_data()`.
* `event_distance()`, `event_speed()` and `event_flag_mcconnell()` give an
  informative error for objects without a CRS.

# tidytracks 0.2.0

* Rename functions to `hr_tt_` prefix to avoid name clashes with other packages.
  (NOTE the old names are still available for backwards compatibility, but will 
  be deprecated in future releases.)
* Allow group specific grids for `hr_tt_kde()`
* Add earth mover distance to `hr_tt_ud_overlap()`
* Ensure that all `track_*` functions return values in the same order as in the
  metadata.

# tidytracks 0.1.0

* Optimisation for `hr_tt_` functions and UD raster storage in tibbles to improve 
  speed of `hr_tt_ud_overlap()` 
* Minor bug fixes and documentation updates.
* Implement `hr_tt_ud_sum()` to sum multiple UDs.

# tidytracks 0.0.1

* Initial public release.

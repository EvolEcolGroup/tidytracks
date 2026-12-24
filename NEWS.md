# tidytracks (development version)

* new `points` argument of `animate_map()`: with `points = "current"`, the
  points of `geom_event_point()` show only the current position of each
  track, at the head of its path drawn by `geom_event_path()` (e.g. big
  coloured points leaving thin grey trails)
* new `time_label` argument of `animate_map()`: a column of the events that
  labels the frames (e.g. "Month 1", "Month 2"); `label_format` can also be
  a function of the time of the frame
* `animate_map()`: layers with the time column of the animation (e.g. the
  extent of the sea ice each month) change under the tracks over time, as do
  rasters with a layer for each time drawn by the new `geom_spatraster_time()`;
  each frame shows the time closest to it
* `animate_map()` now warns if track timestamps are not regular, or if fewer
  than 75% of overlapping timestamps are shared across multiple tracks,
  pointing to `tt_regular_time(..., snap_times = TRUE)`
* `autoplot()` of a table of UDs draws them as the panels of a single
  `ggplot` (titled with the ids of the UDs, on a shared colour scale) rather
  than as a patchwork, and samples UDs with more than 500,000 cells
* tidytracks no longer imports foreach, patchwork, purrr, scales, tidyr and
  tidyterra
* fix uninformative errors on empty input: `hr_tt_kde()` without events with
  a location, and `hr_tt_ud_iso()`, `hr_tt_ud_sum()` and `autoplot()` with
  a table without UDs, now say so
* fix errors on a move2 object without events: `event_azimuth()`,
  `track_duration()` and `track_tot_distance()` return empty vectors, the
  functions that need events ordered in time no longer say they are not, and
  `track_summary_stats()` says that there are no events
* the documentation of `event_flag_mcconnell()` says that its flags are the
  same as those of `trip::speedfilter()` (version 1.10.1 or later) also with
  longitudes and latitudes
* the authors of the code adapted from gganimate and move2 are listed as
  copyright holders (`cph`) rather than contributors (`ctb`)
* `tt_regular_time()` is much faster for many tracks (same results; e.g. 0.2
  rather than 5.7 seconds for 200 projected tracks of 50 events), as it
  transforms the locations of all tracks at once
* `tt_regular_time()` keeps additional geometry columns (before, they were
  dropped) and list columns (before, they gave an error)
* new `render_animation()` renders an animation as `gganimate::animate()`
  does, but draws its frames on several cores (also on Windows) with a
  future plan (`future` is suggested; so are `gifski` and `magick`, the
  default renderers of gganimate); on Windows, the `png` device draws with
  cairo, 2.6 times faster with fading wakes than the default device of R
* `animate_map()` renders animations faster: the layers that are the same on
  every frame (e.g. a basemap) are drawn once, the wake is built faster, and
  with a frame per time step (as advised) the tracks are no longer tweened
  between time steps
* `animate_map()`: fix the wake of tracks that start after the first frame,
  which lost their first step
* the animations article uses a basemap stored with it rather than one
  downloaded with basemaps, which is no longer suggested

# tidytracks 0.3.0

## Breaking changes

* the track id is now the only column in both the events and the metadata:
  `tt_read_data()`, `as_event_column()`, `as_meta_column()` and
  `show_meta<-` no longer duplicate columns (a differing metadata column is
  renamed with a `.meta` suffix), and `tt_split_trips()` moves the original
  track id to the metadata (#92)
* `.keep = TRUE` in `as_event_column()` and `as_meta_column()` is deprecated
  (#92)
* `sf` metadata is stored as a plain table, with its geometry as an `sfc`
  column
* the `hr_tt_*()` functions return each grouping variable as its own column,
  with its own type, rather than as text in a single `group_id` column;
  `hr_tt_ud_overlap()`, `event_ud_level()` and `autoplot()` identify the UDs
  by all of them (#92)
* the `hr_tt_*()` functions return ungrouped tracks in the order of the
  metadata, and match per-track values (`h`, `bbox`, `res`, `n`) in that
  order (before, in the order of the sorted track ids); grouped data are
  returned in the order of the group keys
* `tt_split_trips()` arguments `buffer_outbound` and `buffer_inbound` are
  renamed `buffer_trip` and `buffer_complete`; the old names still work, with
  a warning
* `tt_split_trips()` classifies the first trip of a track as incomplete if
  the track starts beyond `buffer_complete` (before, beyond `buffer_trip`),
  as for the last trip; results change only when `buffer_complete` is larger
  than `buffer_trip`
* `hr_tt_kde()` takes `h` and `res`, and `hr_tt_akde()` takes `res`, as
  distances with units (e.g. `as_units(50, "m")`); plain numbers give an error
* `hr_tt_kde()`, `hr_tt_locoh()` and `hr_tt_mcp()` give an error for
  longitude/latitude data, which they ask to project to an equal-area
  projection (the kernels, hulls and distances were computed in degrees)
* the `h` and `res` columns returned by `hr_tt_kde()`, `hr_tt_akde()`,
  `hr_tt_akde_pop()`, `hr_tt_dbbmm()` and `hr_tt_dbgb()` have units
* `tt_split_trips()` gives an error for buffers without units (they were
  taken in the units of the CRS, or in metres for longitude/latitude)
* `track_summary_health()` returns the sampling interval and the duration in
  seconds, as units, and does not count events without a location
* `event_speed()` gives an error for events not ordered by time
* invalid inputs that were silently accepted now give an error (e.g.
  duplicated track ids in the metadata)

## New features and changes

* new interface to `ctmm`, to fit continuous-time movement models to tibbles
  of tracks: `mt_as_telemetry()`, `ctmm_tt_fit()`, `ctmm_tt_summary()`,
  `hr_tt_akde()` and `hr_tt_akde_pop()` (see the article "Movement models
  with ctmm")
* new `hr_tt_locoh()` estimates home ranges with local convex hulls (LoCoH);
  `buffer`, and `n` for types `"r"` and `"a"`, are distances with units
* `hr_tt_kde()` gains a `method` argument; its new default, `"binned"`, bins
  the locations onto the grid before smoothing, which is much faster for many
  locations
* `hr_tt_ud_sum()` works with the UDs of all the `hr_tt_*()` methods, not
  only `hr_tt_kde()`, and keeps their parameters
* new `track_tot_distance()` computes the total distance travelled along each
  track
* new wrappers for the methods of `move2utils` (a suggested package, installed
  with `remotes::install_github("move2universe/move2utils")`), which take
  physical quantities as `units` and allow events without a location
  (projected coordinates must be in metres):
  * `track_suggest_max_speed()` suggests a maximum speed for each track
  * `event_flag_outliers()` and `tt_clean_outliers()` detect outliers, and
    remove, null or interpolate them as `tt_clean_mcconnell()` does
  * `event_flag_thin_time()`, `tt_thin_time()`, `event_flag_thin_distance()`
    and `tt_thin_distance()` thin tracks by time or by distance
  * `event_flag_corridor()` flags the steps that are part of movement
    corridors
  * `hr_tt_dbbmm()` and `hr_tt_dbgb()` estimate UDs with dynamic Brownian
    bridges or bivariate Gaussian bridges
  * `event_ud_level()` returns the isopleth level of each event in a UD
  * `hr_tt_ud_overlap(method = "earth_mover_sinkhorn")` approximates the
    Earth Mover's Distance
* new `group_by_meta()` groups the events by variables of the metadata,
  including `sfc` columns, which it moves to the events (#92)
* new `colname_track_id()` and `colname_time()` return the names of the track
  id and time columns (#92)
* `geom_event_point()` and `geom_event_path()` can use the columns of the
  metadata in `aes()` and in facets; the new `meta_columns` argument restricts
  which are added (#92)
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
* `tt_read_data()` warns when tracks in the events are not in `meta` (they
  get `NA` in the columns of the metadata)
* `tt_read_data()` gives examples of the date-times that it cannot read when
  no format is detected, and why (e.g. no format, a mix of formats, or an
  impossible date, time or offset)
* `tt_read_data()` warns about local times that do not exist in `time_zone`
  (skipped when the clocks go forward), a sign that `time_zone` is wrong
* `tt_read_data()` reads local times that happen twice in `time_zone` (when
  the clocks go back) as the first of the two, with a warning; their offset
  depended on the platform and on the date-time before
* `tt_split_trips()` gains a `boundary_events` argument, to include in each
  trip the first location back within `buffer_trip` (`"return"`, as
  `track2KBA::tripSplit()` does), the last location before leaving
  (`"departure"`) or both (`"both"`); the default, `"none"`, keeps the
  previous behaviour
* `ctmm_tt_fit()` takes `uere` as a distance with units (or a UERE object
  from `ctmm::uere.fit()`)
* `lwgeom` is now imported rather than suggested
* `hr_tt_mcp()`, `hr_tt_kde()` and `hr_tt_ud_iso()` are faster (same results)
* `tt_read_data()` reads date-times faster when it detects their format (same
  results; e.g. 1.1 rather than 5.0 seconds for a million date-times in UTC)
* `to_move()` is re-exported from `move2`, and the reference lists the
  functions that convert tibbles of tracks to and from other classes under
  "Class conversions" (#90)
* new `event_flag_duplicates()` and `tt_remove_duplicates()` flag and remove
  events with duplicated time stamps, with the criteria of
  `move2::mt_unique()` but much faster, keeping events with a location in
  preference to those without; the article on reading and cleaning data uses
  them instead of `move2::mt_filter_unique()`

## Bug fixes

* `event_azimuth()`: fix the units, which are now degrees by default, as
  documented
* `hr_tt_mcp()`: give a clear error for infinite coordinates
* fix isopleths that could not be drawn (e.g. a 50% isopleth when one cell
  holds most of the UD) being dropped silently; the `hr_tt_*()` functions now
  return them with an empty geometry and an `NA` area, with a warning (#82)
* `hr_tt_ud_iso()`: fix levels such as `1/3` being returned rounded
* `hr_tt_kde()`, `hr_tt_ud_iso()` and `hr_tt_ud_overlap(cond_level = )`: fix
  cells with exactly the same UD value being split between the inside and
  the outside of an isopleth, which made the isopleths of symmetric UDs
  asymmetric
* `tt_split_trips()`: fix the last trip being classified as incomplete when
  the track ends back within `buffer_trip` but outside a smaller
  `buffer_complete`
* `event_flag_mcconnell()` and `event_flag_outliers()` now flag events without
  a location, so `tt_clean_mcconnell()` and `tt_clean_outliers()` remove them
  or interpolate their location (#81)
* `event_flag_mcconnell()` and `tt_clean_mcconnell()`: fix
  `check_first_last = TRUE` flagging good locations, sometimes most of a
  track, next to an outlier among the first or last three locations; the
  first two and last two locations are now checked with the other
  locations, so only the outlier is flagged (#90)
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

* the main vignette and the article "Reading and cleaning data" use a
  simulated shag dataset (`shag_tracks.csv`), which replaces the real shag data
* new article "Reading and cleaning data": reading tracking data (including
  date-times in different formats) and cleaning them step by step
* new article "Benchmark of common track operations": tidytracks against
  move2, amt, trip and track2KBA for step distances, the McConnell filter and
  trip splitting
* new article "Benchmark of home range estimators": the MCP, KDE and LoCoH of
  tidytracks against amt and adehabitatHR

## Attribution and licences

* code taken from GPL-3-only packages (`trip::trackDistance()`,
  `amt::hr_mcp()`), which conflicted with the package licence, GPL (>= 3), and
  the convex hulls of `hr_tt_locoh()`, adapted from Wikibooks (CC BY-SA), are
  replaced by new code with the same results (`hr_tt_locoh()` uses much less
  memory)
* the copyright notices of gganimate, PNPOLY and GEOS/JTS are kept in the new
  `inst/COPYRIGHTS`, and the authors of gganimate and move2 are credited in
  `DESCRIPTION`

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

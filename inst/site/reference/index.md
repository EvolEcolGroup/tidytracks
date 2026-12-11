# Package index

## Tibble of tracks

Functions for loading, saving and displaying tibbles of tracks.

- [`tt_read_data()`](tt_read_data.md) :

  Read tracking data into a `move2` object

- [`datetime_formats`](datetime_formats.md) : How tt_read_data() reads
  dates and times

- [`tt_write_data()`](tt_write_data.md) : Write a tibble of tracks to
  CSV files

- [`show_meta()`](show_meta.md) [`` `show_meta<-`() ``](show_meta.md) :

  Show or set the track metadata of a `move2` object

- [`colname_track_id()`](colname_track_id.md) : Return the name of the
  track id column

- [`colname_time()`](colname_time.md) : Return the name of the time
  column

- [`as_meta_column()`](as_meta_column.md) : Move one (or more)
  variable(s) from the event data to the metadata as a new column(s).

- [`as_event_column()`](as_event_column.md) : Move one (or more)
  variable(s) from the metadata to the event data as a new column(s).

- [`filter_by_meta()`](filter_by_meta.md) : Filter the tracks based on
  variables from the metadata

- [`group_by_meta()`](group_by_meta.md) : Group the events by variables
  from the metadata

- [`tidytracks-grouping`](tidytracks-grouping.md) : Grouping tracks, and
  the order of the results

- [`mt_as_move2(`*`<trip>`*`)`](mt_as_move2.trip.md) :

  Convert
  [trip](https://trackage.github.io/trip/reference/trip-package.html)
  objects to `move2` objects

- [`mt_as_telemetry()`](mt_as_telemetry.md) :

  Convert a `move2` object to a list of
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html) telemetry
  objects

- [`sf_point_col()`](sf_point_col.md) : Create a simple feature POINT
  geometry column

- [`tidytracks_printing()`](tidytracks_printing.md) : Enable or disable
  custom tidytracks printing

## Class conversions

Convert tibbles of tracks (`move2` objects) to and from the classes of
other packages for tracking data: data frames, `sf`, `ctmm`, `amt`,
`move` and `trip`.
[`mt_as_move2()`](https://bartk.gitlab.io/move2/reference/mt_as_move2.html)
and [`to_move()`](https://bartk.gitlab.io/move2/reference/to_move.html)
come from `move2`, and are re-exported by `tidytracks`.

- [`mt_as_move2()`](https://bartk.gitlab.io/move2/reference/mt_as_move2.html)
  : Create a new move2 object (from move2)

- [`mt_as_move2(`*`<trip>`*`)`](mt_as_move2.trip.md) :

  Convert
  [trip](https://trackage.github.io/trip/reference/trip-package.html)
  objects to `move2` objects

- [`to_move()`](https://bartk.gitlab.io/move2/reference/to_move.html) :
  Convert a move2 object to a move object (from move2)

- [`mt_as_telemetry()`](mt_as_telemetry.md) :

  Convert a `move2` object to a list of
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html) telemetry
  objects

- [`as.data.frame(`*`<move2>`*`)`](as_data_frame_move2.md) :

  Convert a `move2` object to a data frame

## Event functions

Functions operating on events (return an object of length \# of events).
Functions marked “wraps move2utils” call the methods of
[move2utils](https://move2universe.github.io/move2utils/) (a suggested
package).

- [`event_azimuth()`](event_azimuth.md) : Measure the azimuth between
  two events

- [`event_distance()`](event_distance.md) : Measure the distance between
  pairs of consecutive events within each track

- [`event_flag_corridor()`](event_flag_corridor.md) :

  Flag the steps that are part of movement corridors (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`event_flag_duplicates()`](event_flag_duplicates.md) : Flag
  duplicated events

- [`event_flag_mcconnell()`](event_flag_mcconnell.md) : Clean data based
  on speed

- [`event_flag_outliers()`](event_flag_outliers.md) :

  Flag outliers (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`event_flag_thin_distance()`](event_flag_thin_distance.md) :

  Flag events to keep when thinning tracks by distance (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`event_flag_thin_time()`](event_flag_thin_time.md) :

  Flag events to keep when thinning tracks to a time interval (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`event_interval()`](event_interval.md) : Measure the time interval
  between pairs of consecutive events within each track

- [`event_speed()`](event_speed.md) : Return the speed of each segment
  between events

- [`event_time()`](event_time.md) : Return the time of each event

- [`event_track_id()`](event_track_id.md) : Return the track id of each
  event

- [`event_ud_level()`](event_ud_level.md) :

  Find the isopleth level of each event in a UD (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

## Track functions

Functions operating on tracks (return an object of length \# of tracks).
Functions marked “wraps move2utils” call the methods of
[move2utils](https://move2universe.github.io/move2utils/) (a suggested
package).

- [`track_duration()`](track_duration.md) : Compute the total duration
  of each track

- [`track_lines()`](track_lines.md) : Return a trajectory line for each
  track

- [`track_suggest_max_speed()`](track_suggest_max_speed.md) :

  Suggest a maximum speed for each track (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`track_summary_health()`](track_summary_health.md) : Create a summary
  of the quality of each track

- [`track_summary_stats()`](track_summary_stats.md) : Compute summary
  statistics for each track

- [`track_tot_distance()`](track_tot_distance.md) : Compute the total
  distance of each track

## Tibble functions

Functions operating on the full tibble (return a full tibble of tracks).
Functions marked “wraps move2utils” call the methods of
[move2utils](https://move2universe.github.io/move2utils/) (a suggested
package).

- [`tt_split_trips()`](tt_split_trips.md) : Split tracks into trips for
  central place foragers

- [`tt_regular_time()`](tt_regular_time.md) :

  Resample a `move2` track to regular time intervals by geometric
  interpolation

- [`tt_order_time()`](tt_order_time.md) :

  Order a `move2` object by time within each track_id

- [`tt_remove_duplicates()`](tt_remove_duplicates.md) : Remove
  duplicated events

- [`tt_clean_mcconnell()`](tt_clean_mcconnell.md) :

  Clean a `move2` object using McConnell's algorithm

- [`tt_clean_outliers()`](tt_clean_outliers.md) :

  Clean a `move2` object of outliers (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`tt_thin_time()`](tt_thin_time.md) :

  Thin tracks to a time interval (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`tt_thin_distance()`](tt_thin_distance.md) :

  Thin tracks by distance travelled (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`tt_drop_units()`](tt_drop_units.md) : Drop units from a tibble of
  tracks

## Plotting

Functions to visualise movement.

- [`geom_event_path()`](geom_event_path.md) :

  A `ggplot2` geometry to plot event steps as paths

- [`geom_event_point()`](geom_event_point.md) :

  A `ggplot2` geometry to plot events as points

- [`geom_track_path()`](geom_track_path.md) :

  A `ggplot2` geometry to plot tracks as paths

- [`animate_map()`](animate_map.md) :

  Animate a user-built map of tracks with
  [gganimate](https://gganimate.com/reference/gganimate-package.html)

- [`autoplot(`*`<hr_tt_ud_tbl>`*`)`](autoplot.hr_tt_ud_tbl.md) :
  Autoplot a tibble of utilisation distributions

## Home range

Estimate home range and habitat use from movement data. Functions marked
“wraps” call the methods of
[ctmm](https://github.com/ctmm-initiative/ctmm) or
[move2utils](https://move2universe.github.io/move2utils/) (suggested
packages); the others are implemented in tidytracks.

- [`hr_tt_akde()`](hr_tt_akde.md) :

  Quantify the home range using autocorrelated KDE (wraps
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html))

- [`hr_tt_akde_pop()`](hr_tt_akde_pop.md) :

  Combine AKDE home ranges into population home ranges (wraps
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html))

- [`hr_tt_dbbmm()`](hr_tt_dbbmm.md) [`hr_tt_dbgb()`](hr_tt_dbbmm.md) :

  Quantify the home range using dynamic Brownian bridges (wraps
  [move2utils](https://move2universe.github.io/move2utils/reference/move2utils-package.html))

- [`hr_tt_kde()`](hr_tt_kde.md) : Quantify the home range using kernel
  density estimation

- [`hr_tt_locoh()`](hr_tt_locoh.md) : Quantify the home range using
  local convex hulls (LoCoH)

- [`hr_tt_mcp()`](hr_tt_mcp.md) : Quantify the home range using minimum
  convex polygon (MCP)

- [`hr_tt_ud_iso()`](hr_tt_ud_iso.md) : Create isopleths from
  utilisation distributions

- [`hr_tt_ud_overlap()`](hr_tt_ud_overlap.md) : Compute overlap for
  utilisation distributions

- [`hr_tt_ud_saveRDS()`](hr_tt_ud_saveRDS.md) : Save utilisation
  distributions as an RDS file

- [`hr_tt_ud_sum()`](hr_tt_ud_sum.md) : Compute the normalised sum of
  multiple UDs

- [`hr_tt_ud_unwrap()`](hr_tt_ud_unwrap.md) : Unwrap utilisation
  distributions after loading

- [`hr_tt_ud_wrap()`](hr_tt_ud_wrap.md) : Wrap utilisation distributions
  for storage

## Continuous-time movement models

Fit continuous-time movement models to tracks with
[ctmm](https://github.com/ctmm-initiative/ctmm) (a suggested package).

- [`ctmm_tt_fit()`](ctmm_tt_fit.md) :

  Fit continuous-time movement models to each track (wraps
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html))

- [`ctmm_tt_summary()`](ctmm_tt_summary.md) :

  Summarise the parameters of the fitted movement models (wraps
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html))

- [`mt_as_telemetry()`](mt_as_telemetry.md) :

  Convert a `move2` object to a list of
  [ctmm](https://rdrr.io/pkg/ctmm/man/ctmm-package.html) telemetry
  objects

## List of PackedRasters

Process lists of rasters (used to represent UDs for home ranges).

- [`PackedSpatRaster_list()`](PackedSpatRaster_list.md) :

  Create a `PackedSpatRaster_list`

- [`as.list(`*`<PackedSpatRaster_list>`*`)`](as.list.PackedSpatRaster_list.md)
  :

  Unpack all rasters into a plain list of live `SpatRasters`

- [`as_PackedSpatRaster_list()`](as_PackedSpatRaster_list.md) :

  Coerce a plain list of `SpatRasters` to `PackedSpatRaster_list`

- [`c(`*`<PackedSpatRaster_list>`*`)`](c.PackedSpatRaster_list.md) :

  Combine `PackedSpatRaster_list` objects

- [`` `$`( ``*`<PackedSpatRaster_list>`*`)`](cash-.PackedSpatRaster_list.md)
  :

  Returns `SpatRaster` by name from `PackedSpatRaster_list`

- [`` `$<-`( ``*`<PackedSpatRaster_list>`*`)`](cash-set-.PackedSpatRaster_list.md)
  :

  Add `SpatRaster` by name to `PackedSpatRaster_list`

- [`print(`*`<PackedSpatRaster_list>`*`)`](print.PackedSpatRaster_list.md)
  :

  Print a summary of the `PackedSpatRaster_list`

- [`` `[`( ``*`<PackedSpatRaster_list>`*`)`](sub-.PackedSpatRaster_list.md)
  :

  Subset a `PackedSpatRaster_list` by position or name

- [`` `[[`( ``*`<PackedSpatRaster_list>`*`)`](sub-sub-.PackedSpatRaster_list.md)
  :

  Returns `SpatRaster` by position or name from `PackedSpatRaster_list`

- [`` `[[<-`( ``*`<PackedSpatRaster_list>`*`)`](sub-subset-.PackedSpatRaster_list.md)
  :

  Add `SpatRaster` by position or name to `PackedSpatRaster_list`

- [`` `[<-`( ``*`<PackedSpatRaster_list>`*`)`](subset-.PackedSpatRaster_list.md)
  :

  Add `SpatRaster` objects by position or name to
  `PackedSpatRaster_list`

## Helper functions

Helper functions to manipulate and convert data.

- [`dist_category()`](dist_category.md) : Create a categorical distance
  matrix
- [`same_category()`](same_category.md) : Create a categorical
  similarity matrix

## Example datasets

Example datasets for testing and demonstration.

- [`example_tt`](example_tt.md) :

  A simple example `move2` object

## Local documentation

Browse the offline package website bundled with tidytracks.

- [`tt_browse_site()`](tt_browse_site.md) : Browse the local bundled
  package website
- [`tt_stop_site()`](tt_stop_site.md) : Stop local bundled package
  website servers

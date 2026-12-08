# Changelog

## tidytracks (development version)

### New features

- New interface to the package `ctmm`, to fit continuous-time movement
  models to tibbles of tracks (see the new article “Movement models with
  ctmm”). This includes the new functions:
  [`mt_as_telemetry()`](https://evolecolgroup.github.io/tidytracks/dev/reference/mt_as_telemetry.md),
  [`ctmm_tt_fit()`](https://evolecolgroup.github.io/tidytracks/dev/reference/ctmm_tt_fit.md),
  [`ctmm_tt_summary()`](https://evolecolgroup.github.io/tidytracks/dev/reference/ctmm_tt_summary.md),
  [`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md),
  and
  [`hr_tt_akde_pop()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde_pop.md)
- [`hr_tt_ud_sum()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_sum.md)
  now works with tables of UDs from methods other than
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
  such as
  [`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md)
  and
  [`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
  (it previously required the column `h`), and keeps the parameters of
  the method (e.g. `window_size` and `margin`).
- [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md),
  a fast implementation to estimate home ranges with local convex hulls
  (LoCoH).
- [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  gains a `method` argument. Its new default, `"binned"`, bins the
  locations onto the grid and then smooths them with the kernel, which
  is much faster for many locations (see the article “Benchmark of home
  range estimators”).
- new
  [`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)
  groups the events by variables of the metadata, including `sfc`
  columns, which it moves to the events
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- new
  [`colname_track_id()`](https://evolecolgroup.github.io/tidytracks/dev/reference/colname_track_id.md)
  and
  [`colname_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/colname_time.md)
  return the names of the track id and time columns
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- [`geom_event_point()`](https://evolecolgroup.github.io/tidytracks/dev/reference/geom_event_point.md)
  and
  [`geom_event_path()`](https://evolecolgroup.github.io/tidytracks/dev/reference/geom_event_path.md)
  can use the columns of the metadata in
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html) and to
  facet the plot (e.g. `aes(color = sex)`); their new `meta_columns`
  argument restricts which columns are added
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  moves the original track id column to the metadata (group the trips by
  it with
  [`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)),
  so that the only column in both the events and the metadata is the
  track id
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- [`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
  no longer leaves a column of the metadata in the events (when the
  values are the same) or in both tables (when they differ, the version
  in the metadata is renamed with a `.meta` suffix)
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- [`as_event_column()`](https://evolecolgroup.github.io/tidytracks/dev/reference/as_event_column.md)
  and
  [`as_meta_column()`](https://evolecolgroup.github.io/tidytracks/dev/reference/as_meta_column.md)
  no longer duplicate a column that is already in both the events and
  the metadata
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- `show_meta<-` removes from the events a column of the new metadata
  with the same values, and renames the metadata version `.meta` (with a
  warning) when the values differ
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- `.keep = TRUE` in
  [`as_event_column()`](https://evolecolgroup.github.io/tidytracks/dev/reference/as_event_column.md)
  and
  [`as_meta_column()`](https://evolecolgroup.github.io/tidytracks/dev/reference/as_meta_column.md)
  is deprecated, as it leaves the columns in both the events and the
  metadata
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- the `hr_tt_*()` functions return the grouping variables with their own
  types (e.g. factors, or `sfc` columns of locations), one column each,
  rather than as text in a single `group_id` column;
  [`hr_tt_ud_overlap()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_overlap.md),
  [`event_ud_level()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_ud_level.md)
  and
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  identify the UDs by all of them
  ([\#92](https://github.com/EvolEcolGroup/tidytracks/issues/92))
- New
  [`track_tot_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_tot_distance.md)
  to compute the total distance travelled along each track, with a
  `units` argument to choose the output units.
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  gains a `boundary_events` argument, to include in each trip its first
  location back within `buffer_trip` (`"return"`, as the trips of
  `tripSplit()` in the `track2KBA` package do), its last location within
  `buffer_trip` before leaving (`"departure"`), or both (`"both"`). The
  default, `"none"`, keeps the previous behaviour.
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  classification of complete trips is updated to be more consistent in
  its use of `buffer_complete`: the first trip of a track is classified
  as incomplete if the track starts beyond `buffer_complete` (before,
  beyond `buffer_trip`), as it does for the last trip at the end of the
  track. This only changes the results when `buffer_complete` is larger
  than `buffer_trip`.
- `tt_split_trips` documentation is updated with more details.
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  arguments are renamed to better describe what they do:
  `buffer_outbound` is now `buffer_trip` (the distance from the centre
  that delimits trips, both when the animal leaves and when it returns),
  and `buffer_inbound` is now `buffer_complete` (the distance within
  which a track can start or end during a trip and that trip still be
  complete). The old names still work for backwards compatibility, but
  they issue a warning and will be removed in a future release. Giving
  both the old and the new name for the same buffer is an error.
- tidytracks can now use the methods of `move2utils`, a suggested
  package installed from GitHub with
  `remotes::install_github("move2universe/move2utils")`, through
  wrappers that follow the tidytracks conventions: physical quantities
  are given as `units` objects, and events without a location are
  allowed. Projected coordinates must be in metres, as `move2utils`
  assumes.
  - [`track_suggest_max_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_suggest_max_speed.md)
    suggests a maximum speed for each track from a break in the
    distribution of the speeds of its steps.
  - [`event_flag_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_outliers.md)
    and
    [`tt_clean_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_outliers.md)
    detect outliers with the methods of `move2utils` (its combined
    `mt_clean_track()` by default, or its speed cap, detour, Brownian
    bridge or probability methods), most of which choose their
    thresholds from the data.
    [`tt_clean_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_outliers.md)
    removes the outliers, or sets or interpolates their location, as
    [`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
    does.
  - [`event_flag_thin_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_thin_time.md)
    and
    [`tt_thin_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_thin_time.md)
    thin tracks to a time interval (within a tolerance), keeping as many
    of the original events as possible.
  - [`event_flag_thin_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_thin_distance.md)
    and
    [`tt_thin_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_thin_distance.md)
    thin tracks by the distance travelled along them.
  - [`event_flag_corridor()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_corridor.md)
    flags the steps that are part of movement corridors (fast movement
    in a consistent direction).
  - [`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
    and
    [`hr_tt_dbgb()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
    estimate the utilisation distribution of each track with a dynamic
    Brownian bridge movement model or a dynamic bivariate Gaussian
    bridge, returning an `hr_tt_ud_tbl` that works with the other
    `hr_tt_ud_*()` functions. They require data in a projected
    coordinate reference system in metres. By default, the grid is
    chosen from the extent and width of the bridges (and differs from
    the grid of
    [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md));
    a given grid is checked to contain all the bridges.
  - [`event_ud_level()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_ud_level.md)
    returns the isopleth level of each event in a utilisation
    distribution (e.g. in the UD of its own track).
  - `hr_tt_ud_overlap(method = "earth_mover_sinkhorn")` computes a fast
    approximation of the Earth Mover’s Distance.
  - [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
    [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md),
    [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md),
    [`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md),
    [`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
    and
    [`hr_tt_dbgb()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md):
    Ungrouped data return the tracks in the order of the metadata.
    Per-group values (h, bbox, res, n) are matched in that same order.
    Before, they were matched in the order of the sorted track ids.
    Grouped data return the groups in the order of their keys.
  - [`event_azimuth()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_azimuth.md)
    returns degrees by default, as documented.
  - [`track_summary_health()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_health.md):
    It returns the sampling interval and the duration as units, in
    seconds, and it does not count events without a location.
  - [`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md)
    gives an error for events not ordered by time, pointing to
    [`tt_order_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_order_time.md).
  - `sf` metadata: It is stored as a plain table, with its geometry kept
    as an sfc column. A metadata column called like the geometry of the
    events is renamed, e.g. to geometry.meta.
  - Some invalid inputs that were silently accepted now give an error,
    e.g. duplicated track ids in the metadata.
- [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  takes `h` and `res`, and
  [`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md)
  takes `res`, as distances with units (e.g. `as_units(50, "m")`),
  converted to the units of the CRS; plain numbers give an error
- [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
  [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md)
  and
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)
  give an error for longitude/latitude data, which they ask to project
  to an equal-area projection (the kernels, hulls and distances were
  computed in degrees)
- the `h` and `res` columns returned by
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
  [`hr_tt_akde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde.md),
  [`hr_tt_akde_pop()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde_pop.md),
  [`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
  and
  [`hr_tt_dbgb()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
  have units
- [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md)
  takes `buffer`, and `n` for types `"r"` and `"a"`, as distances with
  units; `buffer` defaults to `NULL` (no buffer), and the `n` column of
  types `"r"` and `"a"` has units
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  gives an error for buffers without units (they were taken in the units
  of the CRS, or in metres for longitude/latitude)
- [`ctmm_tt_fit()`](https://evolecolgroup.github.io/tidytracks/dev/reference/ctmm_tt_fit.md)
  takes `uere` as a distance with units (or a UERE object from
  [`ctmm::uere.fit()`](https://rdrr.io/pkg/ctmm/man/uere.html))
- Speed improvements (same results) for
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md),
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  and
  [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md).
- [`to_move()`](https://bartk.gitlab.io/move2/reference/to_move.html) is
  re-exported from `move2`, and the reference lists the functions that
  convert tibbles of tracks to and from other classes under “Class
  conversions”
  ([\#90](https://github.com/EvolEcolGroup/tidytracks/issues/90))

### Bug fixes

- [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md):
  give a clear error for infinite coordinates
- fix isopleths that could not be drawn (e.g. a 50% isopleth when one
  cell holds most of the UD) being dropped silently; the `hr_tt_*()`
  functions now return them with an empty geometry and an `NA` area,
  with a warning that says why and what to do, and skipped
  [`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
  tracks get such rows with `levels`
  ([\#82](https://github.com/EvolEcolGroup/tidytracks/issues/82))
- [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md):
  fix levels such as `1/3` being returned rounded
- `lwgeom` is now imported rather than suggested.
  [`event_azimuth()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_azimuth.md)
  always needs it (through
  [`move2::mt_azimuth()`](https://bartk.gitlab.io/move2/reference/mt_azimuth.html)),
  and
  [`event_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_distance.md),
  [`track_tot_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_tot_distance.md),
  [`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md)
  and
  [`track_summary_stats()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_stats.md)
  need it for coordinates in longitude and latitude when s2 is switched
  off (through
  [`sf::st_distance()`](https://r-spatial.github.io/sf/reference/geos_measures.html));
  without it they failed with “there is no package called ‘lwgeom’”.
- When `buffer_complete` is smaller than `buffer_trip` (very unlikely):
  [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  no longer classifies the last trip of a track as incomplete when the
  track ends after the animal is back within `buffer_trip` but still
  outside `buffer_complete` (which can only happen when
  `buffer_complete` is smaller than `buffer_trip`). A trip is now only
  incomplete if the track starts or ends during it.
- Cells with exactly the same UD value (as in symmetric UDs, e.g. of a
  single location at the centre of a cell) are now either all within an
  isopleth or all outside it, in
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md),
  [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)
  and the `cond_level` of
  [`hr_tt_ud_overlap()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_overlap.md):
  they share the mean of the cumulative UDs they would have in any
  order. They were split between the inside and the outside of the
  isopleth in the order of the cells of the grid, which made the
  isopleths of a symmetric UD asymmetric. The UDs of real tracks, whose
  cells hardly ever have the same value, are not affected.
- [`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
  and
  [`event_flag_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_outliers.md)
  now flag events without a location, so
  [`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
  and
  [`tt_clean_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_outliers.md)
  remove them or interpolate their location
  ([\#81](https://github.com/EvolEcolGroup/tidytracks/issues/81))
- [`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
  and
  [`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md):
  fix `check_first_last = TRUE` flagging good locations, sometimes most
  of a track, next to an outlier among the first or last three
  locations; the first two and last two locations are now checked with
  the other locations, so only the outlier is flagged
  ([\#90](https://github.com/EvolEcolGroup/tidytracks/issues/90))

### Documentation

- The main vignette and the article “Reading and cleaning data” now use
  a simulated shag dataset (`shags_sim.csv`), which replaces the real
  shag data.
- New article, “Benchmark of common track operations”, which compares
  the time taken by tidytracks, move2, amt, trip and track2KBA to
  compute step distances, run the McConnell speed filter and split
  tracks into trips, on up to 30 million simulated locations, and checks
  that they give the same results.
- New article, “Benchmark of home range estimators”, which compares the
  time taken by the MCP, KDE and LoCoH estimators of tidytracks, amt and
  adehabitatHR on tracks simulated with amt (and copies of them), and
  checks that they give the same home ranges.
- The new article “Reading and cleaning data”, on the package website,
  shows how to read tracking data (including date-times in different
  formats), and how to clean them step by step: removing locations at
  null island, duplicated records and outliers, interpolating missing
  locations, and resampling tracks to a regular interval.

### Attribution and licences

- the internal distance helper is rewritten: its argument checks were
  taken from
  [`trip::trackDistance()`](https://trackage.github.io/trip/reference/trackDistance.html)
  (GPL-3 only), which conflicted with the package licence, GPL (\>= 3)
- the MCPs of
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)
  are computed by new code (the previous code was taken from
  [`amt::hr_mcp()`](https://rdrr.io/pkg/amt/man/hrest.html), GPL-3
  only), 15% faster on many tracks and with the same results; its
  documentation now describes the rule for the levels, with a reference
- the code adapted from
  [`gganimate::shadow_wake()`](https://gganimate.com/reference/shadow_wake.html)
  (MIT licence) for the animations now keeps the copyright and
  permission notice of gganimate (in the new file `inst/COPYRIGHTS`),
  and its author is credited in `DESCRIPTION`
- the point-in-polygon test used by
  [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md)
  (W. R. Franklin’s PNPOLY) now keeps its copyright notice and licence
- the intersection of two segments in
  [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md),
  adapted from GEOS (and JTS), now gives their copyright notices and
  licences
- the authors of `move2`, from which
  [`filter_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/filter_by_meta.md)
  and the tidytracks printing of `move2` objects are adapted, are
  credited in `DESCRIPTION`
- the convex hulls of
  [`hr_tt_locoh()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md)
  are computed by new code (the previous code was adapted from
  Wikibooks, under CC BY-SA), which also uses much less memory, e.g. 0.8
  GB instead of 7.1 GB for a radius LoCoH of 100,000 locations, with the
  same results

## tidytracks 0.2.1

### Bug fixes

- `hr_tt_kde(h = "h_ref_indiv")` no longer assigns the bandwidths to the
  wrong groups when the tracks are not stored in the order of the
  groups.
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
  no longer uses the centre of another track, or mislabels events, when
  the events are not in the same track order as the metadata, are
  interleaved, or are not ordered by time.
- [`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
  and
  [`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
  no longer run forever when a track contains a duplicated record or an
  event without a location.
- [`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
  reads dates with 2-digit years correctly (e.g. `15/01/24` was read as
  24 January of year 15), and joins metadata with numeric track ids.
- `hr_tt_ud_overlap(method = "udoi")` computes the UDOI of Fieberg &
  Kochanny (2005), as `adehabitatHR` does; the previous values depended
  on the resolution of the grid.
- [`hr_tt_ud_overlap()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_overlap.md)
  gives an error, instead of an overlap of 0, when the isopleth used
  with `cond_level` (or for the UDOI) contains no cells of the grid,
  i.e. when a single cell holds more than that proportion of a UD.
- [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)
  keeps holes in isopleths instead of filling them in.
- [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  and
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)
  give an informative error for a grouping with groups without events
  (e.g. from grouping by a factor with unused levels with
  `.drop = FALSE`), showing how to remove them;
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  failed with “subscript out of bounds”, and
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)
  ignored them.
- [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  returns isopleths (when `levels` is set) of class `hr_tt_poly_tbl`, as
  [`hr_tt_ud_iso()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_iso.md)
  does.
- [`track_duration()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_duration.md)
  and
  [`track_summary_health()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_health.md)
  return the tracks in the order of the metadata.
- Functions work with geometry columns that are not called `geometry`.
- [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md),
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  and
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)
  handle events without a location, and
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
  and
  [`hr_tt_mcp()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_mcp.md)
  handle groups with few locations.
- [`tt_regular_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_regular_time.md)
  places interpolated points of projected tracks correctly, keeps the
  type of track ids and non-syntactic column names, and gives
  non-numeric columns the value of the observation at the last time.
- [`tt_write_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_write_data.md)
  writes times in UTC, with fractional seconds, so that they are not
  shifted when read back with
  [`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md).
- [`event_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_distance.md),
  [`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md)
  and
  [`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
  give an informative error for objects without a CRS.

## tidytracks 0.2.0

- Rename functions to `hr_tt_` prefix to avoid name clashes with other
  packages. (NOTE the old names are still available for backwards
  compatibility, but will be deprecated in future releases.)
- Allow group specific grids for
  [`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
- Add earth mover distance to
  [`hr_tt_ud_overlap()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_overlap.md)
- Ensure that all `track_*` functions return values in the same order as
  in the metadata.

## tidytracks 0.1.0

- Optimisation for `hr_tt_` functions and UD raster storage in tibbles
  to improve speed of
  [`hr_tt_ud_overlap()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_overlap.md)
- Minor bug fixes and documentation updates.
- Implement
  [`hr_tt_ud_sum()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_sum.md)
  to sum multiple UDs.

## tidytracks 0.0.1

- Initial public release.

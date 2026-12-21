# Animation options: current points, labels, layers that change

Three ways to animate maps that Lizzie asked for (19 Dec 2026), added to
`animate_map()` on the branch `animation_options` (from `render_animation`,
PR #135), and revised after Lizzie read the first version (same day):

- points at the heads of their trails (`points = "current"`);
- labels from a column (`time_label`) or from a function (`label_format`);
- layers that change under the tracks over time (e.g. monthly sea ice),
  with `geom_spatraster_time()` for rasters;
- warnings when track timestamps are not regular or when fewer than 75% of
  overlapping timestamps are shared between individuals (21 Dec, Lizzie's
  follow-up suggestion).

The code is in:
- `R/animate_map.R`: `paths_to_heads()`, `time_label_steps()`,
  `frame_label_function()`, `split_timed_layers()`,
  `check_animation_timestamps()`, and
  `TransitionTimeTracks$setup_params2()` and `$get_frame_data()`;
- `R/geom_event_path.R`: the attributes of the final events;
- `R/geom_event_point.R`: the `tidytracks_track_col` attribute;
- `R/geom_spatraster_time.R`.

The speed work it builds on is in `animation_speed.md`.

## What users write

```r
# 1. each animal a big coloured point, leaving a full thin grey trail
map <- ggplot() +
  geom_event_path(data = tracks, colour = "grey60", linewidth = 0.3) +
  geom_event_point(data = tracks, aes(colour = bird_id), size = 4)
animate_map(map, points = "current", wake_length = 1)

# 2. labels: a column with one label per time...
tracks <- dplyr::mutate(tracks,
  day_no = floor(as.numeric(date_time - start, units = "days")) + 1,
  day_label = paste("Day", day_no))
animate_map(map, time_label = day_label)
# ...or a function of the time of the frame
label_by_day <- function(t) {
  paste("Day", floor(as.numeric(t - start, units = "days")) + 1)
}
animate_map(map, label_format = label_by_day)

# 3. layers that change over time: a column named as the tracks' time
# column, or a raster with terra::time(); dated at the middle of each period
map <- ggplot() +
  geom_sf(data = ice, fill = "white") +            # column date_time
  geom_spatraster_time(data = ice_concentration) + # one layer per month
  geom_event_path(data = tracks, aes(colour = bird_id))
animate_map(map)
```

## Design decisions

| decision | alternatives considered | why | date | decided by |
|---|---|---|---|---|
| Current points: an argument of `animate_map()`, `points = c("wake", "current")` | a new geom that draws both; first `heads = TRUE`; `current_point_only = TRUE` | the user keeps the two layers they know; Lizzie found `heads` unclear, and offered the two names | 2026-12-19 | Andrea (Lizzie's review) |
| With current points, the paths are animated by the time of the event each segment ends at | by their start time | a segment carries the time it starts from, so the trail ran one step ahead of the points | 2026-12-19 | Claude |
| The end times come from the attributes of the layer data (`tidytracks_track_col`, `tidytracks_final_events`) | a new column `tidytracks_time_end` | a column changed the columns of the layer (tests of `meta_columns`) and only served the move2 time column | 2026-12-19 | Claude |
| The animation always steps over the move2 time; a column only labels the frames (`time_label`) | first `time`, which animated along another column (aligning the animals on their own start); both | Lizzie: the time animated over is always the events' time, and the argument's name must say the column is only for the label; aligning is dropped | 2026-12-19 | Andrea (Lizzie's review) |
| `time_label` needs one value per time, else an error | take the first value | a per-animal label ("since fledging") has no single value per frame: say so | 2026-12-19 | Claude |
| Each label time goes on the frame gganimate puts its rows on (the rounding of `get_times()`) | the latest time at or before the frame time | the frame times are evenly spaced and floating point: a label could lag its rows | 2026-12-19 | Claude |
| A function as `label_format` too, taught in the article (a named function, tried first) | an inline function | Lizzie: inline functions are new syntax to many users | 2026-12-19 | Andrea, Lizzie |
| `label_format = NULL` by default: `"%Y-%m-%d %H:%M:%S"` for date-times, `"%Y-%m-%d"` for dates, the values as they are for `time_label` | keep the date-time string | one default per kind of label | 2026-12-19 | Claude |
| The label is a frame variable, `frame_label`, computed in `setup_params2()`, with the time zone of the tracks put back | a glue string with `format()` in the title | works for functions and columns, and gganimate drops the time zone of `frame_time` | 2026-12-19 | Claude |
| Layers that change: any layer other than the tracks with the animation's time column, plus `geom_spatraster_time()` | only a raster helper | sf polygons of sea ice (one row per month) are as common as rasters; Lizzie agreed, and asked to compare with moveVis | 2026-12-19 | Andrea |
| Each time of such a layer becomes a static copy of the layer, shown in its window | animate the layer with gganimate (tweened, in the wake); one dynamic layer | static copies are drawn once (the grob cache), are not tweened, and stay out of the wake | 2026-12-19 | Claude (plan) |
| Each frame shows the time closest to it (windows between midpoints), as moveVis | first the latest time at or before the frame; an argument for both | as moveVis; no blank frames before the first time; layers are dated at the middle of their period | 2026-12-19 | Andrea (Lizzie's review) |
| No fading between rasters | moveVis's `fade_raster` | a new raster on every frame: no cache, much slower | 2026-12-19 | Claude (open question) |
| Dates of a changing layer are midnight in the tracks' time zone | UTC | days start where the tracks are | 2026-12-19 | Claude |
| Regularity check allows integer multiples of the median step | strict equality of all steps | tracks from `tt_regular_time(..., max_time_lag = ...)` or with dropped empty fixes stay on the regular grid and should not warn | 2026-12-21 | Claude |
| Shared-timestamp check measures overlap among concurrent timestamps only, threshold 75% | fraction of all timestamps; 50% threshold | partially overlapping tracks (e.g. buffalo after `snap_times = TRUE`) share only ~22% of all timestamps but 100% of overlapping ones; 75% catches one unaligned track among ten (50%) while passing aligned tracks with gaps (e.g. wanderer with `max_time_lag = 24h`, 95%) | 2026-12-21 | Claude |
| Single combined warning when both checks fail | two separate `warning()` calls | raw multi-track datasets trigger both; one message pointing to `tt_regular_time(..., snap_times = TRUE)` is clearer and cleaner to test | 2026-12-21 | Claude |

## moveVis, for comparison

`moveVis::frames_spatial(m, r, r_type, fade_raster = FALSE, crop_raster =
TRUE, ...)` (version on GitHub, 19 Dec 2026) takes the rasters as a
`SpatRasterDataset` with `terra::time()` (POSIXct). Each frame gets the
raster closest in time (`which.min(abs(difftime(...)))`, internal
`.rFrames()`), or, with `fade_raster = TRUE`, a raster interpolated for
each frame (written to disk in batches if asked). Rasters are cropped to
the frame extent first. Every frame is a separate ggplot. We follow its
closest-time rule. Fading and cropping are open questions.

## How it works

**Current points.** `paths_to_heads()` gives each segment of every
`event_path` layer the value of the time column of the next row of its
track; the last segment of a track takes it from the final event that
`geom_event_path()` dropped (`drop_final_point`), kept in the attribute
`tidytracks_final_events`. The layers are copied
(`ggplot2::ggproto(NULL, layer, data = ...)`), so the user's plot is not
changed. The point layers go to the shadow's `exclude_layer`, so they show
only the current frame; the paths keep the wake (`size = FALSE`), and
`wake_length = 1` gives the full trail. A point layer and a path layer of
the same data give no "several layers" warning.

**Labels.**
- `time_label` is captured with `rlang::enquo()`, so a bare name or a
  string both work.
- `time_label_steps()` gathers the (time, value) pairs of the animated
  layers: the rows of the points, and the steps of the paths with the
  final events they drop. It runs before `paths_to_heads()` moves the
  paths to their end times. It checks one value per time, and returns the
  sorted times and their values.
- `setup_params2()` puts each time on the frame
  `round(1 + (nframes - 1) * (t - min) / diff(range))`, as gganimate's
  `get_times()` does for rows. Each frame takes the value of the latest
  time on or before it (`findInterval()`).
- `frame_label_function()` turns `label_format` into a function: a string
  becomes `format()` for times, or `sprintf()` for numbers and text.
  `setup_params2()` applies it to each frame's time or value, after putting
  the time zone back; the title is `"{frame_label}"`.

**Layers that change.** `split_timed_layers()`, called by `animate_map()`
before anything else counts the layers:

- takes each layer whose data is a data frame without the `tidytracks_geom`
  attribute, and whose data has the time column (or the attribute
  `tidytracks_times`, one time per row, set by `geom_spatraster_time()`);
- converts its times to numbers on the scale of `frame_time` (seconds for
  date-times, days for dates; dates become date-times at midnight in the
  tracks' time zone, and the reverse), with an error if numbers meet
  date-times;
- replaces it by one copy per time, with that time's rows and without the
  time column, so that gganimate sees a static layer;
- puts the window `c(from, to)` in the attribute `tidytracks_window` of the
  copy's data: from the midpoint with the previous time to the midpoint
  with the next, `-Inf` for the first and `Inf` for the last.

`animate_map()` passes the windows, by layer, to `transition_time_tracks()`.
`TransitionTimeTracks$get_frame_data()` calls gganimate's, then empties the
data of each copy (`d[0, ]`) on the frames whose `frame_time` is outside
its window (`from <= t < to`, with a small tolerance), and in the shadow's
calls (several frames at once: the copies have no wake). ggplot2 draws
empty data as a `zeroGrob`, and the grob cache of each copy keeps its full
drawing, so each time is drawn once per animation.

`geom_spatraster_time()` calls `tidyterra::geom_spatraster()` on the whole
raster, which gives one layer with a row per raster layer (a list column
of single-layer `SpatRaster`s) and one empty layer that sets the CRS, and
tags the first with `tidytracks_times`. As a single layer before the
split, its colour scale is trained over all the times.

**Timestamp warnings.** `check_animation_timestamps()`, called by
`animate_map()` right after detecting the track layer:

- reconstructs all located events of the detected layer (combining `data`
  with `tidytracks_final_events` for path layers, so the last step of each
  track is checked too); `geom_event_point()` now also sets
  `tidytracks_track_col`;
- checks within-track regularity by testing whether every consecutive time
  difference is a positive integer multiple of the median positive
  difference (within floating-point tolerance), catching jitter, irregular
  cadences and duplicates while allowing gaps from `max_time_lag` or
  missing locations;
- for multiple tracks, uses a sweep line (`O(N log N)`) over each track's
  `[start, end]` span to find timestamps where at least two tracks overlap,
  and checks whether at least 75% of those overlapping timestamps are
  present in two or more tracks;
- emits a single warning pointing to `tt_regular_time()` (and
  `snap_times = TRUE` whenever tracks overlap).

## Numbers

None timed. The whole article took 58 s with its new section
(laptopX1gen14, 19 Dec, `45618e8`, four workers for the third animation).

## Open questions

- Fade between the layers of a raster, as moveVis's `fade_raster`? It
  needs a raster per frame, which the grob cache cannot keep.
- Crop rasters to the limits of the plot before drawing them (moveVis's
  `crop_raster`)? Users can crop them themselves.
- The background image of all the static layers (`animation_speed.md`,
  "Open questions") would need one image per window of the layers that
  change.
- With current points, the shortcut B of `animation_speed.md` (no tweening
  when each time step has its own frame) looks at the frames of all the
  animated layers together; see the open question there on tracks with
  gaps.

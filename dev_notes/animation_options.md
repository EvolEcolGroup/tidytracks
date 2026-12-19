# Animation options: heads, other times and labels, layers that change

Three ways to animate maps that Lizzie asked for (19 Dec 2026), added to
`animate_map()` on the branch `animation_options` (from `render_animation`,
PR #135): points at the heads of their trails (`heads`), animation along
another column and labels from a function (`time`, `label_format`), and
layers that change under the tracks over time (e.g. monthly sea ice), with
`geom_spatraster_time()` for rasters. The code is in `R/animate_map.R`
(`paths_to_heads()`, `frame_label_function()`, `split_timed_layers()`,
`TransitionTimeTracks$setup_params2()` and `$get_frame_data()`),
`R/geom_event_path.R` (the attributes of the final events) and
`R/geom_spatraster_time.R`. The speed work it builds on is in
`animation_speed.md`.

## What users write

```r
# 1. each animal a big coloured point, leaving a full thin grey trail
map <- ggplot() +
  geom_event_path(data = tracks, colour = "grey60", linewidth = 0.3) +
  geom_event_point(data = tracks, aes(colour = bird_id), size = 4)
animate_map(map, heads = TRUE, wake_length = 1)

# 2. labels from a function; or animate along another column
start <- min(tracks$date_time)
animate_map(map, label_format = function(t) {
  paste("Day", floor(as.numeric(t - start, units = "days")) + 1)
})
animate_map(map, time = days_since_fledging,
  label_format = function(t) paste("Month", t %/% 30 + 1))

# 3. layers that change over time: a column named as the tracks' time
# column, or a raster with terra::time()
map <- ggplot() +
  geom_sf(data = ice, fill = "white") +            # column date_time
  geom_spatraster_time(data = ice_concentration) + # one layer per month
  geom_event_path(data = tracks, aes(colour = bird_id))
animate_map(map)
```

## Design decisions

| decision | alternatives considered | why | date | decided by |
|---|---|---|---|---|
| Heads: a new argument `heads` of `animate_map()` | a new geom that draws both; a `heads` argument of `geom_event_point()` | the user keeps the two layers they know, and styles each | 2026-12-19 | Andrea |
| With heads, the paths are animated by the time of the event each segment ends at | by their start time, as without heads | a segment carries the time it starts from, so the trail ran one step ahead of the points | 2026-12-19 | Claude |
| The end times come from the attributes of the layer data (`tidytracks_track_col`, `tidytracks_final_events`) | a new column `tidytracks_time_end` | a column changed the columns of the layer (tests of `meta_columns`) and only served the move2 time column | 2026-12-19 | Claude |
| Labels: both a `time` column and a function as `label_format` | only one of them | "Month 1" since fledging needs the birds aligned (`time`); calendar labels need only a function | 2026-12-19 | Andrea |
| `label_format = NULL` by default: `"%Y-%m-%d %H:%M:%S"` for date-times, `"%Y-%m-%d"` for dates, `format()` for numbers | keep the date-time string | one default per kind of time | 2026-12-19 | Claude |
| The label is a frame variable, `frame_label`, computed in `setup_params2()`, with the time zone of the tracks put back | a glue string with `format()` in the title | works for functions, and gganimate drops the time zone of `frame_time` | 2026-12-19 | Claude |
| Layers that change: any layer other than the tracks with the animation's time column, plus `geom_spatraster_time()` | only a raster helper | sf polygons of sea ice (one row per month) are as common as rasters | 2026-12-19 | Andrea |
| Each time of such a layer becomes a static copy of the layer, shown in its window `[t_k, t_k+1)` | animate the layer with gganimate (tweened, in the wake); one dynamic layer | static copies are drawn once (the grob cache), are not tweened, and stay out of the wake | 2026-12-19 | Claude (plan) |
| Dates of a changing layer are midnight in the tracks' time zone | UTC | months start where the tracks are | 2026-12-19 | Claude |

## How it works

**Heads.** `paths_to_heads()` gives each segment of every `event_path`
layer the value of the time column of the next row of its track; the last
segment of a track takes it from the final event that `geom_event_path()`
dropped (`drop_final_point`), kept in the attribute
`tidytracks_final_events`. The layers are copied
(`ggplot2::ggproto(NULL, layer, data = ...)`), so the user's plot is not
changed. The point layers go to the shadow's `exclude_layer`, so they show
only the current frame; the paths keep the wake (`size = FALSE`), and
`wake_length = 1` gives the full trail. With heads, a point layer and a
path layer of the same data give no "several layers" warning.

**Time and labels.** `time` is captured with `rlang::enquo()`, so a bare
name or a string both work; it must be a date-time, a date or a number in
every animated layer. `frame_label_function()` turns `label_format` into a
function (a string becomes `format()` or `sprintf()`), which
`TransitionTimeTracks$setup_params2()` applies to each `frame_time` (after
restoring the time zone); the title is `"{frame_label}"`.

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
  copy's data (the last `to` is `Inf`).

`animate_map()` passes the windows, by layer, to `transition_time_tracks()`.
`TransitionTimeTracks$get_frame_data()` calls gganimate's, then empties the
data of each copy (`d[0, ]`) on the frames whose `frame_time` is outside
its window (with a small tolerance for the rounding of frame times), and in
the shadow's calls (several frames at once: the copies have no wake).
ggplot2 draws empty data as a `zeroGrob`, and the grob cache of each copy
keeps its full drawing, so each time is drawn once per animation.

`geom_spatraster_time()` calls `tidyterra::geom_spatraster()` on the whole
raster, which gives one layer with a row per raster layer (a list column
of single-layer `SpatRaster`s) and one empty layer that sets the CRS, and
tags the first with `tidytracks_times`. As a single layer before the
split, its colour scale is trained over all the times.

## Numbers

None timed. The article's new section (60 frames, heads) renders in about
the time of the paths animation; the whole article took 58 s
(laptopX1gen14, 19 Dec, `a40377f`, four workers for the third animation).

## Open questions

- The background image of all the static layers (`animation_speed.md`,
  "Open questions") would need one image per window of the layers that
  change.
- A changing layer whose times are a relative `time` (e.g. days since
  fledging) has no meaning, since each bird has its own start: such layers
  go with calendar time only. Not checked: a numeric `time` with a numeric
  column of the same name in another layer is split as usual.
- With heads, the shortcut B of `animation_speed.md` (no tweening when
  each time step has its own frame) looks at the frames of all the
  animated layers together; see the open question there on tracks with
  gaps.

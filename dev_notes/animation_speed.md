# Speed of the animations (`animate_map()`)

How long `animate_map()` animations take to render, where the time goes,
and what was changed to make them faster (December 2026: branch
`animate_map_speed`, with a PR into Lizzie's `speed_up_anim_article`, which
has her changes to the animations article). The code is in
`R/animate_map.R` (`transition_time_tracks()`, `cache_static_layers()`) and
`R/shadow_wake_build.R` (`bind_frame_data()`). The parallel renderer,
`render_animation()`, is on the branch `render_animation`, stacked on
`animate_map_speed` (see "Parallel rendering").

## Where the time goes

gganimate renders an animation in two parts:

- **The build** (once): ggplot2 builds every layer, then
  `transition_time()` expands the rows of the dynamic layers into frames,
  tweening each row from one time step to the next. For `sf` layers (those
  of `geom_event_path()` and `geom_event_point()`) the tween is
  `transformr::tween_sf()`, called once per time step.
- **Each frame:** gganimate takes the frame's rows (and those of the wake),
  then rebuilds the whole plot table (`ggplot_gtable()`), drawing every
  layer, the static ones too, and writes a PNG; the renderer (e.g.
  `av_renderer()`) then encodes the PNGs.

Profiled on laptopX1gen14 (19 Dec 2026, `433ab1b` = `dev` plus Lizzie's
article commit; gganimate 1.0.11, transformr 0.1.5, ggplot2 4.0.5,
tidyterra 1.3.1, terra 1.9-60), with the third animation of the article
(daily steps over a year, 364 frames, the 160k-cell basemap):

- **Build, 7.2 s:** 88% in `transformr::tween_sf()`, although with `nframes`
  equal to the number of time steps (as the docs and the article advise)
  each step has its own frame, and there is nothing to tween.
- **Each frame, 0.18 s:** ~45% is ggplot2 processing the same raster cells
  again (`handle_na()`, `coord$transform()`, the matrix of colours of
  tidyterra's `draw_panel()`); the wake (`shadow_wake_build()`) ~6%, almost
  all `vctrs::vec_rbind()` of sf data.
- **Out of our reach:** after the changes below, a frame (0.10 s) is ~36%
  ggplot2's plot table, ~20% grid drawing and ~24% writing the PNG.

## Design decisions

| decision | alternatives considered | why | date | decided by |
|---|---|---|---|---|
| Speed up the functions as well as the article (Lizzie's commit), with a PR into her branch | commits on her branch; a separate PR into `dev` | her branch then carries the article and the functions into `dev`, and she can review ours | 2026-12-19 | Andrea |
| A: draw the static layers once (`cache_static_layers()`) | pre-render the static layers into a background image | caching each layer's grobs gives byte-identical frames, and needs no change to the user's plot | 2026-12-19 | Andrea (plan), Claude |
| B: no tween when every time step has its own frame (`transition_time_tracks()`), tween as before otherwise | always skip the tween (frames between time steps would be empty); `transition_manual()` (ignores `nframes`, loses `frame_time`) | same frames as `transition_time()`, tested; 10x faster build | 2026-12-19 | Andrea (plan), Claude |
| B also gives the rows of a track the same `.id` on every frame | keep gganimate's ids | the wake dropped the first step of tracks that start after the first frame (transformr gives it an `NA` id) | 2026-12-19 | Claude (bug fix) |
| C: bind the wake's frames as plain lists (`bind_frame_data()`) | `vctrs::vec_rbind()` | sf's vctrs methods compare the CRS of every pair of frames: 8.5 ms vs 0.47 ms for 36 frames; the render ~10% faster | 2026-12-19 | Claude (kept as >5% of a render) |
| Back to 12-hour steps in the article's third animation (Lizzie had made them daily) | daily steps (half the frames) | with the faster code, 12 h steps render in 75 s | 2026-12-19 | Andrea |
| Back to medium-scale land (Lizzie had made it small) | small scale | medium costs +1.4 s (+26%) of the first animation, worth the better coastlines | 2026-12-19 | Andrea |
| `ragg_png` device | `png` (cairo) | not faster (37.2 s vs 35.6 s for ex 3, one prototype run each) | 2026-12-19 | Claude (dropped) |
| Parallel rendering in a separate PR | in this PR | keep this PR to internal changes | 2026-12-19 | Andrea |

## How it works

**A. Static layers (`cache_static_layers()`, `cache_layer_grobs()`).**
`animate_map()` wraps every layer other than the track layers (data with
the `tidytracks_geom` attribute) in a child ggproto whose `draw_geom()`
returns the grobs of its previous call when `layout` (the same object: a
new build makes a new one), `layout$panel_params` and `data` are
`identical()` to those of that call. These are all the inputs of
`Layer$draw_geom()` (which also runs `handle_na()`), so the frames do not
change, whichever layer is wrapped (a layer that changes between frames is
redrawn; `view_follow()` changes the panel parameters). `identical()`
returns at once for the same objects (a static layer's columns are the same
on every frame; gganimate only rebuilds its `PANEL` factor). Tests: the
layer is drawn once over all frames; a frame is byte-identical (PNG md5)
with and without the cache.

**B. No tween (`TransitionTimeTracks$expand_panel()`).** gganimate maps
each time to a frame (`get_times()`: `round(1 + (nframes - 1) * (t - min) /
range)`, `NA` for a time that falls on the frame of an earlier one). If the
frames of a layer's times are exactly `1:nframes`, each row goes on the
frame of its time, as the tween would put it (rows ordered by frame,
`.phase = "raw"`, the frame appended to `group`); otherwise the parent
`TransitionTime$expand_panel()` tweens. Either way `.id` is the ggplot2
group (`stable_group_id()`), the same for a track on every frame.
`ShadowWakeBuild$prepare_frame_data()` keeps the wake rows whose `.id` is
in the current frame, so a track's wake ends with the track. Tests: the
frames equal `transition_time()`'s apart from `.id` and tweenr's
attributes, for paths and points, with tracks that start at different
times, with and without tweening; `transformr::tween_sf()` (mocked) is not
called with a frame per time step; the wake counts of a late track.

**C. Binding the wake (`bind_frame_data()`).** Strips the class and
attributes of the `sfc` columns, binds with `vctrs::vec_rbind()`, and makes
them `sfc` again once (`sf::st_sfc()`, with the CRS and precision of the
first frame). Falls back to `vctrs::vec_rbind()` when the frames' columns
differ. Test: `identical()` to `vctrs::vec_rbind()`, with a `NULL` and an
empty frame.

## Numbers

Whole renders (`animate_map()` and `gganimate::animate(..., renderer =
av_renderer())`, with `nframes` the number of time steps; set-up included),
`433ab1b` (old: `dev` plus Lizzie's article commit) and `57c805c` (new),
each installed (-O2) in its own library and run in its own process, pinned
to one core; 3 runs each, in the order old new new old old new; medians
(min–max). laptopX1gen14, 19 Dec 2026, load 1.0–2.0, other sessions idle;
terra 1.9-67, gganimate 1.0.11, transformr 0.1.5, ggplot2 4.0.5, sf 1.1.4,
tidyterra 1.3.1.

| animation | frames | old | new | speed-up |
|---|---|---|---|---|
| ex 1 (paths, first 30 days, small land) | 60 | 6.8 s (6.8–6.8) | 5.5 s (5.5–5.5) | 1.25x |
| ex 3, daily steps (Lizzie's article) | 364 | 70.0 s (69.7–70.4) | 36.6 s (36.6–36.7) | 1.9x |
| ex 3, 12 h steps, Lizzie's basemap (the article now) | 730 | 144.9 s (144.6–146.8) | 75.4 s (75.3–75.5) | 1.9x |
| ex 3 as on `dev` (12 h steps, ~5e5-cell raster) | 730 | 208 s (199–209) | 81.8 s (81.8–81.8) | 2.5x |
| ex 1 with medium-scale land | 60 | 8.5 s (8.5–8.5) | 6.9 s (6.8–6.9) | 1.2x |

Medium-scale land costs 1.4 s more than small-scale land in ex 1 with the
new code (+26%), as with the old one (+1.7 s): drawing the cached polygons
into each frame's image (~24 ms a frame for their many vertices) is device
work that the cache cannot save. The article goes back to medium-scale
land all the same (Andrea, 19 Dec: 1.4 s per render is fine). In ex 3 it
costs much less, as the Southern Ocean map shows little land: 79.5 s with
medium land, 75.1 s with small (one run each, `57c805c`, 17:36, load 1.6–1.9;
Andrea stopped the remaining runs as the times were fine).

Scripts: `dev_notes/animation_speed/bench_render.R` (one render) and
`run_bench.sh` (the balanced runs).

Earlier measurements (prototypes and single commits):

| measure | value | machine | commit | date |
|---|---|---|---|---|
| ex 1 (paths, 30 days, 60 frames), prototype A+B | 6.2 s → 5.0 s | laptopX1gen14 | `433ab1b` + prototype | 2026-12-19 |
| ex 3 (article, 364 frames), prototype A+B | 74 s → 36 s | laptopX1gen14 | `433ab1b` + prototype | 2026-12-19 |
| ex 3 as on `dev` (12 h steps, 730 frames, 5e5-cell raster), prototype A+B | 252 s → 85 s | laptopX1gen14 | `433ab1b` + prototype | 2026-12-19 |
| ex 3 with C vs without (3 runs each, alternated) | 36.3 s (36.1–37.2) vs 40.2 s (40.1–40.7) | laptopX1gen14, load 2–3 | `50bdca5` vs `c323426` | 2026-12-19 |
| ex 3, pre-projected basemap vs the 1/15° lon/lat raster (2 runs each) | 36.4 s vs 42.7 s | laptopX1gen14 | `50bdca5` | 2026-12-19 |

Laptop timings are indicative.

## Parallel rendering: `render_animation()` (branch `render_animation`)

`render_animation()` (`R/render_animation.R`) renders an animation as
`gganimate::animate()` does, with the same arguments and defaults (except
`nframes`, which defaults to the number of time steps), but draws the frames
with the workers of the current future plan. Andrea (19 Dec): it must be
multicore on Windows (the main users), with tests that catch changes in
gganimate; futures rather than base `parallel`; frames need only look
similar to before, not be byte-identical (the package is alpha), though
they are byte-identical so far.

How it works:
1. Arguments as gganimate's internal `prepare_args()` (options
   `gganimate.*` too; knitr chunk options are not read); the frames to draw,
   pauses and rewind as in `animate.gganim()`.
2. Build once in the main session (`ggplot_build()` of the gganim, after
   setting `nframes`); check that the scene has what is used
   (`scene_is_supported()`), else warn and call `gganimate::animate()`.
3. Dimensions of the reference frame (`frame_dims()`, adapted from
   gganimate's `plot_dims()` and `render_frame()`).
4. One worker: draw in the session (`draw_animation_frames()`, as
   gganimate's `draw_frames()`). Several: split the frames into one block
   of consecutive frames per worker; empty the grob caches of the static
   layers (`clear_grob_caches()`); serialise the built animation once;
   send it with the ggplot2 theme and the options `ggplot2.*` and
   `gganimate.*` to each worker in a `future::future()` with explicit
   globals; each worker unserialises it and draws its block into the main
   session's temporary folder (so the workers must be on this computer).
5. The renderer puts the files together; the result carries `frame_vars`.

Decisions (19 Dec):

| decision | alternatives | why | who |
|---|---|---|---|
| futures through Suggests (`future` only) | base `parallel` (PSOCK/FORK); `future.apply`; foreach (being removed) | the user's plan (multisession on Windows), workers that stay running, no forking (fragile on macOS and in RStudio), no `detectCores()` overcount; one suggested package | Andrea |
| send the built animation | the plot before building, rebuilt by each worker (half the size: 48 vs 109 MB for the year-long animation) | tidyterra's layer keeps a terra raster (a C++ pointer), which cannot be copied to another session and is needed to build | Claude |
| serialise once, send the raw vector | the built animation as a global | `future` serialises each global again for each worker, one after the other, and measures its size (2.8 s per worker by default; 0.5 s with `future.globals.maxSize = Inf`); the main session also waited while each fresh worker loaded its packages | Claude |
| grob cache in the layout of the build (in PR #134) | in the layer | the animation kept the last build after rendering (twice the size when saved), and the cache would have been sent to the workers | Claude |
| weekly workflow against gganimate's development version (`.github/workflows/gganimate-devel.yaml`) | CRAN gganimate only | breaking changes show up before they reach CRAN; scheduled runs use the default branch | Andrea |

Overheads, year-long animation with daily steps (364 frames), 4 workers,
laptopX1gen14 (19 Dec, indicative): build and reference frame 1.2 s;
serialising 0.5 s; sending 0.3-0.4 s per worker; unserialising 0.4 s
(in parallel); a fresh worker loads tidytracks and its dependencies (~5 s,
once per plan). Drawing in parallel is ~40% slower per frame than on one
core: the laptop has 4 performance cores (4.7-4.8 GHz) and 4 efficiency
cores (3.5 GHz), and the busy cores share a 55 W budget (~4.2 GHz).

Whole renders of the article's year-long animation (12-hour steps, the
pre-projected basemap, medium land: 730 frames) with `render_animation()`,
laptopX1gen14 pinned to its 4 performance cores (`taskset -c 0-3`, the
workers inherit it), other sessions paused, 19 Dec 2026, commit `87f2ccd`
(installed, -O2); each run in its own process, in the order 1 4 2 2 4 1
workers; "fresh": the first render of a new plan (starts the workers),
"running": the next one. Medians (min-max) of 2 runs: indicative.

| workers | fresh | running | speed-up (running) |
|---|---|---|---|
| 1 (no plan) | 78.6 s (78.5-78.6) | | |
| 2 | 46.0 s (44.9-47.1) | 44.6 s (43.0-46.2) | 1.8x |
| 4 | 31.6 s (30.3-32.9) | 27.4 s (25.4-29.4) | 2.9x |

Script: `dev_notes/animation_speed/bench_parallel.R`. Before PR #134 this
animation took 145 s (small land) on one core.

**Windows: the png device (19 Dec).** The year-long animation took over
7 minutes on a Windows machine without futures, against 79 s here. The
default `png()` device of R on Windows (`type = "windows"`, GDI) has no
semi-transparency of its own: for each semi-transparent line or polygon it
copies the whole clipping region to a second bitmap, draws there, and
blends the whole region back (`GA_Polyline()` and `DRAW2` in R's
`src/library/grDevices/src/devWindows.c`). With `wake_length = 0.1` over
730 frames, a frame has up to ~730 fading segments. Seconds per frame on
that machine (20 mid-year frames, 540x400, timed by Andrea):

| device | s per frame |
|---|---|
| `png()`, `type = "windows"` (default) | 0.481 |
| `png(type = "cairo")` | 0.184 |
| `ragg::agg_png()` | 0.276 |

Decision (Andrea, 19 Dec): on Windows, `render_animation()` gives the png
device `type = "cairo"` unless the user sets a type
(`default_png_type()`); frames then differ from gganimate's default ones,
which is fine (they need only look similar). Linux uses cairo already,
which is why ragg gave nothing here. `gganimate::animate()` (the first two
animations of the article) still uses the Windows device unless given
`type = "cairo"`.

**Frames as BMP rather than PNG (19 Dec, Andrea asked): dropped.** Whole
renders of the year-long animation (730 frames, 568x500) on one worker,
split into drawing the frames into files (`render_animation()` with
`file_renderer()`) and encoding them (`av::av_encode_video()`, as
`gganimate::av_renderer()` does); laptopX1gen14, pinned to its 4
performance cores, other sessions paused, 19 Dec 2026, commit `e56c81e`
(installed), order png bmp bmp png png bmp after a warm-up. Medians
(min-max) of 3 runs, indicative:

| frames | drawing | encoding | total | frame files | video |
|---|---|---|---|---|---|
| PNG | 73.6 s (73.4-73.7) | 5.0 s (4.9-5.0) | 78.6 s (78.3-78.7) | 103 MB | 0.38 MB, 3 keyframes |
| BMP | 70.6 s (70.5-70.8) | 2.1 s (1.9-2.1) | 72.7 s (72.6-72.8) | 622 MB | 15.5 MB, every frame a keyframe |

The frames are pixel-identical; writing PNGs costs only ~4 ms of a ~100
ms frame (4%). The faster encoding is not like for like: from BMP files,
av gives x264 every frame as a keyframe (ffmpeg's BMP decoder marks them,
and av passes it on; counted in the mp4's `stss` box), so the video is 40
times larger. Also, gganimate's gifski renderer takes only PNG frames,
and the frame files are 6 times larger (worse where an antivirus scans
every file, as on Windows). Script: `animation_speed/bench_device.R`.

Tests (`tests/testthat/test_render_animation.R`): the same frames as
`gganimate::animate()` (paths, points, tweening, pauses with rewind); the
defaults; the parts of gganimate's scene used (fails if gganimate changes
them); the fallback; two workers with a raster basemap and a theme set in
the session (skipped on CRAN and under `devtools::load_all()`, whose
workers would load the installed tidytracks).

## Open questions

- Load balancing on hybrid processors: blocks of equal size end at
  different times on performance and efficiency cores; smaller blocks would
  each send the whole animation again.
- Start loading the packages on fresh workers while the main session
  builds (saves up to ~1 s on the first render).
- A progress bar (e.g. with progressr) for long renders.

- Draw all the static layers into one background image, once per
  animation, and draw only that image on each frame? Detailed land and
  large basemaps would then cost almost nothing per frame (the cache of
  grobs still leaves their drawing into each frame, e.g. +26% for
  medium-scale land). The frames would no longer be byte-identical, which
  is fine (Andrea, 19 Dec: they need only look similar), and a vector device
  (svg) would get a raster background: worth it only for raster devices,
  which are what gganimate's renderers use. Gain: at most ~20% (medium land
  in the first animation), ~5% in the year-long one. With the layers that
  change over time (`animation_options.md`), it would need one image per
  window of time.
- B skips the tween when the frames of all the rows, over all the tracks,
  are every frame. A track with a gap in its steps (no event at a time when
  other tracks have one) then has no row of its own on that frame, where
  `transition_time()` would have tweened it across the gap. Frames need
  only look similar (Andrea, 19 Dec), and the wake hides it for paths;
  points would blink. Worth checking per track?

- gganimate's own `shadow_wake()` has the same `.id` filter, so it drops
  the same wake rows with sf layers: worth reporting upstream?
- The wake of a track ends at once when the track ends (the `.id` filter):
  should it fade out instead? (Behaviour unchanged by this PR.)

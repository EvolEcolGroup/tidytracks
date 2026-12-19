# Speed of the animations (`animate_map()`)

How long `animate_map()` animations take to render, where the time goes,
and what was changed to make them faster (December 2026: branch
`animate_map_speed`, with a PR into Lizzie's `speed_up_anim_article`, which
has her changes to the animations article). The code is in `R/animate_map.R` (`transition_time_tracks()`,
`cache_static_layers()`) and `R/shadow_wake_build.R` (`bind_frame_data()`).
A parallel renderer is planned as a separate PR (see "Planned: parallel
rendering").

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

## Planned: parallel rendering

A new exported `render_animation()` (separate PR) would build once and draw
the frames on several cores, then encode them with a gganimate renderer.
Andrea (19 Dec): it must be multicore on Windows (the main users). Checked:
a built animation (terra basemap included), serialised, draws frames in
another R session with tidytracks loaded; it is 101 MB serialised for ex 3,
to be shrunk before sending it to workers. Backend: futures through
Suggests (`future.apply`, the user's `future::plan()`, `multisession` on
Windows; sequential without it), recommended over base `parallel`
(new workers on every render, fragile forking on macOS and in RStudio,
`detectCores()` overcounting on clusters): decided by Andrea, 19 Dec. foreach is
being removed from the dependencies (`trim_dependencies`), so D does not
use it.

Design: `render_animation(map_anim, nframes, fps, duration, width, height,
units, res, device, renderer = gganimate::av_renderer())`.
1. Build once (`ggplot2::ggplot_build()` of the gganim object); fix the
   panel sizes from a reference frame (~20 lines adapted from gganimate's
   internal `plot_dims()`, MIT, credited as for `shadow_wake_build()`).
2. Split the frames into one contiguous chunk per worker; each worker opens
   the device per frame, calls `built$scene$plot_frame(built, i, widths =,
   heights =)` and closes it, into `tempdir()/frame%04d.png`.
3. Encode with the renderer (`renderer(files, fps)`, gganimate's public
   API) and return its result, so that knitr embeds it as it does
   `gganimate::animate()`'s.

Expected (laptop, ex 3 with daily steps): 4 workers ~11–12 s, 6 workers
~8–9 s, against 36.6 s on one core; break-even ~10–15 s of sequential
rendering (worker start-up and sending the built object).

Tests, to catch changes in gganimate (Andrea, 19 Dec):
1. contract tests on what D uses: `ggplot_build()` of a gganim gives
   `data`, `layout`, `plot` and `scene`; `scene$plot_frame()` takes
   `(plot, i, widths, heights)`; `scene$frame_vars` has one row per frame;
   renderers are `function(frames, fps)`;
2. frames of `render_animation()` byte-identical (PNG md5, same device and
   size) to `gganimate::animate()`'s, for paths, points and a raster
   basemap, with `nframes` below and above the number of time steps;
3. 2 workers give the same frames as 1 (`skip_on_cran()`);
4. a scene without `plot_frame` (mocked) falls back to
   `gganimate::animate()` with a warning;
5. a weekly GitHub Actions run of the animation tests against gganimate's
   development version, which also covers A and B (their tests compare our
   frames with `transition_time()`'s).

## Open questions

- Draw all the static layers into one background image, once per
  animation, and draw only that image on each frame? Detailed land and
  large basemaps would then cost almost nothing per frame (the cache of
  grobs still leaves their drawing into each frame, e.g. +26% for
  medium-scale land). The frames would no longer be byte-identical, and a
  vector device (svg) would get a raster background: worth it only for
  raster devices, which are what gganimate's renderers use.

- gganimate's own `shadow_wake()` has the same `.id` filter, so it drops
  the same wake rows with sf layers: worth reporting upstream?
- The wake of a track ends at once when the track ends (the `.id` filter):
  should it fade out instead? (Behaviour unchanged by this PR.)

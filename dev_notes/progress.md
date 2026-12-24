# tidytracks: progress

Log of major activity, newest first. Never rewrite old entries: add a
correction as a new entry.

## 2026-12-21 (laptopX1gen14): `animate_map()` timestamp warnings on `animation_options`

- **Lizzie's follow-up suggestion** (integrated into `animation_options`,
  `6923efc`): `animate_map()` now warns if within-track timestamps do not
  lie on a regular time grid (allowing integer-multiple gaps from
  `max_time_lag` or dropped empty fixes), or if multiple tracks share
  fewer than 75% of timestamps where tracks overlap, pointing to
  `tt_regular_time(..., snap_times = TRUE)`.
- `geom_event_point()` now also stamps `tidytracks_track_col`; both
  failures emit a single combined warning.
- **Checked:** new tests verified to fail before the change and pass
  after (205 animation tests pass); verified on raw, snapped and unsnapped
  wanderer, shag and buffalo datasets; 0 lints (`lint_package()`), 0
  spelling issues, `devtools::check(vignettes = FALSE)` 0 errors, 0
  warnings. Updated `animation_options.md`.

## 2026-12-19 (laptopX1gen14): CI of #135 and #136; BMP frames dropped

- **PR #135:** R CMD check passes on all five platforms, Windows included,
  with png frames drawn by cairo there (`c3d6270`).
- **PR #136:** the lint job failed: the article now defines a function, so
  `object_usage_linter` loaded `av`, whose ffmpeg libraries the lint job
  does not install. `.lintr` no longer runs that linter on
  `vignettes/articles` (`e56c81e`); all checks now pass but codecov/patch.
- **codecov/patch** fails on both PRs (88.8% and 94.2% of the new lines
  covered, against targets of 95.1% and 94.8%); no ruleset requires it.
- **BMP frames (Andrea asked):** 4% faster to draw, but av makes every
  frame a keyframe, so the video is 40 times larger; dropped
  (`animation_speed.md`, `animation_speed/bench_device.R`, `7541ba1`).
- **win-builder, second run** (`8303711`, `cran-fixes-2026-12-19`): 558 s
  (727 s before the fixes), 1 NOTE; move2utils was not yet on our
  r-universe (its build started an hour after the check).
- **Andrea:** push `cran-fixes-2026-12-19` (done, with `test_hr_tt_akde.R`
  skipped on CRAN), and open its PR into `dev` once #135 is merged.

## 2026-12-19 (laptopX1gen14): Windows renders 2.6 times faster with cairo

- **Andrea:** the article's year-long animation took over 7 minutes on
  Windows without futures (79 s here).
- **Cause:** the default Windows `png()` device copies and blends the
  whole plot region for each semi-transparent line (R's `devWindows.c`);
  the wake is hundreds per frame. Andrea's timings per frame: 0.48 s
  default, 0.18 s cairo, 0.28 s ragg.
- **Decided (Andrea):** `render_animation()` uses `type = "cairo"` for png
  on Windows unless a type is given (`c3d6270` on `render_animation`, PR
  #135, after the bump, not force-pushed); merged into `animation_options`
  (`ef3a557`). Details in `animation_speed.md`.
- PR #136 (`animation_options` into `render_animation`) opened, Lizzie
  reviewing.

## 2026-12-19 (laptopX1gen14): the animation options after Lizzie's review

- **Lizzie read the design** and asked: clearer names for the current
  points; the time animated over is always the events' time, with a
  column for labels only; teach label functions in the article; compare
  rasters with moveVis.
- **Decided (Andrea):** `points = c("wake", "current")` (Lizzie's option
  1b) replaces `heads`; `time_label` replaces `time` (aligning the animals
  on their own start is dropped); changing layers show the time closest to
  each frame, as moveVis does (no fading).
- **Commits** on `animation_options`: `50d20b1` (points), `228f44f`
  (time_label), `70821bf` (closest time), `45618e8` (article: a column
  `day_label` made with `day_no`, then a named function `label_by_day`,
  Andrea's names). Each changed test fails on the code before the review.
- `animation_options.md` rewritten (decisions, moveVis compared).

## 2026-12-19 (laptopX1gen14): Lizzie's three animation options

- **Branch `animation_options`** (from `render_animation` at `5e01e91`;
  PR into `render_animation`): `animate_map(heads = TRUE)` (`709a4bc`),
  `time =` and `label_format` as a function (`ceb2602`), layers that change
  over time and `geom_spatraster_time()` (`f4c4840`), and an article
  section, points leaving a trail labelled "Day n" (`a40377f`).
- **Decided (Andrea):** a new argument for heads; both a `time` column and
  a label function; any layer with the time column changes, plus a raster
  helper; the branch name.
- Tests for each (each fails without its change); frames looked at; the
  article renders (58 s). Design in `animation_options.md`.

## 2026-12-19 (laptopX1gen14): CRAN preparation (branch `cran-fixes-2026-12-19`, local)

- **Andrea:** prepare for CRAN off the animation branch; the version and
  NEWS heading wait for the merge into `main`.
- **Checks** of `5e01e91` (`--as-cran`): 0 errors, 0 warnings, notes only
  (new submission, `Remotes`, move2utils not on CRAN, Rd links to it).
- **win-builder** (R-devel): 727 s, over CRAN's 10 minutes; tests 318 s.
- **Fixes**, 7 commits on `cran-fixes-2026-12-19` (not pushed): the R-hub
  workflow; `Additional_repositories`; no Rd links to move2utils; the
  slowest tests skipped on CRAN; a `\donttest{}` example; codecov URL.
- **r-universe:** move2utils added to `EvolEcolGroup/evolecolgroup.r-universe.dev`
  (`b0b39d3`), at Andrea's request, until it is on CRAN.
- A second win-builder run, of `8303711`, was sent (results by email).

## 2026-12-19 (laptopX1gen14): PR #135, all the animation work into `dev`

- After #133 merged: `dev` merged into `render_animation` (`504aff3`),
  bumped to 0.3.0.9004 (`5e01e91`, last); R CMD check fixes (pkgload in a
  test, gifski and magick suggested, WORDLIST, a global, an Rd link).
- **PR #135** (`render_animation` into `dev`; Lizzie reviewing) carries
  Lizzie's article commit, the faster `animate_map()` and
  `render_animation()`; #134 closed with a link to it.

## 2026-12-19 (laptopX1gen14): six dependencies dropped (PR #133)

- **Branch `trim_dependencies`** (worktree `~/git/tidytracks_trimdeps`),
  PR #133 into `dev`, 0.3.0.9003: foreach, purrr, scales, tidyr, patchwork
  and tidyterra leave Imports (24 to 18; 12 fewer packages to install).
  tidyr and tidyterra go to Suggests (articles).
- **Decided (Andrea):** replace them; sample UDs above 500,000 cells in
  `autoplot()`, which is now a faceted ggplot rather than a patchwork.
- **Kept:** cli, lifecycle, tweenr (installed anyway), MASS (recommended),
  geodist, lwgeom, gganimate.
- **Tests** compare each replacement with the original (`unnest()`,
  `unite()`, `scales::alpha()`), including grouped, empty and NA cases
  (Andrea: test all options with unit tests, not by reading the code).
- **Bugs fixed (Andrea: fix what you spot before the release):** a column
  named like an isopleth column now errors in `hr_tt_ud_iso()`; clear
  errors for empty UD tables and `hr_tt_kde()` without locations; objects
  without events in `event_azimuth()`, `track_duration()`,
  `track_tot_distance()`, `track_summary_stats()` and the time-order check.
- **Merged** into `dev` (merge commit) at Andrea's request; R CMD check
  clean.

## 2026-12-19 (laptopX1gen14): `render_animation()`, parallel with futures

- **Branch `render_animation`** (on `animate_map_speed`): `render_animation()`
  draws the frames with the workers of a future plan (Andrea: futures,
  Windows included); the built animation is serialised once and sent to
  each worker. Year-long animation 78.6 s on one core, 27.4 s on four
  (laptop P-cores); frames byte-identical to gganimate's. Tests against
  gganimate changes, and a weekly workflow with gganimate's dev version.
- **#134 changed:** the grob cache lives in the build's layout (`2a9d5da`).
- **Decided (Andrea):** frames need only look similar; #133 merges first,
  then one PR of `render_animation` into `dev`, Lizzie reviewing.

## 2026-12-19 (laptopX1gen14): faster `animate_map()`; wake fix (PR #134)

- **Profile** of the article's animations: transformr tweening ~90% of the
  build; static layers (the raster basemap) redrawn on every frame.
- **Branch `animate_map_speed`**, PR #134 into Lizzie's
  `speed_up_anim_article` (Andrea): no tweening with a frame per time step,
  static layers drawn once, faster wake binding, fix of the wake of tracks
  that start late; bump to 0.3.0.9003. Year-long animation 145 s → 75 s,
  as on `dev` 208 s → 82 s (laptop). R CMD check: 0 errors, 0 warnings.
- **Decided (Andrea):** back to 12-hour steps and medium land in the
  article; the parallel renderer (D) in a later PR, multicore on Windows,
  with tests against gganimate changes; backend still to choose.
- **Topic document:** `animation_speed.md` (new).

## 2026-12-16 (laptopX1gen14): r-universe in the README; purrr pinned for the website

- **README:** how to install from r-universe, above `pak`: `d910acc` pushed
  directly to `main` (Andrea asked; admin bypass), #126 into `dev` (its
  ruleset has no bypass, so a direct push is refused).
- **Website:** both builds then failed, because purrr 1.3.0 (15 Dec) removed
  `lift_dl()`, which `slippymath` calls (through `basemaps`, animations
  article). purrr pinned to 1.2.2 in `pkgdown.yaml`: #127 into `dev`,
  `971a509` on `main`. Both sites rebuilt, and show the instructions.
- **Decided (Andrea):** no version bump for README-only changes; pin purrr.
- **Not logged before:** #122 and #123 (authors of adapted code as `cph`),
  #124 and #125 (McConnell docs), merged into `main` and `dev` on 15 Dec.

## 2026-12-11 (manica01): websites rebuilt; `dev_notes/` removed from `for_anonim`

- **Websites:** the deploying pkgdown runs (pushes to `main` and `dev`,
  releases) share one concurrency group, so a newer waiting run cancelled
  the older one: the builds of `main` (`9cc0a38`) and of the release were
  cancelled. The build of `dev` (`3df4e39`, 0.3.0.9000, into `dev/`) ran,
  then the `main` build was rerun (attempt 2) to rebuild the root.
- **`for_anonim`:** `dev_notes/` removed (`24d84c4`, `[skip ci]`; still in
  the history). Author names, the email, the `EvolEcolGroup` links and the
  Beal et al. reference stay (Andrea: leave them).
- **New `.claude/CLAUDE.md`:** the release procedure, merge commits only,
  and the pkgdown concurrency gotcha.
- **Claude may not cancel CI runs** (the auto-mode classifier refused);
  Andrea cancelled the leftover runs of the merged PRs #119 and #120.

## 2026-12-11 (manica01): 0.3.0 released; `dev` at 0.3.0.9000

- **Done:** #118 merged into `dev` (all 11 checks passed); #119 (`dev` into
  `main`, `9cc0a38`) merged with a merge commit, bypassing the required
  review, before CI finished (Andrea asked); GitHub release `v0.3.0` on
  `9cc0a38`; #120 bumps `dev` to 0.3.0.9000. `for_anonim`: `main` merged
  in (`b89d9b5`; the binaries are another session's).

## 2026-12-11 (manica01): logo (PR #117) and release 0.3.0 prepared (PR #118)

- **PR #117** (Lizzie's `add_logo_and_sim_script` into `dev`): new logo and
  favicons, `data-raw/make_simulated_shag_tracks.R`, two outliers of
  `shag_tracks.csv` moved. Added `a82c573` (the script in
  `data-raw/README.md`; the site's name and relative icon paths in
  `site.webmanifest`). Lizzie merged #116 and #117 on 11 Dec.
- **PR #118** (`release_0_3_0` into `dev`): `main` recorded as merged
  (`6c3476c`, `-s ours`: `9d897b3` has the tree of `main`, so nothing is
  lost; the squash merge of #78 had made `dev` into `main` conflict in 129
  files); version 0.3.0; NEWS gets a "Breaking changes" section (14 items
  moved, text unchanged); README installs the release from `main`.
- **Decided (Andrea):** release 0.3.0 from `dev`. `.keep = TRUE` already
  deprecates in "0.3.0" (backlog item closed).

## 2026-12-10 (manica01): `dev` merged into `read_dttm_refactor` (PR #116)

- **Done:** PR #116 now goes into `dev` (PR #112 was closed on 8 Dec as
  superseded); it conflicted with `dev` after #106-#111, #114 and #115.
  Merged `dev` (`da8593a`) into `read_dttm_refactor`: the code merged
  cleanly; `NEWS.md` takes `dev`'s rewritten list plus this branch's
  date-time bullets; the living notes were rewritten from both sides
  (#103, #104 and #115 marked as merged). Version bumped to 0.2.1.9007.
- **Checks** (merged tree, installed): `document()` changes nothing; the
  tests of `tt_read_data()` and of the duplicates functions pass; the
  reading and cleaning article renders without errors or warnings. CI runs
  the rest.

## 2026-12-08 (manica01): date-time code split out of `tt_read_data()` (`read_dttm_refactor`)

- **Done:** the date-time code of `tt_read_data()` moved to
  `R/read_date_times.R` (helpers unchanged; new internal
  `check_format_date_time()` and `parse_date_time_column()`, called at the
  same points). `R/tt_read_data.R` went from 1227 to about 380 lines.
- **Docs:** the `tt_read_data()` docs of `col_date_time`, `format_date_time`
  and `time_zone` are back to those of `ed1e4f3`, corrected where now wrong;
  the details are in a new help page `?datetime_formats` (in `_pkgdown.yml`).
- **Where:** `read_dttm_refactor` (from `iso8601_review` `1822a3e`), PR #116
  into `iso8601_review`; worktree `~/git/tidytracks_iso8601`.
- **Checks:** tests unchanged and passing; R CMD check 0 errors, 0 warnings;
  no lints; `check_pkgdown()` clean; the article renders.
- **Decisions** (Andrea, 8 Dec): internal function, not exported; old docs
  with only the false statements fixed; PR stacked on #112.

## 2026-12-07 (laptopX1): PR #115 for duplicates; CI speed-ups (#114)

- **Done:** merged #107 (bumped to 0.2.1.9005); PR #114 into `dev`:
  `MAKEFLAGS=-j2` and `Ncpus: 4` in all workflows, lint and pkgdown
  install tidytracks with `R CMD INSTALL` (as tidygenclust#59, resrepo).
- **duplicates:** pushed from manica01, `dev` (`29445f1`) merged in, the
  article's duplicates section rewritten with `event_flag_duplicates()` /
  `tt_remove_duplicates()` (`73e6184`, rendered: 15 copies flagged), bumped
  to 0.2.1.9006; PR #115.
- **Left:** manica01's local `duplicates` is behind origin (pull there).

## 2026-12-04 (manica01): event_flag_duplicates() and tt_remove_duplicates()

- **Done:** new `event_flag_duplicates()` (`TRUE` = duplicate) and
  `tt_remove_duplicates()`, with the criteria of `move2::mt_unique()`
  (`subsets`, `first`, `last`, `sample`), hashing with vctrs; events with a
  location win over those without.
- **Where:** `duplicates` (from `dev` `9c3c49f`), `6ec55c7` and the docs
  commit after it; not pushed.
- **Result:** flags identical to `!mt_unique()` (tests and benchmark); 1M
  events: 0.04 s instead of 11.5 s (`subsets`), 0.21 s instead of 108 s
  with 10% duplicated. Full suite passes (emdist skipped); R CMD check
  0 errors, 0 warnings.
- **Decisions:** Andrea reversed `9744f53` (no function, use `mt_unique()`),
  chose the names, `TRUE` = to remove, located events win, four criteria.
- **Notes changed:** new `duplicates.md` (+ `duplicates/` benchmark).

## 2026-12-03 (manica01): review of the ISO 8601 date-times (`iso8601_review`)

- **Done:** stress test of Lizzie's `add_iso8601_dttm` (`ed1e4f3`) and of all
  the date-time code of `tt_read_data()`. The new local branch
  `iso8601_review` has 43 commits: 31 fixes and 2 speed-ups, plus test,
  documentation and lint commits. Seven independent agents verified them.
- **Where:** `iso8601_review` (from `ed1e4f3`; PR #112 into
  `add_iso8601_dttm`, not merged), worktree
  `~/git/tidytracks_iso8601`; report `code_review_iso8601_2026-12.md`.
- **Result:**
  - of 79 inputs, 12 were read silently wrong on `ed1e4f3`, none now;
  - clock changes agree with the clock package in all zones, 1900-2036
    (146,570 values);
  - parsing is 1.6-4.5 times faster than `ed1e4f3`;
  - R CMD check on the tip `692ffee`: 0 errors, 0 warnings, 2,111 tests pass (1 skipped, emdist).
- **Decisions** (Andrea, 3 Dec):
  - offsets are read as instants;
  - auto-detection adds AM/PM, dotted DMY and the basic format of ISO 8601;
  - numbers and an unknown `time_zone` give errors;
  - skipped and repeated local times give warnings, and repeated ones are
    read as the first;
  - a date alone among date-times is read as midnight, and `Date` columns
    as midnight in `time_zone`;
  - an existing `date_time` column gives an error;
  - a `format_date_time` without a year, month or day gives an error;
  - a check that an explicit format describes the whole value: no, leave
    it documented.
- **Notes changed:** new report (with before/after examples);
  `summary.md`, `handover.md`, `README.md`.

## 2026-12-01 (manica01): MCP needs projected data too (PR #103)

- **Done:** `hr_tt_mcp()` gives the error of the other UD functions for
  longitude/latitude data (`check_projected()`); its example projects
  `example_tt` to LAEA. The NEWS bug fix of the s2 "duplicate vertex" error
  (unreleased) is removed, as lon/lat data no longer reach s2.
- **Where:** `kde_units`, `a124367`, PR #103.
- **Result:** the MCP, group_by_meta, LoCoH and KDE test files pass (523
  tests); the new test fails on the old code. Full suite and R CMD check
  not rerun.
- **Decisions:** MCP is no longer an exception (Andrea).
- **Notes changed:** `units.md`, `summary.md`, `handover.md`.

## 2026-11-23 (manica01): home ranges need projected data (PR #103)

- **Done:** `hr_tt_kde()` and `hr_tt_locoh()` give an error for
  longitude/latitude data, asking for an equal-area projection and giving
  one centred on the data (new `check_projected()`); `hr_tt_dbbmm()` and
  `hr_tt_dbgb()` give the same message. The lon/lat code of LoCoH and KDE
  is gone. Examples project `example_tt` with
  `"+proj=laea +lon_0=-1 +lat_0=0"`; the main vignette uses LAEA (it used
  `aeqd` while saying "equal area").
- **Where:** `kde_units`, `14ea301`..`caa43a6` (4 commits), PR #103.
- **Result:** R CMD check 0 errors, 0 warnings (the 3 old NOTEs); 2,047
  tests pass, 1 skipped (emdist); CI passes on `f31f2d9`, lint included.
- **Decisions:** error, not warning, for lon/lat UDs, with an equal-area
  projection in the message and short CRSs in examples (Andrea); LoCoH
  counted among the "similar" methods (Claude); `ctmm_tt_fit()` unchanged.
- **Notes changed:** `units.md`, `README.md`, `summary.md`, `handover.md`.

## 2026-11-19 (manica01, session tidytracks-7a): #82 closed, PR #104 for #81

- **Done:** checked that #82 is fixed on `dev` (reprex and the isopleth
  tests) and closed it, pointing to PR #100; opened PR #104 for #81:
  `event_flag_mcconnell()` and `event_flag_outliers()` flag events without a
  location, so `tt_clean_*()` treat them as flagged events.
- **Where:** branch `interpolate_empty` (from `dev`), PR #104.
- **Decisions** (Andrea, in #81): the fix goes in the flagging functions, not
  the cleaning functions.
- **Notes changed:** recorded by the session of PR #103 (`summary.md`,
  `handover.md`, `codereview_2026-10.md`), to avoid conflicts.

## 2026-11-19 (manica01): distances with units (PR #103)

- **Done:** `h` and `res` of `hr_tt_kde()`, `res` of `hr_tt_akde()`, `n`
  (types `"r"`, `"a"`) and `buffer` of `hr_tt_locoh()`, the buffers of
  `tt_split_trips()` and `uere` of `ctmm_tt_fit()` must be `units` objects;
  the `h`, `res` and `n` columns have units. Re-knitted the ctmm article.
- **Where:** branch `kde_units` (from `dev`), `d26498f`..`0a5e131`, then
  `dev` merged in (`3ebd6be`, after #102 was merged); PR #103.
- **Result:** full suite passes with move2utils (now installed on manica01,
  0.4.6), also after the merge; R CMD check 0 errors, 0 warnings.
- **Decisions** (Andrea): `h` has units (the maths); enforce units in every
  function, with no backward compatibility for `hr_tt_akde_pop()` tables;
  merge `dev` into the branch (no rebase) to resolve the notes conflict.
- **Notes changed:** `units.md` (new), `codereview_2026-10.md` (3 items
  fixed, #81), `README.md`, `summary.md`, `handover.md`; also recorded #102
  merged, #82 closed and PR #104 (for session tidytracks-7a).

## 2026-11-19 (manica01): PR #102, an MCP fix, and the data note

- **Done:**
  - fixed the s2 error of `hr_tt_mcp()` with duplicated lon/lat locations:
    `grDevices::chull()` can return a location and its duplicate as two
    vertices, and 15 of 400 rounded tracks failed;
  - wrote up the parked C++ MCP (`mcp_cpp.md`) and the questions on the
    data for Lizzie (`note_for_Lizzie.md`);
  - opened PR #102.
- **Where:** branch `attribution`, `ae5ffa6` (fix), `7ae85bb` (notes); PR
  #102 into `dev`.
- **Result:** of 21,147 polygons, the 62 that changed are the hulls with a
  repeated vertex; +0.8% instructions on 10,000 tracks.
- **Decisions** (Andrea): open the PR; do the fix; park the C++ MCP; no `cph`
  roles; the data questions go to Lizzie.
- **Notes changed:** `mcp_cpp.md` and `note_for_Lizzie.md` (new), the report,
  `README.md`, `summary.md`, `handover.md`.

## 2026-11-18 (manica01): code attribution and licence audit

- **Done:** audited the package and the repository for borrowed code and
  licence problems (scan against 18 upstream packages, three comparing
  agents, history), then fixed what Andrea approved. Rewrote `dist_fast()`
  (from trip, GPL-3 only), the MCP helpers (from amt, GPL-3 only) and the
  LoCoH convex hulls (from Wikibooks, CC BY-SA). Added notices and credits:
  gganimate (MIT), PNPOLY, GEOS/JTS, and the move2 authors. Removed
  `dev_notes/explorations/temp/`. An independent agent verified every commit.
- **Where:** branch `attribution` (local), `8b2960b`..`23780f7`; report
  `dev_notes/code_review_attribution_2026-11.md`.
- **Result:** identical results. MCP is 15% faster on many tracks; LoCoH
  needs up to 8x less memory (`"r"` on 1 M locations now runs, in 32.6 GB;
  `dev` was killed above 94 GB). R CMD check: 0 errors and 0 warnings.
- **Decisions** (Andrea): rewrite the GPL-3 and CC BY-SA code with credit to
  the methods; add `inst/COPYRIGHTS` and `ctb` credits; remove `temp/`; the
  data later.
- **Notes changed:** `code_review_attribution_2026-11.md` (new),
  `README.md`, `summary.md`, `handover.md`.

## 2026-11-16 (laptopX1): PR #101 for the FPT review

- **Done:** opened PR #101, `codereview_fpt` into `fpt`; deleted the local
  `codereview_fpt_speedup` (merged into `codereview_fpt`).
- **Notes changed:** `summary.md`, `handover.md`, `progress.md`.

## 2026-11-16 (laptopX1): review of the first passage time functions (`fpt`)

- **Done:** reviewed Lizzie's `fea842f` on 12 real datasets; the FPTs equal
  `adehabitatLT::fpt()` exactly. Fixed 5 bugs, sped up the C++ search (9× on
  72k fixes, about linear in track length), set three new defaults, rewrote
  the examples, and added the article "Area-restricted search with first
  passage time". Three verifying agents checked every commit; the second and
  third found two bugs introduced by the review, both fixed.
- **Where:** branch `codereview_fpt` (pushed, no PR); report
  `dev_notes/code_review_fpt_2026-11.md` there. R CMD check OK (1,694 tests).
- **Decisions** (Andrea): merge the speed-up; default radii per track or
  group; a radius needs half of the locations (`min_prop_valid = 0.5`, rather
  than 30 events); the highest peak as default method.
- **Notes changed:** `summary.md`, `handover.md`, `progress.md`, `README.md`.

## 2026-11-16 (laptopX1): wrap-up, Andrea's last decisions

- **Done:** recorded Andrea's last decisions, and wrote the design note
  `isopleths.md` (#82). CI passes all 9 jobs on all six PRs (#95–#100). All
  the home range test files pass locally on `iso_empty_levels`.
- **Where:** branch `dev_notes` (PR #99).
- **Decisions** (Andrea):
  - no `select_by_meta()`;
  - the table of UDs of `hr_tt_dbbmm()` still leaves out tracks too short
    for `window_size`;
  - MCP and LoCoH groups with too few locations still give an error.
- **Notes changed:** `summary.md`, `handover.md`, `metadata_and_events.md`,
  `isopleths.md` (new), `README.md`.

## 2026-11-16 (laptopX1): isopleths that cannot be drawn (#82)

- **Done:** every isopleth that cannot be drawn is kept as a row, with an
  empty geometry, an `NA` area, and a warning that gives the reason and a
  remedy. This covers the KDE-based isopleths, MCP and LoCoH home ranges with
  no area, and `hr_tt_dbbmm()` tracks too short for `window_size`. Levels
  such as `1/3` are no longer rounded.
- **Where:** branch `iso_empty_levels`, 7c171d6, PR #100, stacked on #98.
- **Result:** the new tests fail on the old code. The test files of
  `hr_tt_ud_iso`, `hr_tt_mcp`, `hr_tt_locoh` and `hr_tt_dbbmm` pass; the
  rest is left to CI. The issue's example no longer fails with the default
  binned KDE (#94), only with `method = "exact"`.
- **Decisions:** the rule itself (Andrea). Area `NA` rather than 0 for empty
  MCP and LoCoH polygons (Claude, applying the rule). The table of UDs of
  `hr_tt_dbbmm()` still leaves out short tracks: a question for Andrea.
- **Notes changed:** `summary.md`, `handover.md`.

## 2026-11-16 (laptopX1): Andrea's decisions on #92, and dev_notes/

- **Done:**
  - #96: the package code now calls `colname_track_id()` and
    `colname_time()` (32 calls in `R/`, 16 in the tests).
  - #97: `show_meta<-` runs the duplicate check; a grouping column stays in
    the events; `.keep = TRUE` is soft-deprecated, and `lifecycle` is added
    to Imports.
  - #98: `meta_columns` restricts the metadata columns that the geoms add.
  - Set up `dev_notes/`: the notes and explorations moved out of `data-raw/`,
    the two move2utils drafts were copied from `move2utilsbug`, and the move2
    issue was drafted.
- **Where:**
  - `colname_functions` 9d68108;
  - `no_duplicated_columns` 0ceed7d (merge), c65b270, df65a5d;
  - `geom_meta_columns` 779473d (merge), f6edee3;
  - branch `dev_notes`, PR #99.
  - The stacked branches merge the earlier ones, as force pushes were
    blocked.
- **Result:** the test files of every changed function pass locally. Only
  single test files were run, as tidygenclust timed jobs overnight; the full
  checks are left to CI.
- **Decisions** (Andrea): use the new names everywhere; check in the setter;
  keep `.meta` with a warning; soft-deprecate `.keep = TRUE`; add a
  `meta_columns` argument to the geoms; set up `dev_notes/`. Claude chose
  "0.3.0" as the deprecation version and `character(0)` for "none", since
  `c()` is `NULL` in R.
- **Gotcha:** lintr's `object_usage_linter` resolves functions in the
  *installed* tidytracks. Run `pkgload::load_all()` before
  `lintr::lint_package()`, or new internal functions show up as false lints.
- **Notes changed:** all of `dev_notes/` (new).

## 2026-11-15 (laptopX1): #92 items 1–4 in four stacked PRs

- **Done:**
  - `group_by_meta()`, which moves the grouping columns to the events;
  - typed group keys in the `hr_tt_*()` results, with no `group_id`;
  - `sf` tests of `filter_by_meta()`;
  - `colname_*()`;
  - one column per table in `tt_read_data()`, `tt_split_trips()` and the
    column movers;
  - metadata columns in the geoms.
- **Where:** PRs #95, #96, #97 and #98 into `dev`, stacked; merge them in
  that order.
- **Result:** local `R CMD check` of #95: 0 errors, 0 warnings, 0 notes. CI
  passed on all four PRs.
- **Decisions** (Andrea): scope (item 3 first, then the others); move the
  columns rather than copy them; keys only in the `hr_tt_*()` results, fixed
  in the same PR; merge in PR order.
- **Notes changed:** none; this entry was written on 16 Nov from the session.

## Before 2026-11-15: merged work, from git history

- #94 (13 Nov): faster binned KDE and LoCoH.
- #93 (11 Nov): CI cancels superseded runs, plus a check without suggested
  packages.
- #91 (10 Nov): `tt_split_trips()` buffers.
- #89, #87 (28–30 Oct): benchmarks.
- #88, #86 (28–29 Oct): code review 2, its fixes and the move2utils
  wrappers. Its open issues are in `codereview_2026-10.md`.
- #84 (27 Oct): ctmm, see `ctmm_integration.md`.
- #85 (27 Oct): new track functions.
- #79 (21 Oct): release 0.2.1.

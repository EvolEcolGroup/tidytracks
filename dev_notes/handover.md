<!-- shags_example.csv was removed and replaced with simulated data, inst/extdata/shag_tracks.csv (renamed from shags_sim.csv, #90) (Dec 2026) -->

# tidytracks: handover

Updated 2026-12-01 (manica01); task 13 on 2026-12-04 and 2026-12-07; task
14 and its branches on 2026-12-03, 2026-12-08 and 2026-12-10; task 15 (the
release, done) on 2026-12-11, with the PRs merged since (tasks 4, 5, 13, 14);
task 16 and the branches on origin on 2026-12-16 (laptopX1gen14); tasks
16-20 and the animation branches on 2026-12-19 (laptopX1gen14); tasks
18, 20 and 21 (PR #135, Lizzie's options, CRAN) on the evening of
2026-12-19, and their CI and the BMP benchmark that night
(laptopX1gen14); timestamp warnings on `animation_options` on 2026-12-21
(laptopX1gen14). "Local"
branches and worktrees are those on manica01; the laptop has only `dev`,
`main` and `for_anonim`. For the next session: read this and
`summary.md` first. History is in `progress.md`; designs are in the topic
documents listed in `README.md`.

## Branches

| branch | purpose | base | pushed | merged |
|---|---|---|---|---|
| `trim_dependencies` | drops foreach, purrr, scales, tidyr, patchwork and tidyterra from Imports (PR #133); worktree `~/git/tidytracks_trimdeps` on laptopX1gen14 | `dev` (`75e60e8`) | deleted on origin after the merge | yes (#133, 19 Dec) |
| `move2utilsbug` | two draft move2utils bug reports, now copied to `dev_notes/` | `main` | yes | no (no PR) |
| `fpt` | Lizzie: first passage time; reviewed in `codereview_fpt` | `dev` | yes | no |
| `codereview_fpt` | review of `fpt`: fixes, speed-up, new defaults, article; report in `dev_notes/code_review_fpt_2026-11.md` | `fpt` | yes | no (PR #101) |
| `add_iso8601_dttm` | Lizzie: auto-detection of ISO 8601 date-times in `tt_read_data()` (`ed1e4f3`) | `dev` (`19baa6e`) | deleted on origin | yes (#116, 11 Dec) |
| `iso8601_review` | review of `add_iso8601_dttm`; report in `dev_notes/code_review_iso8601_2026-12.md` | `add_iso8601_dttm` (`ed1e4f3`) | deleted on origin; local | yes (#116, 11 Dec) |
| `read_dttm_refactor` | the two branches above, plus the split into `R/read_date_times.R`; worktree `~/git/tidytracks_iso8601` | `iso8601_review` | deleted on origin; local, with its worktree | yes (#116, 11 Dec, `64e3e9c`) |
| `add_logo_and_sim_script` | Lizzie: logo, favicons, shag simulation script | `dev` | deleted on origin; local | yes (#117, 11 Dec, `c1955e9`) |
| `speed_up_anim_article` | Lizzie: the animations article without `basemaps` (a pre-projected basemap in `vignettes/articles/data/`), purrr pin removed (`433ab1b`) | `dev` (`d55b833`) | yes | no (in PR #135) |
| `render_animation` | `render_animation()` (parallel frames with futures), tests, the article section, the weekly gganimate-devel workflow; contains `animate_map_speed` and Lizzie's commit; `dev` merged in, 0.3.0.9004 | `animate_map_speed` | yes | no (PR #135 into `dev`, task 18) |
| `animate_map_speed` | faster `animate_map()` and the wake fix, the article back to 12-hour steps and medium land; `dev_notes/animation_speed.md` | `speed_up_anim_article` (`433ab1b`) | yes | no (PR #134 closed; in #135) |
| `animation_options` | Lizzie's options of `animate_map()` (`points = "current"`, `time_label` and label functions, layers that change over time, `geom_spatraster_time()`, timestamp regularity and overlap warnings), revised after her review, and an article section; `dev_notes/animation_options.md`; no version bump | `render_animation` (`5e01e91`, merged again at `c3d6270`) | yes | no (PR #136 into `render_animation`, task 20) |
| `cran-fixes-2026-12-19` | fixes for CRAN (R-hub workflow, `Additional_repositories`, no Rd links to move2utils, tests skipped on CRAN, a `\donttest{}` example, codecov URL) | `render_animation` (`5e01e91`) | yes (19 Dec, Andrea) | no (PR into `dev` once #135 is merged, task 21) |
| `for_anonim` | `main` plus a workflow that builds Windows, macOS and source packages into `bin/` (another session's), without `dev_notes/` (removed in `24d84c4`) | `main` (`9cc0a38` merged in, 11 Dec) | yes | — (not meant to be merged) |
| `get_data_ready_vignette` | Paul: vignette text (January 2026) | — | no longer on origin (16 Dec) | not recorded |
| `tt_and_move2_diffs` | Holly: wording (September 2026) | — | no longer on origin (16 Dec) | not recorded |

- **Merged into `dev`:** PRs #95–#100, #103–#111, #114–#118, #120, #121,
  #123 and #125–#127 (branches deleted on origin). `dev` was merged into
  `main` by #119 (0.3.0).
- **Also on `main` since 0.3.0, as separate commits:** #122 (= #123), #124
  (= #125), `d910acc` (= #126) and `971a509` (= #127). `dev` still merges
  into `main` without conflicts (checked 16 Dec).
- **`for_anonim`** does not have these commits of `main`.
- **Squash-merged:**
  - `attribution` (#102, 19 Nov, `a433574`) is deleted on origin, and still
    local;
  - `inbound` (#91) is gone from origin;
  - `kde_locoh_fast` (#94; its content is all in `dev`), `kde_fast`,
    `locoh`, `locoh_fast` and `benchmark-sizes` are local. Check each
    against `dev` before deleting it.

## Next tasks

The next steps of `summary.md`, in the same order and with the same labels.

### 1. **P1** [review] Review and merge PR #102 (done)

- Squash-merged into `dev` on 19 Nov (`a433574`). The local branch
  `attribution` is left to delete (task 6).

### 2. **P1** [andrea] Send Lizzie the note on the data

- **The note:** `dev_notes/note_for_Lizzie.md` (on `attribution` until #102
  is merged). It asks:
  - the owners, permissions, licences and citations of the shag data
    (`inst/extdata/shags_example.csv`, `data-raw/raw_csv/shag_*.csv`,
    `vignettes/articles/data/shags_*.csv`) and of the wandering albatross
    data (`vignettes/articles/data/wanderer_example_tracks.csv`);
  - whether to delete the two unused files in `inst/extdata/csv_files/`
    (done: removed, Nov 2026; the raw shag files too, archived outside the
    repo);
  - whether the raw albatross files in the git history must go (that would
    need a history rewrite).
- **Then (a Claude session):** record the answers (e.g. in
  `R/dataset_docs.R` or a note in `inst/extdata`, and in the vignettes), or
  replace or remove the data.
- **Done when:** each data set has a recorded source and licence, or is
  replaced.

### 3. **P3** [claude] Method citations and small credits

- The report, "Missing method citations" and "Small attribution items":
  - `hr_tt_kde()`, `hr_tt_ud_overlap()`, McConnell, the outlier functions,
    `tt_split_trips()`, the ctmm functions, the main vignette;
  - the Esri credit under the map and the animation of
    `vignettes/articles/animations.Rmd` ("Esri, Garmin, GEBCO, NOAA NGDC,
    and other contributors"; "Powered by Esri");
  - a note for the wild boar test data (`adehabitatMA::puechabonsp`,
    D. Maillard).

### 4. **P2** [review] Review and merge PR #103 (done)

- Merged into `dev` on 3 Dec. The decisions are in `dev_notes/units.md`;
  the branch `kde_units` is deleted on origin.

### 5. **P2** [review] Review and merge PR #104 (done)

- Merged into `dev` on 24 Nov; the branch `interpolate_empty` is deleted on
  origin.

### 6. **P3** [cleanup] Delete merged branches

- Delete the local branch `attribution` (squash-merged by #102).
- `inbound` and `duplicates` are already deleted on origin.
- Delete the local `iso8601_review`, `read_dttm_refactor` and
  `add_logo_and_sim_script` (merged by #116 and #117; deleted on origin),
  and remove the worktree `~/git/tidytracks_iso8601`
  (`git worktree remove ../tidytracks_iso8601`).
- Check, then delete, the local squash-merged branches (see "Branches").

### 7. **P1** [andrea] Send Lizzie the note on the FPT review

- The note is the Claude doc "FPT review: note to Lizzie" (private: share it
  first). It points her to the article
  (`vignettes/articles/first_passage_time.Rmd`) and to the report
  (`dev_notes/code_review_fpt_2026-11.md`), both on `codereview_fpt`.
- **Done when:** Lizzie has reviewed the branch and ticked the report's boxes,
  or listed what to change.

### 8. **P2** [review] Merge #101 (`codereview_fpt`) into `fpt`, then `fpt` into `dev`

- `codereview_fpt` is `fpt` plus the review: 28 commits, verified by separate
  agents. R CMD check was OK at `a27a29b` (1,694 tests, 0 lints).
- **Conflicts to expect:**
  - `.Rbuildignore` (`^dev_notes$` is in `dev` now);
  - the report must be added to `dev_notes/README.md`.
- The attribution audit found no copied code in `src/fpt.cpp` (an
  independent design on the definition of `adehabitatLT::fpt()`).
- **Done when:** `fpt` is merged into `dev`; then delete `codereview_fpt`
  and `fpt`.

### 9. **P2** [andrea] File the upstream reports

- Rerun the example in `move2_track_data_issue.md` with the latest move2, and
  update its output.
- File the move2 report (GitLab `bartk/move2`). Then file the two move2utils
  reports (MPCDF GitLab, mirrored at `move2universe/move2utils`), unless they
  are filed already.
- Then delete `move2utilsbug`.

### 10. **P2** [decide] Code review 2: open issues

- Read `codereview_2026-10.md`, and pick the items to fix. A fix is one
  branch from `dev` per item, with a test, and a NEWS bullet.

### 11. **P3** [claude] Check the review items that #95 may have fixed

- **Branch:** `dev` (#95 is merged).
- **Do:** try `event_ud_level()` with a one-row table of UDs and events of
  several tracks, and `hr_tt_ud_overlap()` on a table grouped by a factor.
  Mark the items as fixed in `codereview_2026-10.md`, or file issues.

### 12. **P3** [decide] Later ctmm analyses

- See `ctmm_integration.md`, "Later: further analyses built on the model
  table".

### 13. **P2** [review] Review `duplicates`; then the article (done)

- PR #115 (`duplicates` into `dev`, with the article's duplicates section
  rewritten with `event_flag_duplicates()` and `tt_remove_duplicates()`) was
  merged on 10 Dec (`da8593a`). Notes: `dev_notes/duplicates.md`. Left: the
  comment on #90 that the decision of `9744f53` is reversed, if not made.

### 14. **P2** [review] Review and merge PR #116 (ISO 8601 date-times) (done)

- Merged by Lizzie on 11 Dec (`64e3e9c`). Its branches are left to delete
  (task 6). The notes below are kept for reference.

- **What it is:** PR #116 (`read_dttm_refactor` into `dev`, worktree
  `~/git/tidytracks_iso8601`) carries Lizzie's `add_iso8601_dttm`
  (`ed1e4f3`), the 43 commits of the review (`iso8601_review`, whose PR
  #112 was closed on 8 Dec as superseded), and three commits that split
  the date-time code out of `tt_read_data()` into `R/read_date_times.R`
  (moved unchanged; new internal `check_format_date_time()` and
  `parse_date_time_column()`) and add the help page `?datetime_formats`.
- **Read:** the examples in PR #112 (before and after), then
  `dev_notes/code_review_iso8601_2026-12.md`: "Changes in behaviour to
  check before merging", then the commits by area; then the three commits
  of the split, one per step (move, split, docs). NEWS.md lists the
  user-visible changes. Check that CI passes on Windows and macOS (only
  Linux was run locally).
- **Checks already done:**
  - the tests of each commit fail before it and pass with it;
  - seven independent agents verified the commits and hunted for bugs
    (results in the report);
  - the stress test (79 inputs) and the comparison of clock changes with
    the clock package (every zone, 1900-2036);
  - R CMD check on `692ffee` (the review's tip): 0 errors, 0 warnings,
    2,111 tests pass (1 skipped, emdist); on `f42c93f` (after the split,
    vignettes skipped): 0 errors, 0 warnings; `test_tt_read_data.R` passes
    unchanged after each commit of the split;
  - the benchmark against `7a726e1` (report, "Speed").
  - The scripts are outside the repository: the stress test was
    `stress_dates.R` in the session's scratchpad, now deleted. Ask Claude to
    rewrite it into `dev_notes/` if it is needed again.
- **Merged with `dev` (10 Dec):** `dev` at `da8593a` (after #106-#111,
  #114 and #115) merged in; the code merged without conflicts, `NEWS.md`
  is `dev`'s list plus the date-time bullets, and the living notes were
  rewritten from both sides. Version 0.2.1.9007.
- **Then:** tell Lizzie that her note on offsets and `time_zone` is
  answered by reading offsets as instants and using `time_zone` for the
  others.
- **Done when:** PR #116 is merged into `dev`; then delete
  `add_iso8601_dttm`, `iso8601_review` and `read_dttm_refactor` (local and
  on origin), and remove the worktree.

### 15. **P1** [review] Release 0.3.0 (done)

- **Released 11 Dec:** #118 (`release_0_3_0` into `dev`: `main` recorded
  as merged with `-s ours`, version 0.3.0, NEWS with "Breaking changes",
  README install lines); #119 (`dev` into `main`, `9cc0a38`; merged by
  Claude at Andrea's request, bypassing the required review as an
  organisation admin, without waiting for CI); GitHub release `v0.3.0` on
  `9cc0a38`, with the NEWS section as notes; #120, `dev` at 0.3.0.9000.
- **Merge commits only:** #78 (`dev` into `main`) had been squash-merged,
  which made `main` and `dev` diverge (129 conflicting files). Merge `dev`
  into `main` with a merge commit at the next release too.
- **`for_anonim`:** `main` merged in (`b89d9b5`; not a fast-forward, as it
  has the binary build commits; `.Rbuildignore` is `main`'s plus `^bin$`).
  The push triggers its `build-binaries.yaml`, which replaces `bin/`;
  another session looks after the binaries. `dev_notes/` was then removed
  from it (`24d84c4`; personal details), and must be removed again after
  each merge of `main` (see `.claude/CLAUDE.md`).
- **Websites:** the `main` and release builds were cancelled by the
  shared concurrency group; `dev` was built first, then the `main` build
  rerun (see `progress.md`).

### 16. **P3** [decide] `basemaps` in the animations article, and the purrr pin

- **Why:** purrr 1.3.0 removed `lift_dl()`; `slippymath` 0.3.1 still calls
  it, so `basemap_terra()` fails
  (`vignettes/articles/animations.Rmd`, chunk `download_bmap`).
  `.github/workflows/pkgdown.yaml` pins `cran::purrr@1.2.2`.
- **If `slippymath` is fixed on CRAN**
  (<https://github.com/MilesMcBain/slippymath/issues/17>): remove the pin.
- **If not:** get the map from another package, or save it as a file in the
  repository; drop `basemaps` from Suggests; then remove the pin. Keep the
  Esri credit in mind (task 3).
- **Done when:** the website builds without the pin, on `dev` and `main`.
- **Resolved by Lizzie's `433ab1b`** (19 Dec, branch
  `speed_up_anim_article`: a stored basemap, `basemaps` out of Suggests,
  the pin removed). Done once that branch is in `dev` (task 18) and the
  website builds.

### 17. **P2** [review] Review and merge PR #133 (fewer dependencies) (done)

- **Merged** into `dev` on 19 Dec (merge commit), at Andrea's request.
- **Left:** a move2 report (below); remove the worktree
  `~/git/tidytracks_trimdeps` on laptopX1gen14 and the local branch.
- **Empty objects, upstream:** move2 0.6.0's `mt_time_lags()`
  (`event_interval()`), `mt_azimuth()`, `mt_track_lines()`
  (`track_lines()`), `to_move()` and `mt_is_time_ordered()` fail on an
  object without events ("Not all tracks are grouped"). tidytracks works
  around it in `event_azimuth()` and `check_time_ordered()`; the re-exports
  still fail. Andrea to report it (with the upstream reports of task 9).


- **What it does:** one commit per package. foreach loops become
  `lapply()`; purrr calls become `Map()`/`lapply()`; tidyr's `unite()` becomes
  `paste()`, and its `unnest()` in `isopleth_table()` (`R/hr_tt_ud_iso.R`)
  becomes repeated rows bound to `vctrs::vec_rbind()`; `scales::alpha()`
  becomes `set_alpha()` (`R/shadow_wake_build.R`);
  `autoplot.hr_tt_ud_tbl()` is a faceted ggplot with `geom_raster()` and
  `coord_sf()`, without patchwork and tidyterra.
- **Checked:** `isopleth_table()` gives `identical()` results on the 27
  calls of the home-range tests; `set_alpha()` matches `scales::alpha()` on
  603 colours; `autoplot()` of three UDs of 167 million cells takes 2.2 s
  (2.8 s before); R CMD check clean (0 errors, 0 warnings).
- **Gotcha:** `coord_sf()` must not get `default_crs`: with it, ggplot2
  draws `geom_raster()` as one rectangle per cell (33 s instead of 2 s).
- **Not done:** no before/after benchmark of `tt_split_trips()` or the
  home-range functions (`lapply()` has less overhead than foreach).
- **Version:** #133 merged first at 0.3.0.9003, so the
  `speed_up_anim_article` PR must bump to 0.3.0.9004.

### 18. **P2** [review] Review and merge PR #135 (`render_animation` into `dev`)

- **Opened 19 Dec**, Lizzie reviewing; #134 closed with a link to it.
  `dev` was merged in (`504aff3`), and bumped to 0.3.0.9004 (`5e01e91`);
  R CMD check: 0 errors, 0 warnings. Then `c3d6270`: png frames with cairo
  on Windows (2.6 times faster; it comes after the bump, as the branch was
  under review). CI passes on all five platforms, Windows included (the
  tests compare frames with gganimate's, with the same type on both), but
  codecov/patch (88.8% of the new lines covered, target 95.1%; not
  required by the ruleset). The steps below are done;
  left: the review and the merge (merge commit), then the website of `dev`
  without the purrr pin (task 16).

- **Andrea (19 Dec):** `trim_dependencies` (#133, another session) merges
  first. Then merge `dev` into `render_animation`, and open one PR into
  `dev` with all the animation work: Lizzie's article commit (`433ab1b`),
  the faster `animate_map()` (#134, then closed with a link), and
  `render_animation()`. Lizzie as reviewer. The description is drafted
  from #134's and the renderer's (sections 1-3).
- **At the merge:** bump to 0.3.0.9004 (#133 takes .9003) and merge the
  NEWS items; #133 drops tidyterra from Imports: make the tidyterra parts
  conditional (`skip_if_not_installed("tidyterra")` in the two-worker test
  of `test_render_animation.R`; the article and the benchmark scripts use
  it too); check the comments of `R/render_animation.R` that name it.
- **Then:** `devtools::test()`, R CMD check, lint; push; open the PR.
- **Done when:** the PR is merged; the website of `dev` builds without the
  purrr pin (task 16).

### 19. **P3** [decide] Background image for static layers?

- Draw the static layers under the tracks into one image per animation:
  at most ~20% faster (medium land in the first animation), ~5% in the
  year-long one. Frames need only look similar (Andrea, 19 Dec). Details in
  `dev_notes/animation_speed.md` ("Open questions").

### 20. **P2** [review] Review and merge Lizzie's animation options (`animation_options`)

- **What:** Lizzie's three wishes (19 Dec): `animate_map(points =
  "current")` (big points at the heads of thin trails), `time_label` (a
  column of labels, e.g. "Day 3") and `label_format` as a function, and
  layers that change over time, shown at the time closest to each frame (a
  column named as the time column of the tracks, or
  `geom_spatraster_time()` for a raster with `terra::time()`). Built one
  commit each, then revised after Lizzie read them (`heads` became
  `points`, `time`, which aligned the animals, became `time_label`, latest
  time became closest time, as moveVis; Andrea's choices), with the
  article teaching both ways of labelling. Design and decisions:
  `dev_notes/animation_options.md`.
- **PR #136** into `render_animation` (Andrea's plan), so it joins #135,
  Lizzie reviewing; `render_animation` merged in (`ef3a557`). If #135
  merges first, GitHub moves the PR to `dev`: then add a version bump as
  its last commit.
- **Checked:** the animation tests (each changed test fails on the code
  before the review), the two-worker test of a changing layer on the
  installed branch, lint, spelling, the examples, frames looked at, the
  article rendered (58 s; its animation checked frame by frame). On 21 Dec,
  added `check_animation_timestamps()` (`6923efc`): warns on irregular
  within-track timestamps or when fewer than 75% of overlapping timestamps
  are shared across tracks; `devtools::check(vignettes = FALSE)` gives 0
  errors, 0 warnings, 0 lints, 0 spelling issues. CI
  passes on all platforms but codecov/patch (94.2%, target 94.8%), after
  `e56c81e`: `.lintr` no longer runs `object_usage_linter` on
  `vignettes/articles` (it loaded `av`, whose ffmpeg libraries the lint
  job lacks).
- **BMP frames instead of PNG** (Andrea asked, 19 Dec): dropped, see
  `animation_speed.md`.
- **Done when:** merged; the PR description answers Lizzie's notes point
  by point.

### 21. **P2** [claude] CRAN submission: the PR of `cran-fixes-2026-12-19`

- **Andrea (19 Dec):** prepare for CRAN off the animation work; the version
  and the NEWS heading change when merging into `main`; add R-hub;
  move2utils on our r-universe until it is on CRAN (done, `b0b39d3` in
  `EvolEcolGroup/evolecolgroup.r-universe.dev`).
- **Branch** `cran-fixes-2026-12-19` (from `5e01e91`): 7 commits, listed
  in `progress.md`, plus `test_hr_tt_akde.R` skipped on CRAN (Andrea, 19
  Dec). Pushed at Andrea's request; it merges cleanly into
  `render_animation`, `animation_options` and `dev` (checked 19 Dec).
- **Andrea (19 Dec):** open its PR into `dev` once #135 is merged, with a
  version bump as its last commit (after #136's, if that merges first);
  then run win-builder again on `dev`.
- **win-builder:** 727 s before the fixes (limit 600 s; tests 318 s,
  examples 80 s); 558 s on `8303711`, with the fixes (tests 161 s,
  examples 73 s, vignettes 38 s, R code 34 s, manual 24 s). Status: 1
  NOTE (new submission; the version; `Remotes`; move2utils in
  `Additional_repositories` "not available": r-universe only started
  building it at 22:07 UTC, after the check at 21:00).
  Locally, without move2utils (as on CRAN), the tests took 70.7 s; the
  skips save ~37 s of it (akde_pop 27.3 s, render_animation 11.1 to 4.3 s,
  ctmm_tt_fit 5.9 to 3.4 s): ~545 s expected on win-builder (about 4.5
  times slower). It came out at 558 s: ~40 s of margin, less once
  `animation_options` adds its tests. `test_hr_tt_akde.R` (5-6 s here,
  ~25 s there) is now skipped on CRAN too; if still tight,
  `test_animate_map.R` (3.4 s).
- **Left:**
  - check that r-universe built move2utils (run
    <https://github.com/r-universe/evolecolgroup/actions/runs/50545797239>,
    started 22:07 UTC on 19 Dec) and that pak installs it from
    `Additional_repositories`, then drop `Remotes` (a NOTE);
  - `cran-comments.md` (and `^cran-comments\.md$` in `.Rbuildignore`):
    new submission; move2utils in `Additional_repositories`; the
    deprecated aliases (`?tidytracks-deprecated`) have no examples;
  - R-hub runs only once `rhub.yaml` is on `main`;
  - the version and NEWS heading at the merge into `main`.

## Desktop queue

None.

## Backlog

- **Not installed on manica01:** emdist (1 test skipped); ask Andrea
  before installing it. move2utils 0.4.6 was installed on 19 Nov (with
  Andrea's approval).
- **MCP in C++:** parked by Andrea on 19 Nov. The design and the numbers
  are in `mcp_cpp.md` (about 10x faster on many tracks, but different
  vertices from `chull()` in nearly collinear sets).
- **Bugs found by the attribution verifier, also on `dev`:**
  - an s2 error of `hr_tt_locoh()` on rounded lon/lat;
  - `shadow_wake_build(wrap = )` has no effect;
  - `locoh_cpp()` reads out of bounds on empty input (not reachable from
    `hr_tt_locoh()`).
- **LoCoH speed-ups** (attribution report, "Speed-ups not done"):
  - do not store the neighbour sets of `"r"`, which are most of its memory
    now (32.6 GB for 1 M locations);
  - make the k-nearest-neighbour heap of `"a"` faster (about half of its
    time).
- **FPT review:** 5 minor findings (report, "Findings not fixed").
- **`hr_tt_ud_iso()` and the KDE isopleths:** a grouping variable named
  `level`, `area` or `geometry` clashes with the result columns (predates
  #92).
- **Documentation:** the documentation review (#90), and the data cleaning
  vignette (#65).
- **#81** (McConnell interpolation): fixed by PR #104 (merged 24 Nov).

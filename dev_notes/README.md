# tidytracks: developer notes

Notes for developers and Claude sessions; not part of the built package
(`.Rbuildignore`), and not linted (`.lintr`). Scripts that build the
package's data stay in `data-raw/`.

## Living documents

- [summary.md](summary.md): status and next steps, for Andrea.
- [handover.md](handover.md): branches and next tasks, for the next session.
- [progress.md](progress.md): log of major activity, newest first.

## Design

- [units.md](units.md): arguments that are distances must be `units`
  objects, and how they are converted to the units of the coordinates; the
  home range functions need projected (ideally equal-area) data (PR #103).
- [metadata_and_events.md](metadata_and_events.md): the rule that only the
  track id is in both the events and the metadata, and the functions that
  keep it (#92, PRs #95–#98).
- [isopleths.md](isopleths.md): isopleths that cannot be drawn are kept as
  empty rows with a warning (#82, PR #100).
- [ctmm_integration.md](ctmm_integration.md): plan and decisions for the
  ctmm models (#84), and the later analyses.
- [duplicates.md](duplicates.md): `event_flag_duplicates()` and
  `tt_remove_duplicates()`, the decisions (names, `TRUE` = duplicate,
  located events win) and the benchmark against `move2::mt_unique()`
  (script and data in `duplicates/`).
- [animation_speed.md](animation_speed.md): why `animate_map()`
  animations were slow, what made them faster (no tweening with a frame per
  time step, static layers drawn once, the wake fix), the benchmarks
  (scripts in `animation_speed/`), the parallel renderer, png frames with
  cairo on Windows, and BMP frames (tried, dropped).
- [animation_options.md](animation_options.md): Lizzie's three options of
  `animate_map()` (`points = "current"`, labels from `time_label` or a
  function, layers that change over time with `geom_spatraster_time()`):
  syntax, decisions (with Lizzie's review), moveVis compared, how they work
  (branch `animation_options`).
- [mcp_cpp.md](mcp_cpp.md): a parked design for computing the MCPs in C++
  (about 10x faster on many tracks), and why it was parked.

## Reviews

- [codereview_2026-10.md](codereview_2026-10.md): open issues of code review
  2 (#86) that need a decision.
- [code_review_attribution_2026-11.md](code_review_attribution_2026-11.md):
  audit of code borrowed from other packages and of licences (branch
  `attribution`): the rewrites, notices and credits, and the data, citation
  and speed-up findings not fixed.
- [code_review_iso8601_2026-12.md](code_review_iso8601_2026-12.md): review
  of the date-times of `tt_read_data()` (Lizzie's ISO 8601 branch
  `add_iso8601_dttm`), with the stress test, the fixes on `iso8601_review`,
  the decisions, the checks and the findings not fixed.

- `code_review_fpt_2026-11.md` (on branch `codereview_fpt` until it is
  merged): review of the first passage time functions (`fpt`), with the
  fixes, the new defaults, the checks and the findings not fixed.

## Notes for collaborators

- [note_for_Lizzie.md](note_for_Lizzie.md): the owners, permissions and
  licences needed for the shag and wandering albatross data, and the unused
  data files in `inst/extdata/csv_files/`.

## Upstream bug reports (drafts)

- [move2_track_data_issue.md](move2_track_data_issue.md): move2
  `group_by_track_data()` and `filter_track_data()` with `sf` track data or
  columns in both tables.
- [move2utils_bridge_kernels_issue/](move2utils_bridge_kernels_issue/README.md):
  out-of-bounds write in the Brownian bridge kernels of move2utils, with a
  patch and reproduction scripts.
- [move2utils_clean_track_thresholds_issue.md](move2utils_clean_track_thresholds_issue.md):
  move2utils `mt_clean_track()` ignores three thresholds with several tracks.

## Explorations (moved from `data-raw/`)

Notebooks and scripts written while developing the package. Some may no
longer run against the current code.

- [explorations/kde_longlat_units.Rmd](explorations/kde_longlat_units.Rmd)
  (Lizzie, 19 Nov 2026): how much a KDE computed in degrees distorts the
  home range, by latitude; it led to the error for longitude/latitude data
  (`units.md`). It no longer runs as it is, since that error.
- [explorations/kde_example_data_bba.R](explorations/kde_example_data_bba.R)
  (with its `.rds` data): where `hr_tt_kde()` breaks with a small bounding
  box or a coarse resolution.
- [explorations/kernel_overlaps.Rmd](explorations/kernel_overlaps.Rmd):
  benchmark of the kernel overlap functions.
- [explorations/kernel_randomisation.Rmd](explorations/kernel_randomisation.Rmd):
  a copy of the main vignette, extended with tests of the overlap between the
  UDs of males and females (a Mantel test, and an unfinished randomisation).
- [explorations/move2utils.Rmd](explorations/move2utils.Rmd): draft article,
  "Using move2utils with tidytracks".
- [explorations/tt_regular_time.R](explorations/tt_regular_time.R),
  [explorations/ud_overlap.R](explorations/ud_overlap.R): early versions of
  `tt_regular_time()` and `hr_tt_ud_overlap()`.
- [explorations/old/](explorations/old/): early notebooks on UDs, kernels and
  reading data.

## Helper scripts

- [helper_functions/](helper_functions/): checks of the docs (examples,
  returns), CRAN submission steps (`submitting_to_cran.R`), styling, and
  re-saving `.rds` files. Run them from the root of the package.

# tidytracks: summary

Updated 2026-12-01 (manica01); duplicated time stamps on 2026-12-04 and
2026-12-07; the ISO 8601 section on 2026-12-03 and 2026-12-10; release 0.3.0
on 2026-12-11, with the PRs merged since; r-universe and the website on
2026-12-16 (laptopX1gen14); faster animations and fewer dependencies (PR
#133) on 2026-12-19; PR #135, Lizzie's animation options and CRAN on the
evening of 2026-12-19, and their CI that night; `animate_map()` timestamp
warnings on 2026-12-21.
tidytracks has no jobs in
dramanica/claude_jobs: its work is tracked in its own GitHub issues, so the
sections below are by line of work, not by job.

## Fewer dependencies (PR #133, merged 19 Dec)

**Status.** PR #133 (`trim_dependencies` into `dev`, 0.3.0.9003) removes
six packages from Imports (24 to 18): foreach, purrr, scales, tidyr,
patchwork and tidyterra, each used for one or two simple functions. A fresh
install needs 12 fewer packages. tidyr and tidyterra move to Suggests for
the articles. `autoplot()` of UDs is now one faceted ggplot (titled panels,
shared colour scale, UDs above 500,000 cells sampled) rather than a
patchwork. Each replacement is tested against the function it replaces.
Bugs fixed on the way: clear errors for empty tables of UDs and for
`hr_tt_kde()` without locations; move2 objects without events in
`event_azimuth()`, `track_duration()`, `track_tot_distance()`,
`track_summary_stats()` and the time-order check. Merged into `dev` by
Claude at Andrea's request; `speed_up_anim_article` must now re-bump.

**Next steps**
- [x] **P2** [review] Merge PR #133. *Done: merged 19 Dec, at Andrea's request.*
- [ ] **P3** [andrea] Report to move2 (0.6.0): `mt_time_lags()`, `mt_azimuth()`, `mt_track_lines()`, `to_move()` and `mt_is_time_ordered()` fail on an object without events with "Not all tracks are grouped".

## Release 0.3.0 (released 11 Dec)

**Status.** 0.3.0 is on `main` (#119, `9cc0a38`) and tagged `v0.3.0`
(GitHub release, notes from NEWS); `dev` is at 0.3.0.9000 (#120). #118
recorded `main` as merged into `dev` (no file changes), and #118 and #119
were merge commits, so the two share `94473c4` and the next `dev` into
`main` merges cleanly: keep merging with merge commits, never squashes. `for_anonim` has
`main` merged in (`b89d9b5`), and `dev_notes/` removed (`24d84c4`); its
binaries in `bin/` are another session's. Both websites were rebuilt
after the release.

**Next steps**
- [x] **P1** [review] Merge PR #118 into `dev`, then `dev` into `main` (merge commits). *Done: #118 and #119, 11 Dec; #119 merged by Claude at Andrea's request, bypassing the required review, without waiting for CI.*
- [x] **P2** [claude] Tag `v0.3.0`, then bump `dev` to 0.3.0.9000. *Done: release `v0.3.0`; #120, 11 Dec.*

## r-universe and the website build (16 Dec)

**Status.** tidytracks is on r-universe
(<https://evolecolgroup.r-universe.dev/tidytracks>), which builds `main`
(0.3.0), with binaries for Windows and macOS. The README of `main` and `dev`
gives it as the first way to install (#126), and both websites show it.
purrr 1.3.0 (CRAN, 15 Dec) removed `lift_dl()`, which `slippymath` still
calls (used by `basemaps` in the animations article), so every website build
failed. The pkgdown workflow now pins purrr to 1.2.2 (#127), and both sites
build. Readers who run the article with purrr 1.3.0 still get the error.

**Next steps**
- [ ] **P3** [decide] Stop using `basemaps` in the animations article, or wait for `slippymath`? Recommended: replace it if slippymath#17 is still open at the next release (`slippymath` has not changed since 2019). Either way, then drop the purrr pin. *Resolved by Lizzie's `433ab1b` (stored basemap, pin removed), once `speed_up_anim_article` is in `dev`.*

## Faster animations, parallel rendering and Lizzie's options (PR #135)

**Status.** PR #135 (`render_animation` into `dev`, 0.3.0.9004, Lizzie
reviewing) makes `animate_map()` animations about twice as fast on one
core, and adds `render_animation()`, which draws the frames on several
cores, Windows included: the article's year-long animation went from 145 s
to 27 s on four cores (laptop, indicative). Lizzie's three wishes are on
`animation_options`, with a PR into `render_animation`, revised after her
review: points at the heads of thin trails (`points = "current"`), labels
from a column (`time_label`) or a function ("Day 3"), layers that
change under the tracks, shown at the closest time as in moveVis (e.g.
monthly sea ice; `geom_spatraster_time()` for rasters), and warnings when
track timestamps are irregular or poorly shared across concurrent tracks
(< 75% of overlapping timestamps). On Windows, frames
are drawn with cairo (2.6 times faster than R's default device); both PRs
pass R CMD check on all platforms. BMP frames were tried and dropped (4%
faster to draw, but 40 times larger videos).
Details in `animation_speed.md` and `animation_options.md`.

**Next steps**
- [x] **P2** [claude] After #133: merge `dev` into `render_animation`, open the PR into `dev` with Lizzie as reviewer, close #134. *Done: PR #135, 19 Dec.*
- [ ] **P2** [review] Merge PR #135 (merge commit), then check that the website of `dev` builds without the purrr pin.
- [ ] **P2** [review] Merge the PR of `animation_options` (Lizzie's options) into `render_animation`; if #135 is merged first, the PR goes to `dev` and needs a version bump.
- [ ] **P3** [decide] Draw the static layers into one background image (at most ~20% faster with detailed land)?

## CRAN submission (preparation, 19 Dec)

**Status.** A CRAN check of `5e01e91` gives 0 errors and 0 warnings, only
notes. win-builder took 727 s, over CRAN's limit of 10 minutes; seven fixes,
mostly skipping the slowest tests on CRAN, are on the local branch
`cran-fixes-2026-12-19` (pushed), and its second run took 558 s, with 1 NOTE (new
submission, version, `Remotes`, move2utils). That leaves only ~40 s of
margin, before `animation_options` adds tests. move2utils is named in
`Additional_repositories`; our r-universe started building it at 22:07 on
19 Dec, after win-builder looked. The version and the NEWS heading change
when `dev` merges into `main` (Andrea).

**Next steps**
- [x] **P2** [decide] Push `cran-fixes-2026-12-19`, with `test_hr_tt_akde.R` skipped on CRAN? *Done: pushed 19 Dec, at Andrea's request.*
- [ ] **P2** [claude] Once #135 is merged, open the PR of `cran-fixes-2026-12-19` into `dev` (version bump last), then run win-builder again.
- [ ] **P2** [claude] Write `cran-comments.md`; drop `Remotes` once pak installs move2utils from r-universe; run R-hub once `rhub.yaml` is on `main`.

## Duplicated time stamps (PR #115, merged)

New `event_flag_duplicates()` and `tt_remove_duplicates()` (4 Dec), which
reverse the decision of `9744f53` (on PR #106) to point users to
`move2::mt_unique()`.

**Status.** PR #115 (`duplicates` into `dev`, with the article rewritten)
was merged on 10 Dec (`da8593a`). `TRUE`
marks the duplicates, which `tt_remove_duplicates()` removes; the criteria
are those of `mt_unique()` (`subsets`, `first`, `last`, `sample`), with the
same flags on data without empty locations, but events with a location are
kept in preference to those without (Andrea's decisions). On a million
events it takes 0.04 s instead of 11.5 s (`subsets`; 0.21 s instead of 108 s
with 10% duplicated). Tests pass, and R CMD check gives 0 errors and 0 warnings.
Decisions and numbers: `dev_notes/duplicates.md`.

**Next steps**
- [x] **P2** [review] Review and merge PR #115 (`duplicates`). *Done: merged 10 Dec, `da8593a`.*
- [x] **P2** [claude] Rewrite the duplicates section of the reading and cleaning article with the new functions. *Done: `73e6184`, PR #115, 7 Dec*

## Attribution and licences (PR #102)

An audit of code borrowed from other packages, and of licences (18-19 Nov).

**Status.** PR #102 (`attribution` into `dev`) was squash-merged on 19 Nov
(`a433574`): 15 fix commits, plus the notes:

- **Rewrites:** the code copied from GPL-3-only packages (`dist_fast()` from
  trip; the MCP helpers from amt), which conflicted with `GPL (>= 3)`, and
  the LoCoH convex hulls adapted from Wikibooks (CC BY-SA). The rewrites
  give identical results; MCP is 15% faster and LoCoH needs up to 8x less
  memory.
- **Notices and credits:** the copyright notices of gganimate, PNPOLY and
  GEOS/JTS (new `inst/COPYRIGHTS`), and the gganimate and move2 authors as
  `ctb`.
- **Fix:** an s2 error of `hr_tt_mcp()` with duplicated lon/lat locations (a
  bug also on `dev`).

R CMD check gives 0 errors and 0 warnings; an independent agent verified
every commit. The report, `dev_notes/code_review_attribution_2026-11.md`,
lists the findings not fixed. The questions on the data are in
`dev_notes/note_for_Lizzie.md`; the C++ MCP is parked in
`dev_notes/mcp_cpp.md` (Andrea, 19 Nov).

**Next steps**
- [x] **P1** [review] Review and merge PR #102 (the report's list of commits); check that CI passes. *Done: squash-merged 19 Nov, `a433574`.*
- [ ] **P1** [andrea] Send Lizzie `dev_notes/note_for_Lizzie.md` (owners, permissions and licences of the shag and albatross data; the unused files in `inst/extdata/csv_files/`); then a session records the answers, or replaces or removes the data.
- [ ] **P3** [claude] Add the missing method citations, the Esri credit and the wild boar note (report, "Findings not fixed").

## Distances with units (PR #103, merged)

Arguments that are distances were read as plain numbers in the units of the
CRS (metres, feet or degrees, depending on the data); they must now be
`units` objects (19 Nov). Home ranges also need projected data (23 Nov).

**Status.** PR #103 (`kde_units` into `dev`, 15 commits besides the notes): `h` and `res` of
`hr_tt_kde()`, `res` of `hr_tt_akde()`, `n` (types `"r"`, `"a"`) and
`buffer` of `hr_tt_locoh()`, the buffers of `tt_split_trips()` and `uere` of
`ctmm_tt_fit()`; plain numbers give an error, and the `h`, `res` and `n`
columns have units. Since 23 Nov, `hr_tt_kde()` and `hr_tt_locoh()` also
give an error for longitude/latitude data (as the bridges already did),
which asks for an equal-area projection and gives one centred on the data;
since 1 Dec, so does `hr_tt_mcp()` (Andrea). The examples project
`example_tt` with `"+proj=laea +lon_0=-1 +lat_0=0"`. R CMD check gave 0
errors and 0 warnings on 23 Nov (2,047 tests pass); after the MCP commit,
the test files that call `hr_tt_mcp()` pass, and so does CI. The decisions are in
`dev_notes/units.md`.

**Next steps**
- [x] **P2** [review] Review and merge PR #103 (one commit per function; breaking changes listed in NEWS, including the lon/lat error of KDE, LoCoH and MCP); CI passes on the MCP commit. *Done: merged 3 Dec.*

## Events without a location in the cleaning functions (PR #104, merged; #81)

`flag_action = "interpolate"` filled in events that had no location before
cleaning, although they were not flagged (#81).

**Status.** PR #104 (`interpolate_empty` into `dev`, 1 commit, by another
session on 19 Nov), as decided in #81: `event_flag_mcconnell()` and
`event_flag_outliers()` flag events without a location (`FALSE`), as the
thinning functions already did, so `tt_clean_*()` interpolate, null or
remove them with the other flagged events. One change in results:
`flag_action = "remove"` (the default) now removes them. The changed test
files pass; it does not conflict with PR #103.

**Next steps**
- [x] **P2** [review] Review and merge PR #104 (one commit; the change of results of `flag_action = "remove"` is in NEWS); check that CI passes. *Done: merged 24 Nov.*

## Merged on 16-18 Nov: #92 and #82 (PRs #95–#100), developer notes (#99)

PRs #95–#98 (#92: the only column in both the events and the metadata is
the track id) and #100 (#82: isopleths that cannot be drawn are kept as empty
rows with a warning) are merged into `dev`, and so is #99 (`dev_notes/`).
#92 is closed, and so is #82 (19 Nov). The designs are in `metadata_and_events.md` and
`isopleths.md`.

**Next steps**
- [ ] **P3** [cleanup] On manica01 (`inbound` is already gone from origin): check, then delete, the local branches that were squash-merged (`attribution` by #102, deleted on origin; `kde_locoh_fast` by #94, whose content is all in `dev`; `kde_fast`, `locoh`, `locoh_fast`, `benchmark-sizes`).

## First passage time: review of `fpt` (branch `codereview_fpt`)

Lizzie's first passage time functions (`event_fpt()`, `track_fpt_profile()`,
`track_suggest_ars_scale()`; branch `fpt`), reviewed on 12 real datasets.

**Status.** Branch `codereview_fpt` (from `fpt`; PR #101 into `fpt`) holds
the review's fixes, an exact C++ speed-up (9× faster on a 72k-fix track,
about linear in track length), three new defaults decided by Andrea (radii per
track, at least half of the locations per radius, the highest peak), new
examples and the article "Area-restricted search with first passage time".
The FPTs equal `adehabitatLT::fpt()` exactly; R CMD check is OK (1,694
tests). Report: `dev_notes/code_review_fpt_2026-11.md` on that branch.

**Next steps**
- [ ] **P1** [andrea] Send Lizzie the note (Claude doc "FPT review: note to Lizzie", private until shared), so that she reviews `codereview_fpt`: the article, then the report's list of commits.
- [ ] **P2** [review] Merge #101 into `fpt`, then open a PR of `fpt` into `dev`: expect a small conflict in `.Rbuildignore` (#99 is merged), and add the report to `dev_notes/README.md`.
- [ ] **P3** [cleanup] Delete `codereview_fpt` once #101 is merged.

## Upstream bug reports

Drafts of reports for move2 and move2utils, ready to paste into their issue
trackers.

**Status.** There are three drafts in `dev_notes/`:
- `move2_track_data_issue.md`: `group_by_track_data()` and
  `filter_track_data()` fail with `sf` track data, or with columns in both
  tables (from #92);
- `move2utils_bridge_kernels_issue/`: an out-of-bounds write in the Brownian
  bridge kernels, with a patch;
- `move2utils_clean_track_thresholds_issue.md`: `mt_clean_track()` ignores
  three thresholds with several tracks.

The two move2utils drafts were copied from the unmerged branch
`move2utilsbug` (October 2026). It is not recorded whether they were filed.

**Next steps**
- [ ] **P2** [andrea] File the three upstream reports, or confirm that they are filed; rerun the move2 example with the latest move2 first. Then delete the branch `move2utilsbug`.

## Code review 2: open issues

Issues from the review of October 2026 (#86) that need a decision before a
fix.

**Status.** About 40 open items, by area, in `dev_notes/codereview_2026-10.md`.
Two related problems were filed as GitHub issues: #81 (PR #104) and #82
(fixed by #100, closed). #95 may have fixed two of the items, which are marked in the
document.

**Next steps**
- [ ] **P2** [decide] Go through `dev_notes/codereview_2026-10.md` and pick the items to fix, possibly together with the documentation review (#90).
- [ ] **P3** [claude] Now that #95 is merged, check the two items that it may have fixed (`event_ud_level()` with a one-row table of UDs; factor ids in `hr_tt_ud_overlap()`), and update the document.

## ctmm integration

The ctmm models (`ctmm_tt_fit()`, `hr_tt_akde()`, `hr_tt_akde_pop()`), merged
in #84.

**Status.** The plan, its decisions and its later analyses are in
`dev_notes/ctmm_integration.md`. It marks phases 1 and 2 as implemented,
plus the population UDs of phase 4 (`hr_tt_akde_pop()`). The other later
analyses (occurrence, ctmm overlap, speed, simulations) are not started.

**Next steps**
- [ ] **P3** [decide] Which of the later ctmm analyses in `dev_notes/ctmm_integration.md` to add, if any.

## Date-times of `tt_read_data()`: review of ISO 8601 (PR #116, merged)

Lizzie's branch `add_iso8601_dttm` (`ed1e4f3`) auto-detects ISO 8601
date-times. Andrea asked for a stress test that makes the parsing
bullet-proof (3 Dec).

**Status.** PR #116 (`read_dttm_refactor` into `dev`; worktree
`~/git/tidytracks_iso8601`) carries Lizzie's `add_iso8601_dttm`, the 43
commits of the review (`iso8601_review`; its PR #112 was closed on 8 Dec as
superseded by #116), and the split of the date-time code out of
`tt_read_data()` into `R/read_date_times.R`, with a new help page
`?datetime_formats` (8 Dec). `dev` (`da8593a`) was merged in on 10 Dec, and
the version bumped to 0.2.1.9007. The review's 43 commits:

- **31 fixes:**
  - offsets from UTC read as instants;
  - the 12-hour clock, and anything after the time;
  - numbers and unknown time zones;
  - clock changes;
  - dates alone among date-times;
  - `Date` and `POSIXlt` columns;
  - checks of `format_date_time`, and clearer errors.
- **2 speed-ups:** parsing is 1.6-4.5 times faster than on `ed1e4f3`.
- **Results:**
  - of 79 stress-test inputs, 12 were read silently wrong on `ed1e4f3`, and
    none on the tip;
  - skipped and repeated local times agree with the clock package in every
    time zone;
  - R CMD check on the tip `692ffee`: 0 errors, 0 warnings, 2,111 tests pass (1 skipped, emdist);
  - seven independent agents verified the commits: each test fails before its fix and passes with it, and their findings were fixed (the last round found nothing).

The report, `dev_notes/code_review_iso8601_2026-12.md`, lists the commits,
the changes in behaviour, the decisions (Andrea, 3 Dec) and the findings
not fixed.

**Next steps**
- [x] **P2** [review] Review and merge PR #116 (`read_dttm_refactor` into `dev`): the examples of the closed PR #112, the report's "Changes in behaviour" and commits, then the three commits of the split; tell Lizzie. Then delete `add_iso8601_dttm`, `iso8601_review` and `read_dttm_refactor`, and remove the worktree. *Done: merged by Lizzie, 11 Dec, `64e3e9c`; branches deleted on origin, still local (cleanup, handover task 6).*
- [x] **P3** [decide] Check that a `format_date_time` describes the whole value? *Done: Andrea, 3 Dec: leave it documented.*

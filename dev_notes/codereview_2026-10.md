# Code review 2: open issues

Issues found in the second code review (October 2026, PR #86), of the
package at `move2utils` (91cc6f3), that were not fixed, as they need a
decision. They were moved here from the review report (`codereview2.md`,
which was not kept in the repository), for later checks and thinking. Two
related problems were filed as GitHub issues (#81, #82); #95 (#92 item 3)
changed some of the code involved (marked below), and PR #103 (distances
with units) fixed three items (marked below).

## I/O

- tt_write_data() writes NA coordinates for events without a location, but
  tt_read_data() rejects them, so the round trip fails.
- tt_drop_units() ignores the metadata.
- tt_write_data() silently drops units.
- Metadata ids that match no track are silently left as NA.
- Date-time auto-detection ignores time-zone offsets.

## Metrics

- event_azimuth() fails for projected CRS.

## Cleaning

- tt_regular_time() stops the whole call when one track has a single
  location or never moves.
- `snap_times` snaps to UTC boundaries.
- event_flag_mcconnell() reads numeric time stamps as seconds.
- event_flag_mcconnell() can never flag the first two or last two
  locations of a track (as in the original algorithm), even with
  `check_first_last = TRUE`. When one of them is an outlier, good
  locations next to it are flagged instead. In the operations benchmark
  (1,000 tracks of 100 locations), 6 such outliers were missed and 37 good
  locations flagged; with the outlier second to last, up to 11 good
  locations in one track. This may deserve a note in the docs, or a
  different default.
- tt_split_trips():
  - It gives an unclear error without a CRS. (Fixed by PR #103: the buffers
    are checked first, and `x` without a CRS gets a clear error.)
  - A buffer without units is taken as CRS units. (Fixed by PR #103: the
    buffers must have units.)
  - It overwrites existing `trip_id`/`trip_type` columns.

## move2utils

- Upstream, `mt_clean_track()` ignores the entropy, gap and persistence
  thresholds on multi-track input.
- `flag_action = "interpolate"` also interpolates events that had no location
  before cleaning, while the docs say only flagged events are replaced
  (GitHub #81). (PR #104 flags those events, so the results match the
  flags.)
- Numeric (non date-time) time columns are read as seconds.

## KDE

- hr_tt_kde():
  - The default bbox fails when all locations share an x or a y.
  - In lon/lat it can go beyond ±90°/±180°.
  - `h` and `res` cannot be units objects. (Fixed by PR #103: they must be
    units objects, see `units.md`.)
  - `levels` with NA gives an unclear error.
  - There is no warning when the UD is cut by the grid.
- hr_tt_ud_sum() on a list advises hr_tt_ud_unwrap(), which only takes
  tables.

## MCP and LoCoH

- r- and a-LoCoH sort hulls by area, as amt does. Getz et al. (2007) and
  adehabitatHR sort them by number of locations. In one example the 50% area
  is about 143,000 m² instead of about 249,000 m².
- The MCP of lon/lat data is computed in planar degrees.
- Areas have no units without a CRS.

## dBBMM and overlap

- `cond_level` rescales the masked UDs, unlike the conditional overlaps of
  adehabitatHR.
- event_ud_level() uses a single-row UD table for all events, whatever their
  id. (#95 now matches the events to the UDs by all the key columns: check
  whether this still applies.)
- The table method of hr_tt_ud_overlap() rejects factor ids. (#95 names the
  UDs by the labels of their keys, of any type: check whether this is fixed.)
- Earth mover's distances have no units.
- Upstream, the dBGB C code puts mass beyond the grid in the wrong cells. The
  2-cell margin of hr_tt_dbbmm() avoids this, so it must not be reduced.

## ctmm

- An exactly duplicated event gives a degenerate fit, because `tt_row_index`
  stops ctmm from dropping it.
- `timeout`/`dt.hot` cannot reach the fit through ctmm_tt_fit() and
  hr_tt_akde().
- Error columns with units are passed to ctmm without conversion.
- pkde ignores numeric weights: a ctmm bug, worth reporting upstream.

## Plotting

- geom_track_path() draws nothing for a track with one location.
- autoplot():
  - A numeric `id_to_plot` is always taken as row positions.
  - Panels are not labelled.
- animate_map():
  - It overwrites the title.
  - A `label_format` with quotes or braces breaks the label.
- shadow_wake_build() ignores `wrap = TRUE`; this is not reachable from
  animate_map().

## Assessment before merging `dev` into `main` (#90, 3 December 2026)

Read against `dev` at `9c3c49f`; no item was rerun. The merge into `main`
makes a release, after which changing results or arguments is a breaking
change. So the items that matter now are those that give silently wrong
results, or that need a decision on behaviour of functions new in `dev`.

**Address before the merge**

1. **LoCoH hull order** (MCP and LoCoH): r- and a-LoCoH sort hulls by area
   (as amt), not by number of locations (Getz et al. 2007, adehabitatHR),
   and the 50% area can differ by 40%. `hr_tt_locoh()` is new in `dev`:
   decide which rule is the default (or add an argument) before it is
   released, and say it in the documentation and in the home range
   benchmark article.
2. **Date-time offsets** (I/O): auto-detection ignores time-zone offsets
   (e.g. `+02:00`), so times can be shifted silently. At least give an
   error or a warning when an offset is present.
3. **McConnell first and last two locations** (Cleaning): outliers there
   are missed and good neighbours flagged. Already a #90 item (benchmark
   section, "McConnell filter comparison"); at least document it.
4. **`tt_split_trips()` overwrites `trip_id`/`trip_type`** (Cleaning): silent
   loss of a previous split; an error (or a warning) is a one-line fix.
5. **`event_azimuth()` fails for projected CRS** (Metrics): a basic metric
   that fails on the data that home ranges now require.
6. **`tt_regular_time()` stops for one bad track** (Cleaning): tracks with
   one location are common after cleaning; skip or flag them instead.

**Document now, fix later**

- `cond_level` rescales the masked UDs, unlike adehabitatHR (dBBMM and
  overlap): a defensible choice, but say it in `hr_tt_ud_overlap()`.
- `snap_times` snaps to UTC; numeric time stamps are read as seconds
  (McConnell, move2utils); the 2-cell margin of `hr_tt_dbbmm()` must not be
  reduced.
- ctmm: exact duplicates give a degenerate fit (tell users to remove them
  first, e.g. with the cleaning article); error columns with units are not
  converted (check, as it may give wrong fits).
- `hr_tt_ud_sum()` on a list points to `hr_tt_ud_unwrap()`, which only takes
  tables: a wording fix.

**Resolved or moot**

- Fixed by #103: the three items marked above; and, since `hr_tt_kde()`,
  `hr_tt_mcp()` and `hr_tt_locoh()` give an error for longitude/latitude
  data, the KDE grid beyond ±90°/±180° and the MCP in planar degrees.
- Fixed by #104: `flag_action = "interpolate"` (#81).
- To check (handover task 11): `event_ud_level()` with a one-row UD table,
  and `hr_tt_ud_overlap()` with factor ids, after #95.

**Can wait** (edge cases, or no wrong results): the other I/O items
(write/read round trip with missing locations, units dropped by
`tt_write_data()` and `tt_drop_units()`, unmatched metadata ids), the
other KDE items (constant x or y, `NA` levels, no warning for a cut UD),
areas and EMD without units, `timeout`/`dt.hot`, and all the plotting
items. The upstream items (move2utils `mt_clean_track()`, the dBGB C code,
ctmm pkde weights) go to the upstream reports.

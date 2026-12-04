# Duplicated time stamps: `event_flag_duplicates()` and `tt_remove_duplicates()`

Events of a track that share a time stamp (e.g. data downloaded twice, or a
record first transmitted with fewer columns) are flagged by
`event_flag_duplicates()` (`R/event_flag_duplicates.R`) and removed by
`tt_remove_duplicates()` (`R/tt_remove_duplicates.R`). They offer the
criteria of `move2::mt_unique()`, with the same results on data without empty
locations, but compare only the events whose time stamp is duplicated, with
hashing (vctrs), and are 30–500 times faster on a million events. Tests:
`tests/testthat/test_event_flag_duplicates.R`,
`tests/testthat/test_tt_remove_duplicates.R`.

## Design decisions

| decision | alternatives considered | why | date | decided by |
|---|---|---|---|---|
| Add a pair of tidytracks functions | Use `move2::mt_unique()` / `mt_filter_unique()` directly (the decision of 3 Dec, commit `9744f53` on `docs90_reading`, PR #106) | Fits the package's grammar better; `mt_unique()` is slow (11 s for 1M events, 108 s with 10% duplicated) | 2026-12-04 | Andrea |
| Names `event_flag_duplicates()` / `tt_remove_duplicates()`, `TRUE` = duplicate (to remove) | `event_flag_unique()` / `tt_unique_events()`, `TRUE` = keep, like the cleaning flags | The name says what `TRUE` means (as `event_flag_corridor()`); "duplicates" is the word users look for. The cost: the opposite of the cleaning flags, so the docs say `filter(!event_flag_duplicates(.))` | 2026-12-04 | Andrea |
| `TRUE` = the events that `tt_remove_duplicates()` removes, so it is always `x[!event_flag_duplicates(x), ]` | `TRUE` for every event that shares its time stamp (for inspection) | Keeps the flag and the removal in step, as for the other `event_flag_*()` / `tt_*()` pairs; inspection is `group_by(track, time)` + `filter(n() > 1)` | 2026-12-04 | Andrea |
| Events with a location win: an empty location counts as missing, and `first`, `last`, `sample` choose among located events | Exactly as `mt_unique()`, where `"first"` can keep a record without location and drop the fix (checked), and `"subsets"` keeps both | A track should keep its fixes; results still equal `!mt_unique()` on data without empty locations | 2026-12-04 | Andrea |
| Criteria `subsets` (default), `first`, `last`, `sample` | Also `subsets_equal` (`all.equal()` tolerance); or only three | All four vectorise; `subsets_equal` is rare, and the docs point to `mt_unique()` for it | 2026-12-04 | Andrea |
| R + vctrs, no C++ | C++ | Hashing in vctrs already gives 0.04 s per million events (300x); vctrs is in Imports | 2026-12-04 | Claude, agreed |
| `additional_columns` is `<tidy-select>` | A `group_by()` expression, as in `mt_unique()` | Plainer, and as in `as_event_column()` | 2026-12-04 | Claude, agreed |

## How it works

1. The key of each event is its track id, its time stamp and the
   `additional_columns`. `vctrs::vec_duplicate_detect()` finds the events
   whose key is shared; if none, all flags are `FALSE`. Everything else works
   on these events only, grouped with `vctrs::vec_group_id()`.
2. `first` / `last` / `sample`: the events are ordered by group, then events
   with a location first, then by row (reversed for `last`, `runif()` for
   `sample`); the first of each group is kept. `sample` follows `set.seed()`,
   but draws differently from `mt_unique()`.
3. `subsets`: the compared columns are all event columns except the track id
   (as `mt_unique()`), plus the location as WKB (raw vectors), `NULL` (missing)
   for empty locations.
   - Exact copies are flagged with `vctrs::vec_duplicate_id()` on the group
     and the columns (the first copy is kept).
   - The remaining events of each group are paired (all ordered pairs, built
     with `rep()` and `sequence()` over the group sizes), and `b` is flagged
     if, for some `a`, each value of `b` equals that of `a`
     (`vec_equal(na_equal = TRUE)`) or is missing (`vec_detect_missing()`).
     Pairs that fail a column are dropped before the next column. Since exact
     copies are gone, no two events are subsets of each other, so the
     tie-break of `mt_unique()` is not needed.
   - Groups that still have several events (records that differ) give one
     warning of class `tidytracks_warning_duplicates_remaining`.
4. Known difference from `mt_unique()`, in a code comment: move2 finds exact
   copies with `duplicated.data.frame()`, which compares numbers to 15
   significant digits; here they are compared exactly.

## Numbers

Time of one call (median of 3 runs, alternated A B B A A B, one process per
run; min–max within 1%), on simulated tracks with 8 extra columns, where the
duplicated events are exact copies (50%), subsets (25%) or records at another
location (25%). manica01, one P-core (`taskset -c 2`), load below 1, move2
0.5.0, tidytracks `6ec55c7` installed (not `load_all()`), 2026-12-04. The
flags were identical (`!mt_unique()`) in every run.

| events | duplicated | `"subsets"`: `mt_unique()` | `"subsets"`: `event_flag_duplicates()` | `"first"`: `mt_unique()` | `"first"`: `event_flag_duplicates()` |
|---|---|---|---|---|---|
| 10k | 1% | 0.110 s | 0.002 s | 0.033 s | 0.001 s |
| 11k | 10% | 1.05 s | 0.003 s | 0.033 s | 0.002 s |
| 101k | 1% | 1.10 s | 0.005 s | 0.274 s | 0.004 s |
| 110k | 10% | 10.5 s | 0.019 s | 0.272 s | 0.009 s |
| 1.01M | 1% | 11.5 s | 0.039 s | 3.15 s | 0.027 s |
| 1.1M | 10% | 108 s | 0.209 s | 3.18 s | 0.102 s |

So 300–500x faster for `"subsets"` and 30–120x for `"first"` on a million
events. `mt_unique()` grows with the number of duplicated groups (each is
compared in an R loop); `event_flag_duplicates()` mostly with the number of
duplicated events.

To reproduce: install the branch into a library (`R CMD INSTALL -l <lib> .`),
then `TT_LIB=<lib> bash dev_notes/duplicates/bench_dup.sh` (it writes
`bench_results.tsv` next to the script; about 12 minutes).

## Open questions

- The reading and cleaning article still uses `mt_unique()` /
  `mt_filter_unique()`, and PR #106 (open) changed the same section: rewrite
  it with the new functions once #106 is merged (or on `docs90_reading`, if
  Andrea prefers).

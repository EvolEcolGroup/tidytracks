# Review of the date-times of `tt_read_data()` (ISO 8601), December 2026

## Summary

- **Branch reviewed:** `add_iso8601_dttm` (Lizzie, `ed1e4f3`, one commit on
  `dev` at `19baa6e`): auto-detection of ISO 8601 date-times with a `T`,
  optionally ending in `Z`; date-times with an offset from UTC (`+02:00`)
  were meant to give an error.
- **Review branch:** `iso8601_review`, from `ed1e4f3` (PR #112 into
  `add_iso8601_dttm`, not merged):
  43 commits. There are 31 fixes, each with its test, roxygen, `man/` and
  NEWS, and 2 speed-ups. The other 10 are 2 test-only commits, 7 on the
  documentation (one on NEWS, one on the article) and 1 lint fix.
- **The task** (Andrea, 3 Dec): stress-test the changes with many kinds of
  date-times, and make the parsing bullet-proof. The review covers all the
  date-time code of `tt_read_data()`, not only the branch's lines, as most
  of the problems found come from `dev`.
- **Stress test:** 79 inputs through `tt_read_data()`, each compared with the
  instant it gives (or an expected error).
  - On `ed1e4f3`: 12 silently wrong times (up to 12 hours), and 10 bad
    inputs accepted.
  - On the tip: none silently wrong. 3 are accepted: 1 now gives a warning,
    and 2 are explicit formats (see "Findings not fixed").
- **Clock changes:** every change of offset of 1900-2036 in the 372 time
  zones that R and tzdb agree on gives the same instants as the clock
  package: 14,770 gaps and 14,544 repeated hours, 146,570 values.
- **Findings not fixed:** 4 design questions (1 decided by Andrea on
  3 Dec: left documented), a few
  minor points, and the limits of auto-detection and of base R; none gives
  silently wrong times with auto-detection.
- **Decisions** (Andrea, 3 Dec):
  - apply the offsets from UTC (`Z`, `UTC`, `GMT`, `+02:00`, `+0200`, `+02`)
    rather than reject them. Each date-time is the instant that it gives;
    `time_zone` reads the others and shows them all, as
    `lubridate::ymd_hms()` does. Lizzie had found that the offsets and
    `time_zone` conflict, and this is the way out;
  - detect the 12-hour clock (`AM`/`PM`), dotted DMY dates (`15.01.2024`)
    and the basic format of ISO 8601 (`20240115T134530Z`); not date-only
    values;
  - give an error for numeric date-times and an unknown `time_zone`, and a
    warning for local times that do not exist in `time_zone`;
  - commit the fixes on a new branch, `iso8601_review`;
  - after the first verification:
    - read local times that happen twice (when the clocks go back) as the
      first of the two, with a warning;
    - read a date alone among date-times as midnight (as R >= 4.3 writes
      midnight);
    - read `Date` columns as midnight in `time_zone`;
    - give an error rather than replace a column called `date_time` when the
      date and the time are in separate columns;
  - after the second verification: give an error for a `format_date_time`
    without a year, a month and a day (R takes them from the current date).
    After the third and fourth verifications, Claude also accepted a year,
    a week from Sunday and a day of the week (`"%Y %U %u"`), which R reads
    correctly, and gave errors for `%W` (the week from Monday, with which R
    reads Sundays a week early) and for `%s` (seconds since 1970,
    which can be misread in time zones other than UTC), in line with the
    decision on numeric date-times.

## Verification

| Check | Result |
|---|---|
| Each test fails on the code before its fix, and passes with it (first 13 commits, to `7a726e1`) | independent agent: all OK. It also checked 1,760 inputs for identical outputs before and after the speed-up `7a726e1`, and round trips against base R and the clock package |
| The same, for the 16 commits after `7a726e1` (to `a45e69e`) | second independent agent: 15 OK. `a45e69e` did not give the same results as `2575aa3`: dates alone followed by spaces and a designator (`2024-01-15 UTC`), or with `/` or `.` before `Z`, were read rather than giving an error (fixed by `387f05e`). It confirmed that the whole test file fails 2 expectations on `acf65fc`, `d8fb223` and `beb0b80` (fixed by `de3a2d8`) |
| The same, for the 4 commits after `a45e69e` (to `ce0bf97`) | third independent agent: all 4 OK, and no other change of results. `8454320`: 416 values within a day of the years 0 and 9999, in 16 zones, as text and `Date`, and the clock changes of 9999, agree with clock. `991301c`: of 278 AM/PM inputs, all the valid 12-hour times are read as before. `387f05e`: `split_date_time_zone()` is identical to `2575aa3` on 70,349 inputs. `ce0bf97`: 15,996 formats against what `strptime()` reads; it rejected week formats that R reads completely (fixed by `150a185`) and gave a misleading message for `%s` (fixed by `68c141d`). It also found a typo (`02f6b01`) and that R reads `%D` as `%y/%m/%d` (documented by `7abe644`) |
| The same, for the 4 commits after `ce0bf97` (to `7abe644`) | fourth independent agent: the tests of `150a185` and `68c141d` fail before and pass after; the `man/` files match the roxygen; R reads `%D`, `%x` and `%Ex` as `%y/%m/%d` in the C, en_US and en_GB locales. On a grid of 135,433 formats, and every day of 1950-2100 for the week formats, it found that R reads Sundays a week early with `%W`, which `150a185` had accepted (fixed by `4c72b1f`), and that the reason given for refusing `%s` was wrong: `tt_read_data()` reads UTC as `"Etc/UTC"`, where `%s` is read correctly (corrected by `a71f49d`) |
| The same, for `4c72b1f` and `a71f49d` | fifth independent agent: the test of `4c72b1f` fails before and passes after. On the grid, the only changes from `7abe644` are the 13,448 formats with `%W` now refused, and 538 week formats with conversions that R does not read; no format that R reads right is newly refused, other than those with `%W`. `tt_read_data()` reads 9 week and `%j` formats right on every day of 1950-2100, in UTC and London. It found that the advice of the `%W` error (use `%U`) gives wrong dates (fixed by `c6a581e`), and that `%s` would be misread in every time zone other than UTC, including fixed offsets such as Asia/Tokyo (corrected by `dd8ba71`) |
| The same, for `c6a581e` and `dd8ba71` | sixth independent agent: both tests fail before and pass after; no Rd difference; no lints. The advice of the `%s` error (`as.POSIXct(as.numeric(x), ...)`) gives exact instants in 6 zones. It found that the advice of the `%W` error led back into the bug, as `as.Date()`, `strptime()` and `lubridate::parse_date_time()` read `%W` the same way (fixed by `78d7f77`), and that "would be misread" outside UTC was too strong: dense values in fixed-offset zones, and zones with a zero offset, are read right (corrected by `692ffee`) |
| The same, for `78d7f77` and `692ffee` | seventh independent agent: both tests fail before and pass after; the whole test file passes (186 expectations); no Rd difference, no lints. Every changed statement is true on R 4.5.2: `as.Date()`, `strptime()`, `as.POSIXct()` and `lubridate::parse_date_time()` all read 7,728 Sundays of 1950-2100 a week early with `%W`; `%s` is read right in UTC and can be misread elsewhere. No problems found |
| Independent bug hunt on `7a726e1` | 2 bugs in `70902d3` (fixed by `b4b4596` and `9c43d49`), 6 design points (4 decided and fixed, 1 documented, 1 fixed as a check) and 2 misleading messages (fixed by `acf65fc`) |
| Independent bug hunt on `a45e69e` | a bug of `c7ac43a`: an internal error for values within a day of the year 9999 or 0 outside UTC (fixed by `8454320`); a misleading message of `acf65fc` for values ending in "am" (e.g. `Europe/Amsterdam`) and for AM/PM without minutes (fixed by `991301c`); the change of results of `a45e69e` (fixed by `387f05e`); formats without a year, month or day (fixed by `ce0bf97`, decided by Andrea). Gaps and repeated hours: 325,666 clock times around the 29,606 changes of 1900-2037 in every zone, 30% with fractions, read all at once, shuffled, with an explicit format and singly: 0 differences from clock. The other points are under "Findings not fixed" |
| `split_date_time_zone()` of `387f05e` against `2575aa3`, and `parse_date_time_auto()` of `387f05e` against `2575aa3` (the second agent's comparison: 26,717 inputs, alone, after 7 other date-times and in random sets, in 7 time zones; values, warnings and errors). The later commits do not change these functions | `split_date_time_zone()`: identical on all inputs. `parse_date_time_auto()`: 6,767 of 157,721 calls differ, all in the messages changed by `991301c`. In 6,603 calls, values ending in a word (e.g. `Europe/Amsterdam`) or with AM/PM but no minutes are now "not in any of the formats" rather than "AM or PM, but not an hour from 1 to 12". In the other 164, the AM/PM message no longer lists them among its examples. No value or warning differs |
| Every gap and repeated hour of 1900-2036, in all the time zones of R and tzdb, against `clock::as_zoned_time(nonexistent = "shift-forward", ambiguous = "earliest")`: the minute before, the start, the middle, the last second and the minute after each | `c7ac43a`: all 146,570 values agree (14,770 gaps, 14,544 repeated hours, 372 zones). `417cf68` (before the repeated hours were fixed): 42,674 of the 43,632 repeated values were read as the second of the two. `b4b4596` (before the long gaps were fixed): 12 of the 73,850 gap values were wrong or `NA` (the five one-day gaps of the Pacific, and two in 8- and 10-hour gaps of Antarctic stations) |
| `R CMD check` on the tip `692ffee` (manica01, R 4.5.2, `NOT_CRAN=true`, `--run-donttest`) | 0 errors, 0 warnings. Tests: 2,111 passed, 0 failed, 1 skipped (emdist is not installed). Examples (also with `--run-donttest`) and the main vignette OK. The same 4 NOTEs as on `7a726e1`, none from this branch |
| `R CMD check` on `ce0bf97`, `7abe644`, `a71f49d` and `dd8ba71` | 0 errors, 0 warnings, the same NOTEs; on `a71f49d` and `dd8ba71`, 2,111 tests passed, 1 skipped (emdist) |
| `R CMD check` on `a45e69e` | 0 errors, 0 warnings. Tests: 2,100 passed, 0 failed, 1 skipped (emdist). Examples and the main vignette OK. The same 4 NOTEs as on `7a726e1` |
| `R CMD check` on `7a726e1` | 0 errors, 0 warnings. Tests: 2,073 passed, 1 skipped (emdist is not installed). 4 NOTEs, none from this branch: the `.git` file of the worktree, "unable to verify current time", a local compiler flag, and the spelling test ("WKT", "multipolygon", from `dev`) |
| `lintr` on `R/tt_read_data.R` and its tests, each commit | 0 lints, except `f0767e6` (1 indentation lint, fixed by `77dcb67`) |
| Article "Reading and cleaning data", rendered with the branch installed | on `7a726e1`, `a45e69e`, `ce0bf97` and `a71f49d` (the 4 later commits change only messages and documentation): no errors or warnings |
| Stress test (79 inputs, script outside the repository) | `ed1e4f3`: 27 right, 8 right errors, 22 errors for date-times that could be read, 10 accepted that should not be, 12 silently wrong. `7a726e1`, `2575aa3`, `ce0bf97` and `a71f49d`: 56 right, 15 right errors, 5 errors for formats not detected on purpose, 3 accepted (below), 0 silently wrong; on `2575aa3` and the tip, 4 errors have clearer messages (`ce0bf97` and `a71f49d` give exactly the results of `2575aa3`) |
| Local times that do not exist in `time_zone`, windowed check of `7a726e1` against comparing all date-times (`70902d3`) | identical in 42 cases: random tracks of 5 and 2,000 locations over 0.1, 3 and 150 years, and every 10 minutes over 2023-2024, in London, New York, Sydney, Lord Howe (30-minute change), Santiago and Chatham |
| Speed (manica01, 1e6 date-times, one P-core, A B B A A B, outputs identical) | see "Speed" below |

### Exceptions to "each test fails before the fix"

- `7a726e1` and `a45e69e` (speed-ups) have no new test. `7a726e1` gives
  the same results (benchmark outputs, stress test, tests, and the first
  agent's 1,760 inputs). `a45e69e` did not (see the table); `387f05e`
  restores them, with a test.
- `a1f1483` and `de3a2d8` change tests only:
  - `a1f1483`: the tests of fractions of a second compare with
    `tolerance = 0`, as the default tolerance of `expect_equal()` is about
    25 seconds for date-times of 2024. The fraction tests passed even when
    the fraction was dropped (checked on `47374d7`).
  - `de3a2d8`: updates two expectations that `acf65fc` should have changed.
    The whole test file fails 2 expectations on `acf65fc`, `d8fb223` and
    `beb0b80` (only the changed blocks were run before those commits).
- `1508072`, `066eef5`, `112e8d9`, `2575aa3`, `02f6b01`, `7abe644` and
  `a71f49d` change documentation (or comments) only; `77dcb67` fixes a
  lint.
- Commit messages not amended, as history is not rewritten: `b4b4596` says
  "00:45:30 UTC" where it means 01:45:30 UTC; `c6a581e` says that the
  Sundays of weeks 00 and 01 are read right with `%W` (only the first
  Sunday of each year is); `dd8ba71` says "every time zone" other than UTC
  (some values are read right: see `692ffee`).

### Speed

Seconds to read 1e6 date-times, median (min-max) of 3 runs. Two columns
are for parsing only; the other two are for the whole `tt_read_data()` on
a data frame of 100 tracks. Run on 3 Dec 2026, with the load below 1.6:

| Format | Parsing, `ed1e4f3` | Parsing, `7a726e1` | `tt_read_data()`, `ed1e4f3` | `tt_read_data()`, `7a726e1` |
|---|---|---|---|---|
| `2024-01-15 13:45:30`, UTC | 5.02 (5.01-5.03) | 1.12 (1.11-1.13) | 5.42 | 1.53 |
| `2024-01-15T13:45:30Z` | 4.97 (4.96-5.00) | 3.17 (3.14-3.57) | 5.45 | 3.36 |
| `15/01/2024 13:45:30` | 5.12 (5.11-5.16) | 1.23 (1.23-1.24) | 5.61 | 1.92 |
| `01/15/24 13:45:30` (last format tried) | 6.61 (6.53-6.63) | 2.55 (2.40-2.57) | 7.06 | 2.90 |
| `2024-01-15 13:45:30`, Europe/London | 3.67 (3.66-3.67) | 2.12 (2.11-2.12) | 4.06 | 2.48 |

- **Before `7a726e1`,** the fixes had made parsing 35-130% slower than
  `ed1e4f3`. Most of the gain comes from reading UTC as `"Etc/UTC"`:
  `as.POSIXct()` and `strptime()` are about 5 times slower in `"UTC"` or
  `"GMT"` than in `"Etc/UTC"` in R 4.5.2, with the same results (2.06
  against 0.39 seconds for 1e6 values).
- **The fixes after `7a726e1`** made parsing 3-16% slower; `a45e69e`
  brought it back. `ce0bf97` is as fast as `7a726e1` (the later commits
  only change the check of `format_date_time`, run once per call), with
  identical outputs: medians of 3 runs in A B B A A B order, load 1.7-2.0,
  run-to-run ranges within 1%:

  | Format | Parsing, `7a726e1` | Parsing, `ce0bf97` | `tt_read_data()`, `7a726e1` | `tt_read_data()`, `ce0bf97` |
  |---|---|---|---|---|
  | `2024-01-15 13:45:30`, UTC | 1.11 (1.11-1.12) | 1.10 (1.10-1.10) | 1.52 | 1.51 |
  | `2024-01-15T13:45:30Z` | 3.15 (3.14-3.16) | 3.15 (3.14-3.17) | 3.30 | 3.31 |
  | `15/01/2024 13:45:30` | 1.15 (1.14-1.15) | 1.14 (1.14-1.15) | 1.72 | 1.71 |
  | `01/15/24 13:45:30` | 2.35 (2.35-2.36) | 2.35 (2.34-2.37) | 2.67 | 2.66 |
  | `2024-01-15 13:45:30`, Europe/London | 2.10 (2.10-2.10) | 2.15 (2.14-2.15) | 2.46 | 2.53 |

  - In London, the 2-3% is the check of times that happen twice, on the
    date-times within a day of a change of offset (28 years of locations
    15 minutes apart).

## How the review was done

- Read the branch's commit and the whole date-time code of
  `tt_read_data()`, and probed base R (`strptime()`, `as.POSIXct()`) on the
  edge cases:
  - it ignores any characters after its format;
  - `%z` reads only `+hhmm`;
  - what it returns for local times in a gap of DST depends on the
    platform, and for repeated local times (with glibc) on the date-time
    read before.
- Wrote a stress test of 79 inputs in 8 groups (ISO 8601 with `T`; offsets;
  zones after a space; the 12-hour clock; other formats; time zones; column
  types; explicit formats), each with the instant it should give or an
  expected error, and ran it through the installed builds of `ed1e4f3` and
  of the review branch.
- Asked Andrea the design questions, then fixed one problem per commit,
  each with a test checked to fail on the code before it.
- Timed the versions, installed at -O2, each run in its own process, then
  made the parsing faster and timed again.
- Independent agents checked every commit (test fails before, passes
  after) and hunted for bugs, without being told what had been found: the
  first on the 13 commits to `7a726e1`, the second on the 16 to `a45e69e`,
  the third on the 4 to `ce0bf97`, the fourth on the 4 to `7abe644`, and
  the fifth on the 2 to `a71f49d`, the sixth on the 2 to `dd8ba71`, and
  the seventh on the 2 to `692ffee`.
  Their findings were fixed or put to
  Andrea.
- Compared the readings of clock changes with the clock package over every
  change of offset of 1900-2036, in every time zone.

## Changes in behaviour to check before merging

- **Offsets:** date-times with `Z`, `UTC`, `GMT` or an offset are read as the
  instants that they give, whatever `time_zone`; `time_zone` only reads the
  others and shows them all.
  - With `time_zone = "Europe/London"`, `...T13:45:30Z` was read as
    13:45:30 in London on the branch; it is now 13:45:30 UTC (14:45:30
    BST).
  - This also applies to the files of `tt_write_data()`, which end with
    `UTC`.
- **Text after the time:** anything after the time other than these (e.g.
  `CEST`, `BST`, other text) gives an error with examples; it was ignored
  before. Files with a time zone name after the time must have it removed,
  and the time zone given with `time_zone`.
- **12-hour clock:** times with `AM`/`PM` are read in the 12-hour clock
  (they were 12 hours early).
- **Dates alone:** a date alone among date-times is read as midnight (it
  gave an error); a column of dates alone still gives an error with
  auto-detection.
- **Numbers:** numeric date-time columns give an error (R >= 4.3 read them
  as seconds since 1970; older versions gave an error).
- **Time zones:** an unknown `time_zone` gives an error (it was read as
  UTC).
- **Clock changes:**
  - local times that do not exist in `time_zone` give a warning, and are
    read with the offset in use before the clocks went forward (the same
    times as before on Linux; on other platforms they may have been `NA`);
  - local times that happen twice give a warning, and are read as the first
    of the two (they took the offset of the date-time before, with glibc).
- **Classes:** `POSIXlt` date-times keep their instants; `Date` columns are
  midnight in `time_zone` (they were midnight UTC); `format_date_time` is
  used only for text.
- **Arguments:**
  - `format_date_time` must be one string that gives the year, the month and
    the day, the year and the day of the year (`%j`), or the year, the week
    from Sunday (`%U`) and the day of the week (`""`, `" "` or `"%H:%M:%S"`
    gave the current date for every location, and `"%d/%m %H:%M"` the
    current year). This is checked even for `POSIXct` and `Date` columns,
    for which the format is not used;
  - `%W` (the week from Monday) in `format_date_time` gives an error: R reads
    Sundays a week early (wrong by up to a month with `%m` or `%d`);
  - `%s` (seconds since 1970) in `format_date_time` gives an error: in time
    zones other than UTC, the instants could be taken for clock times (moved
    by the offset from UTC, with false warnings), and R can read one of two
    repeated times as the other;
  - with separate date and time columns, an existing column called
    `date_time` gives an error (it was replaced).
- **Error messages:** the error for date-times that cannot be read gives the
  reason after the column names (`Failed to parse date-time field(s) 'x':
  ...`). The reason is one of: no format, a mix of formats, values that are
  not valid dates or times, offsets that are not valid, or hours that are
  not valid with AM/PM. The tests match only its start.

## Examples: before and after

Each value read by `ed1e4f3` and by the review branch (`3414f49`; R 4.5.2,
manica01, 3 Dec), with the instant shown in UTC.

### Read silently wrong before

| Case | Value | `time_zone` | Before (`ed1e4f3`) | Now |
|---|---|---|---|---|
| offset after a space (Python) | `2024-01-15 13:45:30 +02:00` | UTC | 2024-01-15 13:45:30 UTC | 2024-01-15 11:45:30 UTC |
| `Z` with time_zone London | `2024-07-15T13:45:30Z` | Europe/London | 2024-07-15 12:45:30 UTC | 2024-07-15 13:45:30 UTC |
| `UTC` (tt_write_data()) with time_zone London | `2024-07-15 13:45:30 UTC` | Europe/London | 2024-07-15 12:45:30 UTC | 2024-07-15 13:45:30 UTC |
| time zone name after the time | `2024-07-15 13:45:30 CEST` | UTC | 2024-07-15 13:45:30 UTC | error: text after the time |
| 12-hour clock, PM | `01/15/2024 01:45:30 PM` | UTC | 2024-01-15 01:45:30 UTC | 2024-01-15 13:45:30 UTC |
| 12-hour clock, 12 AM | `01/15/2024 12:30:00 AM` | UTC | 2024-01-15 12:30:00 UTC | 2024-01-15 00:30:00 UTC |
| numbers: Excel date | `45306.5` | UTC | 1970-01-01 12:35:06.50 UTC | error: numbers, not date-times |
| numbers: yyyymmddHHMMSS | `20240115134530` | UTC | 643353-09-18 20:02:10 UTC | error: numbers, not date-times |
| `Date` column, time_zone London | `as.Date("2024-07-15")` | Europe/London | 2024-07-15 01:00 BST | 2024-07-15 00:00 BST |
| `POSIXlt` in New York, time_zone UTC | 2024-01-15 13:45:30 EST | UTC | 2024-01-15 13:45:30 UTC | 2024-01-15 18:45:30 UTC |
| misspelt time_zone | `2024-07-15 13:45:30` | Europe/Londn | 2024-07-15 13:45:30 UTC | error: unknown time zone |
| repeated hour (clocks go back), after a winter row | `2024-12-01 12:00:00`, `2024-10-27 01:30:00` | Europe/London | 2024-10-27 01:30:00 UTC | 2024-10-27 00:30:00 UTC (warning) |
| `format_date_time = ""` | `2024-01-15 13:45:30` with `""` | UTC | 2026-12-03 00:00:00 UTC (today) | error: not a format |
| `format_date_time = "%H:%M:%S"` | `13:45:30` with `"%H:%M:%S"` | UTC | 2026-12-03 13:45:30 UTC (today) | error: no year, month or day |
| `format_date_time` with `%W` (a Sunday) | `2019 11 7 13:45` with `"%Y %W %u %H:%M"` | UTC | 2019-03-17 13:45:00 UTC | error: `%W` |
| `format_date_time = "%s"` (summer) | `1718445600` with `"%s"` | UTC | 2024-06-15 11:00:00 UTC (computer in London) | error: `%s` |
| separate date and time, and a column `date_time` | `2024-01-15` | UTC | column `date_time` replaced | error: `date_time` exists |
| comma before the fraction | `2024-01-15 13:45:30,5` | UTC | 2024-01-15 13:45:30 UTC | 2024-01-15 13:45:30.50 UTC |

### The same instant, now with a warning

| Case | Value | `time_zone` | Before (`ed1e4f3`) | Now |
|---|---|---|---|---|
| repeated hour, after a summer row | `2024-07-01 12:00:00`, `2024-10-27 01:30:00` | Europe/London | 2024-10-27 00:30:00 UTC | 2024-10-27 00:30:00 UTC (warning) |
| time skipped (clocks go forward) | `2024-03-31 01:30:00` | Europe/London | 2024-03-31 01:30:00 UTC | 2024-03-31 01:30:00 UTC (warning) |

### Errors before, read now

| Case | Value | `time_zone` | Before (`ed1e4f3`) | Now |
|---|---|---|---|---|
| ISO 8601 offset, with a fraction | `2024-01-15T13:45:30.75+01:00` | UTC | error | 2024-01-15 12:45:30.75 UTC |
| ISO 8601 offset | `2024-01-15T13:45:30+02:00` | UTC | error | 2024-01-15 11:45:30 UTC |
| dotted DMY | `15.01.2024 13:45:30` | UTC | error | 2024-01-15 13:45:30 UTC |
| basic ISO 8601 | `20240115T134530Z` | UTC | error | 2024-01-15 13:45:30 UTC |
| lower-case `t` and `z` | `2024-01-15t13:45:30z` | UTC | error | 2024-01-15 13:45:30 UTC |
| midnight as written by write.csv() | `2024-01-14 23:00:00`, `2024-01-15` | UTC | error | 2024-01-15 00:00:00 UTC |

## Fixes by area

### Offsets from UTC and time zones

- [ ] `01daedd` · `tt_read_data()`, new `split_date_time_zone()` and `parse_date_time_auto()` — offsets after a space were dropped (2 hours wrong for `+02:00`, as written by Python), `Z` was ignored when `time_zone` was not UTC, and ISO 8601 offsets gave an error *[silently wrong times]*
- [ ] `1650f24` · `tt_read_data()` — an unknown (e.g. misspelt) `time_zone` was read as UTC, without a warning *[silently wrong times]*

### Clock changes

- [ ] `70902d3` · new `fix_nonexistent_times()` — local times in a gap of DST were moved by an hour silently (Linux), or `NA` (other platforms, per R's documentation); now the same on all platforms, with a warning *[silently wrong times]*
- [ ] `b4b4596` · `fix_nonexistent_times()` — the fractions of seconds of nonexistent local times were dropped (bug of `70902d3`) *[fractions dropped]*
- [ ] `9c43d49` · `fix_nonexistent_times()` — gaps longer than 6 hours (e.g. Samoa skipping 30 December 2011) gave the warning then an error, or the wrong offset (bug of `70902d3`) *[errors; wrong times]*
- [ ] `c7ac43a` · `fix_local_times()` (renamed) — local times that happen twice when the clocks go back took the offset of the date-time read before (with glibc), so their reading depended on the order of the data; now the first of the two, with a warning *[silently wrong times]*
- [ ] `8454320` · `fix_local_times()` — values within a day of the year 9999 (or 0) outside UTC gave an internal error (bug of `c7ac43a`) *[errors]*

### Formats

- [ ] `47374d7` · new `to_24_hour()` — times with `PM` were read 12 hours early, and `12:30 AM` as 12:30 *[silently wrong times]*
- [ ] `4de1483` · new `normalise_iso_8601()` — lower-case `t`/`z`, a comma before the fractions of a second, and columns mixing `T` and a space gave errors; a comma fraction after a space was dropped *[errors; fractions dropped]*
- [ ] `2133132` · `normalise_iso_8601()` — the basic format of ISO 8601 (`20240115T134530Z`) gave an error *[errors]*
- [ ] `9c9c8a4` · `tt_date_time_formats` — dotted DMY dates (`15.01.2024 13:45:30`) gave an error *[errors]*
- [ ] `1fe2307` · `tt_date_time_formats`, `guess_date_time_format()` — the patterns covered only the date, so anything after the time was ignored (time zone names, text, a trailing dot) *[silently wrong times]*
- [ ] `417cf68` · `parse_date_time_auto()`, `split_date_time_zone()` — a date alone among date-times (as `write.csv()` writes midnight in R >= 4.3) gave an error; the end of a date alone (`-15`) was taken for an offset *[errors]*
- [ ] `387f05e` · `split_date_time_zone()` — `a45e69e` read dates alone followed by a designator or offset (`2024-01-15 UTC`, `15/01/2024Z`) rather than giving an error, against the rule of `417cf68` *[results changed]*

### Error messages and arguments

- [ ] `f37a68e` · new `describe_unmatched_date_times()` — the error did not say which values match no format, or which formats are mixed *[usability]*
- [ ] `acf65fc` · `describe_unmatched_date_times()`, `parse_date_time_auto()` — impossible dates and times were said to be in no format; offsets and AM/PM hours that are not valid gave the generic message *[usability]*
- [ ] `991301c` · `to_24_hour()` — values ending in "am" (e.g. `Europe/Amsterdam`) and AM/PM without minutes got the message of `acf65fc` for hours that are not valid *[usability]*
- [ ] `f0767e6` · `tt_read_data()` — `format_date_time = ""` gave every location the current date; `NA`, numbers and several formats gave unclear errors *[silently wrong times]*
- [ ] `ce0bf97` · `tt_read_data()` — a `format_date_time` without a year, a month or a day (e.g. `" "`, `"%H:%M:%S"`) took them from the current date *[silently wrong times]*
- [ ] `150a185` · `tt_read_data()` — the check of `ce0bf97` rejected formats with a year, a week and a day of the week (`"%Y %U %u"`), which R reads completely (it also accepted `%W`: see `4c72b1f`) *[errors]*
- [ ] `68c141d` · `tt_read_data()` — `%s` (seconds since 1970) was misread in time zones other than UTC: `fix_local_times()` took the instants for clock times, and R reads repeated times as the first; since `ce0bf97` it gave a misleading message. It now gives an error (its stated reason corrected by `a71f49d`, `dd8ba71` and `692ffee`) *[silently wrong times]*
- [ ] `4c72b1f` · `tt_read_data()` — with `%W` (the week from Monday), R reads Sundays a week early (accepted by `150a185`, and before this branch); `%W` now gives an error, and only `%U` counts as a week *[silently wrong times]*
- [ ] `c6a581e` · `tt_read_data()` — the `%W` error of `4c72b1f` advised reading the dates with `%U`, which gives wrong dates (the weeks are numbered differently); it now says to convert them first *[silently wrong times]*
- [ ] `dd8ba71` · `tt_read_data()` — the `%s` error and documentation said that it is misread in time zones that change their clocks; it can be misread in any time zone other than UTC (e.g. Asia/Tokyo; "would be" corrected to "can be" by `692ffee`) *[usability]*
- [ ] `78d7f77` · `tt_read_data()` — the advice of the `%W` error (convert the dates first) led back into the bug, as R's own conversions read `%W` the same way; the message now says so *[usability]*
- [ ] `692ffee` · `tt_read_data()` — "would be misread" outside UTC was too strong for `%s` (dense values in fixed-offset zones are read right): now "can be", in the message, documentation, NEWS and comments *[usability]*
- [ ] `d8fb223` · `tt_read_data()` — separate date and time columns silently replaced a column called `date_time` *[data lost]*

### Column types

- [ ] `6fe06dc` · `tt_read_data()` — numeric date-times were read as seconds since 1970 in R >= 4.3 (Excel dates became 1 January 1970; `yyyymmddHHMMSS` numbers the year 643353) *[silently wrong times]*
- [ ] `c1493e8` · `tt_read_data()` — `POSIXlt` date-times in another time zone were moved (their clock times read in `time_zone`); other types gave a message about an internal variable *[silently wrong times]*
- [ ] `399fc8f` · `tt_read_data()` — the same, when `format_date_time` was given *[silently wrong times]*
- [ ] `beb0b80` · `tt_read_data()` — `Date` columns were midnight UTC (01:00 BST in London in summer), and had no time zone in R < 4.3 *[times an hour off]*

### Speed

- [ ] `7a726e1` · new `read_date_time()`; `guess_date_time_format()`, `fix_nonexistent_times()` and the helpers — 1.6 to 4.5 times faster than `ed1e4f3` (see "Speed"), same results *[performance only]*
- [ ] `a45e69e` · `parse_date_time_auto()`, `split_date_time_zone()` — back to the speed of `7a726e1` after the later fixes; it claimed the same results, but changed those of dates alone followed by a designator (restored by `387f05e`) *[performance]*

### Tests, documentation and lint

- [ ] `a1f1483` · tests — fractions of seconds compared exactly *[tests]*
- [ ] `de3a2d8` · tests — two expectations of the new messages (for `acf65fc`) *[tests]*
- [ ] `1508072` · documentation of `format_date_time` — the example of an ambiguous date said DMY gives 4 March for `03/04/2024` (it gives 3 April; from `dev`) *[documentation]*
- [ ] `066eef5` · documentation of `format_date_time` — a `Z` in a given format is only text, so the date-times are read in `time_zone` *[documentation]*
- [ ] `2575aa3` · article "Reading and cleaning data" — times skipped or repeated when the clocks change *[documentation]*
- [ ] `112e8d9` · NEWS — a long line rewrapped *[documentation]*
- [ ] `02f6b01` · documentation of `format_date_time` — a typo (`);` before a sentence) *[documentation]*
- [ ] `7abe644` · documentation of `format_date_time` — R reads `%D` and `%x` as `%y/%m/%d`, not `%m/%d/%y` (`"01/12/24"` is 2001-12-24): use `%m/%d/%y` for American dates *[documentation]*
- [ ] `a71f49d` · documentation, comments and NEWS of `68c141d` — the reason for refusing `%s`: not the computer's time zone, as `tt_read_data()` reads UTC as `"Etc/UTC"` (still not right: corrected by `dd8ba71`) *[documentation]*
- [ ] `77dcb67` · `tt_read_data()` — a lint of `f0767e6` *[lint]*

## Findings not fixed

### Design questions

- **A `format_date_time` that does not describe the whole value** is
  applied silently: `as.POSIXct()` ignores what follows the format.
  `"%Y-%m-%d %H:%M"` drops the seconds of `2024-01-15 13:45:30`, and
  `"%Y-%m-%d %H:%M:%S"` drops the offset of `...13:45:30+02:00` (2 of the
  3 stress-test inputs still accepted). The documentation of
  `format_date_time` now says so.
  - A check would need to know how much of each value `strptime()` read,
    which base R does not report; reformatting the values and comparing
    them fails on unpadded numbers and fractions.
  - **Decided** (Andrea, 3 Dec): leave it documented.
- **`%z` reads only `+hhmm`** (base R): `+02:00` and `Z` give `NA` with a
  given format. Auto-detection reads all of them, so `format_date_time` is
  only needed for unusual dates. The colon could be removed before
  `as.POSIXct()` when the format has `%z`.
- **Columns of dates alone** (e.g. `2024-01-15`, daily GLS positions) give
  an error with auto-detection (not chosen on 3 Dec); they can be read with
  `format_date_time = "%Y-%m-%d"`.
- **Repeated local times in logger data:** they are now read as the first of
  the two, with a warning. A track recorded in local time across the end of
  DST has the second pass of the repeated hour an hour early. The order of
  the rows in each track could tell the two passes apart (offered on
  3 Dec, not chosen).

### Minor points (second agent)

- With an explicit format that has a literal `Z` (`"%Y-%m-%dT%H:%M:%SZ"`)
  and `time_zone = "Europe/London"`, a repeated local time gets the warning
  that suggests giving date-times in UTC, although the values end in `Z`:
  the format makes them local times (documented by `066eef5`). Leaving
  `format_date_time` as `NULL` reads them as UTC.
- A date alone in the basic format of ISO 8601 among basic date-times
  (`c("20240114T2300", "20240115")`) gives an error; R never writes this.
- `time_zone = ""` (the session's time zone) is accepted, and its warnings
  name the time zone as `''`.
- `format_date_time` is not used for `POSIXct`, `POSIXlt` and `Date`
  columns (documented); a fractional `Date` (e.g. `as.Date(19737.5)`) is
  read as midnight (12:00 UTC before `beb0b80`).

### Minor points (third agent)

- Since `ce0bf97`, an incomplete `format_date_time` (e.g. `"%H:%M"`) gives
  an error even for a `POSIXct` or `Date` column, for which the format is
  not used (it was ignored before). Defensible, as the argument is wrong.
- Formats that mix `%C` (the century) with another year conversion (e.g.
  `"%Y %C %m %d"`, `"%F %C"`; 2,327 formats of the grid) are accepted, and
  the century overrides the year (2000): garbled formats, not checked
  further.
- `%W` is refused anywhere in a format, also where R ignores it because the
  format has a full date (e.g. `"%F-%W"`, 1,903 formats of the grid), for
  which the reason in the message does not hold (fifth agent). Such formats
  are pointless; left as is.
- E and O modifiers that R does not read (e.g. `"%Ob %d %Y"`) are accepted
  by the check, and then give the error "could not be parsed".

### Limits of auto-detection (give an error with examples)

- times with hours only (`2024-01-15T13Z`), RFC 9557 zone names in brackets
  (`...+01:00[Europe/Paris]`), month names, and non-breaking spaces between
  the date and the time;
- DMY before MDY, and 2-digit years 00-68 read as 2000-2068 (`strptime()`):
  unchanged, and documented.

### Limits of base R and of the time zone data

- `23:59:60` is read as the next minute, and `24:00` as midnight of the
  next day (as ISO 8601 allows); `24:30` gives "not valid dates or times".
- With the rule for skipped times (the offset before the clocks went
  forward, as clock's `"shift-forward"`), a skipped time can come out after
  a later valid one: in America/Santiago on 8 September 2024, `00:30` is
  04:30 UTC and `01:00` is 04:00 UTC.
- The system time zone data and tzdb disagree for Europe/Amsterdam before
  1940; the comparisons with clock skip the changes on which they
  disagree.

### Not checked

- R versions other than 4.5.2: the code avoids features of R >= 4.3, and
  CI runs R release, devel and oldrel-1 (4.4); DESCRIPTION allows R 4.1.
  The speed of `"Etc/UTC"` was measured on R 4.5.2 only.
- Other platforms: the clock changes are now computed by the package rather
  than left to `as.POSIXct()`, but only Linux (glibc) was run locally; CI
  runs Windows and macOS.

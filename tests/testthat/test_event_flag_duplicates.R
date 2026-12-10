# two tracks with the same time stamps (which are not duplicates across
# tracks), and with each kind of duplicated time stamp. Track "a": events 2
# and 3 are exact copies; event 4 is a subset of event 5 (its v is missing),
# and comes first; events 6 and 7 differ in their location. Track "b": event
# 12 is a subset of event 11, and event 13 a subset of both; events 14, 15 and
# 16 are exact copies. The columns have different types (numbers, characters,
# units and factors)
duplicates_example <- function() {
  minutes <- c(0, 1, 1, 2, 2, 3, 3, 4, 5, 0, 1, 1, 1, 2, 2, 2, 3)
  v <- c(1, 2, 2, NA, 3, 4, 4, 5, 6, 1, 2, 2, NA, 3, 3, 3, 4)
  w <- c("p", "q", "q", "r", "r", "s", "s", "t", "u")
  w <- c(w, "p", "q", NA, NA, "r", "r", "r", "s")
  x <- data.frame(
    track = rep(c("a", "b"), c(9, 8)),
    time = as.POSIXct("2024-01-01", tz = "UTC") + minutes * 60,
    lon = c(0, 1, 1, 2, 2, 3, 30, 4, 5, 0, 1, 1, 1, 2, 2, 2, 3),
    lat = 0,
    v = v,
    w = w,
    dist = units::set_units(v, "m"),
    f = factor(w)
  )
  move2::mt_as_move2(
    x,
    coords = c("lon", "lat"),
    time_column = "time",
    track_id_column = "track",
    crs = 4326
  )
}

test_that("event_flag_duplicates gives the correct errors", {
  expect_error(
    event_flag_duplicates(data.frame(a = 1:10)),
    "x must be a move2 object"
  )
  # subsets_equal (of mt_unique()) is not offered
  expect_error(
    event_flag_duplicates(example_tt, criterion = "subsets_equal"),
    "should be one of"
  )
  expect_error(
    event_flag_duplicates(example_tt, additional_columns = not_a_column),
    "doesn't exist"
  )
})

test_that("event_flag_duplicates flags nothing without duplicates", {
  expect_identical(
    event_flag_duplicates(example_tt),
    rep(FALSE, nrow(example_tt))
  )
  expect_identical(event_flag_duplicates(example_tt[0, ]), logical(0))
  # the same time stamps in different tracks are not duplicates
  x <- duplicates_example()
  expect_identical(
    event_flag_duplicates(x[c(1, 8, 10, 17), ]),
    rep(FALSE, 4)
  )
})

test_that("event_flag_duplicates flags copies and subsets", {
  x <- duplicates_example()
  expected <- seq_len(nrow(x)) %in% c(3, 4, 12, 13, 15, 16)
  # events 6 and 7 differ, so they are both kept, with a warning
  expect_warning(
    flag <- event_flag_duplicates(x),
    "1 time stamp\\(s\\) still have more than one event",
    class = "tidytracks_warning_duplicates_remaining"
  )
  expect_identical(flag, expected)
  # same as mt_unique() (whose flags mean the opposite)
  expect_identical(flag, suppressWarnings(!move2::mt_unique(x)))
  # without the events that differ, there is no warning
  expect_no_warning(event_flag_duplicates(x[-7, ]))
  # the flags of the subsets do not depend on the order of the events (for
  # exact copies, the first in the new order is kept)
  set.seed(1)
  shuffled <- sample(nrow(x))
  flag_shuffled <- suppressWarnings(event_flag_duplicates(x[shuffled, ]))
  expect_identical(
    flag_shuffled,
    suppressWarnings(!move2::mt_unique(x[shuffled, ]))
  )
  subsets <- c(4, 12, 13)
  expect_true(all(flag_shuffled[match(subsets, shuffled)]))
  expect_identical(sum(flag_shuffled), sum(flag))
})

test_that("event_flag_duplicates keeps the first or the last event", {
  x <- duplicates_example()
  first <- seq_len(nrow(x)) %in% c(3, 5, 7, 12, 13, 15, 16)
  last <- seq_len(nrow(x)) %in% c(2, 4, 6, 11, 12, 14, 15)
  expect_no_warning(flag_first <- event_flag_duplicates(x, "first"))
  expect_identical(flag_first, first)
  expect_identical(event_flag_duplicates(x, "last"), last)
  # same as mt_unique()
  expect_identical(flag_first, !move2::mt_unique(x, "first"))
  expect_identical(
    event_flag_duplicates(x, "last"),
    !move2::mt_unique(x, "last")
  )
})

test_that("event_flag_duplicates keeps one random event", {
  x <- duplicates_example()
  set.seed(1)
  flag <- event_flag_duplicates(x, "sample")
  set.seed(1)
  expect_identical(event_flag_duplicates(x, "sample"), flag)
  # one event per time stamp of each track is kept
  kept <- x[!flag, ]
  expect_true(move2::mt_has_unique_location_time_records(kept))
  expect_identical(nrow(kept), nrow(x) - 7L)
})

test_that("event_flag_duplicates keeps the events with a location", {
  # track "c": at time 0, event 1 has no location, and has the same values
  # as event 2 otherwise; events 3 and 4 have no location and are the same;
  # event 5 has no location, and a time stamp of its own; event 6 has no
  # location, and differs from event 7 in v
  x <- data.frame(
    track = "c",
    time = as.POSIXct("2024-01-01", tz = "UTC") + c(0, 0, 1, 1, 2, 3, 3) * 60,
    lon = c(NA, 1, NA, NA, NA, NA, 3),
    lat = c(NA, 1, NA, NA, NA, NA, 3),
    v = c(5, 5, 6, 6, 7, 8, 9)
  )
  x <- move2::mt_as_move2(
    x,
    coords = c("lon", "lat"),
    time_column = "time",
    track_id_column = "track",
    na.fail = FALSE
  )
  # the event without a location is a subset of the one with it
  expect_warning(
    flag <- event_flag_duplicates(x),
    class = "tidytracks_warning_duplicates_remaining"
  )
  expect_identical(flag, c(TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE))
  # with the other criteria, the events with a location are kept
  expect_identical(
    event_flag_duplicates(x, "first"),
    c(TRUE, FALSE, FALSE, TRUE, FALSE, TRUE, FALSE)
  )
  expect_identical(
    event_flag_duplicates(x, "last"),
    c(TRUE, FALSE, TRUE, FALSE, FALSE, TRUE, FALSE)
  )
  for (seed in 1:5) {
    set.seed(seed)
    flag <- event_flag_duplicates(x, "sample")
    expect_true(all(flag[c(1, 6)]) && !any(flag[c(2, 5, 7)]))
    expect_identical(sum(flag[3:4]), 1L)
  }
})

test_that("event_flag_duplicates uses additional columns", {
  x <- duplicates_example()
  # the two events of time 3 of track "a" are from different sensors, and so
  # are not duplicates
  x$sensor <- "gps"
  x$sensor[7] <- "acc"
  expect_no_warning(
    flag <- event_flag_duplicates(x, additional_columns = sensor)
  )
  expect_identical(flag, seq_len(nrow(x)) %in% c(3, 4, 12, 13, 15, 16))
  expect_identical(
    event_flag_duplicates(x, "first", additional_columns = sensor),
    seq_len(nrow(x)) %in% c(3, 5, 12, 13, 15, 16)
  )
  # tidyselect helpers, and several columns: with w too, events 4 and 5 (the
  # same w) are still duplicates, but events 12 and 13 (w missing) are not
  # duplicates of event 11 (w = "q") any more
  expect_identical(
    event_flag_duplicates(
      x,
      "first",
      additional_columns = c(starts_with("sens"), w)
    ),
    seq_len(nrow(x)) %in% c(3, 5, 13, 15, 16)
  )
})

test_that("tt_remove_duplicates removes the flagged events", {
  # copies of the second and fourth events of example_tt, the first a subset
  # of the original event, the second with a different value
  x <- example_tt[c(1:5, 2, 4), ]
  x$n_satellites <- c(8, 7, 9, 6, 8, NA, 5)
  expect_warning(
    removed <- tt_remove_duplicates(x),
    class = "tidytracks_warning_duplicates_remaining"
  )
  expect_s3_class(removed, "move2")
  expect_identical(removed, x[-6, ])
  expect_identical(move2::mt_track_data(removed), move2::mt_track_data(x))
  expect_false(move2::mt_has_unique_location_time_records(removed))
  # one event per time stamp with the other criteria
  removed <- tt_remove_duplicates(x, criterion = "first")
  expect_identical(removed, x[1:5, ])
  expect_true(move2::mt_has_unique_location_time_records(removed))
  expect_identical(tt_remove_duplicates(x, criterion = "last"), x[-c(2, 4), ])
  # additional columns are passed on
  x$sensor <- c("gps", "gps", "gps", "gps", "gps", "gps", "acc")
  expect_identical(
    tt_remove_duplicates(x, "first", additional_columns = sensor),
    x[-6, ]
  )
  # nothing is removed without duplicates
  expect_identical(tt_remove_duplicates(example_tt), example_tt)
})

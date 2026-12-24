test_that("track_summary_stats gives the correct errors", {
  # try running it on an object that isn't a move2 object
  expect_error(
    track_summary_stats(x = data.frame(a = 1:10, b = 11:20)),
    "x must be a move2 object"
  )
  # an object without events has nothing to summarise
  expect_error(
    track_summary_stats(example_tt[0, ]),
    "x has no events"
  )
})

test_that("track_summary_stats correctly computes track summaries", {
  # create a simple trajectory that goes out and comes back along the longitude
  # axis
  set.seed(1)
  coords_df <- data.frame(
    longitude = c(
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      5,
      4,
      3,
      2,
      1,
      0.5,
      -2,
      -3,
      -4,
      -5,
      -3 - 1.2,
      -0.3,
      -0.1,
      1,
      3,
      4,
      2.1,
      0.3,
      0.7,
      2.1,
      4,
      3,
      1.3 # second individual
    ),
    latitude = rnorm(30, mean = 0, sd = 0.1) +
      c(
        rep(0, 6),
        rep(0.3, 5),
        rep(0.15, 7),
        rep(-0.3, 6),
        rep(0.1, 6)
      )
  )
  coords_df$date_time <- c(
    seq(
      from = as.POSIXct("2020-01-01 00:00:00"),
      by = "1 hour",
      length.out = 24
    ),
    seq(
      from = as.POSIXct("2020-02-10 00:00:00"),
      by = "1 hour",
      length.out = 6
    )
  )
  coords_df$bird_id <- paste0("id_", c(rep(1, 24), rep(2, 6)))
  coords_df$bird_id <- as.factor(coords_df$bird_id)

  # set up metadata for these events
  meta_df <- data.frame(
    bird_id = unique(coords_df$bird_id),
    species = c("species_a", "species_b")
  )
  meta_df$colony_sf <- sf_point_col(x = c(0, 0), y = c(0, 0), crs = 4326)

  # convert this df to a move2 object
  test_tt <- tt_read_data(
    events = coords_df,
    col_track_id = "bird_id",
    col_coords = c("longitude", "latitude"),
    col_date_time = "date_time",
    meta = meta_df
  )

  # run the trip splitting with complete = FALSE (includes incomplete trips
  # and locations at centre)
  test_tt_split <- tt_split_trips(
    test_tt,
    centre_col = "colony_sf",
    buffer_trip = as_units(100, "km"),
    buffer_complete = as_units(100, "km"),
    complete = FALSE
  )
  # check that the trip ids are correct
  expect_equal(length(unique(test_tt_split$trip_id)), 6)
  # the original track id is in the metadata
  expect_equal(length(unique(show_meta(test_tt_split)$bird_id)), 2)

  # compute track summaries
  test_sums <- track_summary_stats(
    x = test_tt_split,
    centre_col = "colony_sf",
    units_duration = units::as_units(1, "hours")
  )

  # check that all the expected columns are present
  expected_cols <- c(
    colname_track_id(test_tt_split),
    "tot_duration",
    "tot_distance",
    "max_latitude",
    "min_latitude",
    "max_longitude",
    "min_longitude",
    "max_dist_centre",
    "lat_at_max_dist_centre",
    "lon_at_max_dist_centre"
  )
  expect_true(all(expected_cols %in% colnames(test_sums)))

  # Check that trip NAs were removed, so the number of trips changes.
  expect_true(nrow(test_sums) < nrow(show_meta(test_tt_split)))

  # if we remove trip_nas from show_meta(test_tt_split), then the trip_ids in
  # sum_stats, should equal the trip_ids in show_meta
  trip_ids <- unique(event_track_id(test_tt_split))
  trip_na_ids <- trip_ids[grepl("_trip_na$", trip_ids)]
  meta_no_nas <- show_meta(test_tt_split)[
    !(show_meta(test_tt_split)[[colname_track_id(test_tt_split)]] %in%
        trip_na_ids),
  ]
  expect_equal(
    test_sums[[colname_track_id(test_tt_split)]],
    meta_no_nas[[colname_track_id(test_tt_split)]]
  )

  # check the units of duration are as requested (hours)
  expect_true(
    as.character(base::units(test_sums$tot_duration)) == "h"
  )

  # check the units of distance are metres (unless we add a units argument
  #   for distance as well as duration)
  expect_true(
    as.character(base::units(test_sums$tot_distance)) == "m"
  )
  expect_true(
    as.character(base::units(test_sums$max_dist_centre)) == "m"
  )

  # TODO add tests that the values are correct

  # check that we have the same results if the centers have different projectoin
  # check if the centers have different projection
  show_meta(test_tt_split)$colony_sf <-
    sf::st_transform(show_meta(test_tt_split)$colony_sf, 5936)

  # compute track summaries
  test_sums2 <- track_summary_stats(
    x = test_tt_split,
    centre_col = "colony_sf",
    units_duration = units::as_units(1, "hours")
  )
  expect_identical(test_sums, test_sums2)

  # now test some errors for the centre_col argument
  expect_error(
    track_summary_stats(
      x = test_tt_split,
      centre_col = "non_existent_column",
      units_duration = units::as_units(1, "hours")
    ),
    "centre_col must be a column name in the metadata table"
  )
  expect_error(
    track_summary_stats(
      x = test_tt_split,
      centre_col = "species",
      units_duration = units::as_units(1, "hours")
    ),
    "centre_col must be a `sfc_POINT` column in the metadata table"
  )
  # Remove the CRS from colony_sf and check that the expected error is raised.
  show_meta(test_tt_split)$colony_sf <- sf_point_col(x = c(0, 0), y = c(0, 0))
  expect_error(
    track_summary_stats(
      x = test_tt_split,
      centre_col = "colony_sf",
      units_duration = units::as_units(1, "hours")
    ),
    "centre_col must have a crs specified"
  )

  # When centre_col is NULL, each track's first point is used as its centre.
  test_no_centre <- track_summary_stats(
    x = test_tt_split,
    units_duration = units::as_units(1, "hours")
  )

  pts <- test_tt_split %>% dplyr::filter(trip_id == "id_1_trip_1")
  first_pt <- pts[1, ]
  # with s2 switched off, sf::st_distance() gives geodesic distances, as
  # track_summary_stats() does
  old_s2 <- suppressMessages(sf::sf_use_s2(FALSE))
  expected_max <- max(
    sf::st_distance(pts$geometry, first_pt$geometry),
    na.rm = TRUE
  )
  suppressMessages(sf::sf_use_s2(old_s2))

  observed_max <- test_no_centre %>%
    dplyr::filter(trip_id == "id_1_trip_1") %>%
    dplyr::pull(max_dist_centre)

  expect_equal(expected_max, observed_max)
})

test_that("track_summary_stats gives the same distance as track_tot_distance", {
  # regardless of the s2 setting
  expect_equal(
    track_summary_stats(example_tt)$tot_distance,
    unname(track_tot_distance(example_tt))
  )
  # also with events without a location
  x_empty <- example_tt
  sf::st_geometry(x_empty)[3] <- sf::st_point()
  expect_equal(
    track_summary_stats(x_empty)$tot_distance,
    unname(track_tot_distance(x_empty))
  )
  # and for a grouped tibble of tracks
  expect_equal(
    track_summary_stats(dplyr::group_by(example_tt, .data$track_id)),
    track_summary_stats(example_tt)
  )
})

test_that("track_summary_stats works with integer track ids", {
  x_int <- move2::mt_set_track_id(
    example_tt,
    as.integer(event_track_id(example_tt))
  )
  sums_int <- track_summary_stats(x_int)
  # the track ids keep their type, as in the metadata
  expect_identical(sums_int$track_id, show_meta(x_int)$track_id)
  expect_equal(
    sums_int[, -1],
    track_summary_stats(example_tt)[, -1],
    ignore_attr = "names"
  )
})

test_that("track_summary_stats uses the first location as default centre", {
  # the first event of track a has no location, so the centre of track a is
  # its second event, as if the first event had been removed
  x_empty <- example_tt
  sf::st_geometry(x_empty)[1] <- sf::st_point()
  centre_cols <- c(
    "max_dist_centre",
    "lat_at_max_dist_centre",
    "lon_at_max_dist_centre"
  )
  expect_equal(
    track_summary_stats(x_empty)[, centre_cols],
    track_summary_stats(example_tt[-1, ])[, centre_cols]
  )
})

test_that("track_summary_stats gives geodesic distances from the centre", {
  # as event_distance() and tt_split_trips(), whatever the s2 setting
  sums <- track_summary_stats(example_tt)
  old_s2 <- suppressMessages(sf::sf_use_s2(FALSE))
  on.exit(suppressMessages(sf::sf_use_s2(old_s2)), add = TRUE)
  # with s2 switched off, sf::st_distance() gives geodesic distances
  expect_equal(
    sums$max_dist_centre[1],
    max(sf::st_distance(
      sf::st_geometry(example_tt)[1:5],
      sf::st_geometry(example_tt)[1]
    ))
  )
  expect_equal(track_summary_stats(example_tt), sums)
})

test_that("track_summary_stats gives NA from the centre without locations", {
  # track a has no locations
  x_empty <- example_tt
  sf::st_geometry(x_empty)[1:5] <- list(sf::st_point())
  centre_cols <- c(
    "max_dist_centre",
    "lat_at_max_dist_centre",
    "lon_at_max_dist_centre"
  )
  expect_no_warning(sums <- track_summary_stats(x_empty))
  expect_true(all(is.na(sums[1, centre_cols])))
  expect_equal(sums[-1, ], track_summary_stats(example_tt)[-1, ])
  # also with a centre from the metadata
  show_meta(x_empty)$nest <- sf_point_col(
    x = show_meta(x_empty)$nest_lon,
    y = show_meta(x_empty)$nest_lat,
    crs = 4326
  )
  expect_no_warning(sums <- track_summary_stats(x_empty, centre_col = "nest"))
  expect_true(all(is.na(sums[1, centre_cols])))
})

# TODO add test for where there are >10 trips per individual (to make sure
# the trip_id field is carrying through the function correctly)

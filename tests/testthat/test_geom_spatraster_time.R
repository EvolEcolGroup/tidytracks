skip_if_not_installed("tidyterra")
skip_if_not_installed("gganimate")

# the tracks of the tests (make_test_tracks() is in helper_animate.R), and a
# raster with a layer at 0, 30 and 60 minutes after their start
x <- make_test_tracks()
ice <- terra::rast(
  nrows = 4, ncols = 4, nlyrs = 3,
  xmin = 0, xmax = 2, ymin = 0, ymax = 2, crs = "EPSG:4326",
  vals = seq_len(48)
)
ice_times <- as.POSIXct("2023-01-01", tz = "UTC") + c(0, 30, 60) * 60
terra::time(ice) <- ice_times

test_that("geom_spatraster_time tags the layers of the raster with times", {
  layers <- geom_spatraster_time(data = ice)
  raster_layer <- layers[[1]]
  expect_equal(nrow(raster_layer$data), 3L)
  expect_equal(attr(raster_layer$data, "tidytracks_times"), ice_times)
  # times can also be given
  layers <- geom_spatraster_time(data = ice, time = 1:3)
  expect_equal(attr(layers[[1]]$data, "tidytracks_times"), 1:3)
})

test_that("geom_spatraster_time checks its inputs", {
  expect_error(
    geom_spatraster_time(data = as.data.frame(ice)),
    "data must be a SpatRaster"
  )
  expect_error(
    geom_spatraster_time(data = ice, time = 1:2),
    "a number for each layer of data"
  )
  no_times <- terra::rast(nrows = 2, ncols = 2, nlyrs = 3, vals = 1:12)
  expect_error(
    geom_spatraster_time(data = no_times),
    "set them with terra::time"
  )
})

test_that("animate_map shows the layer of the raster of each frame", {
  map <- ggplot2::ggplot() +
    geom_spatraster_time(data = ice) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  result <- animate_map(map)
  result$nframes <- attr(result, "n_timesteps")
  built <- ggplot2::ggplot_build(result)
  # the layers of the raster, one for each time, come first
  shown <- vapply(
    seq_len(result$nframes),
    function(i) {
      rows <- vapply(built$scene$get_frame(built, i)$data, nrow, integer(1))
      which(rows[1:3] > 0)
    },
    integer(1)
  )
  # the layer closest in time (the paths have steps at minutes 0-80)
  expect_equal(shown, c(1L, 1L, 2L, 2L, 2L, 3L, 3L, 3L, 3L))
  # with the values of that layer, on a colour scale shared by all
  frame_5 <- built$scene$get_frame(built, 5)$data[[2]]
  expect_equal(sort(frame_5$value), 17:32)
  fills <- unique(unlist(lapply(built$data[1:3], function(d) d[[1]]$fill)))
  expect_length(fills, 48L)
})

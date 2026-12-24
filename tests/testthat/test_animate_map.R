skip_if_not_installed("gganimate")

# the tracks of the tests (make_test_tracks() is in helper_animate.R)
x <- make_test_tracks()

# the same tracks, with track B starting one time step (10 minutes) after A
x_late <- x
x_late$date_time[x_late$bird_id == "B"] <-
  x_late$date_time[x_late$bird_id == "B"] + 600

# the labels of the frames of an animation (in its title), with a frame per
# time step
frame_labels <- function(animation) {
  animation$nframes <- attr(animation, "n_timesteps")
  built <- ggplot2::ggplot_build(animation)
  vapply(
    seq_len(animation$nframes),
    function(i) as.character(built$scene$get_frame(built, i)$plot$labels$title),
    character(1)
  )
}

# ===========================================================================
# Tests for geom_event_path with drop_final_point = TRUE
# ===========================================================================

test_that("geom_event_path errors if data is NULL", {
  expect_error(geom_event_path(), "data must be specified")
})

test_that("geom_event_path errors if data is not a move2 object", {
  expect_error(geom_event_path(data = data.frame()), "move2")
})

test_that("geom_event_path can be added to a ggplot without error", {
  expect_no_error(
    ggplot2::ggplot() +
      geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  )
})

test_that("geom_event_path drops final points as LINESTRINGs", {
  p <- ggplot2::ggplot() +
    geom_event_path(
      data = x,
      ggplot2::aes(colour = bird_id),
      drop_final_point = TRUE
    )
  layer_data <- p$layers[[1]]$data
  geom_types <- unique(as.character(sf::st_geometry_type(layer_data)))
  expect_equal(geom_types, "LINESTRING")
})

test_that("geom_event_path drops one row per track", {
  # (because the final point of each of track is not included)
  p <- ggplot2::ggplot() +
    geom_event_path(
      data = x,
      ggplot2::aes(colour = bird_id),
      drop_final_point = TRUE
    )
  layer_data <- p$layers[[1]]$data
  n_tracks <- length(unique(x[[colname_track_id(x)]]))
  expect_equal(nrow(layer_data), nrow(x) - n_tracks)
})

test_that("geom_event_path keeps the final events it drops", {
  p <- ggplot2::ggplot() + geom_event_path(data = x)
  steps <- p$layers[[1]]$data
  expect_identical(attr(steps, "tidytracks_track_col"), "bird_id")
  final <- attr(steps, "tidytracks_final_events")
  expect_equal(final$bird_id, c("A", "B"))
  expect_equal(final$date_time, x$date_time[c(10, 20)])
  # none are dropped with drop_final_point = FALSE
  p <- ggplot2::ggplot() + geom_event_path(data = x, drop_final_point = FALSE)
  expect_null(attr(p$layers[[1]]$data, "tidytracks_final_events"))
})

test_that("geom_event_path preserves track ID and time columns", {
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  layer_data <- p$layers[[1]]$data
  expect_true(colname_track_id(x) %in% names(layer_data))
  expect_true(colname_time(x) %in% names(layer_data))
})

# ===========================================================================
# tt_detect_layer_type — tidytracks_geom attribute retention and detection
# ===========================================================================

test_that("geom_event_path retains tidytracks_geom attribute in layer data", {
  p <- make_paths_map(x)
  layer_data <- p$layers[[1]]$data
  expect_equal(attr(layer_data, "tidytracks_geom"), "event_path")
})

test_that("geom_event_point retains tidytracks_geom attribute in layer data", {
  p <- make_points_map(x)
  layer_data <- p$layers[[1]]$data
  expect_equal(attr(layer_data, "tidytracks_geom"), "event_point")
})

test_that("geom_event_path retains its data-name attribute", {
  p <- make_paths_map(x)
  layer_data <- p$layers[[1]]$data
  expect_equal(attr(layer_data, "tidytracks_data_name"), "x")
})

test_that("geom_event_point retains its data-name attribute", {
  p <- make_points_map(x)
  layer_data <- p$layers[[1]]$data
  expect_equal(attr(layer_data, "tidytracks_data_name"), "x")
})

test_that("tt_detect_layer_type returns NULL for an empty plot", {
  expect_null(tt_detect_layer_type(ggplot2::ggplot()))
})

test_that("tt_detect_layer_type ignores static sf layers", {
  colony_sf <- sf::st_sf(
    name = "colony",
    geometry = sf::st_sfc(sf::st_point(c(0.5, 0.5)), crs = 4326)
  )
  p <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = colony_sf)
  expect_null(tt_detect_layer_type(p))
})

test_that("tt_detect_layer_type identifies an event path", {
  result <- tt_detect_layer_type(make_paths_map(x))
  expect_equal(result$type, "path")
})

test_that("tt_detect_layer_type identifies an event point", {
  result <- tt_detect_layer_type(make_points_map(x))
  expect_equal(result$type, "point")
})

test_that("tt_detect_layer_type gets path time columns", {
  result <- tt_detect_layer_type(make_paths_map(x))
  expect_equal(result$time_col, colname_time(x))
})

test_that("tt_detect_layer_type gets point time columns", {
  result <- tt_detect_layer_type(make_points_map(x))
  expect_equal(result$time_col, colname_time(x))
})

test_that("tt_detect_layer_type ignores preceding static layers", {
  colony_sf <- sf::st_sf(
    name = "colony",
    geometry = sf::st_sfc(sf::st_point(c(0.5, 0.5)), crs = 4326)
  )
  p <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = colony_sf) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  result <- tt_detect_layer_type(p)
  expect_equal(result$type, "path")
})

test_that("tt_detect_layer_type ignores following static layers", {
  colony_sf <- sf::st_sf(
    name = "colony",
    geometry = sf::st_sfc(sf::st_point(c(0.5, 0.5)), crs = 4326)
  )
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    ggplot2::geom_sf(data = colony_sf)
  result <- tt_detect_layer_type(p)
  expect_equal(result$type, "path")
})

test_that("tt_detect_layer_type warns when multiple track layers are present", {
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x, ggplot2::aes(colour = bird_id))
  expect_warning(tt_detect_layer_type(p), "Multiple")
})

test_that("tt_detect_layer_type warning mentions layer_to_animate", {
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x, ggplot2::aes(colour = bird_id))
  expect_warning(tt_detect_layer_type(p), "layer_to_animate")
})

test_that("tt_detect_layer_type selects the first track layer", {
  # path is added first, so it should be returned despite the warning
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x, ggplot2::aes(colour = bird_id))
  result <- suppressWarnings(tt_detect_layer_type(p))
  expect_equal(result$type, "path")
})

test_that("tt_detect_layer_type selects the correct layer by name", {
  # Two move2 objects have identical timestamps; x2 is added as a point layer.
  x2 <- x
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x2, ggplot2::aes(colour = bird_id))
  result <- tt_detect_layer_type(p, layer_name = "x2")
  expect_equal(result$type, "point")
})

test_that("tt_detect_layer_type rejects unknown layer names", {
  p <- make_paths_map(x)
  expect_error(
    tt_detect_layer_type(p, layer_name = "nonexistent"),
    "nonexistent"
  )
})

test_that("animate_map errors if layer_to_animate is not a move2 object", {
  p <- make_paths_map(x)
  expect_error(animate_map(p, layer_to_animate = data.frame()), "move2")
})

test_that("animate_map suppresses the multiple-layers warning", {
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x, ggplot2::aes(colour = bird_id))
  expect_no_warning(animate_map(p, layer_to_animate = x))
})

test_that("animate_map with layer_to_animate selects the named layer", {
  x2 <- x
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x2, ggplot2::aes(colour = bird_id))
  # Without layer_to_animate, path (first layer) would be animated; here we
  # explicitly request the point layer
  result <- animate_map(p, layer_to_animate = x2)
  expect_s3_class(result, "gganim")
  # n_timesteps for a point layer equals all unique timestamps (no rows dropped)
  expect_equal(attr(result, "n_timesteps"), length(unique(x2$date_time)))
})

# ===========================================================================
# animate_map — input validation
# ===========================================================================

test_that("animate_map errors if p is not a ggplot", {
  expect_error(animate_map("not_a_plot"), "ggplot")
})

test_that("animate_map errors if wake_length is out of range", {
  p <- make_paths_map(x)
  expect_error(animate_map(p, wake_length = 0), "wake_length")
  expect_error(animate_map(p, wake_length = -0.1), "wake_length")
  expect_error(animate_map(p, wake_length = 1.5), "wake_length")
})

test_that("animate_map errors if wake_length is non-numeric", {
  expect_error(
    animate_map(make_paths_map(x), wake_length = "half"),
    "wake_length"
  )
})

test_that("animate_map errors if no supported track layer is found", {
  expect_error(animate_map(ggplot2::ggplot()), "No supported track layer")
})

test_that("animate_map warns when multiple track layers are present", {
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x, ggplot2::aes(colour = bird_id))
  expect_warning(animate_map(p), "Multiple")
})

test_that("animate_map warns and selects the first layer", {
  # x_fewer has fewer time steps than x, so n_timesteps reveals which was used.
  # x is added first (path), x_fewer second (point).
  x_fewer <- make_test_tracks() |> dplyr::slice(1:5)
  p <- ggplot2::ggplot() +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id)) +
    geom_event_point(data = x_fewer, ggplot2::aes(colour = bird_id))
  result <- NULL
  expect_warning(result <- animate_map(p), "Multiple")
  # The path layer drops a final event per track, leaving eight unique times.
  expect_equal(attr(result, "n_timesteps"), length(unique(x$date_time)) - 1L)
})

# ===========================================================================
# animate_map — path animation
# ===========================================================================

test_that("animate_map with path layer returns a gganim object", {
  expect_s3_class(animate_map(make_paths_map(x)), "gganim")
})

test_that("animate_map with path layer attaches n_timesteps as an attribute", {
  result <- animate_map(make_paths_map(x))
  expect_false(is.null(attr(result, "n_timesteps")))
})

test_that("path animation omits final events from n_timesteps", {
  result <- animate_map(make_paths_map(x))
  # geom_event_path drops the final event of each track, so n_timesteps should
  # equal the number of unique timestamps in x minus those that only appear
  # as a final event. In the test data both tracks share the same timestamps,
  # Thus n_timesteps is one less than the number of unique timestamps.
  expect_equal(attr(result, "n_timesteps"), length(unique(x$date_time)) - 1L)
})

test_that("path animation supports custom wake lengths", {
  expect_s3_class(animate_map(make_paths_map(x), wake_length = 0.3), "gganim")
})

test_that("short path wakes use shadow_wake_build", {
  result <- animate_map(make_paths_map(x), wake_length = 0.3)
  expect_true(inherits(result$shadow, "ShadowWakeBuild"))
})

test_that("path animation supports a wake length of one", {
  expect_s3_class(animate_map(make_paths_map(x), wake_length = 1), "gganim")
})

test_that("full path wakes use shadow_mark", {
  result <- animate_map(make_paths_map(x), wake_length = 1)
  expect_true(inherits(result$shadow, "ShadowMark"))
})

test_that("animate_map with path layer labels frames with label_format", {
  fmt <- "%Y/%m/%d %H:%M"
  labels <- frame_labels(animate_map(make_paths_map(x), label_format = fmt))
  # the paths lack the final time step
  expect_equal(labels, format(sort(unique(x$date_time))[1:9], fmt))
})

test_that("animate_map labels frames in the time zone of the tracks", {
  # a time zone different from that of the session
  x_tz <- x
  attr(x_tz$date_time, "tzone") <- "Etc/GMT+12"
  fmt <- "%Y-%m-%d %H:%M"
  result <- animate_map(make_paths_map(x_tz), label_format = fmt)
  built <- ggplot2::ggplot_build(result)
  first_frame <- built$scene$get_frame(built, 1)
  expect_equal(
    as.character(first_frame$plot$labels$title),
    format(min(x_tz$date_time), fmt)
  )
})

test_that("the wake keeps the first step of tracks that start later", {
  # the first step of track B, which starts after track A, had no id, and was
  # dropped from the wake of the next frames
  result <- animate_map(make_paths_map(x_late), wake_length = 0.5)
  result$nframes <- attr(result, "n_timesteps")
  built <- ggplot2::ggplot_build(result)
  n_rows <- vapply(
    seq_len(result$nframes),
    function(i) nrow(built$scene$get_frame(built, i)$data[[1]]),
    integer(1)
  )
  # a wake of 5 frames; A has steps on frames 1-9, B on frames 2-10, and each
  # frame shows the steps within the wake of the tracks in the frame
  expect_equal(n_rows, c(1L, 3L, 5L, 7L, 9L, 11L, 12L, 12L, 12L, 6L))
})

test_that("bind_frame_data binds frames as vctrs::vec_rbind", {
  result <- animate_map(make_paths_map(x_late))
  result$nframes <- attr(result, "n_timesteps")
  frames <- ggplot2::ggplot_build(result)$data[[1]]
  # also with a NULL (e.g. no wake) and a frame without rows
  frames <- c(list(NULL, frames[[1]][0, ]), frames)
  expect_identical(bind_frame_data(frames), vctrs::vec_rbind(!!!frames))
})

test_that("animate_map does not tween when each time step has a frame", {
  # gganimate tweens sf layers with transformr::tween_sf()
  local_mocked_bindings(
    tween_sf = function(...) stop("tweened"),
    .package = "transformr"
  )
  result <- animate_map(make_paths_map(x_late))
  result$nframes <- attr(result, "n_timesteps")
  expect_no_error(ggplot2::ggplot_build(result))
  # with more frames than time steps, the rows are tweened
  result$nframes <- 2L * attr(result, "n_timesteps")
  expect_error(ggplot2::ggplot_build(result), "tweened")
})

test_that("the frames of animate_map are those of transition_time", {
  # the frames of the track layer, without the ids (the same for a track on
  # every frame in animate_map()), the attributes added by tweenr, and the row
  # names
  frames_without_ids <- function(p, nframes) {
    p$nframes <- nframes
    lapply(ggplot2::ggplot_build(p)$data[[1]], function(frame) {
      frame$.id <- NULL
      attr(frame, "nframes") <- NULL
      attr(frame, "max_id") <- NULL
      rownames(frame) <- NULL
      frame
    })
  }
  for (map in list(make_paths_map(x_late), make_points_map(x_late))) {
    n_timesteps <- attr(animate_map(map), "n_timesteps")
    # without tweening (a frame per time step), and with tweening
    for (nframes in c(n_timesteps, 2L * n_timesteps)) {
      expect_equal(
        frames_without_ids(
          map + transition_time_tracks(rlang::sym("date_time")),
          nframes
        ),
        frames_without_ids(
          map + gganimate::transition_time(!!rlang::sym("date_time")),
          nframes
        )
      )
    }
  }
})

test_that("animate_map draws the static layers once", {
  n_draws <- 0
  # a static layer whose geom counts how many times it is drawn
  geom_counted <- ggplot2::ggproto(
    "GeomCounted",
    ggplot2::GeomPoint,
    draw_panel = function(...) {
      n_draws <<- n_draws + 1
      ggplot2::GeomPoint$draw_panel(...)
    }
  )
  map <- make_paths_map(x) +
    ggplot2::layer(
      geom = geom_counted,
      stat = "identity",
      position = "identity",
      data = data.frame(lon = 0.5, lat = 0.5),
      mapping = ggplot2::aes(x = .data$lon, y = .data$lat)
    )
  result <- animate_map(map)
  result$nframes <- attr(result, "n_timesteps")
  built <- ggplot2::ggplot_build(result)
  grDevices::pdf(NULL)
  for (i in seq_len(result$nframes)) {
    built$scene$plot_frame(built, i)
  }
  grDevices::dev.off()
  expect_equal(n_draws, 1)
})

test_that("frames with static layers are the same as without the cache", {
  skip_if_not(capabilities("png"))
  # a static polygon (without times), 20 km around the first location
  polygon <- sf::st_sf(geometry = sf::st_buffer(sf::st_geometry(x)[1], 20000))
  map <- make_paths_map(x) +
    ggplot2::geom_sf(data = polygon, fill = "grey50")
  result <- animate_map(map)
  result$nframes <- attr(result, "n_timesteps")
  # the same animation, with the layers of the map (without the cache)
  uncached <- result
  uncached$layers <- map$layers
  png_files <- c(tempfile(fileext = ".png"), tempfile(fileext = ".png"))
  on.exit(unlink(png_files))
  for (k in 1:2) {
    built <- ggplot2::ggplot_build(list(result, uncached)[[k]])
    grDevices::png(png_files[k])
    # a frame after the first, which reuses the grobs of the static layer
    built$scene$plot_frame(built, 1)
    built$scene$plot_frame(built, 5)
    grDevices::dev.off()
  }
  expect_identical(
    unname(tools::md5sum(png_files[1])),
    unname(tools::md5sum(png_files[2]))
  )
})

test_that("the grobs of the static layers are kept with the build", {
  map <- make_paths_map(x) +
    ggplot2::geom_sf(
      data = sf::st_sf(geometry = sf::st_buffer(sf::st_geometry(x)[1], 20000))
    )
  result <- animate_map(map)
  result$nframes <- attr(result, "n_timesteps")
  built <- ggplot2::ggplot_build(result)
  # (serialize() warns under devtools::load_all(), about the package's
  # environment)
  size_built <- suppressWarnings(length(serialize(result, NULL)))
  grDevices::pdf(NULL)
  built$scene$plot_frame(built, 1)
  grDevices::dev.off()
  # the grobs are in the layout of the build, and the animation is unchanged
  expect_true(any(grepl("^tidytracks_grobs_", ls(built$layout))))
  expect_identical(
    suppressWarnings(length(serialize(result, NULL))),
    size_built
  )
})

test_that("animate_map with path layer works when piped from a ggplot", {
  expect_s3_class(make_paths_map(x) |> animate_map(), "gganim")
})

# ===========================================================================
# animate_map — point animation
# ===========================================================================

test_that("animate_map with point layer returns a gganim object", {
  expect_s3_class(animate_map(make_points_map(x)), "gganim")
})

test_that("animate_map with point layer attaches n_timesteps as an attribute", {
  result <- animate_map(make_points_map(x))
  expect_false(is.null(attr(result, "n_timesteps")))
})

test_that("point animation n_timesteps matches unique times", {
  result <- animate_map(make_points_map(x))
  expect_equal(attr(result, "n_timesteps"), length(unique(x$date_time)))
})

test_that("animate_map with point layer labels frames with label_format", {
  fmt <- "%b %e %H:%M"
  labels <- frame_labels(animate_map(make_points_map(x), label_format = fmt))
  expect_equal(labels, format(sort(unique(x$date_time)), fmt))
})

test_that("animate_map with point layer works when piped from a ggplot", {
  expect_s3_class(make_points_map(x) |> animate_map(), "gganim")
})

test_that("short point wakes use shadow_wake_build", {
  result <- animate_map(make_points_map(x), wake_length = 0.3)
  expect_true(inherits(result$shadow, "ShadowWakeBuild"))
})

test_that("point animation supports a wake length of one", {
  expect_s3_class(animate_map(make_points_map(x), wake_length = 1), "gganim")
})

test_that("full point wakes use shadow_mark", {
  result <- animate_map(make_points_map(x), wake_length = 1)
  expect_true(inherits(result$shadow, "ShadowMark"))
})

# ===========================================================================
# animate_map — points at the heads of the paths (points = "current")
# ===========================================================================

# the number of rows of each layer on each frame of an animation, one row per
# frame and one column per layer
rows_per_frame <- function(animation) {
  animation$nframes <- attr(animation, "n_timesteps")
  built <- ggplot2::ggplot_build(animation)
  do.call(rbind, lapply(
    seq_len(animation$nframes),
    function(i) vapply(built$scene$get_frame(built, i)$data, nrow, integer(1))
  ))
}

test_that("with current points, the points show only the current positions", {
  # x_late: A has events at times 1-10, B at times 2-11, so the paths (layer
  # 1) have steps that end at times 2-10 (A) and 3-11 (B)
  rows <- rows_per_frame(
    animate_map(make_trail_map(x_late), points = "current", wake_length = 1)
  )
  expect_equal(nrow(rows), 11L)
  # the points of the tracks with an event at the time of the frame
  expect_equal(rows[, 2], c(1L, rep(2L, 9), 1L))
  # the paths with all their steps up to the points
  expect_equal(rows[, 1], c(0L, 1L, 3L, 5L, 7L, 9L, 11L, 13L, 15L, 17L, 18L))
  # a shorter wake: the paths fade, the points still have no wake
  rows <- rows_per_frame(
    animate_map(make_trail_map(x_late), points = "current", wake_length = 0.3)
  )
  expect_equal(rows[, 2], c(1L, rep(2L, 9), 1L))
  expect_true(all(rows[, 1] <= 2L * 4L))
})

test_that("with current points, the paths end at the points", {
  map <- make_trail_map(x)
  result <- animate_map(map, points = "current")
  # the steps of the paths have the time of the event they end at
  steps <- result$layers[[1]]$data
  expect_equal(steps$date_time, x$date_time[c(2:10, 12:20)])
  # the layers of the user's plot are not changed
  expect_equal(
    map$layers[[1]]$data$date_time[map$layers[[1]]$data$bird_id == "A"],
    x$date_time[x$bird_id == "A"][-10]
  )
  expect_identical(attr(steps, "tidytracks_geom"), "event_path")
})

test_that("with points = wake, the points have a wake", {
  rows <- rows_per_frame(animate_map(make_points_map(x), wake_length = 1))
  expect_equal(rows[, 1], 2L * seq_len(10))
})

test_that("with current points, points and paths are animated together", {
  result <- expect_no_warning(
    animate_map(make_trail_map(x), points = "current")
  )
  # over the time steps of both layers (the paths lack the final one)
  expect_equal(attr(result, "n_timesteps"), length(unique(x$date_time)))
  # the points get no wake, and the paths the wake of paths
  expect_equal(result$shadow$exclude_layer, 2L)
  expect_null(result$shadow$params$size)
  # with their wake, as before
  expect_warning(animate_map(make_trail_map(x)), "Multiple")
})

test_that("with current points, each time step has a frame without tweening", {
  # gganimate tweens sf layers with transformr::tween_sf(); the paths lack
  # the final time step, which is a frame of the points
  local_mocked_bindings(
    tween_sf = function(...) stop("tweened"),
    .package = "transformr"
  )
  result <- animate_map(make_trail_map(x_late), points = "current")
  result$nframes <- attr(result, "n_timesteps")
  expect_no_error(ggplot2::ggplot_build(result))
})

test_that("with current points, the frames are those of transition_time", {
  # the frames of all the layers, without the ids, the attributes added by
  # tweenr, and the row names
  frames_without_ids <- function(p, nframes) {
    p$nframes <- nframes
    lapply(ggplot2::ggplot_build(p)$data, function(layer) {
      lapply(layer, function(frame) {
        frame$.id <- NULL
        attr(frame, "nframes") <- NULL
        attr(frame, "max_id") <- NULL
        rownames(frame) <- NULL
        frame
      })
    })
  }
  map <- make_trail_map(x_late)
  n_timesteps <- attr(animate_map(map, points = "current"), "n_timesteps")
  for (nframes in c(n_timesteps, 2L * n_timesteps)) {
    expect_equal(
      frames_without_ids(
        map + transition_time_tracks(rlang::sym("date_time")),
        nframes
      ),
      frames_without_ids(
        map + gganimate::transition_time(!!rlang::sym("date_time")),
        nframes
      )
    )
  }
})

test_that("points must be wake or current, and current needs points", {
  expect_error(
    animate_map(make_paths_map(x), points = "head"),
    "must be one of"
  )
  expect_warning(
    animate_map(make_paths_map(x), points = "current"),
    "no effect without a geom_event_point"
  )
})

# ===========================================================================
# animate_map — labels of the frames from a column (time_label)
# ===========================================================================

# a label for each time of x (minutes 0-90, every 10)
x_step <- x |>
  dplyr::mutate(
    minute = as.numeric(date_time - min(date_time), units = "mins"),
    step = paste("Step", minute / 10 + 1)
  )

test_that("animate_map labels the frames from a column", {
  result <- animate_map(make_points_map(x_step), time_label = step)
  expect_equal(frame_labels(result), paste("Step", 1:10))
  # the animation still steps over the time of the events
  expect_equal(attr(result, "n_timesteps"), 10L)
  expect_equal(
    rows_per_frame(result),
    rows_per_frame(animate_map(make_points_map(x_step)))
  )
  # the column can be given as a string, and with paths (whose steps lack
  # the final time)
  expect_equal(
    frame_labels(animate_map(make_paths_map(x_step), time_label = "step")),
    paste("Step", 1:9)
  )
})

test_that("label_format formats the values of time_label", {
  expect_equal(
    frame_labels(
      animate_map(
        make_points_map(x_step),
        time_label = minute,
        label_format = "Minute %d"
      )
    ),
    paste("Minute", seq(0, 90, by = 10))
  )
  expect_equal(
    frame_labels(
      animate_map(
        make_points_map(x_step),
        time_label = minute,
        label_format = function(m) paste("Hour", m %/% 60 + 1)
      )
    ),
    rep(c("Hour 1", "Hour 2"), each = 6)[1:10]
  )
})

test_that("label_format formats the text of time_label", {
  labels <- frame_labels(
    animate_map(
      make_points_map(x_step),
      time_label = step,
      label_format = "<%s>"
    )
  )
  expect_equal(labels, paste0("<Step ", 1:10, ">"))
})

test_that("tweened frames take the label of the latest time", {
  result <- animate_map(make_points_map(x_step), time_label = step)
  # the time steps are on frames 1, 3, ..., 19
  result$nframes <- 19L
  built <- ggplot2::ggplot_build(result)
  expect_equal(
    built$scene$frame_vars$frame_label,
    paste("Step", c(rep(1:9, each = 2), 10))
  )
})

test_that("time_label works with the current points", {
  # x_late: the paths take the times their steps end at; the labels are
  # those of the times of the events
  x_late_step <- x_late |>
    dplyr::mutate(
      step = paste(
        "Step",
        as.numeric(date_time - min(date_time), units = "mins") / 10 + 1
      )
    )
  result <- animate_map(
    make_trail_map(x_late_step),
    points = "current",
    time_label = step
  )
  expect_equal(frame_labels(result), paste("Step", 1:11))
})

test_that("animate_map checks time_label and label_format", {
  expect_error(
    animate_map(make_paths_map(x), time_label = not_a_column),
    "time_label must be a column of the events: 'not_a_column' is not"
  )
  # the minutes since the start of each track: x_late's tracks start ten
  # minutes apart, so the tracks have different values at the same time
  x_since <- x_late |>
    dplyr::group_by(bird_id) |>
    dplyr::mutate(
      minutes = as.numeric(date_time - min(date_time), units = "mins")
    ) |>
    dplyr::ungroup()
  expect_error(
    animate_map(make_points_map(x_since), time_label = minutes),
    "one value for each time: 'minutes' has different values at"
  )
  expect_error(
    animate_map(make_paths_map(x), label_format = 1),
    "label_format must be a single string or a function"
  )
  expect_error(
    frame_labels(
      animate_map(make_paths_map(x), label_format = function(t) c("a", "b"))
    ),
    "one label for each frame"
  )
})

# ===========================================================================
# animate_map — layers that change over time (e.g. monthly sea ice)
# ===========================================================================

test_that("a layer with the time column changes over time", {
  squares <- make_timed_squares()
  map <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = squares, ggplot2::aes(fill = square)) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  for (wake_length in c(0.5, 1)) {
    result <- animate_map(map, wake_length = wake_length)
    # a static layer for each square, without the time column
    expect_length(result$layers, 4L)
    expect_false("date_time" %in% names(result$layers[[1]]$data))
    # each square (at minutes 0, 30 and 60) is shown on the frames closest
    # to its time (the paths have steps at minutes 0-80), without a wake
    rows <- rows_per_frame(result)
    expect_equal(rows[, 1], c(1L, 1L, 0L, 0L, 0L, 0L, 0L, 0L, 0L))
    expect_equal(rows[, 2], c(0L, 0L, 1L, 1L, 1L, 0L, 0L, 0L, 0L))
    expect_equal(rows[, 3], c(0L, 0L, 0L, 0L, 0L, 1L, 1L, 1L, 1L))
  }
  # the layer of the user's plot is not changed
  expect_equal(nrow(map$layers[[1]]$data), 3L)
})

test_that("a layer that changes over time follows tweened frames", {
  squares <- make_timed_squares()
  map <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = squares) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  result <- animate_map(map)
  result$nframes <- 2L * attr(result, "n_timesteps")
  built <- ggplot2::ggplot_build(result)
  frame_time <- built$scene$frame_vars$frame_time
  shown <- vapply(
    seq_len(result$nframes),
    function(i) {
      rows <- vapply(built$scene$get_frame(built, i)$data, nrow, integer(1))
      which(rows[1:3] > 0)
    },
    integer(1)
  )
  # the square closest in time to each frame
  minutes <- as.numeric(frame_time - min(frame_time), units = "mins")
  expect_equal(
    shown,
    apply(abs(outer(minutes, c(0, 30, 60), "-")), 1, which.min)
  )
})

test_that("a layer that changes over time is drawn once for each time", {
  n_draws <- 0
  # a geom that counts how many times it is drawn
  geom_counted <- ggplot2::ggproto(
    "GeomCounted",
    ggplot2::GeomPoint,
    draw_panel = function(...) {
      n_draws <<- n_draws + 1
      ggplot2::GeomPoint$draw_panel(...)
    }
  )
  map <- make_paths_map(x) +
    ggplot2::layer(
      geom = geom_counted,
      stat = "identity",
      position = "identity",
      data = data.frame(
        lon = c(0.2, 0.5, 0.8),
        lat = 0.5,
        date_time = as.POSIXct("2023-01-01", tz = "UTC") + c(0, 30, 60) * 60
      ),
      mapping = ggplot2::aes(x = .data$lon, y = .data$lat)
    )
  result <- animate_map(map)
  result$nframes <- attr(result, "n_timesteps")
  built <- ggplot2::ggplot_build(result)
  grDevices::pdf(NULL)
  for (i in seq_len(result$nframes)) {
    built$scene$plot_frame(built, i)
  }
  grDevices::dev.off()
  expect_equal(n_draws, 3)
})

test_that("a layer that changes over time can have dates", {
  # dates, at midnight in the time zone of the tracks: the tracks (on the
  # first hour of 1 January) are closest to the second square
  squares <- make_timed_squares(as.Date("2022-12-31") + 0:1)
  map <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = squares) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  rows <- rows_per_frame(animate_map(map))
  expect_equal(rows[, 1], rep(0L, 9))
  expect_equal(rows[, 2], rep(1L, 9))
  # times all before the tracks: the last one is the closest
  squares <- make_timed_squares(as.Date("2022-12-30") + 0:1)
  map <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = squares) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  rows <- rows_per_frame(animate_map(map))
  expect_equal(rows[, 2], rep(1L, 9))
  # numbers do not go with date-times
  squares <- make_timed_squares(c(0, 30))
  map <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = squares) +
    geom_event_path(data = x, ggplot2::aes(colour = bird_id))
  expect_error(animate_map(map), "same kind as the time of the animation")
})

test_that("tracks with dates are labelled and matched with layers by date", {
  days <- as.Date("2023-01-01") + 0:9
  x_days <- x
  x_days$date_time <- rep(days, 2)
  # (the paths lack the final time step)
  expect_equal(
    frame_labels(animate_map(make_paths_map(x_days))),
    format(days[1:9], "%Y-%m-%d")
  )
  expect_equal(
    frame_labels(
      animate_map(make_paths_map(x_days), label_format = "%d/%m/%Y")
    ),
    format(days[1:9], "%d/%m/%Y")
  )
  # squares on days 0, 3 and 6, given as dates or as date-times, are shown on
  # the frames closest to their time
  for (times in list(
    days[c(1, 4, 7)],
    as.POSIXct("2023-01-01 12:00", tz = "UTC") + c(0, 3, 6) * 86400
  )) {
    map <- ggplot2::ggplot() +
      ggplot2::geom_sf(data = make_timed_squares(times)) +
      geom_event_path(data = x_days, ggplot2::aes(colour = bird_id))
    rows <- rows_per_frame(animate_map(map))
    expect_equal(rows[, 1], rep(c(1L, 0L, 0L), c(2, 3, 4)))
    expect_equal(rows[, 2], rep(c(0L, 1L, 0L), c(2, 3, 4)))
    expect_equal(rows[, 3], rep(c(0L, 0L, 1L), c(2, 3, 4)))
  }
})

test_that("tracks with numeric times are labelled and matched by number", {
  x_number <- x
  x_number$date_time <- rep(seq(0, 90, by = 10), 2)
  expect_equal(
    frame_labels(animate_map(make_paths_map(x_number))),
    as.character(seq(0, 80, by = 10))
  )
  expect_equal(
    frame_labels(
      animate_map(make_paths_map(x_number), label_format = "Minute %.0f")
    ),
    paste("Minute", seq(0, 80, by = 10))
  )
  make_map <- function(times) {
    ggplot2::ggplot() +
      ggplot2::geom_sf(data = make_timed_squares(times)) +
      geom_event_path(data = x_number, ggplot2::aes(colour = bird_id))
  }
  rows <- rows_per_frame(animate_map(make_map(c(0, 30, 60))))
  expect_equal(rows[, 1], rep(c(1L, 0L, 0L), c(2, 3, 4)))
  expect_equal(rows[, 2], rep(c(0L, 1L, 0L), c(2, 3, 4)))
  expect_equal(rows[, 3], rep(c(0L, 0L, 1L), c(2, 3, 4)))
  # dates do not go with numbers
  expect_error(
    animate_map(make_map(as.Date("2023-01-01") + 0:1)),
    "same kind as the time of the animation"
  )
})

test_that("point animation handles events without a location", {
  x_empty <- x
  sf::st_geometry(x_empty)[c(3, 14)] <- sf::st_point()
  result <- animate_map(make_points_map(x_empty))
  # building the frames tweens the points between time steps
  expect_no_error(ggplot2::ggplot_build(result))
})

# ===========================================================================
# animate_map — warnings for irregular or unaligned timestamps
# ===========================================================================

test_that("geom_event_point retains tidytracks_track_col attribute", {
  p <- make_points_map(x)
  expect_identical(attr(p$layers[[1]]$data, "tidytracks_track_col"), "bird_id")
})

test_that("animate_map warns on non-regular timestamps", {
  # single track with an irregular step (the last step is 15 min, not 10 min)
  x_one <- x |> dplyr::filter(bird_id == "A")
  x_irreg <- x_one
  x_irreg$date_time[10] <- x_irreg$date_time[10] + 300
  # caught for both path layers (where the final event is stored separately)
  # and point layers
  expect_warning(
    animate_map(make_paths_map(x_irreg)),
    "not regular.*tt_regular_time\\(\\)"
  )
  expect_warning(
    animate_map(make_points_map(x_irreg)),
    "not regular.*tt_regular_time\\(\\)"
  )
  # duplicate timestamps within a track also warn
  x_dup <- x_one
  x_dup$date_time[4] <- x_dup$date_time[3]
  expect_warning(animate_map(make_points_map(x_dup)), "not regular")
})

test_that("animate_map does not warn on regular grids with gaps", {
  # dropping a fix leaves a 20-minute gap (an exact multiple of 10 minutes),
  # as produced by tt_regular_time(..., max_time_lag = ...)
  x_gap <- x |>
    dplyr::filter(bird_id == "A") |>
    dplyr::slice(-4)
  expect_no_warning(animate_map(make_paths_map(x_gap)))
  expect_no_warning(animate_map(make_points_map(x_gap)))
})

test_that("animate_map warns when concurrent tracks share few timestamps", {
  # regular tracks shifted by 5 minutes (as without snap_times = TRUE):
  # 0% of overlapping timestamps are shared
  x_shifted <- x
  x_shifted$date_time[x_shifted$bird_id == "B"] <-
    x_shifted$date_time[x_shifted$bird_id == "B"] + 300
  expect_warning(
    animate_map(make_paths_map(x_shifted)),
    "0% of timestamps where tracks overlap.*snap_times = TRUE"
  )
  expect_warning(
    animate_map(make_points_map(x_shifted)),
    "0% of timestamps where tracks overlap.*snap_times = TRUE"
  )
  expect_warning(
    animate_map(make_trail_map(x_shifted), points = "current"),
    "0% of timestamps where tracks overlap.*snap_times = TRUE"
  )
})

test_that("animate_map does not warn on aligned or non-overlapping tracks", {
  # aligned tracks starting at different times (100% of overlapping times
  # shared)
  expect_no_warning(animate_map(make_paths_map(x_late)))
  expect_no_warning(animate_map(make_points_map(x_late)))
  # regular tracks that do not overlap in time at all
  x_disjoint <- x
  x_disjoint$date_time[x_disjoint$bird_id == "B"] <-
    x_disjoint$date_time[x_disjoint$bird_id == "B"] + 7200
  expect_no_warning(animate_map(make_paths_map(x_disjoint)))
  expect_no_warning(animate_map(make_points_map(x_disjoint)))
})

test_that("animate_map combines both timestamp warnings into one", {
  # raw-like multi-track data: irregular steps and unaligned timestamps
  x_both <- x
  x_both$date_time[x_both$bird_id == "A"] <-
    x_both$date_time[x_both$bird_id == "A"] +
    c(0, 12, 5, 29, 3, 41, 7, 19, 2, 0)
  x_both$date_time[x_both$bird_id == "B"] <-
    x_both$date_time[x_both$bird_id == "B"] + 300 +
    c(0, 17, 4, 23, 8, 31, 11, 2, 14, 0)
  # emits a single warning mentioning both regularity and shared timestamps
  expect_warning(
    animate_map(make_paths_map(x_both)),
    "not regular.*shared between individuals.*snap_times = TRUE"
  )
  # irregular concurrent tracks that still share 100% of timestamps warn only
  # about regularity, while recommending snap_times = TRUE
  x_irreg_shared <- x
  x_irreg_shared$date_time[c(5, 15)] <- x_irreg_shared$date_time[c(5, 15)] + 120
  expect_warning(
    animate_map(make_points_map(x_irreg_shared)),
    "^Track timestamps are not regular\\. .*snap_times = TRUE"
  )
})

test_that("animate_map warns when all events of a track are simultaneous", {
  # two events of track A, at the same time
  x_same <- x[1:2, ]
  x_same$date_time[2] <- x_same$date_time[1]
  expect_warning(
    animate_map(make_points_map(x_same)),
    "Track timestamps are not regular"
  )
})

test_that("single-event tracks produce no timestamp warnings", {
  x_single <- x |> dplyr::slice(c(1, 11))
  expect_no_warning(animate_map(make_points_map(x_single)))
})

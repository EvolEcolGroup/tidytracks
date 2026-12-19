skip_if_not_installed("gganimate")

# the tracks of the tests (make_test_tracks() is in helper_animate.R)
tracks <- make_test_tracks()
tracks_late <- tracks
tracks_late$date_time[tracks_late$bird_id == "B"] <-
  tracks_late$date_time[tracks_late$bird_id == "B"] + 600

# renders an animation into small png files, and returns the md5 sums of the
# frames and the variables of the frames (without the paths of the files)
frames_of <- function(render, animation, ...) {
  dir <- tempfile()
  on.exit(unlink(dir, recursive = TRUE))
  result <- render(
    animation,
    ...,
    renderer = gganimate::file_renderer(dir, overwrite = TRUE),
    device = "png",
    width = 200,
    height = 200
  )
  vars <- attr(result, "frame_vars")
  list(
    md5 = unname(tools::md5sum(unlist(result))),
    vars = vars[setdiff(names(vars), "frame_source")]
  )
}

test_that("render_animation draws the same frames as gganimate::animate", {
  # paths, with a frame per time step: also on CRAN, where it catches changes
  # in gganimate when CRAN checks its reverse dependencies
  animation <- animate_map(make_paths_map(tracks_late))
  n_timesteps <- attr(animation, "n_timesteps")
  expect_identical(
    frames_of(render_animation, animation, nframes = n_timesteps),
    frames_of(gganimate::animate, animation, nframes = n_timesteps)
  )
  # the other cases render many frames, which is slow on CRAN's Windows
  # machine
  skip_on_cran()
  maps <- list(
    paths = make_paths_map(tracks_late),
    points = make_points_map(tracks_late)
  )
  for (type in names(maps)) {
    animation <- animate_map(maps[[type]])
    n_timesteps <- attr(animation, "n_timesteps")
    # a frame per time step (for paths, tested above), tweened frames, and
    # pauses with rewind
    cases <- list(
      list(nframes = n_timesteps),
      list(nframes = 2L * n_timesteps),
      list(nframes = n_timesteps + 6L, start_pause = 2, end_pause = 1,
           rewind = TRUE)
    )
    if (type == "paths") {
      cases <- cases[-1]
    }
    for (args in cases) {
      expect_identical(
        rlang::inject(frames_of(render_animation, animation, !!!args)),
        rlang::inject(frames_of(gganimate::animate, animation, !!!args))
      )
    }
  }
})

test_that("render_animation has a frame per time step by default", {
  animation <- animate_map(make_paths_map(tracks))
  n_timesteps <- attr(animation, "n_timesteps")
  # a renderer that returns what it gets
  keep <- function(frames, fps) list(frames = frames, fps = fps)
  result <- render_animation(animation, renderer = keep)
  expect_length(result$frames, n_timesteps)
  expect_identical(nrow(attr(result, "frame_vars")), n_timesteps)
  # with a duration, the frame rate fits the frames in it, as in gganimate
  result <- render_animation(animation, duration = 2, renderer = keep)
  expect_length(result$frames, n_timesteps)
  expect_equal(result$fps, n_timesteps / 2)
  result <- render_animation(animation, duration = 2, fps = 3, renderer = keep)
  expect_length(result$frames, 6L)
})

test_that("render_animation checks its arguments", {
  expect_error(
    render_animation(make_paths_map(tracks)),
    "must be a <gganim> object"
  )
  expect_error(
    render_animation(animate_map(make_paths_map(tracks)), device = "abc"),
    "Unsupported device"
  )
})

test_that("gganimate's scene provides what render_animation uses", {
  # render_animation() draws the frames with gganimate's internal scene: if a
  # version of gganimate changes it, this test fails (render_animation() would
  # then fall back on gganimate::animate())
  animation <- animate_map(make_paths_map(tracks))
  n_timesteps <- attr(animation, "n_timesteps")
  built <- build_animation(animation, n_timesteps)
  expect_true(scene_is_supported(built))
  expect_equal(built$scene$nframes, n_timesteps)
  expect_identical(nrow(built$scene$frame_vars), n_timesteps)
  # the arguments of the methods used (the inner functions of ggproto methods)
  plot_frame <- environment(built$scene$plot_frame)$f
  expect_true(
    all(c("plot", "i", "widths", "heights") %in% names(formals(plot_frame)))
  )
  get_frame <- environment(built$scene$get_frame)$f
  expect_true(all(c("plot", "i") %in% names(formals(get_frame))))
  # a frame gives a plot table (on a device, without a file), and its
  # dimensions
  grDevices::pdf(NULL)
  table <- frame_gtable(built$scene$get_frame(built, 1))
  grDevices::dev.off()
  expect_s3_class(table, "gtable")
  dims <- frame_dims(built, 1)
  expect_s3_class(dims$widths, "unit")
  expect_s3_class(dims$heights, "unit")
  # renderers take the files of the frames and the frame rate
  expect_named(formals(gganimate::file_renderer()), c("frames", "fps"))
})

test_that("render_animation falls back on gganimate::animate", {
  animation <- animate_map(make_paths_map(tracks))
  n_timesteps <- attr(animation, "n_timesteps")
  local_mocked_bindings(scene_is_supported = function(built) FALSE)
  expect_warning(
    fallback <- frames_of(render_animation, animation),
    "rendered by"
  )
  expect_identical(
    fallback,
    frames_of(gganimate::animate, animation, nframes = n_timesteps)
  )
})

test_that("render_animation draws the same frames on two workers", {
  skip_on_cran()
  skip_if_not_installed("future")
  skip_if_not_installed("tidyterra")
  # the workers load the installed tidytracks, not the one loaded by
  # load_all() of devtools (which marks the namespace with .__DEVTOOLS__,
  # as pkgload::is_dev_package() checks; pkgload is not a dependency)
  skip_if(
    exists(
      ".__DEVTOOLS__", envir = asNamespace("tidytracks"), inherits = FALSE
    ),
    "the workers would not load the tidytracks being tested"
  )
  # a raster basemap (from tidyterra, whose layer keeps a terra raster, which
  # cannot be copied to another R session), and a theme set in this session
  set.seed(1)
  basemap <- terra::rast(
    nrows = 20, ncols = 20, nlyrs = 3,
    xmin = -0.5, xmax = 2, ymin = -0.5, ymax = 2, crs = "EPSG:4326",
    vals = sample(0:255, 1200, replace = TRUE)
  )
  map <- ggplot2::ggplot() +
    tidyterra::geom_spatraster_rgb(data = basemap) +
    geom_event_path(
      data = tracks,
      ggplot2::aes(colour = .data$bird_id),
      linewidth = 2
    )
  animation <- animate_map(map)
  old_theme <- ggplot2::theme_set(ggplot2::theme_dark())
  on.exit(ggplot2::theme_set(old_theme), add = TRUE)
  sequential <- frames_of(render_animation, animation)
  old_plan <- future::plan(future::multisession, workers = 2)
  on.exit(future::plan(old_plan), add = TRUE)
  expect_identical(frames_of(render_animation, animation), sequential)
})

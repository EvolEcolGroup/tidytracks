# Fixtures of the animation tests (test_animate_map.R and
# test_render_animation.R)

# helper: build a minimal move2 object ----
make_test_tracks <- function(crs = 4326) {
  times <- seq(
    as.POSIXct("2023-01-01 00:00:00", tz = "UTC"),
    by = "10 mins",
    length.out = 10
  )
  df <- data.frame(
    bird_id = rep(c("A", "B"), each = 10),
    date_time = rep(times, 2),
    x = c(seq(0, 1, length.out = 10), seq(0.5, 1.5, length.out = 10)),
    y = c(seq(0, 1, length.out = 10), seq(0.5, 1.5, length.out = 10))
  )
  sf_df <- sf::st_as_sf(df, coords = c("x", "y"), crs = crs)
  move2::mt_as_move2(
    sf_df,
    track_id_column = "bird_id",
    time_column = "date_time"
  )
}

# helpers: minimal ggplots using the tt geoms ----
make_paths_map <- function(x) {
  ggplot2::ggplot() +
    geom_event_path(
      data = x,
      ggplot2::aes(colour = .data$bird_id),
      linewidth = 2
    )
}

make_points_map <- function(x) {
  ggplot2::ggplot() +
    geom_event_point(
      data = x,
      ggplot2::aes(colour = .data$bird_id),
      size = 3
    )
}

# the points of the tracks at the heads of their paths (thin and grey), as
# with animate_map(points = "current")
make_trail_map <- function(x) {
  ggplot2::ggplot() +
    geom_event_path(data = x, colour = "grey60", linewidth = 0.3) +
    geom_event_point(
      data = x,
      ggplot2::aes(colour = .data$bird_id),
      size = 4
    )
}

# a layer that changes over time: a square for each of the times 0, 30 and 60
# minutes after the start of make_test_tracks(), in the column `date_time` of
# the tracks
make_timed_squares <- function(times = as.POSIXct("2023-01-01", tz = "UTC") +
                                 c(0, 30, 60) * 60) {
  squares <- lapply(seq_along(times) - 1, function(k) {
    sf::st_polygon(list(rbind(
      c(k, 0), c(k + 0.4, 0), c(k + 0.4, 0.4), c(k, 0.4), c(k, 0)
    )))
  })
  sf::st_sf(
    date_time = times,
    square = letters[seq_along(times)],
    geometry = sf::st_sfc(squares, crs = 4326)
  )
}

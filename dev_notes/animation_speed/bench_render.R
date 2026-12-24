# Whole render of one of the animations of the article, with an installed
# tidytracks. Usage: Rscript bench_render.R <library> <label> <case> [frames_dir]
# case: ex1 (paths, first 30 days, 12 h steps), ex3 (the third animation of
# Lizzie's article: daily steps, pre-projected 160k-cell basemap), ex3h12 (the
# same with 12 h steps), ex3dev (the third animation as on dev: 12 h steps, a
# ~5e5-cell basemap). Environment: TT_LAND ("small" or "medium" land
# polygons), TT_ARTICLE_DATA (the article's data folder), TT_BASEMAP.
# With frames_dir, the frames are written there as PNGs (file_renderer) instead
# of a video.
args <- commandArgs(trailingOnly = TRUE)
lib <- args[1]; label <- args[2]; case <- args[3]
frames_dir <- if (length(args) >= 4) args[4] else NULL
suppressPackageStartupMessages({
  library(tidytracks, lib.loc = lib)
  library(ggplot2); library(sf); library(gganimate); library(terra); library(tidyterra)
})
data_dir <- Sys.getenv("TT_ARTICLE_DATA", "~/git/tidytracks/vignettes/articles/data")
bmap_file <- Sys.getenv("TT_BASEMAP", file.path(data_dir, "southern_ocean_bathymetry.tif"))
t0 <- Sys.time()
df <- tt_read_data(events = file.path(data_dir, "wanderer_example_tracks.csv"),
  col_track_id = "bird_id", col_coords = c("lon", "lat"), col_date_time = "date_time")
interval <- if (case == "ex3") 24 else 12  # ex3h12: 12 h, the small basemap
df <- tt_regular_time(df, interval = units::as_units(interval, "hour"), snap_times = TRUE)
colony <- data.frame(colony = "Bird Island", lon = -38.03, lat = -54) |>
  st_as_sf(coords = c("lon", "lat")) |> st_set_crs(4326)
land <- rnaturalearth::ne_countries(scale = Sys.getenv("TT_LAND", "small"), returnclass = "sf")
my_crs <- "+proj=laea +lat_0=-90 +lon_0=0 +x_0=0 +y_0=0 +datum=WGS84 +units=m +no_defs"
if (case == "ex1") {
  df_sub <- dplyr::filter(df, date_time <= (min(df$date_time) + lubridate::days(30)))
  map <- ggplot() +
    geom_event_path(data = df_sub, aes(col = bird_id), size = 1.5, lineend = "round") +
    geom_sf(data = land, fill = "grey50", col = NA) +
    geom_sf(data = colony, pch = 24, fill = "yellow") +
    coord_sf(crs = my_crs,
      xlim = range(st_coordinates(st_transform(df_sub, my_crs))[, "X"]),
      ylim = range(st_coordinates(st_transform(df_sub, my_crs))[, "Y"]))
  map_anim <- animate_map(map, wake_length = 0.3, label_format = "%B %d")
  dims <- list(duration = 5, width = 540, height = 400)
} else {
  bmap <- rast(bmap_file)
  if (case == "ex3dev") bmap <- disagg(bmap, 2)  # ex3h12 keeps the small one
  use_s2 <- sf_use_s2(FALSE)
  land_so <- suppressMessages(suppressWarnings(
    st_crop(land, c(xmin = -180, xmax = 180, ymin = -90, ymax = -15))))
  invisible(suppressMessages(sf_use_s2(use_s2)))
  map <- ggplot() + geom_spatraster_rgb(data = bmap) +
    geom_sf(data = land_so, fill = "grey50", col = NA) +
    geom_event_path(data = df, aes(col = bird_id), size = 2, lineend = "round") +
    geom_sf(data = colony, pch = 24, fill = "yellow") + coord_sf(crs = my_crs) +
    theme_void() +
    theme(plot.background = element_rect(fill = "white", colour = "white"))
  map_anim <- animate_map(map, wake_length = 0.1, label_format = "%B %Y")
  dims <- list(duration = 20, width = 568, height = 500)
}
t_setup <- as.numeric(Sys.time() - t0, units = "secs")
renderer <- if (is.null(frames_dir)) av_renderer(tempfile(fileext = ".mp4")) else
  file_renderer(frames_dir, prefix = "frame", overwrite = TRUE)
t0 <- Sys.time()
res <- suppressMessages(gganimate::animate(map_anim,
  nframes = attr(map_anim, "n_timesteps"), duration = dims$duration,
  renderer = renderer, width = dims$width, height = dims$height,
  units = "px", res = 96))
t_render <- as.numeric(Sys.time() - t0, units = "secs")
cat(sprintf("%s\t%s\t%s\t%d\t%.2f\t%.2f\n", format(Sys.time(), "%H:%M:%S"),
  label, case, attr(map_anim, "n_timesteps"), t_setup, t_render))

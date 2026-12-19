# Frames as PNG or BMP: whole render of the article's year-long animation
# (12-hour steps, the pre-projected basemap, medium-scale land: 730 frames)
# with render_animation() on one worker, in two parts: drawing the frames
# into files (file_renderer(), what render_animation() does before the
# renderer), then encoding them into an mp4 (av::av_encode_video(), what
# gganimate::av_renderer() does with them). Keeps the video of the run in
# <out>/<device>.mp4, to compare the outputs.
# Usage: Rscript bench_device.R <library> <device> <out>
# Environment: TT_ARTICLE_DATA (the article's data folder). Pin the process to
# the cores to use (taskset -c 0-3 on laptopX1gen14's performance cores).
args <- commandArgs(trailingOnly = TRUE)
lib <- path.expand(args[1]); device <- args[2]; out <- path.expand(args[3])
.libPaths(c(lib, .libPaths()))
suppressPackageStartupMessages({
  library(tidytracks)
  library(ggplot2); library(sf); library(terra); library(tidyterra)
})
data_dir <- Sys.getenv("TT_ARTICLE_DATA", "~/git/tidytracks/vignettes/articles/data")
df <- tt_read_data(events = file.path(data_dir, "wanderer_example_tracks.csv"),
  col_track_id = "bird_id", col_coords = c("lon", "lat"), col_date_time = "date_time")
df <- tt_regular_time(df, interval = units::as_units(12, "hour"), snap_times = TRUE)
colony <- data.frame(colony = "Bird Island", lon = -38.03, lat = -54) |>
  st_as_sf(coords = c("lon", "lat")) |> st_set_crs(4326)
land <- rnaturalearth::ne_countries(scale = "medium", returnclass = "sf")
my_crs <- "+proj=laea +lat_0=-90 +lon_0=0 +x_0=0 +y_0=0 +datum=WGS84 +units=m +no_defs"
bmap <- rast(file.path(data_dir, "southern_ocean_bathymetry.tif"))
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
# the frames, as render_animation() writes them before calling the renderer
frames_dir <- tempfile()
t0 <- Sys.time()
frames <- suppressMessages(render_animation(map_anim, duration = 20,
  renderer = gganimate::file_renderer(frames_dir, overwrite = TRUE),
  device = device, width = 568, height = 500, units = "px", res = 96))
t_frames <- as.numeric(Sys.time() - t0, units = "secs")
files <- unlist(frames)
mb <- sum(file.size(files)) / 1e6
# the video, as gganimate::av_renderer() makes it from the frames
video <- file.path(out, paste0(device, ".mp4"))
fps <- length(files) / 20
t0 <- Sys.time()
av::av_encode_video(files, output = video, framerate = fps, verbose = FALSE)
t_encode <- as.numeric(Sys.time() - t0, units = "secs")
unlink(frames_dir, recursive = TRUE)
cat(sprintf("%s\t%s\t%d\t%.0f\t%.2f\t%.2f\t%.2f\t%s\n",
  format(Sys.time(), "%H:%M:%S"), device, length(files), mb, t_frames,
  t_encode, t_frames + t_encode,
  strsplit(readLines("/proc/loadavg"), " ")[[1]][1]))

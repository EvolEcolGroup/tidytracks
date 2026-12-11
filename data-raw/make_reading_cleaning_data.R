# Make the datasets used in the article "Reading and cleaning data"
# (vignettes/articles/reading_cleaning.Rmd), and save them in
# vignettes/articles/data. Run from the root of the package.
#
# All the datasets are derived from the simulated shags of the main vignette
# (inst/extdata/shag_tracks.csv), to which we add problems that are typical of
# raw tracking data:
# - two birds tracked every 10 minutes rather than every 5;
# - two long gaps (6 hours), where the logger did not record;
# - a fast flight home (with a tailwind), faster than the maximum speed used
#   to remove outliers;
# - failed fixes recorded at null island (0, 0): a run of them, which leaves a
#   gap of more than an hour, and isolated ones;
# - duplicated records.
# We also add a column with the model of logger carried by each bird (a
# column of metadata, to summarise the sampling intervals by).

library(sf)

set.seed(123)
out_dir <- "vignettes/articles/data"

shags <- read.csv("inst/extdata/shag_tracks.csv")
colony <- c(lon = shags$colony_lon[1], lat = shags$colony_lat[1])

# positions in metres, in an azimuthal equidistant projection centred on the
# colony
crs_local <- paste0(
  "+proj=aeqd +lon_0=", colony[["lon"]], " +lat_0=", colony[["lat"]],
  " +units=m +datum=WGS84 +no_defs"
)
to_xy <- function(lon, lat) {
  pts <- st_as_sf(data.frame(lon = lon, lat = lat), coords = c("lon", "lat"), crs = 4326)
  st_coordinates(st_transform(pts, crs_local))
}
to_lonlat <- function(xy) {
  pts <- st_as_sf(data.frame(x = xy[, 1], y = xy[, 2]), coords = c("x", "y"), crs = crs_local)
  st_coordinates(st_transform(pts, 4326))
}
# distances from the colony (km) of some rows of `shags`
dist_colony <- function(rows) {
  sqrt(rowSums(to_xy(shags$lon[rows], shags$lat[rows])^2)) / 1000
}

################################################################################
# Two birds tracked every 10 minutes
################################################################################

# keep every other location of kb_17 and kb_19
odd <- ave(seq_len(nrow(shags)), shags$bird_id, FUN = seq_along) %% 2 == 1
shags <- shags[!shags$bird_id %in% c("kb_17", "kb_19") | odd, ]
rownames(shags) <- NULL
# these two birds carried a different model of logger (B), set to record
# every 10 minutes; the others carried model A, set to record every 5 minutes
shags$logger_model <- ifelse(shags$bird_id %in% c("kb_17", "kb_19"), "B", "A")

################################################################################
# Two long gaps
################################################################################

# 6 hours without records: kb_29 while it is at sea (between its two visits to
# the colony), and kb_38 in the middle of its track (it stays at the colony)
shags_time <- as.POSIXct(shags$date_time, tz = "UTC")
in_gap <- function(bird, from, to) {
  shags$bird_id == bird &
    shags_time >= as.POSIXct(from, tz = "UTC") &
    shags_time <= as.POSIXct(to, tz = "UTC")
}
gap <- in_gap("kb_29", "2022-01-05 07:45:00", "2022-01-05 13:45:00") |
  in_gap("kb_38", "2022-12-30 19:00:00", "2022-12-31 01:00:00")
shags <- shags[!gap, ]
rownames(shags) <- NULL

################################################################################
# Small datasets with different date-time formats
################################################################################

# the first 5 locations of kb_17
shags_few <- shags[1:5, c("bird_id", "date_time", "lon", "lat")]
times <- as.POSIXct(shags_few$date_time, tz = "UTC")

# day/month/year dates, with the date and the time in separate columns
shags_dmy <- data.frame(
  bird_id = shags_few$bird_id,
  date = format(times, "%d/%m/%Y"),
  time = format(times, "%H:%M:%S"),
  lon = shags_few$lon,
  lat = shags_few$lat
)
write.csv(
  shags_dmy,
  file.path(out_dir, "shags_dates_dmy.csv"),
  row.names = FALSE
)

# month/day/year dates (all ambiguous, as the days are not after the 12th)
shags_mdy <- shags_few
shags_mdy$date_time <- format(times, "%m/%d/%Y %H:%M:%S")
write.csv(
  shags_mdy,
  file.path(out_dir, "shags_dates_mdy.csv"),
  row.names = FALSE
)

# ISO 8601 date-times, with a "T" between date and time, and a "Z" for UTC
shags_iso <- shags_few
shags_iso$date_time <- format(times, "%Y-%m-%dT%H:%M:%SZ")
write.csv(
  shags_iso,
  file.path(out_dir, "shags_dates_iso.csv"),
  row.names = FALSE
)

################################################################################
# A fast flight home
################################################################################

# kb_45 flies home from its first trip at about 80 km/h rather than about 48
# km/h, as it could with a strong tailwind: it covers the same straight route
# over the sea (see make_simulated_shag_tracks.R) in less time, and is back
# at the colony for the remaining locations of the flight. McConnell's filter
# at 60 km/h removes part of this flight, although it is genuine.
fast_speed <- 80
kb_45 <- which(shags$bird_id == "kb_45")
kb_45_xy <- to_xy(shags$lon[kb_45], shags$lat[kb_45])
kb_45_time <- as.numeric(as.POSIXct(shags$date_time[kb_45], tz = "UTC"))
d <- sqrt(rowSums(kb_45_xy^2)) / 1000
# speed (km/h) of the step to each location
speed <- c(NA, sqrt(rowSums(diff(kb_45_xy)^2)) / 1000 / (diff(kb_45_time) / 3600))
# the first return to the colony (within 1 km) after kb_45 first goes beyond
# 3 km, and the start of the flight home: the last location before it reached
# at a speed below 20 km/h (the end of the foraging)
home <- which(d < 1 & seq_along(d) > min(which(d > 3)))[1]
start <- home - 1
while (speed[start] > 20) start <- start - 1
flight <- start:home
# the same route, at the faster speed
cum <- c(0, cumsum(sqrt(rowSums(diff(kb_45_xy[flight, ])^2))))
along <- pmin(fast_speed * 1000 * (kb_45_time[flight] - kb_45_time[start]) / 3600, max(cum))
fast_xy <- cbind(
  approx(cum, kb_45_xy[flight, 1], along)$y,
  approx(cum, kb_45_xy[flight, 2], along)$y
)
# GPS error once the bird is back at the colony
back <- along == max(cum)
fast_xy[back, ] <- fast_xy[back, ] + rnorm(2 * sum(back), 0, 5)
fast_lonlat <- to_lonlat(fast_xy)
shags$lon[kb_45[flight]] <- round(fast_lonlat[, 1], 6)
shags$lat[kb_45[flight]] <- round(fast_lonlat[, 2], 6)

################################################################################
# A messy version of the full dataset, with failed fixes recorded at null island
# (0, 0) and duplicated records
################################################################################

# candidates for errors: events that are neither the first nor the last of
# their track (so that the tracks keep their start and end), and not in the
# fast flight of kb_45
first_last <- !duplicated(shags$bird_id) |
  !duplicated(shags$bird_id, fromLast = TRUE)

# 13 consecutive failed fixes (65 minutes) while kb_43 flies steadily away from
# the colony, after it leaves it for the last time (beyond 3 km), which leave
# a gap of 70 minutes in the track
kb_43 <- which(shags$bird_id == "kb_43")
d <- dist_colony(kb_43)
leaves <- max(which(d[-length(d)] <= 3 & d[-1] > 3)) + 1
failed_run <- kb_43[leaves + 0:12]
# 20 isolated failed fixes, which make the sampling interval irregular
candidates <- setdiff(which(!first_last), c(failed_run, kb_45[flight]))
failed_isolated <- sample(candidates, 20)
failed <- c(failed_run, failed_isolated)
shags$lon[failed] <- 0
shags$lat[failed] <- 0

# duplicated records, of events that are not failed fixes
candidates <- setdiff(candidates, failed_isolated)
dup_rows <- sample(candidates, 20)
# 5 records that duplicate the time stamp of an event, but are at null island
dup_null_island <- shags[dup_rows[1:5], ]
dup_null_island$lon <- 0
dup_null_island$lat <- 0
# 15 exact copies of an event
dup_exact <- shags[dup_rows[6:20], ]

# place each duplicate right after the original event
shags_raw <- rbind(shags, dup_null_island, dup_exact)
shags_raw <- shags_raw[order(c(seq_len(nrow(shags)), dup_rows)), ]

write.csv(
  shags_raw,
  file.path(out_dir, "shag_tracks_raw.csv"),
  row.names = FALSE
)

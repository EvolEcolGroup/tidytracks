# Simulate the example dataset of shag tracks (shag_tracks.csv).
#
# The tracks are entirely simulated, so that the package does not distribute
# any real tracking data. They mimic GPS tracks of shags breeding at a single
# colony, and have the features that the main vignette and the article
# "Reading and cleaning data" rely on (trips, missing fixes and outliers).
# NB This file cannot be run without the high-resolution coastline data, which
# are much too large to be distributed on GitHub or CRAN. However you can
# use your own coastline data and adapt the code to use that. Even with the
# exact coastline data, the output may differ slightly with different versions
# of R, sf or terra.
#
# - The birds stay at sea: flights follow routes through the sea (on a 100 m
#   grid of the coastline).
# - Each bird is faithful to its own foraging area: a few patches near the
#   coast, within `bird_radius` of each other, among which it chooses on each
#   trip. Some birds share a foraging ground (their areas are centred near
#   the same point, so their home ranges overlap in part); others have an area
#   of their own. A trip is a chain of foraging bouts at these patches, linked
#   by short hops; within a bout the bird moves little (an Ornstein-Uhlenbeck
#   process of a few hundred metres, with occasional short moves).
# - Commuting flights between the colony and the foraging area go through one
#   or two waypoints to the side of the shortest route, drawn again for every
#   flight, and wander from side to side, so the routes of a bird differ from
#   trip to trip.
# - The movement parameters (flight speeds, bouts per trip, bout durations,
#   distance from the coast, GPS error) are summaries of some real shag
#   GPS tracking data. Two of the three shared foraging grounds are placed where
#   real females foraged; the routes of the real birds are not used.
#

library(sf)
library(terra)

################################################################################
# Set up
################################################################################

# Set up colony and projection
colony <- c(lon = -68.069, lat = -67.571)
# local azimuthal equidistant projection centred on the colony, in metres
crs_local <- paste0(
  "+proj=aeqd +lon_0=", colony[["lon"]], " +lat_0=", colony[["lat"]],
  " +units=m +datum=WGS84 +no_defs"
)
# The coastline (land and ice shelf), not distributed with the package
coast_dsn <- "path/to/coastline"
coast_layer <- "coastline_layer"
# the coastline polygons (sf, in crs_local) within `half_width` metres of the
# colony (east-west and north-south)
read_coast <- function(half_width = 80000) {
  coast <- sf::st_read(dsn = coast_dsn, layer = coast_layer, quiet = TRUE) |>
    sf::st_transform(crs_local) |>
    sf::st_make_valid()
  box <- sf::st_bbox(
    c(xmin = -half_width, ymin = -half_width, xmax = half_width, ymax = half_width),
    crs = sf::st_crs(crs_local)
  )
  suppressWarnings(sf::st_crop(coast, box))
}

# Simulation settings
set.seed(12) # the seed used for shag_tracks.csv
out_file <- "inst/extdata/shag_tracks.csv"
# interval between fixes (minutes), the same for all birds
dt <- 5
# the run of fixes after kb_43 last leaves the colony during which it flies
# steadily away: the article "Reading and cleaning data" replaces them with
# failed fixes, leaving a gap of 70 minutes
kb_43_run <- 13
# half the width of the square of sea in which the birds move (m)
half_width <- 70000

################################################################################
# Movement parameters
################################################################################
# Based on real shag data (real values in the comments).

par <- list(
  # flight speed of each leg (km/h; real median 47-52, 10-90%: 24-75)
  flight_speed = c(mean = 51, sd = 5, min = 30, max = 58),
  # variation between the steps of a leg (km/h), and the fastest step: in the
  # real data, McConnell's filter at 60 km/h leaves no step above about 75
  # km/h
  flight_step_sd = 7,
  flight_step_max = 72,
  # flights wander from side to side of the route: an Ornstein-Uhlenbeck
  # offset (m) with this correlation between fixes 5 minutes apart
  flight_wiggle_sd = 600,
  flight_wiggle_rho = 0.7,
  # commuting flights go through 1 or 2 waypoints to the side of the shortest
  # route, offset by this share of the length of the route (at most
  # waypoint_max m)
  waypoint_offset = c(0.15, 0.35),
  waypoint_max = 3000,
  # foraging bouts per trip (the real values)
  bouts_per_trip = c(4, 2, 1, 1, 1, 1, 3, 2, 1, 1, 5, 2, 2, 1, 1, 6, 3, 4),
  # the foraging time of a trip is split between its bouts with gamma weights
  # of this shape, giving a few long bouts and some short ones (real bouts:
  # median 0.33 h, 10-90%: 0.03-4.2 h); no bout is shorter than min_bout_h
  bout_shape = 2,
  min_bout_h = 0.2,
  # within a bout, an Ornstein-Uhlenbeck process around the patch: sd (m) and
  # time scale (h) (real: radius of a bout median 180 m; foraging steps median
  # 0.27-0.52 km/h)
  bout_sd = 250,
  bout_tau = 8,
  # short moves within a patch, between two fixes: probability and sd (m) of
  # the move (real foraging steps: 10% faster than 2.7-3.9 km/h)
  bout_move = c(p = 0.08, sd = 600),
  # site fidelity: the n_patches patches of a bird are within bird_radius (m)
  # of the first one (real: bouts a median of 0.4-7 km from the centre of the
  # foraging of the bird; foraging fixes of the females: sd 0.6-2 km). Birds
  # that share a foraging ground start their area within ground_jitter (m) of
  # the centre of the ground
  bird_radius = 3000,
  n_patches = 5,
  ground_jitter = 1200,
  # patches are near the coast (m; real foraging fixes: median 75-170 m from
  # the coast, 90% < 460 m)
  patch_coast = c(30, 400),
  # GPS error (m; real steps at the colony: median 9 m)
  gps_sd = 5
)

################################################################################
# The map: sea, coast and routes through the sea
################################################################################
# Positions are in metres in the local projection (the colony is at 0, 0).

coast <- read_coast(half_width + 10000)
grid <- rast(
  ext(-half_width, half_width, -half_width, half_width),
  resolution = 100,
  crs = crs_local
)
land <- rasterize(vect(coast), grid, background = 0)
sea <- ifel(land == 0, 1, NA)
sea_v <- values(sea, mat = FALSE)
sea_cells <- which(!is.na(sea_v))
sea_xy <- xyFromCell(sea, sea_cells)

is_sea <- function(xy) {
  cell <- cellFromXY(sea, matrix(xy, ncol = 2))
  !is.na(cell) & !is.na(sea_v[cell])
}

# a stricter sea, without the cells that touch land, for the foraging bouts
# (a cell of the sea above can be up to half land, and a bout spends hours in
# a few cells)
land_touch <- rasterize(vect(coast), grid, background = 0, touches = TRUE)
strict_v <- values(ifel(land_touch == 0, 1, NA), mat = FALSE)
is_strict_sea <- function(xy) {
  cell <- cellFromXY(sea, matrix(xy, ncol = 2))
  !is.na(cell) & !is.na(strict_v[cell])
}

# the sea cell of raster r (of cells `cells` at `xy`) nearest to a point
nearest_cell <- function(p, cells, xy) {
  cells[which.min((xy[, 1] - p[1])^2 + (xy[, 2] - p[2])^2)]
}

# can a bird fly in a straight line from a to b without crossing land?
visible <- function(a, b) {
  n <- max(2, ceiling(sqrt(sum((b - a)^2)) / 50))
  t <- seq(0, 1, length.out = n)
  all(is_sea(cbind(a[1] + t * (b[1] - a[1]), a[2] + t * (b[2] - a[2]))))
}

# the cells of raster r from `start` down to the cell at distance 0, by
# steepest descent on the distances d (values of gridDist())
descend <- function(r, start, d) {
  path <- start
  cell <- start
  while (d[cell] > 0) {
    nb <- adjacent(r, cell, directions = 8)
    nb <- nb[!is.na(nb) & !is.na(d[nb])]
    cell <- nb[which.min(d[nb])]
    path <- c(path, cell)
  }
  path
}

# the staircase of cells of a path, straightened where the bird can see ahead
straighten <- function(xy) {
  i <- 1
  keep <- 1
  while (i < nrow(xy)) {
    j <- nrow(xy)
    while (j > i + 1 && !visible(xy[i, ], xy[j, ])) {
      j <- j - max(1, (j - i) %/% 8)
    }
    keep <- c(keep, j)
    i <- j
  }
  xy[keep, , drop = FALSE]
}

# Routes to and from the colony all go through the sea cell nearest to it
# (the harbour), so the distances to it are computed once.
harbour <- nearest_cell(c(0, 0), sea_cells, sea_xy)
target <- sea
target[harbour] <- 0
dist_harbour <- values(gridDist(target, target = 0), mat = FALSE)

# route from a point at sea to `to` (the nest), through the harbour
route_home <- function(from, to) {
  start <- nearest_cell(from, sea_cells, sea_xy)
  xy <- straighten(xyFromCell(sea, descend(sea, start, dist_harbour)))
  unique(rbind(from, xy, to))
}
# the same route, in the other direction
route_out <- function(from, to) {
  r <- route_home(to, from)
  r[rev(seq_len(nrow(r))), , drop = FALSE]
}

# shortest route through the sea between two points at sea, on a window of
# the map around them (NULL if there is none)
route_local <- function(from, to, margin = 5000) {
  if (visible(from, to)) {
    return(rbind(from, to))
  }
  w <- crop(sea, ext(
    min(from[1], to[1]) - margin, max(from[1], to[1]) + margin,
    min(from[2], to[2]) - margin, max(from[2], to[2]) + margin
  ))
  w_v <- values(w, mat = FALSE)
  w_cells <- which(!is.na(w_v))
  w_xy <- xyFromCell(w, w_cells)
  start <- nearest_cell(from, w_cells, w_xy)
  end <- nearest_cell(to, w_cells, w_xy)
  w[end] <- 0
  d <- values(gridDist(w, target = 0), mat = FALSE)
  if (is.na(d[start])) {
    return(NULL)
  }
  xy <- straighten(xyFromCell(w, descend(w, start, d)))
  unique(rbind(from, xy, to))
}

path_length <- function(path) sum(sqrt(rowSums(diff(path)^2)))

# distance from the colony (km) of points in the local projection
d_colony <- function(xy) sqrt(rowSums(matrix(xy, ncol = 2)^2)) / 1000

# candidate foraging patches: sea cells near the coast, not touching land,
# reachable from the colony
d_coast <- values(distance(ifel(land == 1, 1, NA)), mat = FALSE)[sea_cells]
reachable <- !is.na(dist_harbour[sea_cells])
near <- sea_xy[
  reachable & d_coast >= par$patch_coast[1] & d_coast <= par$patch_coast[2] &
    is_strict_sea(sea_xy),
]
near_d <- d_colony(near)

sample_one <- function(i) i[sample.int(length(i), 1)]

# does a route take the bird steadily away from the colony, once beyond 2 km?
steadily_away <- function(path) {
  cum <- c(0, cumsum(sqrt(rowSums(diff(path)^2))))
  s <- seq(0, cum[length(cum)], by = 200)
  d <- d_colony(cbind(approx(cum, path[, 1], s)$y, approx(cum, path[, 2], s)$y))
  all(diff(d[d > 2]) > 0)
}

# bearing (degrees clockwise from north) of points from the colony, and the
# difference between two bearings
near_bearing <- (atan2(near[, 1], near[, 2]) * 180 / pi) %% 360
bearing_diff <- function(a, b) abs((a - b + 180) %% 360 - 180)

# a point `dist` km from the colony in the direction `bearing`
at_bearing <- function(dist, bearing) {
  dist * 1000 * c(sin(bearing * pi / 180), cos(bearing * pi / 180))
}

# Foraging grounds shared by several birds (their centres).
grounds <- list(
  east = at_bearing(13, 79),
  west = at_bearing(6, 290),
  north = at_bearing(28, 10)
)

# a candidate patch about `dist` km from the colony (within 25 degrees of
# `bearing`, if given). With `monotonic`, the route to it must take the bird
# steadily away from the colony; with `straight`, the bird must be able to fly
# from it to the colony in a straight line over the sea (for the flight home of 
# kb_45, which the article "Reading and cleaning data" speeds up so that 
# McConnell's filter removes some fixes: the gap they leave must not cross land)
harbour_xy <- xyFromCell(sea, harbour)[1, ]
pick_centre <- function(dist, bearing = NULL, monotonic = FALSE, straight = FALSE) {
  ok <- abs(near_d - dist) < 0.08 * dist
  if (!is.null(bearing)) ok <- ok & bearing_diff(near_bearing, bearing) < 25
  if (!any(ok)) stop("no patch at ", dist, " km and ", bearing, " degrees")
  for (k in 1:500) {
    centre <- near[sample_one(which(ok)), ]
    if (monotonic && !steadily_away(route_out(c(0, 0), centre))) next
    if (straight && !visible(centre, harbour_xy)) next
    return(centre)
  }
  stop("no patch found with the route required")
}

# The foraging area of a bird: n_patches patches, the first at the candidate
# patch nearest to a random point within `jitter` m of `centre`, and the
# others within bird_radius of the first (and more than 4.5 km from the colony).
forage_area <- function(centre, jitter = 0) {
  for (k in 1:500) {
    r <- jitter * sqrt(runif(1))
    a <- runif(1, 0, 2 * pi)
    p <- centre + r * c(sin(a), cos(a))
    d_p <- sqrt((near[, 1] - p[1])^2 + (near[, 2] - p[2])^2)
    d_p[near_d <= 4.5] <- Inf
    if (min(d_p) > 3000) next
    first <- near[which.min(d_p), ]
    d_first <- sqrt((near[, 1] - first[1])^2 + (near[, 2] - first[2])^2)
    cand <- which(d_first > 300 & d_first < par$bird_radius & near_d > 4.5)
    if (length(cand) < 5 * par$n_patches) next
    patches <- rbind(first, near[cand[sample.int(length(cand), par$n_patches - 1)], ])
    rownames(patches) <- NULL
    # the patches must be linked by the sea
    linked <- vapply(
      seq_len(nrow(patches))[-1],
      function(i) !is.null(route_local(patches[1, ], patches[i, ])),
      logical(1)
    )
    if (all(linked)) return(patches)
  }
  stop("no foraging area found")
}
# the area of a bird at a shared foraging ground, or of its own
area_at <- function(ground) forage_area(grounds[[ground]], par$ground_jitter)
area_own <- function(dist, bearing = NULL, monotonic = FALSE, straight = FALSE) {
  forage_area(pick_centre(dist, bearing, monotonic, straight))
}

################################################################################
# Building blocks of a track
################################################################################
# Distances are in km, speeds in km/h, durations in hours, intervals between
# fixes (dt) in minutes. Each block returns a data frame of fixes, with the
# phase of the behaviour, the trip number (NA at the colony), and the bout
# number within the trip (NA outside the bouts).

n_fixes <- function(hours, dt, min = 2) max(min, round(hours * 60 / dt))

fixes <- function(xy, phase, trip, bout = NA) {
  data.frame(
    x = xy[, 1], y = xy[, 2], phase = phase, trip = trip, bout = bout,
    area = NA_character_
  )
}
last_xy <- function(f) c(f$x[nrow(f)], f$y[nrow(f)])
gps_error <- function(n) matrix(rnorm(2 * n, 0, par$gps_sd), n, 2)

# resting at the nest
rest <- function(hours, dt, nest) {
  n <- n_fixes(hours, dt)
  fixes(matrix(nest, n, 2, byrow = TRUE) + gps_error(n), "rest", NA)
}

leg_speed <- function() {
  s <- par$flight_speed
  min(max(rnorm(1, s[["mean"]], s[["sd"]]), s[["min"]]), s[["max"]])
}

# flight along a route, at a speed that varies from step to step (never above
# flight_step_max), wandering from side to side of the route; the last fix is
# at the end of the route. The bird takes off at a random time between two
# fixes, so the first step is shorter. The straight line between two fixes
# never crosses land: a step that would cut a corner of land ends at the bend
# of the route (so it is shorter), and the wandering is reduced where it would
# take a step over land.
fly <- function(path, speed, speed_sd, dt, phase, trip,
                wiggle_sd = par$flight_wiggle_sd) {
  cum <- c(0, cumsum(sqrt(rowSums(diff(path)^2))))
  len <- cum[length(cum)]
  at <- function(s) c(approx(cum, path[, 1], s)$y, approx(cum, path[, 2], s)$y)
  s <- 0
  while (s[length(s)] < len) {
    v <- min(max(rnorm(1, speed, speed_sd), 5), par$flight_step_max)
    step <- v * 1000 * dt / 60
    if (length(s) == 1) step <- step * runif(1)
    now <- s[length(s)]
    nxt <- min(now + step, len)
    if (!visible(at(now), at(nxt))) {
      bends <- cum[cum > now + 1 & cum < nxt]
      if (length(bends) > 0) nxt <- bends[1]
    }
    s <- c(s, nxt)
  }
  s <- s[-1]
  n <- length(s)
  route_xy <- t(vapply(s, at, numeric(2)))
  # direction of the route at each fix, and the offset to its side
  seg <- pmin(findInterval(s, cum, rightmost.closed = TRUE), nrow(path) - 1)
  dir <- path[seg + 1, , drop = FALSE] - path[seg, , drop = FALSE]
  dir <- dir / sqrt(rowSums(dir^2))
  rho <- par$flight_wiggle_rho^(dt / 5)
  off <- numeric(n)
  prev <- 0
  for (i in seq_len(n)) {
    off[i] <- rho * prev + rnorm(1, 0, wiggle_sd * sqrt(1 - rho^2))
    prev <- off[i]
  }
  off[n] <- 0
  # no wandering near the colony, where it could bring the bird back within
  # the buffer of the trip split
  off <- off * pmin(1, pmax(0, d_colony(route_xy) - 1) / 3)
  # place the fixes one after the other, halving the offset until the steps
  # from the previous fix and to the next point of the route are over the sea
  # (with no offset, they always are)
  xy <- route_xy
  last <- path[1, ]
  for (i in seq_len(n)) {
    ahead <- if (i < n) route_xy[i + 1, ] else NULL
    for (k in 0:4) {
      p <- route_xy[i, ] + off[i] / 2^k * c(-dir[i, 2], dir[i, 1])
      if (is_sea(p) && visible(last, p) && (is.null(ahead) || visible(p, ahead))) {
        xy[i, ] <- p
        break
      }
    }
    last <- xy[i, ]
  }
  fixes(xy, phase, trip)
}

# foraging bout: diving and resting on the water around a patch, as an
# Ornstein-Uhlenbeck process, with occasional short moves within the patch;
# moves that would end on land, or cross it, are not taken
bout <- function(hours, dt, centre, trip, bout_id) {
  n <- n_fixes(hours, dt, min = 1)
  rho <- exp(-dt / 60 / par$bout_tau)
  eps <- par$bout_sd * sqrt(1 - rho^2)
  off <- matrix(0, n, 2)
  cur <- c(0, 0)
  for (i in seq_len(n)[-1]) {
    proposal <- rho * cur + rnorm(2, 0, eps)
    if (runif(1) < par$bout_move[["p"]]) {
      proposal <- proposal + rnorm(2, 0, par$bout_move[["sd"]])
    }
    if (is_strict_sea(centre + proposal) && visible(centre + cur, centre + proposal)) {
      cur <- proposal
    }
    off[i, ] <- cur
  }
  fixes(sweep(off, 2, centre, "+") + gps_error(n), "forage", trip, bout_id)
}

# the point of a path at a share `f` of its length, and the unit vector to
# its left there
along <- function(path, f) {
  cum <- c(0, cumsum(sqrt(rowSums(diff(path)^2))))
  s <- f * cum[length(cum)]
  seg <- min(findInterval(s, cum), nrow(path) - 1)
  dir <- path[seg + 1, ] - path[seg, ]
  dir <- dir / sqrt(sum(dir^2))
  list(
    xy = c(approx(cum, path[, 1], s)$y, approx(cum, path[, 2], s)$y),
    left = c(-dir[2], dir[1])
  )
}

# does a path from a patch to the colony stay more than 2.5 km from the
# colony until it last comes within 3 km of it (so that the trip is not
# split)?
stays_out <- function(path) {
  cum <- c(0, cumsum(sqrt(rowSums(diff(path)^2))))
  s <- seq(0, cum[length(cum)], by = 100)
  d <- d_colony(cbind(approx(cum, path[, 1], s)$y, approx(cum, path[, 2], s)$y))
  beyond <- which(d > 3)
  length(beyond) == 0 || all(d[seq_len(max(beyond))] > 2.5)
}

# Route of a commuting flight between the nest and a patch (from the nest if
# `out`, to it otherwise): through 1 or 2 waypoints to the side of the
# shortest route (the shortest route if none is found, or without
# `waypoints`).
commute <- function(nest, patch, out = TRUE, waypoints = TRUE) {
  path <- route_home(patch, nest)
  len <- path_length(path)
  for (k in seq_len(if (waypoints) 30 else 0)) {
    n_way <- if (len < 10000) 1 else sample(1:2, 1)
    f <- sort(runif(n_way, 0.25, 0.75))
    ways <- t(vapply(f, function(fi) {
      a <- along(path, fi)
      offset <- min(
        par$waypoint_max,
        runif(1, par$waypoint_offset[1], par$waypoint_offset[2]) * len
      )
      a$xy + sample(c(-1, 1), 1) * offset * a$left
    }, numeric(2)))
    if (!all(is_sea(ways)) || any(d_colony(ways) < 3.5) ||
      anyNA(dist_harbour[cellFromXY(sea, ways)])) next
    stops <- rbind(patch, ways)
    legs <- lapply(seq_len(n_way), function(i) route_local(stops[i, ], stops[i + 1, ]))
    if (any(vapply(legs, is.null, logical(1)))) next
    legs <- c(legs, list(route_home(ways[n_way, ], nest)))
    via <- legs[[1]]
    for (leg in legs[-1]) via <- rbind(via, leg[-1, , drop = FALSE])
    if (!stays_out(via)) next
    path <- via
    break
  }
  if (out) path[rev(seq_len(nrow(path))), , drop = FALSE] else path
}

################################################################################
# Plans of behaviour
################################################################################

rest_for <- function(hours) list(type = "rest", hours = hours)
# A foraging trip with `forage` hours of foraging split between `n_bouts`
# bouts (by default, drawn from the real numbers of bouts per trip) at the
# patches of the bird.
# type "trip": a complete trip; "leave": the track ends away from the colony;
# "at_sea": the track starts while foraging.
# With `main_first`, the first bout is at the first patch of the area. A
# `slow_out` flight goes straight out (without waypoints) and is timed to stay
# steadily away from the colony for kb_43_run fixes beyond 3 km. `area` is the
# area the trip goes to: "home" (the bird's usual area), "alt" (another
# ground, now and then) or "far". With `straight_back`, the flight home takes
# the shortest route (without waypoints).
trip_to <- function(forage, type = "trip", n_bouts = NULL,
                    out_speed = leg_speed(), back_speed = leg_speed(),
                    speed_sd = par$flight_step_sd, main_first = FALSE,
                    slow_out = FALSE, wiggle_sd = par$flight_wiggle_sd,
                    area = "home", straight_back = FALSE) {
  if (is.null(n_bouts)) n_bouts <- sample_one(par$bouts_per_trip)
  list(
    type = type, forage = forage, n_bouts = n_bouts,
    out_speed = out_speed, back_speed = back_speed, speed_sd = speed_sd,
    main_first = main_first, slow_out = slow_out, wiggle_sd = wiggle_sd,
    area = area, straight_back = straight_back
  )
}

sim_trip <- function(p, patches, dt, nest, trip) {
  # no more bouts than the foraging time allows
  n_bouts <- max(1, min(p$n_bouts, floor(p$forage / par$min_bout_h)))
  w <- rgamma(n_bouts, shape = par$bout_shape)
  hours <- p$forage * w / sum(w)
  # the patches visited: any of the area's patches first, and then a
  # different one for each bout
  np <- nrow(patches)
  first <- if (p$main_first) 1 else sample_one(seq_len(np))
  visit <- first
  for (k in seq_len(n_bouts)[-1]) {
    visit <- c(visit, sample_one(setdiff(seq_len(np), visit[k - 1])))
  }
  # a straight flight home leaves from the first patch (from which the bird
  # can see the colony, see pick_centre())
  if (p$straight_back && visit[n_bouts] != 1) {
    visit[n_bouts] <- 1
    if (n_bouts > 1 && visit[n_bouts - 1] == 1) {
      visit[n_bouts - 1] <- sample_one(setdiff(seq_len(np), 1))
    }
    first <- visit[1]
  }

  out <- list()
  if (p$type %in% c("trip", "leave")) {
    path <- commute(nest, patches[first, ], out = TRUE, waypoints = !p$slow_out)
    speed <- p$out_speed
    if (p$slow_out) {
      # at least kb_43_run + 1 fixes beyond 3 km
      speed <- (path_length(path) / 1000 - 3) / ((kb_43_run + 1.5) * dt / 60)
    }
    out <- c(out, list(fly(path, speed, p$speed_sd, dt, "out", trip, p$wiggle_sd)))
  }
  for (k in seq_len(n_bouts)) {
    centre <- patches[visit[k], ]
    out <- c(out, list(bout(hours[k], dt, centre, trip, k)))
    if (k < n_bouts) {
      path <- route_local(last_xy(out[[length(out)]]), patches[visit[k + 1], ])
      out <- c(out, list(fly(path, leg_speed(), p$speed_sd, dt, "hop", trip, p$wiggle_sd)))
    }
  }
  if (p$type %in% c("trip", "at_sea")) {
    from <- last_xy(out[[length(out)]])
    path <- commute(nest, from, out = FALSE, waypoints = !p$straight_back)
    out <- c(out, list(fly(path, p$back_speed, p$speed_sd, dt, "back", trip, p$wiggle_sd)))
  }
  out <- do.call(rbind, out)
  out$area <- p$area
  out
}

# A bird foraging in the area `home` (patches from area_at() or area_own(),
# NULL if it never leaves the colony). Trips with area "alt" or "far" go to
# the areas `alt` or `far` instead.
sim_bird <- function(bird_id, sex, dt, start, p_missing, home, plan,
                     alt = NULL, far = NULL) {
  nest <- rnorm(2, 0, 15)
  areas <- list(home = home, alt = alt, far = far)
  out <- list()
  trip <- 0
  for (p in plan) {
    if (p$type == "rest") {
      out <- c(out, list(rest(p$hours, dt, nest)))
    } else {
      trip <- trip + 1
      out <- c(out, list(sim_trip(p, areas[[p$area]], dt, nest, trip)))
    }
  }
  pos <- do.call(rbind, out)
  n <- nrow(pos)
  # the loggers take a fix slightly less than dt apart
  pos$date_time <- as.POSIXct(start, tz = "UTC") +
    (seq_len(n) - 1) * (dt * 60 - 1) + round(rnorm(n, 0, 1))
  # drop a share p_missing of the fixes (never the first or the last, nor one
  # whose neighbours would then be joined by a straight line across land, away
  # from the colony)
  keep <- rep(TRUE, n)
  n_drop <- round(p_missing * n)
  for (i in sample(seq_len(n)[-c(1, n)])) {
    if (sum(!keep) >= n_drop) break
    before <- max(which(keep[seq_len(i - 1)]))
    after <- i + min(which(keep[(i + 1):n]))
    a <- c(pos$x[before], pos$y[before])
    b <- c(pos$x[after], pos$y[after])
    if (min(d_colony(rbind(a, b))) < 1.5 || visible(a, b)) keep[i] <- FALSE
  }
  pos <- pos[keep, ]
  pos$bird_id <- bird_id
  pos$sex <- sex
  pos$spike <- FALSE
  pos
}

# GPS error: move the fix in the middle of the foraging of a trip by
# `displacement` km, in a direction within `spread` degrees of `bearing`
# (degrees clockwise from north), so that it stays within the extent of the 
# other tracks.
# (One draw of runif() either way, so the birds simulated after a spike do
# not depend on its direction.)
add_spike <- function(track, trip, displacement, bearing, spread = 10) {
  i <- which(track$phase == "forage" & track$trip == trip)
  i <- i[ceiling(length(i) / 2)]
  b <- (bearing + runif(1, -spread, spread)) * pi / 180
  track$x[i] <- track$x[i] + displacement * 1000 * sin(b)
  track$y[i] <- track$y[i] + displacement * 1000 * cos(b)
  track$spike[i] <- TRUE
  track
}

################################################################################
# The birds
################################################################################

# kb_19, kb_27 and kb_43 share the eastern ground, kb_42 forages at the
# western ground close to the colony, and kb_17 at the northern ground;
# kb_45 and the other males have areas of their own.
# All the birds start within ~5 hours of each other (3-4 January 2022), to
# keep the date range minimal and realistic for one tracking dataset.
shags <- list(
  sim_bird("kb_17", "male", dt, "2022-01-04 00:09:13", 0.01, area_at("north"), list(
    rest_for(3.5), trip_to(5), rest_for(5), trip_to(4, type = "leave")
  )),
  # one of the trips of kb_19 goes to another ground
  sim_bird("kb_19", "male", dt, "2022-01-03 23:07:13", 0.01, area_at("east"), list(
    rest_for(2.5), trip_to(5), rest_for(4), trip_to(5, area = "alt"), rest_for(2.5)
  ), alt = area_at("west")),
  add_spike(
    sim_bird("kb_27", "female", dt, "2022-01-03 23:22:39", 0.01, area_at("east"), list(
      rest_for(2.5), trip_to(4.5), rest_for(2.5), trip_to(5),
      rest_for(2.5), trip_to(4.5), rest_for(2)
    )),
    trip = 1, displacement = 43, bearing = 20
  ),
  sim_bird("kb_29", "male", dt, "2022-01-03 22:08:28", 0.01, area_own(22, 340), list(
    trip_to(2.5, type = "at_sea"), rest_for(3.5), trip_to(5.5),
    rest_for(3.5), trip_to(4, type = "leave")
  )),
  sim_bird("kb_38", "male", dt, "2022-01-04 01:06:56", 0.03, NULL, list(
    rest_for(10)
  )),
  sim_bird("kb_40", "male", dt, "2022-01-03 22:53:19", 0.2, area_own(60, 20), list(
    rest_for(4),
    trip_to(4, type = "leave", n_bouts = 1, out_speed = 50, main_first = TRUE)
  )),
  add_spike(
    sim_bird("kb_42", "female", dt, "2022-01-03 22:29:32", 0.015, area_at("west"), list(
      rest_for(4), trip_to(4, n_bouts = 3), rest_for(4)
    )),
    trip = 1, displacement = 35, bearing = 0
  ),
  sim_bird("kb_43", "female", dt, "2022-01-04 00:48:55", 0.01, area_at("east"), list(
    rest_for(2.5), trip_to(4.5), rest_for(2.5), trip_to(4.5),
    rest_for(2.5), trip_to(5), rest_for(2.5),
    # a slow flight steadily away from the colony, to a farther area, long
    # enough for the run of failed fixes that the article inserts after it
    # leaves
    trip_to(2, type = "leave", n_bouts = 1, speed_sd = 2, main_first = TRUE,
            slow_out = TRUE, wiggle_sd = 150, area = "far")
  ), far = area_own(35, monotonic = TRUE)),
  # the flight home of the first trip goes straight over the sea, at a usual
  # speed: the article "Reading and cleaning data" makes it faster (as with a
  # tailwind), so that McConnell's filter removes part of it, and the gap
  # this leaves does not cross land (see make_reading_cleaning_data.R)
  sim_bird("kb_45", "female", dt, "2022-01-04 01:51:16", 0.01,
    area_own(30, 35, straight = TRUE), list(
    rest_for(2.5),
    trip_to(4.5, n_bouts = 2, out_speed = 46, back_speed = 48, speed_sd = 4,
            straight_back = TRUE, wiggle_sd = 150),
    rest_for(2.5), trip_to(4, type = "leave")
  ))
)
shags <- do.call(rbind, shags)
rownames(shags) <- NULL

################################################################################
# Write the CSV
################################################################################

lonlat <- st_as_sf(shags, coords = c("x", "y"), crs = crs_local) |>
  st_transform(4326) |>
  st_coordinates()

shags_df <- data.frame(
  bird_id = shags$bird_id,
  date_time = format(shags$date_time, "%Y-%m-%d %H:%M:%S"),
  lon = round(lonlat[, 1], 6),
  lat = round(lonlat[, 2], 6),
  sex = shags$sex,
  colony_lon = colony[["lon"]],
  colony_lat = colony[["lat"]]
)
write.csv(shags_df, out_file, row.names = FALSE)

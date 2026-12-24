#' Resample a `move2` track to regular time intervals by geometric interpolation
#'
#' Resamples one or more tracks stored in a `move2` object onto a regular time
#' grid.  A new grid point is placed every `interval` time units from the start
#' of the track. Tracks are processed independently, so different tracks may
#' have different temporal extents and the points from different tracks will not
#' have matching time stamps (as the starting points are different). Events
#' with an empty geometry (i.e. no location) are ignored.
#'
#' @section Spatial interpolation: Positions are linearly interpolated along the
#'   observed path, with a strategy dependent on the map projection (using a
#'   strategy similar to [move2::mt_interpolate()]):
#'
#' \itemize{
#'   \item \strong{No CRS} – positions are linearly interpolated along the
#'     Euclidean segments connecting consecutive observations.
#'   \item \strong{Geographic CRS (lon/lat)} – the path is treated as a
#'     spherical polyline and [s2::s2_interpolate_normalized()] is
#'     used, which follows great-circle arcs between consecutive points.
#'   \item \strong{Projected CRS} – the track is temporarily transformed to
#'     WGS 84 (EPSG:4326) for spherical interpolation via
#'     [s2::s2_interpolate_normalized()], then the resulting points
#'     are transformed back to the original CRS.
#' }
#'
#' @section Temporal-to-spatial mapping: Raw observations are often unevenly
#'   spaced in both time and space. \code{tt_regular_time} accounts for this by
#'   first computing the normalised arc-length fraction of every input point
#'   along the path that is interpolated (using [s2::s2_distance()] along the
#'   spherical path for geographic and projected CRS, and Euclidean distance
#'   when there is no CRS), then using [stats::approx()] to linearly
#'   interpolate those fractions at each new time step.  A stationary stretch
#'   of the track (many observations covering little distance) is therefore
#'   correctly treated as slow movement, not as a spatial shortcut.
#'
#' @section Attribute interpolation: Numeric event-level columns are linearly
#'   interpolated at the new time steps using [stats::approx()] (they are `NA`
#'   for tracks with fewer than two non-missing values). Non-numeric
#'   columns receive the value of the nearest preceding (or simultaneous)
#'   observation via \code{\link[base]{findInterval}}. Track-level attributes
#'   stored in \code{\link[move2]{mt_track_data}} are preserved unchanged.
#'
#' @param x A `move2` object. Timestamps (as returned by [event_time()]) must be
#'   [base::POSIXct].
#' @param interval Resampling interval as a [`units::units`] object
#'   carrying time units convertible to seconds (e.g. \code{as_units(60,
#'   "s")}, \code{as_units(1, "min")}, \code{as_units(0.5,
#'   "h")}).  Every track is resampled at this cadence between its own first and
#'   last observation.  Passing a plain numeric value raises an error to prevent
#'   silent unit mismatches.
#' @param max_time_lag Optional upper bound on interpolation gaps, supplied as a
#'   [`units::units`] object with time units convertible to seconds (same rules
#'   as \code{interval}).  Grid points that fall strictly inside a gap between
#'   consecutive input observations that is \emph{longer} than
#'   \code{max_time_lag} are silently dropped from the output.  Pass \code{NULL}
#'   (the default) to interpolate across all gaps regardless of size.
#' @param snap_times Logical (default \code{FALSE}).  When \code{TRUE}, each
#'   track's grid begins at the first whole-interval boundary that is strictly
#'   after the track's first observation, rather than at the first observation
#'   itself.  For example, with \code{interval = 10 min}, a track starting at
#'   08:04 will have its first resampled point at 08:10, then 08:20, 08:30, and
#'   so on.  This aligns grids across tracks that share the same epoch, so that
#'   overlapping tracks will have identical timestamps at each step.
#'
#' @return A `move2` object on a regular time grid.  The CRS, time-column name,
#'   track-id column name, geometry column name, and track-level attributes of
#'   \code{x} are all preserved.
#'
#' @seealso \code{\link[move2]{mt_interpolate}} for the move2 implementation of
#'   the same spatial strategy with flexible time targets (including
#'   interpolating to specific missing timestamps);
#'   [units::as_units()] for constructing the required \code{units}
#'   objects; [s2::s2_interpolate_normalized()] for spherical arc sampling.
#'
#' @examples
#' library(sf)
#'
#' # Build a simple three-point track with irregular time gaps
#' times <- as.POSIXct("2024-01-01 00:00:00", tz = "UTC") + c(5, 90, 200)
#' geom <- st_sfc(
#'   st_point(c(-0.10, 51.50)),
#'   st_point(c(-0.05, 51.52)),
#'   st_point(c(0.00, 51.54)),
#'   crs = 4326
#' )
#' track <- move2::mt_as_move2(
#'   sf::st_sf(
#'     timestamp = times,
#'     speed_ms  = c(2.1, 3.4, 1.8),
#'     track_id  = "gull_01",
#'     geometry  = geom
#'   ),
#'   time_column = "timestamp",
#'   track_id_column = "track_id"
#' )
#'
#' # Resample to one fix per minute
#' resampled <- tt_regular_time(track, interval = as_units(1, "min"))
#' resampled
#'
#' # Resample to 30-second fixes, skipping gaps > 2 minutes
#' resampled_gapped <- tt_regular_time(
#'   track,
#'   interval     = as_units(30, "s"),
#'   max_time_lag = as_units(2, "min")
#' )
#' resampled_gapped
#'
#' # Resample to one fix per minute, snapping times to whole-minute boundaries
#' resampled_snap <- tt_regular_time(track,
#'   interval = as_units(1, "min"),
#'   snap_times = TRUE
#' )
#' resampled_snap
#'
#' @export
tt_regular_time <- function(
  x,
  interval,
  max_time_lag = NULL,
  snap_times = FALSE
) {
  # Validate inputs
  if (!move2::mt_is_move2(x)) {
    stop("`x` must be a move2 object.", call. = FALSE)
  }

  if (!inherits(move2::mt_time(x), "POSIXct")) {
    stop(
      "`tt_regular_time` requires POSIXct timestamps. ",
      paste0(
        "Convert the time column with `mt_set_time()` before calling ",
        "this function."
      ),
      call. = FALSE
    )
  }

  interval_sec <- .to_seconds(interval, "interval")
  max_lag_sec <- if (is.null(max_time_lag)) {
    Inf
  } else {
    .to_seconds(max_time_lag, "max_time_lag")
  }

  if (!isTRUE(snap_times) && !identical(snap_times, FALSE)) {
    stop("`snap_times` must be TRUE or FALSE.", call. = FALSE)
  }

  # Collect move2 metadata
  input_crs <- sf::st_crs(x)
  time_col <- colname_time(x)
  track_col <- colname_track_id(x)
  geom_col <- attr(x, "sf_column")
  event_ids <- move2::mt_track_id(x)
  track_ids <- unique(event_ids)
  track_labels <- as.character(track_ids)
  track_data <- move2::mt_track_data(x)

  # Events with a location (those with an empty geometry are ignored), sorted
  # by track and time
  track_index <- match(as.character(event_ids), track_labels)
  located <- which(!sf::st_is_empty(x))
  located <- located[
    order(track_index[located], as.numeric(move2::mt_time(x))[located])
  ]
  n_located <- tabulate(track_index[located], nbins = length(track_ids))
  if (any(n_located < 2L)) {
    short <- which(n_located < 2L)[1L]
    stop(
      "Each track must have at least 2 observations with a location to ",
      "interpolate. Track '",
      track_labels[short],
      "' has only ",
      n_located[short],
      " row(s) with a location.",
      call. = FALSE
    )
  }

  # Everything that depends on the CRS or on the geometries is done once for
  # all tracks: subsetting a move2 object, looking up the parameters of a CRS
  # and transforming locations all take a while, however few the locations, so
  # they would dominate the time taken by many short tracks.
  path <- .path_coords(sf::st_geometry(x)[located], input_crs)
  # (the distances between the last event of a track and the first event of
  # the next are not used)
  seg_len <- .path_lengths(path$xy, path$spherical)
  times <- move2::mt_time(x)[located]
  t_sec <- as.numeric(times)
  # the events of each track, as indices of the located events
  events <- split(
    seq_along(located),
    factor(track_index[located], levels = seq_along(track_ids))
  )

  # Find the new times of each track, and where they fall along its path
  resampled <- lapply(seq_along(track_ids), function(i) {
    ev <- events[[i]]
    .resample_one_track(
      t_sec = t_sec[ev],
      seg_len = seg_len[ev[-length(ev)]],
      interval_sec = interval_sec,
      max_lag_sec = max_lag_sec,
      snap_times = snap_times,
      track_label = track_labels[i]
    )
  })

  # Tracks without any new location (e.g. all inside large gaps) are dropped
  keep <- !vapply(resampled, is.null, logical(1))
  if (!any(keep)) {
    empty_track_data <- track_data[0, , drop = FALSE]
    return(move2::mt_set_track_data(x[0, , drop = FALSE], empty_track_data))
  }
  resampled <- resampled[keep]
  events <- events[keep]
  new_times <- lapply(resampled, `[[`, "time")
  first_event <- vapply(events, `[`, integer(1), 1L, USE.NAMES = FALSE)
  # the segments of the path, and the last observation at or before each new
  # time, counted along all the located events rather than within each track
  offset <- rep(first_event, lengths(new_times)) - 1L
  segment <- unlist(lapply(resampled, `[[`, "segment")) + offset
  previous <- unlist(lapply(resampled, `[[`, "previous")) + offset
  frac <- unlist(lapply(resampled, `[[`, "frac"))

  # Put together the resampled tracks
  attr_cols <- setdiff(names(x), c(time_col, track_col, geom_col))
  new_cols <- c(
    stats::setNames(
      # keep the time zone of the input (including "", the local time zone)
      list(.POSIXct(unlist(new_times), tz = attr(times, "tzone"))),
      time_col
    ),
    # keep the type of the track ids (e.g. factor or integer), as in the
    # track data
    stats::setNames(list(event_ids[located][previous]), track_col),
    lapply(stats::setNames(attr_cols, attr_cols), function(col) {
      .resample_attribute(
        x[[col]][located],
        t_sec = t_sec,
        events = events,
        new_times = new_times,
        previous = previous
      )
    }),
    # keep the name of the geometry column of the input
    stats::setNames(
      list(.interpolate_path(path, segment, frac, input_crs)),
      geom_col
    )
  )
  combined <- sf::st_sf(
    vctrs::new_data_frame(new_cols, n = length(previous)),
    sf_column_name = geom_col
  )

  # Restore move2 structure
  out <- move2::mt_as_move2(
    combined,
    time_column = time_col,
    track_id_column = track_col
  )
  out_track_ids <- unique(as.character(combined[[track_col]]))
  out_track_data <- track_data[
    as.character(track_data[[track_col]]) %in% out_track_ids,
    ,
    drop = FALSE
  ]
  move2::mt_set_track_data(out, out_track_data)
}

################################################################################
# Internal functions
################################################################################

#' Validate a units object and convert it to a plain numeric in seconds
#'
#' @param x   The argument value to check.
#' @param arg The argument name (used in error messages).
#' @return A single positive finite \code{numeric} giving the duration in
#'   seconds.
#' @keywords internal
#' @noRd
.to_seconds <- function(x, arg) {
  if (!inherits(x, "units")) {
    stop(
      "`",
      arg,
      "` must be a units object ",
      "(e.g. `as_units(60, \"s\")` or `as_units(1, \"min\")`).",
      call. = FALSE
    )
  }

  if (length(x) != 1L) {
    stop("`", arg, "` must be a length-1 units object.", call. = FALSE)
  }

  out <- tryCatch(
    as.numeric(units::set_units(x, "s")),
    error = function(e) {
      stop(
        "`",
        arg,
        "` must carry time units convertible to seconds; ",
        "got '",
        units::deparse_unit(x),
        "'.",
        call. = FALSE
      )
    }
  )
  if (length(out) != 1L || !is.finite(out) || out <= 0) {
    stop("`", arg, "` must be a positive duration.", call. = FALSE)
  }
  out
}


#' Find the regular times of a track, and where they fall along its path
#'
#' @param t_sec        Times of the locations of the track in seconds (sorted,
#'   at least two).
#' @param seg_len      Lengths of the segments between consecutive locations
#'   (as returned by \code{.path_lengths}).
#' @param interval_sec Resampling interval in seconds (plain numeric).
#' @param max_lag_sec  Maximum interpolation gap in seconds (plain numeric,
#'   may be \code{Inf}).
#' @param snap_times   Logical; if \code{TRUE} the grid starts at the first
#'   whole-interval boundary strictly after the track's first observation.
#' @param track_label  The track id, used in error messages.
#' @return A list with, for each new location: \code{time}, in seconds;
#'   \code{segment} and \code{frac}, its position along the path (as returned
#'   by \code{.locate_on_path}); and \code{previous}, the index of the last
#'   observation at or before it. \code{NULL} when there are no new locations
#'   (e.g. all grid points fall inside large gaps).
#' @keywords internal
#' @noRd
.resample_one_track <- function(
  t_sec,
  seg_len,
  interval_sec,
  max_lag_sec,
  snap_times,
  track_label
) {
  t_start <- if (isTRUE(snap_times)) {
    # First whole-interval boundary strictly after the track's first timestamp.
    # ceiling division: floor(t / interval) * interval + interval
    floor(t_sec[1L] / interval_sec) * interval_sec + interval_sec
  } else {
    t_sec[1L]
  }

  if (t_start > t_sec[length(t_sec)]) {
    return(NULL)
  }

  t_new <- seq(t_start, t_sec[length(t_sec)], by = interval_sec)

  cum_len <- c(0, cumsum(seg_len))
  total_len <- cum_len[length(cum_len)]

  if (total_len == 0) {
    stop(
      "All locations in track '",
      track_label,
      "' are coincident; cannot interpolate a stationary track.",
      call. = FALSE
    )
  }

  if (is.finite(max_lag_sec)) {
    # drop the new times that fall strictly inside a large gap
    gap <- findInterval(t_new, t_sec, rightmost.closed = TRUE)
    in_gap <- diff(t_sec)[gap] > max_lag_sec &
      t_new > t_sec[gap] &
      t_new < t_sec[gap + 1L]
    t_new <- t_new[!in_gap]
  }

  if (length(t_new) == 0L) {
    return(NULL)
  }

  s_norm <- stats::approx(
    x = t_sec,
    y = cum_len / total_len,
    xout = t_new,
    method = "linear",
    rule = 1L
  )$y

  # find the segment of the path of each new location once, as interpolating
  # along the whole path walks along it for each location (quadratic time)
  on_path <- .locate_on_path(s_norm * total_len, seg_len)
  list(
    time = t_new,
    segment = on_path$index,
    frac = on_path$frac,
    previous = findInterval(t_new, t_sec)
  )
}


#' Resample an event-level column at the new times of each track
#'
#' @param vals      The values of the column for the located events, sorted by
#'   track and time.
#' @param t_sec     The times of those events, in seconds.
#' @param events    A list with the indices of the events of each track.
#' @param new_times A list with the new times of each track, in seconds.
#' @param previous  For each new time (of all tracks), the index of the last
#'   event of its track at or before it.
#' @return The values at the new times: interpolated within each track for
#'   numeric columns (keeping their units, if any), or else the value of the
#'   last observation at or before each new time (a time equal to that of the
#'   last observation takes the value of that observation).
#' @noRd
.resample_attribute <- function(vals, t_sec, events, new_times, previous) {
  has_units <- inherits(vals, "units")
  if (!has_units && !is.numeric(vals)) {
    return(vals[previous])
  }
  y <- if (has_units) as.numeric(vals) else vals
  known <- !is.na(y)
  new_vals <- unlist(lapply(seq_along(events), function(i) {
    ev <- events[[i]]
    # approx() needs at least two values (e.g. a column can be all NA for a
    # track); with fewer, the interpolated values are NA
    if (sum(known[ev]) < 2L) {
      return(rep(NA_real_, length(new_times[[i]])))
    }
    stats::approx(
      x = t_sec[ev],
      y = y[ev],
      xout = new_times[[i]],
      method = "linear",
      rule = 1L
    )$y
  }))
  if (has_units) {
    new_vals <- units::set_units(
      new_vals,
      units::deparse_unit(vals),
      mode = "standard"
    )
  }
  new_vals
}


#' Coordinates of the path along which tracks are interpolated
#'
#' Projected tracks are interpolated along the spherical path in WGS 84, so
#' the positions of the points along the path have to be measured on that
#' same path (fractions of the projected, Euclidean path differ from it).
#'
#' @param geometry An \code{sfc_POINT}, without empty points.
#' @param crs      The CRS of \code{geometry}.
#' @return A list with \code{xy}, a matrix of coordinates (longitude and
#'   latitude, unless there is no CRS); \code{crs}, their CRS; and
#'   \code{spherical}, whether they are longitude and latitude.
#' @noRd
.path_coords <- function(geometry, crs) {
  spherical <- !is.na(crs)
  if (spherical && !.is_geographic(crs)) {
    crs <- sf::st_crs(4326L)
    geometry <- sf::st_transform(geometry, crs)
  }
  xy <- if (length(geometry) > 0L) {
    sf::st_coordinates(geometry)[, c("X", "Y"), drop = FALSE]
  } else {
    matrix(numeric(0), ncol = 2L)
  }
  list(xy = xy, crs = crs, spherical = spherical)
}


#' Compute segment lengths between consecutive points
#'
#' Uses \code{\link[s2]{s2_distance}} for longitude and latitude and Euclidean
#' distance for coordinates without a CRS.
#'
#' @param xy        A matrix of coordinates.
#' @param spherical Logical; are the coordinates longitude and latitude?
#' @return Numeric vector of length \code{nrow(xy) - 1}.
#' @noRd
.path_lengths <- function(xy, spherical) {
  if (spherical) {
    points <- s2::s2_geog_point(xy[, 1L], xy[, 2L])
    s2::s2_distance(points[-length(points)], points[-1L])
  } else {
    sqrt(diff(xy[, 1L])^2 + diff(xy[, 2L])^2)
  }
}


#' Locate distances along a path on the segments of the path
#'
#' @param dist    Numeric vector of distances along the path, between 0 and
#'   the length of the path.
#' @param seg_len Numeric vector of the lengths of the segments of the path
#'   (as returned by \code{.path_lengths}), with a positive sum.
#' @return A list with \code{index}, the segment in which each distance falls
#'   (segment \code{i} goes from point \code{i} to point \code{i + 1}), and
#'   \code{frac}, the fraction of that segment covered at that distance.
#' @noRd
.locate_on_path <- function(dist, seg_len) {
  cum_len <- c(0, cumsum(seg_len))
  # segments of length zero are skipped, as the last point at or before each
  # distance starts a segment of positive length; distances at the end of the
  # path fall at the end of its last segment of positive length
  index <- findInterval(dist, cum_len)
  last_seg <- max(which(seg_len > 0))
  at_end <- index > last_seg
  index[at_end] <- last_seg
  frac <- (dist - cum_len[index]) / seg_len[index]
  frac[at_end] <- 1
  list(index = index, frac = pmin(frac, 1))
}


#' Interpolate along the segments of a path
#'
#' Follows great-circle arcs (with \code{s2::s2_interpolate_normalized}) for
#' longitude and latitude, and straight lines for coordinates without a CRS.
#'
#' @param path    A path, as returned by \code{.path_coords}.
#' @param segment The segment of the path of each point to interpolate
#'   (segment \code{i} goes from point \code{i} to point \code{i + 1}).
#' @param frac    The fraction of that segment covered at each point.
#' @param crs     The CRS of the output.
#' @return An \code{sfc_POINT} with \code{length(segment)} points.
#' @noRd
.interpolate_path <- function(path, segment, frac, crs) {
  if (!path$spherical) {
    from <- path$xy[segment, , drop = FALSE]
    to <- path$xy[segment + 1L, , drop = FALSE]
    new_xy <- from + frac * (to - from)
    return(sf::st_cast(sf::st_sfc(sf::st_multipoint(new_xy)), "POINT"))
  }
  # one line for each point to interpolate, along its segment of the path
  ends <- c(rbind(segment, segment + 1L))
  s2_lines <- s2::s2_make_line(
    longitude = path$xy[ends, 1L],
    latitude = path$xy[ends, 2L],
    feature_id = rep(seq_along(segment), each = 2L)
  )
  points <- sf::st_as_sfc(
    s2::s2_interpolate_normalized(s2_lines, frac),
    crs = path$crs
  )
  if (path$crs == crs) points else sf::st_transform(points, crs)
}


#' Test whether a CRS is geographic (lon/lat)
#'
#' @param crs A CRS object returned by \code{sf::st_crs}.
#' @return \code{TRUE} if the CRS uses angular (geographic) coordinates.
#' @noRd
.is_geographic <- function(crs) {
  isTRUE(crs$IsGeographic) ||
    grepl("longlat|geographic", crs$proj4string %||% "", ignore.case = TRUE)
}


#' Null-coalescing operator
#' @noRd
`%||%` <- function(a, b) {
  if (is.null(a) || !nzchar(as.character(a)[1L])) b else a
}

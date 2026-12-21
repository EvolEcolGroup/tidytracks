#' Animate a user-built map of tracks with
#' [gganimate][gganimate::gganimate-package]
#'
#' Takes a `ggplot` object built by the user, and the `tidytracks` tracking
#' layer plotted, and adds an animation with the package
#' [gganimate][gganimate::gganimate-package], so that track data moves through
#' time.
#'
#' The user first builds a complete map with all desired layers (e.g. raster
#' basemap, polygon overlays, track data, themes, limits) and gets it looking
#' exactly right as a static plot. They then pipe it into this function to add
#' animation. Layers whose data do not contain the `track datetime` column (such
#' as a bathymetry raster or land polygons) are automatically kept static across
#' all frames by gganimate. They are drawn once, for the first frame, and
#' reused on the others, which makes rendering much faster with large layers
#' such as a raster basemap.
#'
#' Other layers can change under the tracks over time, e.g. the extent of the
#' sea ice each month: layers whose data have the time column of the
#' animation (with dates or date-times), and rasters with a layer for each
#' time drawn by [geom_spatraster_time()]. Each frame shows their rows (or
#' raster layer) of the time closest to the time of the frame (as moveVis
#' does), without a wake; each of their times is drawn once. Date each of
#' them by the middle of the period it covers (e.g. the 15th of the month for
#' monthly sea ice), so that it is shown during that period.
#'
#' The track data layer must be added to the `ggplot` with either
#' \code{\link{geom_event_path}} or \code{\link{geom_event_point}}. The function
#' detects which is present from the geometry type in the layer data and applies
#' the appropriate animation:
#'
#' \itemize{
#'   \item{ \strong{Path layer} (`geom_event_path`): segments fade out behind
#'     the current one using a wake of length `wake_length`.}
#'   \item{ \strong{Point layer} (`geom_event_point`): points move through
#'     time with a fading, shrinking wake of length `wake_length`.}
#' }
#'
#' Setting `wake_length = 1` is a special case for both layer types: all past
#' positions are shown at full opacity with no fading, producing a permanently
#' growing path or dot trail.
#'
#' With `points = "current"`, the points of `geom_event_point()` show only
#' the current position of each track, without a wake, while the paths of
#' `geom_event_path()` keep theirs. Adding both layers of the same tracks then
#' draws each animal as a point at the head of its trail: for example, a big
#' point coloured by track over a thin grey path, with `wake_length = 1` for
#' the full trail (see the examples).
#'
#' All aesthetic choices (colour, size, linewidth, alpha, etc.) are set by the
#' user in their `geom_event_path()` or `geom_event_point()` call.
#'
#' The animation always steps over the time of the events (the time column
#' of the `move2` object), and each frame is labelled with its date and time.
#' The label can be changed in two ways:
#'
#' \itemize{
#'   \item{`label_format`, a function that takes the time of the frame and
#'     returns its label, e.g. the days since a date:
#'     `function(t) paste("Day", floor(as.numeric(t - start, units = "days")))`
#'     (or a [format()][base::format.POSIXct] string, e.g. `"%B %Y"`).}
#'   \item{`time_label`, a column of the events that holds the label of each
#'     time, e.g. made with `dplyr::mutate()`. Each frame takes the label of
#'     the latest time at or before it. The column only labels the frames:
#'     it must have the same value for all the events at the same time (e.g.
#'     the months since a date, not since each animal fledged).}
#' }
#'
#' If your animation looks very jittery, with individuals not moving smoothly,
#' it could be because timestamps are not regular or individuals do not have
#' matching timestamps. `animate_map()` warns if within-track timestamps do not
#' lie on a regular time grid, or if fewer than 75% of timestamps where tracks
#' overlap are shared between individuals. Use \code{\link{tt_regular_time}}
#' with `snap_times = TRUE` to regularise timestamps and align them across
#' concurrent tracks.
#'
#' Rendering with as many frames as time steps (`nframes =
#' attr(result, "n_timesteps")`, with regular time steps) is also the fastest:
#' each time step is then a frame of its own, and nothing needs tweening
#' between time steps. With more frames, the tracks are tweened between time
#' steps (by `gganimate::transition_time()`), which takes much longer to build.
#'
#' @param p A `ggplot` object containing the fully styled map, with the
#'   `move2` tracking layer added using `geom_event_path` or
#'   `geom_event_point`.
#' @param layer_to_animate Optional. The `move2` object to animate over.
#'   Only needed when the map contains more than one `geom_event_path` or
#'   `geom_event_point` layer; supplying it suppresses the "multiple layers"
#'   warning and ensures the correct layer is animated. Must be the same object
#'   (by name) that was passed to `data` in the corresponding geom call.
#' @param wake_length Numeric between 0 (exclusive) and 1 (inclusive). Length
#'   of the fading trail as a proportion of the total animation length. Default
#'   is `0.5`. Set to `1` to disable fading entirely: all past positions are
#'   shown at full opacity (a permanently growing path or dot trail).
#' @param label_format The label of each frame, made from its time (or from
#'   the value of `time_label`): a function that takes the time of a frame
#'   and returns its label, a [format()][base::format.POSIXct] string for
#'   date-times (in the time zone of the track times) and dates, or a
#'   [sprintf()] format for numbers and text. Default is
#'   `"%Y-%m-%d %H:%M:%S"` for date-times, `"%Y-%m-%d"` for dates, and the
#'   values as they are for `time_label`.
#'
#' @param points How the points of `geom_event_point()` are animated:
#'   `"wake"` (the default), the points leave a fading wake, as the paths do;
#'   `"current"`, only the current point of each track is shown, without a
#'   wake (at the head of the trail drawn by `geom_event_path()`, if the plot
#'   has one).
#' @param time_label Optional. A column of the events, unquoted or as a
#'   string, whose values label the frames instead of their time (e.g.
#'   `"Month 1"`, `"Month 2"`): each frame takes the value of the latest time
#'   at or before it. It needs a single value for each time. The animation
#'   still steps over the time of the events.
#' @return A `gganim` object ready to pass to `gganimate::animate()`. The
#'   number of unique time steps in the track layer data is attached as
#'   `attr(result, "n_timesteps")` and can be passed directly to the `nframes`
#'   argument of `gganimate::animate()`.
#' @export
#' @examples
#' # Create a map using example_tt dataset (print map if you want to check it)
#' library(ggplot2)
#' map <- ggplot() +
#'   geom_event_path(
#'     data = example_tt, aes(colour = track_id),
#'     size = 2, lineend = "round"
#'   )
#' # Add animation logic
#' map_anim <- animate_map(p = map, wake_length = 1)
#' # This is a gganim object
#' class(map_anim)
#' # each animal as a big point, at the head of a full thin grey trail
#' map_trail <- ggplot() +
#'   geom_event_path(data = example_tt, colour = "grey60", linewidth = 0.3) +
#'   geom_event_point(data = example_tt, aes(colour = track_id), size = 4)
#' trail_anim <- animate_map(map_trail, points = "current", wake_length = 1)
#' # a layer that changes under the tracks: a square every half hour, with
#' # the times in a column named as the time column of the tracks
#' squares <- sf::st_sf(
#'   date_time = as.POSIXct("2024-01-01 12:00", tz = "UTC") + c(0, 30, 60) * 60,
#'   geometry = sf::st_sfc(
#'     lapply(c(-4, 0, 4), function(x0) {
#'       sf::st_polygon(list(cbind(
#'         x0 + c(-1, 1, 1, -1, -1), c(-1, -1, 1, 1, -1)
#'       )))
#'     }),
#'     crs = 4326
#'   )
#' )
#' map_squares <- ggplot() +
#'   geom_sf(data = squares, fill = "lightblue") +
#'   geom_event_path(data = example_tt, aes(colour = track_id))
#' squares_anim <- animate_map(map_squares)
#' # frames labelled by the minutes since the start of tracking: from a
#' # function of the time of each frame...
#' start <- min(example_tt$date_time)
#' minute_label <- function(t) {
#'   paste("Minute", round(as.numeric(t - start, units = "mins")))
#' }
#' minute_anim <- animate_map(map, label_format = minute_label)
#' # ...or from a column of the events, with a label for each time
#' tracks <- dplyr::mutate(
#'   example_tt,
#'   minute = paste(
#'     "Minute", round(as.numeric(date_time - start, units = "mins"))
#'   )
#' )
#' map_minutes <- ggplot() +
#'   geom_event_path(data = tracks, aes(colour = track_id))
#' minute_anim <- animate_map(map_minutes, time_label = minute)
#' \donttest{
#' # Render the animation - this can take a while on real datasets
#' gganimate::animate(
#'   plot = map_anim,
#'   nframes = attr(map_anim, "n_timesteps"),
#'   duration = 2 # video duration in seconds
#' )
#' }
#'
animate_map <- function(
  p,
  layer_to_animate = NULL,
  wake_length = 0.5,
  label_format = NULL,
  points = c("wake", "current"),
  time_label = NULL
) {
  # the column that labels the frames, as a string (NULL to label them with
  # their time)
  label_quo <- rlang::enquo(time_label)
  label_col <- if (rlang::quo_is_null(label_quo)) {
    NULL
  } else {
    rlang::as_name(label_quo)
  }

  # Capture the name of the move2 object as a string at call time, before any
  # evaluation. This is used later to match against the "tidytracks_data_name"
  # attribute stamped on layer data by the geoms, allowing unambiguous selection
  # when multiple track layers are present.
  layer_name <- if (!is.null(layer_to_animate)) {
    deparse(substitute(layer_to_animate))
  } else {
    NULL
  }

  # --- Input validation ---
  if (!inherits(p, "ggplot")) {
    stop("p must be a ggplot object")
  }
  if (!is.null(layer_to_animate) && !inherits(layer_to_animate, "move2")) {
    stop("layer_to_animate must be a move2 object")
  }
  if (
    !is.numeric(wake_length) ||
      length(wake_length) != 1 ||
      wake_length <= 0 ||
      wake_length > 1
  ) {
    stop(
      "wake_length must be a single numeric value greater than 0 and at most 1"
    )
  }
  points <- rlang::arg_match(points)
  # with the current points only, the points are the heads of the paths
  heads <- points == "current"

  # --- Detect the track layer to animate ---
  # Scan the plot's layer stack for a layer tagged by geom_event_path or
  # geom_event_point. Returns a list(type, data, time_col), or NULL if none
  # found.
  detected <- tt_detect_layer_type(p, layer_name = layer_name, heads = heads)

  if (is.null(detected)) {
    stop(
      "No supported track layer found. ",
      "Add a geom_event_path() or geom_event_point() layer to the plot."
    )
  }

  # Pull the time column name and geometry type ("path" or "point") from the
  # detection result
  time_col <- detected$time_col
  # Warn if timestamps are irregular or poorly shared across concurrent tracks
  check_animation_timestamps(detected$data, time_col)
  # the track layers animated together: those of the points and the paths
  # with heads, otherwise the detected one
  animated <- if (heads) detected$all else list(detected)
  # the labels of the frames from a column: its value at each time of the
  # events (before the paths are moved to the time their steps end at)
  label_steps <- if (is.null(label_col)) {
    NULL
  } else {
    time_label_steps(animated, time_col, label_col)
  }
  # with heads, the paths are drawn up to the points: each step from the time
  # the animal reaches its end
  if (heads) {
    p <- paths_to_heads(p)
  }

  layer_type <- detected$type
  # Derive n_timesteps from the layer data itself: for path layers the final
  # event of each track is dropped by geom_event_path, so the layer may contain
  # fewer unique timestamps than x. With heads, the points and the paths of
  # the tracks are animated together, over the time steps of both
  n_timesteps <- length(unique(unlist(lapply(animated, function(m) {
    as.numeric(m$data[[time_col]])
  }))))
  # the layers that change over time (e.g. monthly sea ice) become one static
  # layer for each of their times, shown on the frames closest to that time
  times <- detected$data[[time_col]]
  tz <- c(attr(times, "tzone"), "")[1]
  p <- split_timed_layers(p, time_col, times, tz)

  # the layers of points, which show only the current position of each track
  # with heads (they get no wake)
  point_layers <- unname(which(vapply(
    p$layers,
    function(layer) {
      identical(attr(layer$data, "tidytracks_geom"), "event_point")
    },
    logical(1)
  )))
  if (heads && length(point_layers) == 0) {
    warning(
      "points = \"current\" has no effect without a geom_event_point() layer",
      call. = FALSE
    )
  }
  no_wake <- if (heads) point_layers else NULL
  # Convert the column name string to a symbol so it can be unquoted inside
  # the transition_time() call with !!.
  time_sym <- rlang::sym(time_col)

  # --- Build the animated plot ---
  # transition_time() drives the animation: gganimate renders one frame per
  # unique value of the time column, interpolating between them. Its tracks
  # version gives the rows of each track the same id on every frame, which
  # the wake needs (see transition_time_tracks())
  # the label of each frame, from its time, in the time zone of the track
  # times ("", i.e. the session's, if they have none), which gganimate drops
  # from the time of the frames; and the windows of time of the layers that
  # change over time
  label_fun <- frame_label_function(
    label_format,
    if (is.null(label_steps)) times else label_steps$values
  )
  windows <- lapply(p$layers, function(layer) {
    attr(layer$data, "tidytracks_window")
  })
  p_anim <- p +
    transition_time_tracks(
      time_sym,
      label = label_fun,
      tz = tz,
      windows = windows,
      label_steps = label_steps
    )

  # --- Add the appropriate wake / shadow layer ---
  if (wake_length == 1) {
    # Special case: retain all past positions at full opacity with no fading.
    # shadow_mark() is used here instead of shadow_wake() because it preserves
    # every previously rendered frame permanently without any falloff.
    p_anim <- p_anim +
      gganimate::shadow_mark(
        past = TRUE,
        future = FALSE,
        exclude_layer = no_wake
      )
  } else if (layer_type == "path" || heads) {
    # Path wake: alpha fades out along the trail, but size stays constant —
    # shrinking line width looks odd for segment-based paths. With heads, the
    # wake is that of the paths: the points have none
    p_anim <- p_anim +
      shadow_wake_build(
        wake_length = wake_length,
        size = FALSE,
        alpha = TRUE,
        wrap = FALSE,
        exclude_layer = no_wake
      )
  } else {
    # Point wake: both alpha and size shrink along the trail, giving a comet-
    # like effect that clearly shows direction of travel.
    p_anim <- p_anim +
      shadow_wake_build(
        wake_length = wake_length,
        size = TRUE,
        alpha = TRUE,
        wrap = FALSE
      )
  }

  # --- Add a dynamic frame-time label to the plot title ---
  # gganimate evaluates the title string as a glue expression on every frame,
  # with the variables of the frame: the transition adds the label of each
  # frame to them
  p_anim <- p_anim + ggplot2::labs(title = "{frame_label}")

  # --- Draw the static layers once ---
  # gganimate draws every layer for every frame, also those that are the same
  # on every frame (e.g. a raster basemap, which can take most of the time of
  # each frame): draw them once, and reuse their grobs on the other frames
  p_anim <- cache_static_layers(p_anim)

  # Attach the frame count as an attribute so callers can pass it directly to
  # the `nframes` argument of gganimate::animate() without having to recount.
  attr(p_anim, "n_timesteps") <- n_timesteps
  p_anim
}


#' Internal helper: split the layers that change over time into static layers
#'
#' A layer other than the track layers changes over time (e.g. the extent of
#' the sea ice each month) if its data has the time column of the animation,
#' or a time for each row in the attribute `tidytracks_times` (as the layers
#' of [geom_spatraster_time()]). It is replaced by one copy for each of its
#' times, with the rows of that time and without the time column, which is
#' thus static (drawn once, see `cache_static_layers()`), and shown on the
#' frames whose time is closer to its time than to the other times of the
#' layer (as moveVis does): from the midpoint with the previous time to the
#' midpoint with the next (the first from the start, the last to the end).
#' This is its window, `c(from, to)`, in the attribute `tidytracks_window` of
#' its data, as numbers (the seconds of a date-time, the days of a date). The
#' transition empties the data of a layer on the frames outside its window.
#'
#' @param p A `ggplot` object.
#' @param time_col The name of the time column of the animation.
#' @param times The times of the track layer, whose class is that of the
#'   time of the animation.
#' @param tz The time zone of the times of the tracks.
#' @returns `p`, with the layers that change over time replaced by their
#'   copies (the layers of `p` itself are not changed).
#' @keywords internal
#' @noRd
split_timed_layers <- function(p, time_col, times, tz) {
  # the times of a layer as numbers, as those of the frames of the animation
  as_frame_time <- function(x) {
    if (inherits(times, "POSIXct")) {
      if (inherits(x, "Date")) {
        x <- as.POSIXct(format(x), tz = tz)
      }
      if (inherits(x, "POSIXct")) {
        return(as.numeric(x))
      }
    } else if (inherits(times, "Date")) {
      if (inherits(x, "POSIXct")) {
        x <- as.Date(x, tz = tz)
      }
      if (inherits(x, "Date")) {
        return(as.numeric(x))
      }
    } else if (is.numeric(x) && !inherits(x, c("POSIXct", "Date"))) {
      return(as.numeric(x))
    }
    stop(
      "The times of a layer that changes over time must be of the same ",
      "kind as the time of the animation (date-times or dates, or numbers)",
      call. = FALSE
    )
  }
  layers <- lapply(p$layers, function(layer) {
    data <- layer$data
    if (!is.data.frame(data) || !is.null(attr(data, "tidytracks_geom"))) {
      return(list(layer))
    }
    layer_times <- if (time_col %in% names(data)) {
      data[[time_col]]
    } else {
      attr(data, "tidytracks_times")
    }
    if (is.null(layer_times)) {
      return(list(layer))
    }
    layer_times <- as_frame_time(layer_times)
    steps <- sort(unique(layer_times[!is.na(layer_times)]))
    lapply(seq_along(steps), function(k) {
      slice <- data[layer_times %in% steps[k], , drop = FALSE]
      if (time_col %in% names(slice)) {
        slice[[time_col]] <- NULL
      }
      attr(slice, "tidytracks_times") <- NULL
      # shown on the frames closest to its time: from the midpoint with the
      # previous time to the midpoint with the next (the first from the
      # start, the last to the end)
      attr(slice, "tidytracks_window") <- c(
        if (k > 1) (steps[k - 1] + steps[k]) / 2 else -Inf,
        if (k < length(steps)) (steps[k] + steps[k + 1]) / 2 else Inf
      )
      # a copy of the layer, which is an environment
      ggplot2::ggproto(NULL, layer, data = slice)
    })
  })
  p$layers <- unlist(layers, recursive = FALSE)
  p
}


#' Internal helper: the labels of the times of the events, from a column
#'
#' The value of the column `label_col` at each time of the events of the
#' track layers animated (the rows of the points; the steps of the paths and
#' the final events they drop), with an error if the column is missing or
#' has several values at a time.
#'
#' @param layers The track layers animated, as given by
#'   `tt_detect_layer_type()` (each a list with its `data`).
#' @param time_col The name of the time column of the events.
#' @param label_col The name of the column that labels the frames.
#' @returns A list with `times`, the times of the events, sorted and unique,
#'   as numbers, and `values`, the value of `label_col` at each time.
#' @keywords internal
#' @noRd
time_label_steps <- function(layers, time_col, label_col) {
  # the events of each layer: its rows, and the final events of the tracks
  # that geom_event_path() drops
  tables <- unlist(
    lapply(layers, function(m) {
      list(m$data, attr(m$data, "tidytracks_final_events"))
    }),
    recursive = FALSE
  )
  tables <- Filter(Negate(is.null), tables)
  if (!all(vapply(tables, function(d) label_col %in% names(d), logical(1)))) {
    stop(
      "time_label must be a column of the events: '", label_col, "' is not",
      call. = FALSE
    )
  }
  event_times <- vctrs::vec_c(!!!lapply(tables, function(d) d[[time_col]]))
  values <- vctrs::vec_c(!!!lapply(tables, function(d) d[[label_col]]))
  # one value for each time
  pairs <- !duplicated(data.frame(as.numeric(event_times), values))
  event_times <- event_times[pairs]
  values <- values[pairs]
  times <- as.numeric(event_times)
  if (anyDuplicated(times) > 0) {
    stop(
      "time_label must have one value for each time: '", label_col,
      "' has different values at ", format(event_times[anyDuplicated(times)]),
      ". Compute it from the time alone (e.g. the days since a fixed date, ",
      "not since the start of each track).",
      call. = FALSE
    )
  }
  ordered <- order(times)
  list(times = times[ordered], values = values[ordered])
}


#' Internal helper: the function that labels the frames of an animation
#'
#' @param label_format `NULL`, a format string (for [format()] with dates and
#'   date-times, and for [sprintf()] with numbers) or a function of the time
#'   of a frame (see [animate_map()]).
#' @param times The times of the events of the track layer (to choose the
#'   default format).
#' @returns A function that takes the time of a frame and returns its label.
#' @keywords internal
#' @noRd
frame_label_function <- function(label_format, times) {
  if (is.function(label_format)) {
    return(label_format)
  }
  if (
    !is.null(label_format) &&
      (!is.character(label_format) || length(label_format) != 1)
  ) {
    stop(
      "label_format must be a single string or a function",
      call. = FALSE
    )
  }
  if (is.numeric(times)) {
    if (is.null(label_format)) {
      return(function(t) format(t))
    }
    return(function(t) sprintf(label_format, t))
  }
  # text (the values of time_label): as they are, or with a sprintf() format
  if (!inherits(times, c("POSIXct", "Date"))) {
    if (is.null(label_format)) {
      return(function(t) as.character(t))
    }
    return(function(t) sprintf(label_format, as.character(t)))
  }
  label_format <- label_format %||%
    if (inherits(times, "Date")) "%Y-%m-%d" else "%Y-%m-%d %H:%M:%S"
  function(t) format(t, label_format)
}


#' Internal helper: draw the steps of the paths when the animals reach their end
#'
#' The steps of `geom_event_path()` have the time of the event they start
#' from, so a path is drawn up to the next event of its track. With
#' `animate_map(points = "current")`, the paths end at the points of the
#' current positions instead: their steps get the time of the event they end
#' at, i.e. of the next step of their track, or, for the last step of a
#' track, of its final event (which `geom_event_path()` keeps in an
#' attribute).
#'
#' @param p A `ggplot` object.
#' @returns `p`, with copies of its path layers whose time is the time of the
#'   end of each step (the layers of `p` itself are not changed).
#' @keywords internal
#' @noRd
paths_to_heads <- function(p) {
  p$layers <- lapply(p$layers, function(layer) {
    data <- layer$data
    if (!identical(attr(data, "tidytracks_geom"), "event_path")) {
      return(layer)
    }
    col <- attr(data, "tidytracks_time_col")
    tracks <- data[[attr(data, "tidytracks_track_col")]]
    times <- data[[col]]
    if (is.null(tracks) || is.null(times)) {
      return(layer)
    }
    # the next step of the same track starts where each step ends
    next_step <- seq_len(nrow(data)) + 1L
    next_step[next_step > nrow(data)] <- NA_integer_
    same_track <- (tracks[next_step] == tracks) %in% TRUE
    next_step[!same_track] <- NA_integer_
    ends <- times[next_step]
    # the last step of a track ends at its final event
    final <- attr(data, "tidytracks_final_events")
    is_step <- sf::st_geometry_type(data) == "LINESTRING"
    last <- !same_track & is_step
    if (!is.null(final) && !is.null(final[[col]]) && any(last)) {
      final_track <- final[[attr(data, "tidytracks_track_col")]]
      ends[last] <- final[[col]][match(tracks[last], final_track)]
    }
    # keep the attributes (e.g. the tag of the geom) of the layer data
    attrs <- attributes(data)
    data[[col]] <- ends
    attributes(data) <- attrs
    # a copy of the layer, which is an environment: the layer of the user's
    # plot is not changed
    ggplot2::ggproto(NULL, layer, data = data)
  })
  p
}


#' Internal helper: detect whether the plot contains a path or point track
#' layer.
#'
#' Identifies track layers exclusively by the "tidytracks_geom" attribute set on
#' their data by geom_event_path() and geom_event_point(). This prevents false
#' matches from other sf layers (e.g. land polygons) that happen to share a
#' geometry type or carry a POSIXct column. If layer_name is provided (the
#' deparsed name of the user's move2 object), only layers whose
#' "tidytracks_data_name" attribute matches are considered, allowing unambiguous
#' selection when multiple track layers are present. If multiple tidytracks
#' layers are found and layer_name is NULL, a warning is issued and the first
#' one in the plot's layer stack is used.
#'
#' With `heads = TRUE` (`animate_map(points = "current")`), a path layer and
#' a point layer of the same tracks (the same data name) are animated
#' together, without a warning.
#'
#' @param p  the plot
#' @param layer_name name of layer
#' @param heads Whether the points show the heads of the paths
#'   (`animate_map(points = "current")`).
#'
#' @returns a list(type, data, time_col, all) where type is "path" or "point",
#'   data is the matched layer's sf data frame, time_col is the name of the
#'   POSIXct column, and all is the list of all the track layers found (each
#'   a list(type, data, time_col)). Returns NULL if no supported layer is
#'   found.
#' @keywords internal
#' @noRd
tt_detect_layer_type <- function(p, layer_name = NULL, heads = FALSE) {
  matches <- list()

  # Iterate over every layer in the plot, looking for ones tagged by tidytracks.
  for (layer in p$layers) {
    # Only geom_event_path and geom_event_point set the "tidytracks_geom"
    # attribute on their data; all other layers (basemaps, polygons, etc.)
    # won't have it and are skipped.
    data <- layer$data
    tag <- attr(data, "tidytracks_geom")
    if (is.null(tag)) {
      next
    }
    # The geom also stamps the name of the time column on the data, saving us
    # from having to guess which POSIXct column to animate over.
    time_col <- attr(data, "tidytracks_time_col")

    # Map the raw tag string to the canonical type label used downstream.
    type <- base::switch(tag, event_path = "path", event_point = "point", NULL)
    if (is.null(type)) {
      next
    }
    # Collect all valid matches; we may need to disambiguate below.
    matches <- c(
      matches,
      list(list(type = type, data = data, time_col = time_col))
    )
  }

  if (length(matches) == 0L) {
    return(NULL)
  }

  # If the caller named a specific move2 object to animate, filter the candidate
  # list down to only layers whose data carry a matching "tidytracks_data_name"
  # attribute. This is the mechanism that prevents ambiguity when the map has
  # more than one track layer.
  if (!is.null(layer_name)) {
    named_matches <- base::Filter(
      function(m) {
        base::identical(attr(m$data, "tidytracks_data_name"), layer_name)
      },
      matches
    )
    if (length(named_matches) == 0L) {
      stop(
        "No track layer with the name '",
        layer_name,
        "' was found in the map. ",
        "Check that `layer_to_animate` is the same object passed to `data` in ",
        "the geom_event_path() or geom_event_point() call.",
        call. = FALSE
      )
    }
    return(c(named_matches[[1L]], list(all = named_matches)))
  }

  # If multiple tidytracks layers exist and no name was given, warn and fall
  # back to the first one (i.e. the lowest layer in the plot stack).
  # (unless they are the points and the paths of the same tracks, with heads)
  same_tracks <- heads && length(matches) == 2L &&
    setequal(vapply(matches, `[[`, character(1), "type"), c("path", "point")) &&
    identical(
      attr(matches[[1L]]$data, "tidytracks_data_name"),
      attr(matches[[2L]]$data, "tidytracks_data_name")
    )
  if (length(matches) > 1L && !same_tracks) {
    warning(
      "Multiple `move2` track layers found in the map; ",
      "animating over the first one. Use `layer_to_animate` to specify which.",
      call. = FALSE
    )
  }

  c(matches[[1L]], list(all = matches))
}


#' Internal helper: warn if track timestamps are irregular or poorly shared
#'
#' Animations step linearly over the unique timestamps of the track layer, so
#' irregular intervals within tracks or unaligned timestamps across concurrent
#' tracks produce jerky animations. Warns when:
#' \itemize{
#'   \item{Within-track time steps are not positive integer multiples of the
#'     median time step (allowing gaps from `max_time_lag` or dropped empty
#'     locations, while catching jitter, irregular sampling, incompatible
#'     cadences and duplicates).}
#'   \item{Among multiple tracks, fewer than `min_shared` of the timestamps
#'     where at least two tracks overlap in time are shared by two or more
#'     tracks.}
#' }
#'
#' @param data The data frame of the detected track layer (as tagged by
#'   `geom_event_path()` or `geom_event_point()`).
#' @param time_col The name of the time column of the events.
#' @param min_shared Minimum fraction of overlapping timestamps that must be
#'   shared by at least two tracks before warning. Default `0.75`.
#' @returns `invisible(NULL)`, called for its warning side effect.
#' @keywords internal
#' @noRd
check_animation_timestamps <- function(data, time_col, min_shared = 0.75) {
  track_col <- attr(data, "tidytracks_track_col") %||%
    attr(data, "track_id_column")
  if (
    is.null(track_col) ||
      !(track_col %in% names(data)) ||
      !(time_col %in% names(data))
  ) {
    return(invisible(NULL))
  }

  # reconstruct all located events of the layer, including the final event of
  # each track dropped by geom_event_path()
  times <- data[[time_col]]
  tracks <- data[[track_col]]
  final <- attr(data, "tidytracks_final_events")
  if (
    !is.null(final) &&
      time_col %in% names(final) &&
      track_col %in% names(final)
  ) {
    times <- vctrs::vec_c(times, final[[time_col]])
    tracks <- vctrs::vec_c(tracks, final[[track_col]])
  }

  t_num <- as.numeric(times)
  keep <- !is.na(t_num) & !is.na(tracks)
  if (sum(keep) < 2L) {
    return(invisible(NULL))
  }
  t_num <- t_num[keep]
  track_ids <- as.character(tracks[keep])
  by_track <- lapply(split(t_num, track_ids), sort)

  # 1. check whether within-track intervals lie on a regular time grid
  # (allowing integer multiples of the step so gaps from max_time_lag or
  # missing locations do not trigger a false warning)
  diffs <- unlist(lapply(by_track, diff), use.names = FALSE)
  irregular <- FALSE
  if (length(diffs) > 0L) {
    pos_diffs <- diffs[diffs > 0]
    if (length(pos_diffs) == 0L) {
      # only duplicate timestamps within tracks
      irregular <- TRUE
    } else {
      step <- stats::median(pos_diffs)
      # tolerance larger than floating-point rounding of POSIXct differences
      tol <- max(1e-6 * step, 1e-13 * max(1, max(abs(t_num))))
      multiples <- round(diffs / step)
      irregular <- any(multiples < 1 | abs(diffs - multiples * step) > tol)
    }
  }

  # 2. for multiple tracks, check the fraction of overlapping timestamps
  # shared by at least two tracks
  has_overlap <- FALSE
  low_shared <- FALSE
  shared_frac <- NA_real_
  if (length(by_track) > 1L) {
    u_list <- lapply(by_track, unique)
    all_u <- unlist(u_list, use.names = FALSE)
    u_t <- sort(unique(all_u))
    m <- length(u_t)
    # sweep line: count how many tracks' [start, end] spans cover each
    # timestamp
    starts <- vapply(u_list, `[`, numeric(1), 1L)
    ends <- vapply(u_list, function(v) v[length(v)], numeric(1))
    s_idx <- match(starts, u_t)
    e_idx <- match(ends, u_t)
    n_active <- cumsum(
      tabulate(s_idx, m + 1L) - tabulate(e_idx + 1L, m + 1L)
    )[seq_len(m)]
    concurrent <- n_active >= 2L
    has_overlap <- any(concurrent)
    if (has_overlap) {
      n_present <- tabulate(match(all_u, u_t), m)
      shared_frac <- mean(n_present[concurrent] >= 2L)
      low_shared <- shared_frac < min_shared
    }
  }

  # emit a single clear warning explaining whichever check(s) failed
  if (irregular && low_shared) {
    warning(
      "Track timestamps are not regular, and only ",
      round(100 * shared_frac),
      "% of timestamps where tracks overlap are shared between individuals. ",
      "Animations work best after regularising and aligning timestamps with ",
      "`tt_regular_time(..., snap_times = TRUE)`.",
      call. = FALSE
    )
  } else if (irregular) {
    hint <- if (has_overlap) {
      "`tt_regular_time(..., snap_times = TRUE)`."
    } else {
      "`tt_regular_time()`."
    }
    warning(
      "Track timestamps are not regular. ",
      "Animations work best after regularising timestamps with ",
      hint,
      call. = FALSE
    )
  } else if (low_shared) {
    warning(
      "Only ",
      round(100 * shared_frac),
      "% of timestamps where tracks overlap are shared between individuals. ",
      "Animations of multiple concurrent tracks work best when timestamps ",
      "are aligned with `tt_regular_time(..., snap_times = TRUE)`.",
      call. = FALSE
    )
  }

  invisible(NULL)
}


#' Internal helper: `gganimate::transition_time()` for track layers
#'
#' A `transition_time()` with three changes:
#' \itemize{
#'   \item{When every frame has its own time step (e.g. with `nframes` equal
#'     to the number of time steps of regular tracks), each row is put on the
#'     frame of its time without tweening, which gives the same frames.
#'     gganimate tweens `sf` layers (such as those of `geom_event_path()` and
#'     `geom_event_point()`) with transformr, once per time step, which takes
#'     most of the time of building an animation, although with a frame per
#'     time step there is nothing to tween.}
#'   \item{The rows keep the same `.id` on every frame: the id of their group,
#'     i.e. of their track when tracks are coloured, or otherwise grouped, by
#'     track. transformr gives the first row of a track that starts after the
#'     first frame an `NA` id, so the wake of `shadow_wake_build()`, which
#'     keeps only the rows whose id is in the current frame, dropped it.}
#'   \item{The variables of the frames include their label, `frame_label`
#'     (see `label`).}
#'   \item{The layers with a window of time (see `windows`) are shown only on
#'     the frames whose time is in their window.}
#' }
#'
#' @param time_sym The time column, as a symbol.
#' @param label A function that takes the time of a frame and returns its
#'   label, added to the variables of the frames as `frame_label`, or `NULL`.
#' @param tz The time zone of the times (dropped by gganimate), for `label`.
#' @param windows A list with an element for each layer of the plot: `NULL`,
#'   or, for the layers made by `split_timed_layers()`, the window of time
#'   in which the layer is shown, as `c(from, to)` (see
#'   `split_timed_layers()`).
#' @returns A `Transition` object, to add to a `ggplot`.
#' @keywords internal
#' @noRd
transition_time_tracks <- function(time_sym, label = NULL, tz = "",
                                   windows = NULL, label_steps = NULL) {
  # take the parameters (e.g. the quosure of the time) of transition_time(),
  # so that the transition works as transition_time() does
  params <- gganimate::transition_time(time = !!time_sym)$params
  # the function that labels the frames, and the time zone of the times
  params$tidytracks_label <- label
  params$tidytracks_tz <- tz
  # the window of time of each layer that changes over time (NULL for the
  # others)
  params$tidytracks_windows <- windows
  # the times and values of the labels from a column (see time_label_steps())
  params$tidytracks_label_steps <- label_steps
  ggplot2::ggproto(NULL, TransitionTimeTracks, params = params)
}

# transition_time() with the same id for the rows of a group on every frame
TransitionTimeTracks <- ggplot2::ggproto( # nolint: object_name_linter.
  "TransitionTimeTracks",
  gganimate::TransitionTime,
  setup_params2 = function(self, data, params, row_vars) {
    parent <- ggplot2::ggproto_parent(gganimate::TransitionTime, self)
    params <- parent$setup_params2(data, params, row_vars)
    label <- params$tidytracks_label
    if (is.null(label)) {
      return(params)
    }
    # the label of each frame (frame_label, for the title), from its time in
    # the time zone of the tracks (gganimate drops it)
    frame_time <- params$frame_info$frame_time
    if (inherits(frame_time, "POSIXct")) {
      attr(frame_time, "tzone") <- params$tidytracks_tz
    }
    label_input <- frame_time
    # or from the value of a column at the latest time at or before the frame:
    # each time is on the frame gganimate puts the rows of that time on (as
    # gganimate's get_times())
    steps <- params$tidytracks_label_steps
    if (!is.null(steps)) {
      time_range <- range(as.numeric(frame_time))
      step_frames <- if (diff(time_range) > 0) {
        round(
          1 + (params$nframes - 1) * (steps$times - time_range[1]) /
            diff(time_range)
        )
      } else {
        rep(1, length(steps$times))
      }
      latest <- findInterval(seq_along(frame_time), step_frames)
      label_input <- steps$values[pmax(latest, 1L)]
    }
    params$frame_info$frame_label <- vapply(
      seq_along(label_input),
      function(i) {
        frame_label <- label(label_input[i])
        if (length(frame_label) != 1) {
          cli::cli_abort(
            "{.arg label_format} must give one label for each frame."
          )
        }
        as.character(frame_label)
      },
      character(1)
    )
    params
  },
  get_frame_data = function(self, data, params, i) {
    parent <- ggplot2::ggproto_parent(gganimate::TransitionTime, self)
    frames <- parent$get_frame_data(data, params, i)
    windows <- params$tidytracks_windows
    timed <- which(lengths(windows) > 0)
    if (length(timed) == 0) {
      return(frames)
    }
    # the time of the frame (several frames are asked for the shadow, which
    # the layers with a window, being static, do not have)
    frame_time <- as.numeric(params$frame_info$frame_time)
    t <- if (length(i) == 1) frame_time[i] else NA
    # a tolerance for the rounding of the times of the frames
    tol <- 1e-6 * max(1, diff(range(frame_time)) / max(1, length(frame_time)))
    for (k in timed) {
      window <- windows[[k]]
      shown <- !is.na(t) && t >= window[1] - tol && t < window[2] - tol
      if (!shown) {
        # the data of a static layer is a list of one table: empty it
        frames[[k]] <- lapply(frames[[k]], function(d) d[0, , drop = FALSE])
      }
    }
    frames
  },
  expand_panel = function(
    self,
    data,
    type,
    id,
    match,
    ease,
    enter,
    exit,
    params,
    layer_index
  ) {
    # the frame of the time of each row; NULL for static layers (without the
    # time column), which are not expanded
    row_time <- self$get_row_vars(data)
    if (is.null(row_time)) {
      return(data)
    }
    frame <- suppressWarnings(as.integer(row_time$time))
    # if every frame has its own time step (e.g. with `nframes` equal to the
    # number of time steps of regular tracks, as animate_map() advises), there
    # is nothing to tween: put each row on the frame of its time, as the tween
    # would, without tweening (with transformr for sf layers, the tween takes
    # most of the time of building the animation). The time steps are those
    # of all the layers (e.g. the points and the paths of the same tracks,
    # whose paths lack the final time step), given by setup_params()
    steps <- sort(unique(unlist(params$row_id)))
    steps <- steps[!is.na(steps)]
    if (identical(as.integer(steps), seq_len(params$nframes))) {
      # the group without the time, as in transition_time()
      data$group <- paste0(row_time$before, row_time$after)
      # rows whose time shares a frame with an earlier time have no frame (as
      # in transition_time()), and are dropped
      keep <- !is.na(frame)
      data <- data[keep, , drop = FALSE]
      frame <- frame[keep]
      # the rows in the order of their frames (as the tween gives them)
      data <- data[order(frame), , drop = FALSE]
      frame <- sort(frame)
      # the columns that the tween adds: the id of each row, and its phase
      # (all rows are on the frame of their time step)
      data$.id <- stable_group_id(data$group)
      data$.phase <- rep("raw", nrow(data))
      # append the frame to the group, as transition_time() does
      data$group <- paste0(data$group, "<", frame, ">")
      return(data)
    }
    # otherwise, tween the rows between time steps as transition_time() does
    parent <- ggplot2::ggproto_parent(gganimate::TransitionTime, self)
    data <- parent$expand_panel(
      data, type, id, match, ease, enter, exit, params, layer_index
    )
    # the id of the group of each row (see the documentation above)
    data$.id <- stable_group_id(data$group)
    data
  }
)

#' Internal helper: the id of the group of the rows of a transition
#'
#' gganimate appends the frame of each row to its group, as `"<group><frame>"`
#' (e.g. `"2<17>"`): the group without the frame is the same on every frame.
#'
#' @param group The `group` column of the expanded data of a layer.
#' @returns An integer vector: the group (the ggplot2 group, which is unique
#'   across panels), or, if it is not an integer, its index among the groups.
#' @keywords internal
#' @noRd
stable_group_id <- function(group) {
  # drop the frame, i.e. the final "<...>"
  group <- sub("<[^<>]*>$", "", group)
  id <- suppressWarnings(as.integer(group))
  if (anyNA(id)) {
    id <- match(group, unique(group))
  }
  id
}

#' Internal helper: draw the layers of an animation that do not change once
#'
#' gganimate draws every layer of a plot for every frame, also the layers that
#' are the same on every frame, such as a basemap. For a raster with many
#' cells, ggplot2 removes the missing values, transforms the coordinates and
#' builds the matrix of colours of every cell again for every frame.
#' `cache_static_layers()` wraps every layer other than the track layers (of
#' `geom_event_path()` and `geom_event_point()`) so that it is drawn once and
#' its grobs reused on the next frames, as long as it would be drawn the same
#' (see `cache_layer_grobs()`).
#'
#' @param p A `ggplot` (or `gganim`) object.
#' @returns `p`, with its layers wrapped.
#' @keywords internal
#' @noRd
cache_static_layers <- function(p) {
  p$layers <- lapply(p$layers, function(layer) {
    # the track layers change on every frame: they are drawn as they are
    if (!is.null(attr(layer$data, "tidytracks_geom"))) {
      return(layer)
    }
    cache_layer_grobs(layer)
  })
  p
}

#' Internal helper: reuse the grobs of a layer drawn from the same inputs
#'
#' Wraps a layer in a child `ggproto` object whose `draw_geom()` returns the
#' grobs of its previous call when it is called with the same inputs: the same
#' built plot (`layout`, a new one for each build of the animation), the same
#' panel parameters (e.g. the limits of the axes, which change with
#' `gganimate::view_follow()`) and the same data. Otherwise, the layer is
#' drawn as usual. Since these are all the inputs of `draw_geom()`, the frames
#' are the same as without the cache, whichever layer is wrapped.
#'
#' The grobs are kept in the `layout` of the built plot (in a field named
#' after the layer, see `grob_cache_name()`), not in the layer: they are
#' dropped with the built plot when the animation is rendered, rather than
#' kept with the animation (whose layers would otherwise hold the last build,
#' and be saved with it by `saveRDS()`).
#'
#' @param layer A `ggplot2` layer.
#' @returns The wrapped layer.
#' @keywords internal
#' @noRd
cache_layer_grobs <- function(layer) {
  # the field of the layout that keeps the grobs of this layer
  field <- grob_cache_name() # nolint: object_usage_linter.
  ggplot2::ggproto(
    NULL,
    layer,
    draw_geom = function(self, data, layout) {
      # the grobs drawn for this build, with their inputs
      cache <- get0(field, envir = layout, inherits = FALSE)
      # identical() compares objects that are the same (as the data of a static
      # layer on every frame) without comparing their contents
      if (
        !is.null(cache) &&
          identical(cache$panel_params, layout$panel_params) &&
          identical(cache$data, data)
      ) {
        return(cache$grobs)
      }
      # draw the layer as usual, and keep its grobs for the next frame
      grobs <- ggplot2::ggproto_parent(layer, self)$draw_geom(data, layout)
      assign(
        field,
        list(panel_params = layout$panel_params, data = data, grobs = grobs),
        envir = layout
      )
      grobs
    }
  )
}

#' Internal helper: a new name for the cache of a layer
#'
#' The caches of `cache_layer_grobs()` are fields of the layout of the built
#' plot (an environment), named `tidytracks_grobs_` followed by a string
#' unique in the session, one per wrapped layer.
#'
#' @returns A string.
#' @keywords internal
#' @noRd
grob_cache_name <- function() {
  paste0("tidytracks_grobs_", basename(tempfile(pattern = "")))
}

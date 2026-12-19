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
#' All aesthetic choices (colour, size, linewidth, alpha, etc.) are set by the
#' user in their `geom_event_path()` or `geom_event_point()` call.
#'
#' If your animation looks very jittery, with individuals not moving smoothly,
#' it could be because the individuals do not have matching timestamps. Use
#' \code{\link{tt_regular_time}} with `snap_times = TRUE` to ensure timestamps
#' of all individuals match.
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
#' @param label_format A character string specifying the
#'   \code{\link[base]{format.POSIXct}} format for the date-time label shown on
#'   each frame, in the time zone of the track times. Default is
#'   `"%Y-%m-%d %H:%M:%S"`.
#'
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
  label_format = "%Y-%m-%d %H:%M:%S"
) {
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

  # --- Detect the track layer to animate ---
  # Scan the plot's layer stack for a layer tagged by geom_event_path or
  # geom_event_point. Returns a list(type, data, time_col), or NULL if none
  # found.
  detected <- tt_detect_layer_type(p, layer_name = layer_name)

  if (is.null(detected)) {
    stop(
      "No supported track layer found. ",
      "Add a geom_event_path() or geom_event_point() layer to the plot."
    )
  }

  # Pull the time column name and geometry type ("path" or "point") from the
  # detection result.
  time_col <- detected$time_col

  layer_type <- detected$type
  # Derive n_timesteps from the layer data itself: for path layers the final
  # event of each track is dropped by geom_event_path, so the layer may contain
  # fewer unique timestamps than x.
  n_timesteps <- length(unique(detected$data[[time_col]]))
  # Convert the column name string to a symbol so it can be unquoted inside
  # the transition_time() call with !!.
  time_sym <- rlang::sym(time_col)

  # --- Build the animated plot ---
  # transition_time() drives the animation: gganimate renders one frame per
  # unique value of the time column, interpolating between them. Its tracks
  # version gives the rows of each track the same id on every frame, which
  # the wake needs (see transition_time_tracks())
  p_anim <- p + transition_time_tracks(time_sym)

  # --- Add the appropriate wake / shadow layer ---
  if (wake_length == 1) {
    # Special case: retain all past positions at full opacity with no fading.
    # shadow_mark() is used here instead of shadow_wake() because it preserves
    # every previously rendered frame permanently without any falloff.
    p_anim <- p_anim + gganimate::shadow_mark(past = TRUE, future = FALSE)
  } else if (layer_type == "path") {
    # Path wake: alpha fades out along the trail, but size stays constant —
    # shrinking line width looks odd for segment-based paths.
    p_anim <- p_anim +
      shadow_wake_build(
        wake_length = wake_length,
        size = FALSE,
        alpha = TRUE,
        wrap = FALSE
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
  # gganimate evaluates the title string as a glue expression, so wrapping the
  # format() call in {} causes it to be re-evaluated and updated on every frame.
  # gganimate drops the time zone of frame_time, which would thus be formatted
  # in the time zone of the session: format it in that of the track times ("",
  # i.e. the session's, if they have none)
  tz <- c(attr(detected$data[[time_col]], "tzone"), "")[1]
  p_anim <- p_anim +
    ggplot2::labs(
      title = paste0(
        "{format(frame_time, '",
        label_format,
        "', tz = '",
        tz,
        "')}"
      )
    )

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
#' @param p  the plot
#' @param layer_name name of layer
#'
#' @returns a list(type, data, time_col) where type is "path" or "point", data
#'   is the matched layer's sf data frame, and time_col is the name of the
#'   POSIXct column. Returns NULL if no supported layer is found.
#' @keywords internal
#' @noRd
tt_detect_layer_type <- function(p, layer_name = NULL) {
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
    return(named_matches[[1L]])
  }

  # If multiple tidytracks layers exist and no name was given, warn and fall
  # back to the first one (i.e. the lowest layer in the plot stack).
  if (length(matches) > 1L) {
    warning(
      "Multiple `move2` track layers found in the map; ",
      "animating over the first one. Use `layer_to_animate` to specify which.",
      call. = FALSE
    )
  }

  matches[[1L]]
}


#' Internal helper: `gganimate::transition_time()` for track layers
#'
#' A `transition_time()` with two changes:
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
#' }
#'
#' @param time_sym The time column, as a symbol.
#' @returns A `Transition` object, to add to a `ggplot`.
#' @keywords internal
#' @noRd
transition_time_tracks <- function(time_sym) {
  # take the parameters (e.g. the quosure of the time) of transition_time(),
  # so that the transition works as transition_time() does
  params <- gganimate::transition_time(time = !!time_sym)$params
  ggplot2::ggproto(NULL, TransitionTimeTracks, params = params)
}

# transition_time() with the same id for the rows of a group on every frame
TransitionTimeTracks <- ggplot2::ggproto( # nolint: object_name_linter.
  "TransitionTimeTracks",
  gganimate::TransitionTime,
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
    # most of the time of building the animation)
    steps <- sort(unique(frame[!is.na(frame)]))
    if (identical(steps, seq_len(params$nframes))) {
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

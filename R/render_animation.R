# render_animation() follows gganimate::animate() (R/animate.R of the
# gganimate package, version 1.0.11, Copyright (c) 2023 gganimate authors
# (Thomas Lin Pedersen and David Robinson), distributed under the MIT licence,
# whose notice is reproduced in inst/COPYRIGHTS): the handling of its
# arguments (prepare_args()), the choice of the frames (animate.gganim()), and
# the drawing of the frames (draw_frames(), plot_dims() and render_frame())
# are adapted from it. The parameters are documented as in gganimate. The
# changes: the frames are drawn in parallel with futures; `nframes` defaults
# to the number of time steps of animate_map(); options of knitr chunks are
# not read; the result is not stored as gganimate's last animation; the
# device "current" is passed on to gganimate::animate(); and gganimate's
# internal helpers are replaced (the progress bar is dropped).

#' Render an animation, drawing its frames in parallel
#'
#' `render_animation()` renders an animation, such as one made by
#' [animate_map()], as [gganimate::animate()] does, but can draw its frames
#' on several cores at once, on every operating system (Windows included).
#'
#' @details
#' **Drawing the frames in parallel.** The frames are drawn by the workers
#' of the future plan set with `future::plan()` (the `future` package must be
#' installed): e.g. `future::plan(future::multisession, workers = 4)` draws
#' them in four R sessions running in the background, on any operating
#' system. The animation is built in this session, then each worker gets a
#' copy of it and draws a block of consecutive frames into a temporary folder
#' of this R session, so the workers must run on this computer (as with
#' `multisession` and `multicore`). Without `future`, or with its default
#' plan (`sequential`), the frames are drawn one after the other in this
#' session.
#'
#' Starting the workers and copying the animation to them takes a second or
#' two (more with large basemaps), so drawing in parallel pays off for
#' animations that take more than about 15 seconds to render. The workers of
#' a `multisession` plan stay running for the next animations; stop them with
#' `future::plan(future::sequential)`.
#'
#' **Arguments.** They are those of [gganimate::animate()], with the same
#' defaults (also those set with `options()`, such as `gganimate.fps`),
#' except that:
#' \itemize{
#'   \item `nframes` defaults to the number of time steps of an animation made
#'   by [animate_map()] (a frame per time step, which is also the fastest to
#'   render);
#'   \item options of knitr chunks (`gganimate = list()`) are not read: give
#'   the arguments to `render_animation()` instead;
#'   \item the result is not stored as gganimate's last animation: give it to
#'   [gganimate::anim_save()] as `animation` to save it.
#' }
#' With `device = "current"`, [gganimate::animate()] draws the frames on the
#' current device, one after the other.
#'
#' The frames are drawn with gganimate's own functions (those of the scene of
#' the built animation). If a version of gganimate no longer provides them,
#' `render_animation()` warns and renders the animation with
#' [gganimate::animate()].
#'
#' @param animation A `gganim` object, such as the result of [animate_map()].
#' @param nframes The number of frames to render. Defaults to the number of
#'   time steps of an animation made by [animate_map()] (its attribute
#'   `n_timesteps`), otherwise to 100, as in [gganimate::animate()].
#' @param fps The frame rate of the animation in frames/sec (default 10).
#' @param duration The length of the animation in seconds (unset by default).
#' @param detail The number of additional frames to calculate, per frame
#'   (default 1).
#' @param renderer The function used to render the generated frames into an
#'   animation, e.g. [gganimate::av_renderer()] or
#'   [gganimate::gifski_renderer()] (the default, if gifski is installed).
#' @param device The device to use for rendering the single frames: `"png"`
#'   (the default), `"ragg_png"`, `"jpeg"`, `"tiff"`, `"bmp"`, `"svg"`,
#'   `"svglite"`, or `"current"` (see Details). On Windows, `"png"` draws
#'   with cairo (`type = "cairo"`) unless `type` is given: the default
#'   Windows device of R draws semi-transparent lines, such as a fading
#'   wake, several times more slowly (`type = "windows"` gives the frames of
#'   [gganimate::animate()]).
#' @param ref_frame The frame to use for fixing dimensions of the plot, e.g.
#'   the space available for axis text. Negative values count backwards (-1
#'   is the last frame) (default 1).
#' @param start_pause,end_pause The number of times to repeat the first and
#'   last frame in the animation (default 0).
#' @param rewind Should the animation roll back in the end (default `FALSE`).
#' @param ... Arguments passed on to the device, e.g. `width`, `height`,
#'   `units` and `res` of [grDevices::png()].
#' @returns The animation made by the renderer, as [gganimate::animate()]
#'   returns it (e.g. a `video_file` with [gganimate::av_renderer()]), with
#'   the attribute `frame_vars`, a data frame with a row per frame.
#' @seealso [animate_map()] to make the animation.
#' @export
#' @examples
#' library(ggplot2)
#' map <- ggplot() +
#'   geom_event_path(
#'     data = example_tt, aes(colour = track_id),
#'     size = 2, lineend = "round"
#'   )
#' map_anim <- animate_map(p = map, wake_length = 1)
#' \donttest{
#' # Draw the frames on two cores (any operating system), then stop the
#' # workers
#' if (requireNamespace("future", quietly = TRUE)) {
#'   future::plan(future::multisession, workers = 2)
#'   frames <- render_animation(
#'     map_anim,
#'     renderer = gganimate::file_renderer(tempdir(), overwrite = TRUE),
#'     width = 400, height = 400
#'   )
#'   future::plan(future::sequential)
#' }
#' }
render_animation <- function(
  animation,
  nframes = NULL,
  fps = NULL,
  duration = NULL,
  detail = NULL,
  renderer = NULL,
  device = NULL,
  ref_frame = NULL,
  start_pause = NULL,
  end_pause = NULL,
  rewind = NULL,
  ...
) {
  if (!inherits(animation, "gganim")) {
    cli::cli_abort(c(
      "{.arg animation} must be a {.cls gganim} object.",
      i = "Make one with {.fn animate_map}."
    ))
  }
  # the arguments, with gganimate's defaults
  args <- render_args(
    animation,
    nframes = nframes,
    fps = fps,
    duration = duration,
    detail = detail,
    renderer = renderer,
    device = device,
    ref_frame = ref_frame,
    start_pause = start_pause,
    end_pause = end_pause,
    rewind = rewind,
    ...
  )
  # drawing on the current device: gganimate draws the frames
  if (args$device == "current") {
    return(animate_with_gganimate(animation, args))
  }

  # the frames to draw, as in gganimate::animate(): the pauses repeat the
  # first and last frames, and with `rewind` the frames are played backwards
  # after the last one, so fewer frames are drawn
  n_draw <- args$nframes - args$start_pause - args$end_pause
  end_pause <- args$end_pause
  if (args$rewind) {
    n_draw <- ceiling((n_draw - args$start_pause) / 2)
    end_pause <- ceiling(end_pause / 2)
  }
  nframes_total <- (n_draw - 1) * args$detail + 1

  # build the animation once in this session: its scene gives the frames
  built <- build_animation(animation, nframes_total)
  if (!scene_is_supported(built)) {
    cli::cli_warn(c(
      "The animation is rendered by {.fn gganimate::animate}.",
      i = paste(
        "{.fn render_animation} cannot draw the frames with this version of",
        "gganimate ({utils::packageVersion('gganimate')})."
      )
    ))
    return(animate_with_gganimate(animation, args))
  }
  nframes_final <- built$scene$nframes
  frame_ind <- unique(round(seq(1, nframes_final, length.out = n_draw)))
  fps <- args$fps
  if (n_draw != length(frame_ind)) {
    cli::cli_inform(
      "{.arg nframes} and {.arg fps} adjusted to match transition"
    )
    fps <- fps * length(frame_ind) / n_draw
  }
  ref_frame <- args$ref_frame
  if (ref_frame < 0) {
    ref_frame <- nframes_final + 1 + ref_frame
  }

  # the sizes of the rows and columns of the plot (e.g. the space for the
  # labels), fixed for all the frames from those of the reference frame
  dims <- tryCatch(
    frame_dims(built, ref_frame),
    error = function(e) {
      cli::cli_warn(
        "Cannot get dimensions of plot table. Plot region might not be fixed",
        parent = e
      )
      list(widths = NULL, heights = NULL)
    }
  )

  # draw the frames into files, in parallel if a future plan has workers
  files <- frame_files(length(frame_ind), args$device)
  draw_frames_parallel(
    built,
    frames = frame_ind,
    files = files,
    device = args$device,
    dev_args = args$dev_args,
    dims = dims
  )

  # the variables of the frames, with the pauses and the rewind, as
  # gganimate's animate() adds them
  frames_vars <- built$scene$frame_vars[frame_ind, , drop = FALSE]
  frames_vars$frame_source <- files
  if (args$start_pause != 0) {
    frames_vars <- vctrs::vec_rbind(
      frames_vars[rep(1, args$start_pause), , drop = FALSE],
      frames_vars
    )
  }
  if (end_pause != 0) {
    frames_vars <- vctrs::vec_rbind(
      frames_vars,
      frames_vars[rep(nrow(frames_vars), end_pause), , drop = FALSE]
    )
  }
  if (args$rewind) {
    frames_vars <- vctrs::vec_rbind(
      frames_vars,
      frames_vars[
        rev(seq_len(args$nframes - nrow(frames_vars))), ,
        drop = FALSE
      ]
    )
  }

  # put the frames together into the animation
  result <- args$renderer(frames_vars$frame_source, fps)
  attr(result, "frame_vars") <- frames_vars
  result
}

#' Internal helper: the arguments of `render_animation()`
#'
#' Fills in the arguments that are not given, as gganimate's
#' `prepare_args()` does (from the options `gganimate.*`, then gganimate's
#' defaults), except that `nframes` defaults to the number of time steps of
#' an animation made by `animate_map()`, and that options of knitr chunks
#' are not read.
#'
#' @inheritParams render_animation
#' @returns A list of the arguments, with the arguments of the device in
#'   `dev_args`.
#' @keywords internal
#' @noRd
render_args <- function(
  animation,
  nframes,
  fps,
  duration,
  detail,
  renderer,
  device,
  ref_frame,
  start_pause,
  end_pause,
  rewind,
  ...
) {
  # rlang's operator: the package's own `%||%` (R/tt_regular_time.R) also
  # treats empty strings as missing, and fails on functions (`renderer`)
  `%||%` <- rlang::`%||%`
  args <- list()
  args$nframes <- nframes %||%
    attr(animation, "n_timesteps") %||%
    getOption("gganimate.nframes", 100)
  args$fps <- fps %||% getOption("gganimate.fps", 10)
  # with a duration, gganimate sets the number of frames if the frame rate is
  # given (or set as an option without the number of frames), and the frame
  # rate otherwise
  duration <- duration %||% getOption("gganimate.duration", NULL)
  if (!is.null(duration)) {
    fps_option_only <- !is.null(getOption("gganimate.fps")) &&
      is.null(getOption("gganimate.nframes"))
    if (!is.null(fps) || fps_option_only) {
      args$nframes <- duration * args$fps
    } else {
      args$fps <- args$nframes / duration
    }
  }
  args$detail <- detail %||% getOption("gganimate.detail", 1)
  args$renderer <- renderer %||%
    getOption("gganimate.renderer") %||%
    default_renderer()
  args$device <- tolower(device %||% getOption("gganimate.device", "png"))
  devices <- c(
    "png", "ragg_png", "jpg", "jpeg", "tif", "tiff", "bmp", "svg",
    "svglite", "current"
  )
  if (!args$device %in% devices) {
    cli::cli_abort("Unsupported device: {args$device}")
  }
  if (args$device == "svglite") {
    rlang::check_installed("svglite", "to use the svglite device")
  }
  if (args$device == "ragg_png") {
    rlang::check_installed("ragg", "to use the ragg_png device")
  }
  args$ref_frame <- ref_frame %||% getOption("gganimate.ref_frame", 1)
  args$start_pause <- start_pause %||% getOption("gganimate.start_pause", 0)
  args$end_pause <- end_pause %||% getOption("gganimate.end_pause", 0)
  args$rewind <- rewind %||% getOption("gganimate.rewind", FALSE)
  args$dev_args <- utils::modifyList(
    getOption("gganimate.dev_args", list()),
    list(...)
  )
  args$dev_args <- default_png_type(args$device, args$dev_args)
  args
}

#' Internal helper: draw png frames with cairo on Windows
#'
#' R's default png device on Windows (`type = "windows"`) has no
#' semi-transparency of its own: for each semi-transparent line or polygon,
#' it copies the whole plot region to a second bitmap, draws there, and
#' blends the whole region back (`GA_Polyline()` and `DRAW2` in R's
#' `devWindows.c`). A fading wake is hundreds of such lines on each frame:
#' with the article's year-long animation, a frame took 0.48 s with it, and
#' 0.18 s with cairo (0.28 s with ragg; Windows, 19 Dec 2026). So on
#' Windows, the png device gets `type = "cairo"`, unless the user gives a
#' type, or R has no cairo.
#'
#' @param device The name of the device.
#' @param dev_args The arguments of the device.
#' @param windows Whether R runs on Windows.
#' @param cairo Whether R has cairo.
#' @returns `dev_args`, with `type = "cairo"` added if needed.
#' @keywords internal
#' @noRd
default_png_type <- function(
  device,
  dev_args,
  windows = .Platform$OS.type == "windows",
  cairo = capabilities("cairo")
) {
  if (windows && device == "png" && is.null(dev_args$type) && isTRUE(cairo)) {
    dev_args$type <- "cairo"
  }
  dev_args
}

#' Internal helper: gganimate's default renderer
#'
#' As in gganimate: gifski, magick or av, whichever is installed first, and
#' otherwise the frames as files.
#'
#' @returns A renderer function.
#' @keywords internal
#' @noRd
default_renderer <- function() {
  if (requireNamespace("gifski", quietly = TRUE)) {
    gganimate::gifski_renderer()
  } else if (requireNamespace("magick", quietly = TRUE)) {
    gganimate::magick_renderer()
  } else if (requireNamespace("av", quietly = TRUE)) {
    gganimate::av_renderer()
  } else {
    gganimate::file_renderer()
  }
}

#' Internal helper: render an animation with `gganimate::animate()`
#'
#' Used for the device `"current"`, and when the scene of gganimate does not
#' provide what `render_animation()` needs.
#'
#' @param animation A `gganim` object.
#' @param args The arguments from `render_args()`.
#' @returns The result of `gganimate::animate()`.
#' @keywords internal
#' @noRd
animate_with_gganimate <- function(animation, args) {
  rlang::inject(gganimate::animate(
    animation,
    nframes = args$nframes,
    fps = args$fps,
    detail = args$detail,
    renderer = args$renderer,
    device = args$device,
    ref_frame = args$ref_frame,
    start_pause = args$start_pause,
    end_pause = args$end_pause,
    rewind = args$rewind,
    !!!args$dev_args
  ))
}

#' Internal helper: build an animation for a number of frames
#'
#' As gganimate's `prerender()`: sets the number of frames, then builds the
#' plot (with gganimate's `ggplot_build()` method for `gganim` objects).
#'
#' @param animation A `gganim` object.
#' @param nframes The number of frames.
#' @returns The built animation, whose `scene` draws the frames.
#' @keywords internal
#' @noRd
build_animation <- function(animation, nframes) {
  animation$nframes <- nframes
  ggplot2::ggplot_build(animation)
}

#' Internal helper: does the scene of a built animation have what
#' `render_animation()` uses?
#'
#' `render_animation()` draws the frames with the scene of gganimate (an
#' internal object): this checks that it has the methods and fields used.
#'
#' @param built A built animation, from `build_animation()`.
#' @returns `TRUE` or `FALSE`.
#' @keywords internal
#' @noRd
scene_is_supported <- function(built) {
  scene <- built$scene
  !is.null(scene) &&
    is.function(scene$plot_frame) &&
    is.function(scene$get_frame) &&
    is.data.frame(scene$frame_vars) &&
    is.numeric(scene$nframes)
}

#' Internal helper: the dimensions of the reference frame
#'
#' As gganimate's `plot_dims()`: the widths and heights of the rows and
#' columns of the plot table of the reference frame, in millimetres, except
#' those of the panels (null units), which share the space left. Every frame
#' is then drawn with these, so that the panel does not move.
#'
#' @param built A built animation, from `build_animation()`.
#' @param ref_frame The index of the reference frame.
#' @returns A list with `widths` and `heights` (grid units).
#' @keywords internal
#' @noRd
frame_dims <- function(built, ref_frame) {
  # the units are converted on a device, as in gganimate
  tmp <- tempfile()
  grDevices::png(tmp)
  on.exit({
    grDevices::dev.off()
    unlink(tmp)
  })
  frame <- built$scene$get_frame(built, ref_frame)
  table <- frame_gtable(frame)
  widths_rel <- table$widths
  widths <- grid::convertWidth(widths_rel, "mm")
  heights_rel <- table$heights
  heights <- grid::convertHeight(heights_rel, "mm")
  # the null units (the panels) are kept relative
  if (rlang::is_list(widths)) {
    null_widths <- vapply(unclass(widths), `[[`, numeric(1), 1L) == 0
    null_heights <- vapply(unclass(heights), `[[`, numeric(1), 1L) == 0
  } else {
    null_widths <- as.numeric(widths) == 0
    null_heights <- as.numeric(heights) == 0
  }
  widths[null_widths] <- widths_rel[null_widths]
  heights[null_heights] <- heights_rel[null_heights]
  list(widths = widths, heights = heights)
}

#' Internal helper: the plot table of a frame
#'
#' As gganimate's `render_frame()`: turns the data of a frame into a built
#' plot (an S7 object from ggplot2 4.0.0, a list before) and makes its table.
#'
#' @param frame A frame, from the `get_frame()` method of the scene.
#' @returns A gtable.
#' @keywords internal
#' @noRd
frame_gtable <- function(frame) {
  class_ggplot_built <- get0("class_ggplot_built", asNamespace("ggplot2"))
  if (is.function(class_ggplot_built)) {
    frame <- class_ggplot_built(
      data = frame$data,
      layout = frame$layout,
      plot = frame$plot
    )
  } else {
    class(frame) <- "ggplot_built"
  }
  ggplot2::ggplot_gtable(frame)
}

#' Internal helper: the files of the frames
#'
#' Names the files of the frames in a new temporary folder, as gganimate does,
#' with the extension of the device.
#'
#' @param n The number of frames.
#' @param device The name of the device.
#' @returns The paths of the files.
#' @keywords internal
#' @noRd
frame_files <- function(n, device) {
  dir <- tempfile(pattern = "")
  dir.create(dir, showWarnings = FALSE)
  ext <- switch(device,
    ragg_png = ,
    png = ".png",
    jpg = ,
    jpeg = ".jpg",
    tif = ,
    tiff = ".tif",
    bmp = ".bmp",
    svglite = ,
    svg = ".svg"
  )
  file.path(dir, paste0(sprintf("gganim_plot%04d", seq_len(n)), ext))
}

#' Internal helper: the function of a device
#'
#' @param device The name of the device.
#' @returns The function that opens the device (ragg and svglite are
#'   suggested: their functions are looked up only when used).
#' @keywords internal
#' @noRd
frame_device <- function(device) {
  switch(device,
    ragg_png = getExportedValue("ragg", "agg_png"),
    png = grDevices::png,
    jpg = ,
    jpeg = grDevices::jpeg,
    tif = ,
    tiff = grDevices::tiff,
    bmp = grDevices::bmp,
    svg = grDevices::svg,
    svglite = getExportedValue("svglite", "svglite")
  )
}

#' Internal helper: draw frames into files
#'
#' As gganimate's `draw_frames()`: for each frame, opens the device on its
#' file, draws the frame with the scene of the built animation, with the
#' dimensions of the reference frame, and closes the device. A frame that
#' cannot be drawn gives a warning, as in gganimate.
#'
#' @param built A built animation, from `build_animation()`.
#' @param frames The indices of the frames to draw.
#' @param files The files to draw them into.
#' @param device The name of the device.
#' @param dev_args A list of arguments for the device (those it does not take
#'   are dropped).
#' @param dims The dimensions of the reference frame, from `frame_dims()`.
#' @returns `files`, invisibly.
#' @keywords internal
#' @noRd
draw_animation_frames <- function(built, frames, files, device, dev_args,
                                  dims) {
  device_fun <- frame_device(device)
  dev_args <- dev_args[names(dev_args) %in% names(formals(device_fun))]
  for (i in seq_along(frames)) {
    rlang::inject(device_fun(files[i], !!!dev_args))
    tryCatch(
      built$scene$plot_frame(
        built,
        frames[i],
        widths = dims$widths,
        heights = dims$heights
      ),
      error = function(e) {
        cli::cli_warn("Failed to plot frame", parent = e)
      }
    )
    grDevices::dev.off()
  }
  invisible(files)
}

#' Internal helper: draw frames in a worker
#'
#' Run by each worker of `draw_frames_parallel()`: reads the built animation
#' back, applies the ggplot2 theme and options of the main session (used when
#' the frames are turned into plot tables), and draws its block of frames.
#'
#' @param built_raw The built animation, serialised (a raw vector).
#' @param theme,opts The current ggplot2 theme and the options `ggplot2.*`
#'   and `gganimate.*` of the main session.
#' @inheritParams draw_animation_frames
#' @returns `files`, invisibly.
#' @keywords internal
#' @noRd
draw_frames_worker <- function(built_raw, frames, files, device, dev_args,
                               dims, theme, opts) {
  built <- unserialize(built_raw)
  # the theme and options of the main session, restored afterwards (a worker
  # of a multisession plan runs on for the next futures)
  old_theme <- ggplot2::theme_set(theme)
  on.exit(ggplot2::theme_set(old_theme), add = TRUE)
  old_opts <- options(opts)
  on.exit(options(old_opts), add = TRUE)
  draw_animation_frames(built, frames, files, device, dev_args, dims)
}

#' Internal helper: draw the frames, in parallel if there are workers
#'
#' Splits the frames into one block of consecutive frames per worker of the
#' current future plan, and draws each block in a future. With a single
#' worker (the default plan, `sequential`), or without the `future` package,
#' the frames are drawn in this session from the animation built here.
#'
#' The workers get the built animation, serialised once here (`future` would
#' serialise it again for each worker, one after the other, while each
#' worker loads its packages), without the grobs that its static
#' layers kept when the reference frame was drawn (see `clear_grob_caches()`),
#' rather than the animation before it is built: layers such as those of
#' tidyterra keep a terra raster, which cannot be copied to another R
#' session, and is needed only to build the plot. They also get the current
#' ggplot2 theme and the options of ggplot2 and gganimate, which a new R
#' session would not have.
#'
#' @inheritParams draw_animation_frames
#' @returns `files`, invisibly.
#' @keywords internal
#' @noRd
draw_frames_parallel <- function(built, frames, files, device, dev_args,
                                 dims) {
  n_workers <- if (requireNamespace("future", quietly = TRUE)) {
    future::nbrOfWorkers()
  } else {
    1L
  }
  n_blocks <- min(n_workers, length(frames))
  if (n_blocks <= 1) {
    return(draw_animation_frames(built, frames, files, device, dev_args, dims))
  }

  # what the workers need from this session
  clear_grob_caches(built$layout)
  built_raw <- serialize(built, NULL)
  theme <- ggplot2::theme_get()
  opts <- options()
  opts <- opts[grepl("^(ggplot2|gganimate)\\.", names(opts))]
  # the built animation can be larger than the limit of future (500 MB)
  old <- options(future.globals.maxSize = Inf)
  on.exit(options(old), add = TRUE)

  # one block of consecutive frames per worker; the globals of each future
  # are given, so that future does not search for them
  blocks <- split(seq_along(frames), cut(seq_along(frames), n_blocks,
    labels = FALSE
  ))
  draw_block <- draw_frames_worker
  futures <- lapply(blocks, function(block) {
    block_frames <- frames[block]
    block_files <- files[block]
    future::future(
      draw_block(
        built_raw, block_frames, block_files, device, dev_args, dims, theme,
        opts
      ),
      globals = list(
        draw_block = draw_block,
        built_raw = built_raw,
        block_frames = block_frames,
        block_files = block_files,
        device = device,
        dev_args = dev_args,
        dims = dims,
        theme = theme,
        opts = opts
      ),
      packages = "tidytracks",
      seed = TRUE
    )
  })
  # wait for the workers (their warnings are relayed here)
  future::value(futures)
  invisible(files)
}

#' Internal helper: empty the caches of the static layers of a built plot
#'
#' Removes the grobs that the layers wrapped by `cache_layer_grobs()` (in
#' R/animate_map.R) keep in the layout of a built plot, e.g. before the built
#' plot is copied to the workers. The layers draw them again when they are
#' next drawn.
#'
#' @param layout The layout of a built plot (its `layout` element).
#' @returns `layout`, invisibly (its caches are emptied in place).
#' @keywords internal
#' @noRd
clear_grob_caches <- function(layout) {
  fields <- grep("^tidytracks_grobs_", ls(layout, all.names = TRUE),
    value = TRUE
  )
  rm(list = fields, envir = layout)
  invisible(layout)
}

#' A `ggplot2` geometry to plot a raster that changes under animated tracks
#'
#' @description This function plots a `SpatRaster` with a layer for each time
#'   (e.g. the concentration of sea ice each month) with
#'   [tidyterra::geom_spatraster()], and tags each of its layers with its
#'   time, so that [animate_map()] shows, on each frame, the layer of the time
#'   closest to the time of the frame (as moveVis does).
#' @details On a static plot, all the layers of the raster are drawn on top of
#'   each other (and tidyterra says so): the layer is meant for
#'   [animate_map()]. There, each layer of the raster is drawn once, and the
#'   colour scale is shared by all of them, so that the same colour means the
#'   same value in every month.
#'
#'   The times must be of the same kind as the time of the events: dates or
#'   date-times (dates are taken at midnight in the time zone of the tracks),
#'   or numbers if the events have numeric times. Date each layer by the
#'   middle of the period it covers (e.g. the 15th of the month for monthly
#'   means), so that it is shown during that period.
#'
#'   This geometry needs the suggested package `tidyterra`.
#'
#' @param data A `SpatRaster`, with a layer for each time.
#' @param ... Other arguments passed on to [tidyterra::geom_spatraster()],
#'   e.g. `maxcell`, or `mapping` to map the values to an aesthetic other than
#'   `fill`.
#' @param time The time of each layer of `data`: date-times, dates or numbers.
#'   The default is the time of the layers of the raster, [terra::time()].
#' @returns A list of `ggplot2` layer objects, as
#'   [tidyterra::geom_spatraster()], to add to a `ggplot`.
#' @export
#' @examplesIf rlang::is_installed("tidyterra")
#' library(ggplot2)
#' # a raster with a layer every half hour, under the tracks of example_tt
#' ice <- terra::rast(
#'   nrows = 10, ncols = 20, nlyrs = 3,
#'   xmin = -6, xmax = 6, ymin = -2, ymax = 4, crs = "EPSG:4326",
#'   vals = runif(600)
#' )
#' terra::time(ice) <- as.POSIXct("2024-01-01 12:00", tz = "UTC") +
#'   c(0, 30, 60) * 60
#' map <- ggplot() +
#'   geom_spatraster_time(data = ice) +
#'   scale_fill_viridis_c(name = "ice") +
#'   geom_event_path(data = example_tt, aes(colour = track_id))
#' map_anim <- animate_map(map)
geom_spatraster_time <- function(data, ..., time = terra::time(data)) {
  rlang::check_installed("tidyterra", reason = "to plot rasters")
  if (!inherits(data, "SpatRaster")) {
    stop("data must be a SpatRaster")
  }
  # a time for each layer of the raster
  if (
    length(time) != terra::nlyr(data) ||
      anyNA(time) ||
      !(inherits(time, c("POSIXct", "Date")) || is.numeric(time))
  ) {
    stop(
      "time must give a date-time, a date or a number for each layer of ",
      "data (set them with terra::time(), or give them in time)"
    )
  }
  layers <- tidyterra::geom_spatraster(data = data, ...)
  # tidyterra gives a layer of the raster (with a row for each of its layers)
  # and an empty layer that sets the coordinate system: tag the rows of the
  # raster with their times (see split_timed_layers() in R/animate_map.R)
  for (layer in layers) {
    if (inherits(layer, "Layer") && "spatraster" %in% names(layer$data)) {
      layer_data <- layer$data
      attr(layer_data, "tidytracks_times") <- time
      layer$data <- layer_data
    }
  }
  layers
}

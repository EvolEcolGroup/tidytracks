#' Convert [trip][trip::trip-package] objects to `move2` objects
#'
#' A method of [move2::mt_as_move2()] that converts the `trip` objects of the
#' package [trip][trip::trip-package] (Sumner et al. 2009) to `move2` objects.
#'
#' @param x A trip object
#' @param ... Additional arguments (currently ignored)
#' @return A move2 object
#' @references
#'   Sumner, M.D., Wotherspoon, S.J. & Hindell, M.A. (2009) Bayesian estimation
#'   of animal movement from archival and satellite tags. PLoS ONE, 4, e7324.
#' @export
#' @examplesIf rlang::is_installed("trip")
#' mt_as_move2(trip::walrus818)
mt_as_move2.trip <- function(x, ...) {
  if (!requireNamespace("trip", quietly = TRUE)) {
    stop(
      "to use this function, first install package 'trip' with\n",
      "install.packages('trip')"
    )
  }
  # check if x is a trip object
  if (!inherits(x, "trip")) {
    stop("x must be a trip object")
  }
  # names of the time and track id columns
  tor_names <- trip::getTORnames(x)

  # convert to spdf
  x_stdf <- methods::as(x, "SpatialPointsDataFrame")
  # now cast as sf
  x_sf <- sf::st_as_sf(x_stdf)
  # and finally as move2 object
  return(move2::mt_as_move2(
    x_sf,
    time_column = tor_names[1],
    track_id_column = tor_names[2]
  ))
}

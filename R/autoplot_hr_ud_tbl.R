#' Autoplot a tibble of utilisation distributions
#'
#' This autoplot function can be used to plot all or a subset of UDs from a
#' tibble of UDs created by [hr_tt_kde()]. The UDs are identified by the
#' columns before `method` (the grouping variables used to estimate them), or
#' else by the first column of the tibble. The layout of the plots can be
#' specified with the `layout` argument: each UD is drawn in its own panel
#' (a facet), titled with its id, on a shared colour scale. UDs with more than
#' 500,000 cells are sampled on a regular grid of about 500,000 cells for
#' plotting.
#'
#' @param object A tibble of utilisation distributions created by kde of class
#'   `hr_tt_ud_tbl` as created with [hr_tt_kde()].
#' @param id_to_plot Integer or character, the position or id of the
#'   utilisation distributions to plot. If `NULL`, all utilisation
#'   distributions in the tibble are plotted. The ids are the values of the
#'   columns that identify the UDs (separated by "_" if there are several, with
#'   locations written as WKT, as in [hr_tt_ud_overlap()]).
#' @param layout A vector of length 2, the number of rows and columns in the
#'   plot layout. If `NULL`, the layout is determined automatically.
#' @param ... Not used.
#' @return A `ggplot` object, with one panel (facet) per utilisation
#'   distribution.
#' @importFrom ggplot2 autoplot
#' @export
#' @examples
#' # project example_tt (in longitude/latitude) to an equal-area projection
#' example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
#' example_kde <- hr_tt_kde(example_proj)
#' library(ggplot2)
#' autoplot(example_kde)
autoplot.hr_tt_ud_tbl <- function(
  object,
  id_to_plot = NULL,
  layout = NULL,
  ...
) {
  # Work with a plain list locally while preserving a loaded object's packing.
  object <- hr_tt_ud_unwrap(object) # nolint: object_usage_linter.
  stopifnot_has_uds(object) # nolint: object_usage_linter.
  ## Get appropriate ids to plot
  # the ids of the UDs are the labels of their keys, i.e. of the columns
  # before `method` (the grouping variables of the hr_tt_* functions), or of
  # the first column of a table without them (as in hr_tt_ud_overlap())
  key_cols <- hr_key_columns(object) # nolint: object_usage_linter.
  ids <- hr_group_labels(object[key_cols]) # nolint: object_usage_linter.
  # check that the ids are unique
  if (anyDuplicated(ids) > 0) {
    stop(
      "the column(s) that identify the UDs (",
      paste0("'", key_cols, "'", collapse = ", "),
      ") must have unique id values"
    )
  }

  if (!is.null(id_to_plot)) {
    # if it is numeric, get the appropriate labels
    if (is.numeric(id_to_plot)) {
      id_to_plot <- ids[id_to_plot]
    }
    # check that all id_to_plot are ids of the UDs
    if (!all(id_to_plot %in% ids)) {
      stop("all id_to_plot must be ids of the UDs in the tibble")
    }
    # subset the rows directly: a filter() would fail on a grouped tibble
    # (e.g. from hr_tt_ud_sum()), as it is evaluated by group
    object <- object[ids %in% id_to_plot, ]
  } else {
    id_to_plot <- ids
  }

  ## Sort out layout

  # if layout is null, create a ncol and nrow, such that the plot has a ratio
  # of 3 rows to 2 columns
  if (is.null(layout)) {
    n <- length(id_to_plot)
    nrow <- ceiling(sqrt(n * 3 / 2))
    ncol <- ceiling(n / nrow)
    layout <- c(nrow, ncol)
  }

  # check that layout is a vector of length 2
  if (!is.null(layout) && length(layout) != 2) {
    stop("layout must be a vector of length 2")
  }

  # the cells of each UD (at most max_cells, as plotted), with the id of the
  # UD, in one table, so that each UD is drawn in its own panel
  # the panels are in the order of the UDs in the tibble
  panel_ids <- ids[ids %in% id_to_plot]
  ud_cells <- lapply(seq_along(object$ud), function(i) {
    raster_cells(object$ud[[i]], id = panel_ids[i])
  })
  p <- ggplot2::ggplot()
  for (cells in ud_cells) {
    cells$id <- factor(cells$id, levels = panel_ids)
    # one layer per UD, so that UDs with different resolutions are each drawn
    # with the size of their own cells
    p <- p +
      ggplot2::geom_raster(
        data = cells,
        mapping = ggplot2::aes(
          x = .data$x,
          y = .data$y,
          fill = .data$value
        )
      )
  }
  # the UDs share their CRS (as in the tibbles of the hr_tt_* functions), and
  # the axes are labelled with longitude and latitude; the coordinates of the
  # cells are already in that CRS, so no default_crs is set, which keeps the
  # coordinates linear (otherwise geom_raster() falls back to drawing each
  # cell as a rectangle, many times slower)
  ud_crs <- sf::st_crs(terra::crs(object$ud[[1]]))
  p <- p +
    ggplot2::facet_wrap(
      ggplot2::vars(.data$id),
      nrow = layout[1],
      ncol = layout[2],
      drop = FALSE
    ) +
    ggplot2::coord_sf(crs = ud_crs) +
    ggplot2::labs(x = "longitude", y = "latitude", fill = "UD") +
    ggplot2::theme_minimal()

  return(p)
}

#' The cells of a raster, as a table for plotting
#'
#' Internal function: a raster with more than `max_cells` cells is first
#' sampled on a regular grid of about `max_cells` cells (as
#' `tidyterra::geom_spatraster()` does by default), so that plotting a fine UD
#' does not build a table with one row per cell.
#'
#' @param r A `SpatRaster` with one layer (a UD).
#' @param id The id of the UD.
#' @param max_cells The largest number of cells to plot.
#' @returns A data frame with columns `x`, `y` (the centres of the cells),
#'   `value` and `id`.
#' @keywords internal
#' @noRd
raster_cells <- function(r, id, max_cells = 5e5) {
  if (terra::ncell(r) > max_cells) {
    r <- terra::spatSample(r, max_cells, method = "regular", as.raster = TRUE)
  }
  cells <- terra::as.data.frame(r, xy = TRUE, na.rm = TRUE)
  names(cells) <- c("x", "y", "value")
  cells$id <- rep(id, nrow(cells))
  cells
}

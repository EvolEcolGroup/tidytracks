#' Compute the normalised sum of multiple UDs
#'
#' This function takes a tibble of UDs and computes the normalised sum of the
#' UDs. The normalised sum is computed by summing the UDs and then dividing by
#' the number of UDs so that the resulting UD integrates (sums) to 1 (since each
#' input UD sums to 1). This is equivalent to dividing by the sum of values in
#' the combined UDs.
#'
#' @details Summing the UDs of the tracks of a group gives each track the same
#' weight in the UD of the group, whatever its number of locations. This
#' differs from estimating the UD of a grouped `move2` object directly (e.g.
#' `hr_tt_kde()` on `x` grouped with [dplyr::group_by()]), which pools the
#' locations of all the tracks of each group into a single kernel density, so
#' that tracks with more locations weigh more. To sum per group, estimate one
#' UD per track (the default of [hr_tt_kde()] on an ungrouped `x`), add the
#' grouping variables (e.g. from the metadata with [show_meta()]), group the
#' tibble of UDs, and sum it (see the examples).
#'
#' @param x A tibble of UDs (potentially grouped), where each row is a UD in the
#'   column named "ud", or a list of SpatRaster objects representing UDs.
#' @returns either a tibble of UDs with the number of rows equal to the number
#'   of groups in `x` (or just one row for an ungrouped tibble), or a single
#'   SpatRaster if `x` is a list of SpatRaster objects. The UDs must be on the
#'   same grid; the parameters of the method (e.g. `h` for [hr_tt_kde()]) are
#'   kept if they are the same for all the summed UDs, and are `NA` otherwise.
#' @export
#' @examples
#' # project example_tt (in longitude/latitude) to an equal-area projection
#' example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
#' example_kde <- hr_tt_kde(example_proj)
#' # sum the UDs for all tracks in the tibble
#' hr_tt_ud_sum(example_kde)
#' # add sex info from metadata and use it to group the UDs
#' library(dplyr)
#' example_kde_grouped <- example_kde %>%
#'   left_join(show_meta(example_tt)) %>%
#'   group_by(sex)
#' hr_tt_ud_sum(example_kde_grouped)
#' @seealso [hr_tt_akde_pop()] to combine UDs estimated with [hr_tt_akde()]
#'   into population UDs with the methods of `ctmm` (with confidence
#'   intervals of the population home range areas).
#' @family home_range

hr_tt_ud_sum <- function(x) {
  UseMethod("hr_tt_ud_sum")
}

#' @export
#' @rdname hr_tt_ud_sum
hr_tt_ud_sum.list <- function(x) {
  if (inherits(x, "PackedSpatRaster_list")) {
    stop("x is wrapped; use hr_tt_ud_unwrap() before calculating the sum")
  }
  # check that all elements of the list are SpatRaster objects
  if (!all(vapply(x, inherits, logical(1), "SpatRaster"))) {
    stop("x must be a list of SpatRaster objects")
  }
  stopifnot_has_uds(x)
  # sum the rasters with terra
  sum_raster <- sum(terra::rast(x))
  # normalise the sum raster to sum to 1. This assumes that all
  # UDs sum to 1, so the sum of the UDs will be equal to the number of UDs
  sum_raster <- sum_raster / length(x)
  # set the name of the layer to "ud"
  names(sum_raster) <- "ud"
  return(sum_raster)
}

#' @export
#' @rdname hr_tt_ud_sum
# Note that we have a generic method for a
# tibble as the hr_tt_ud_tbl class is lost on group_map operations

hr_tt_ud_sum.tbl_df <- function(x) {
  stopifnot_hr_tt_ud_table(x) # nolint: object_usage_linter.
  stopifnot_has_uds(x)
  # Work with a plain list locally while preserving a loaded object's packing.
  x <- unwrap_ud_column(x) # nolint: object_usage_linter.

  # create a new tibble with the summed UD, keeping the parameters of the
  # method (e.g. h for hr_tt_kde(), window_size and margin for hr_tt_dbbmm(),
  # none for hr_tt_akde()): each method has its own, so they are optional, and
  # they are placed after the method (as h was before) by the order of the
  # selection
  params <- intersect(c("h", "window_size", "margin"), names(x))
  sum_tbl <- x %>%
    dplyr::select(
      dplyr::all_of("method"),
      dplyr::all_of(params),
      dplyr::all_of(c("xmin", "ymin", "xmax", "ymax", "res"))
    )
  # check that all the UDs are on the same grid (the parameters of the
  # method may differ, e.g. h for hr_tt_kde(h = "h_ref_indiv"))
  grids <- dplyr::distinct(dplyr::select(sum_tbl, !dplyr::all_of(params)))
  if (nrow(grids) != 1) {
    stop("all UDs should have the same extent and resolution")
  }
  # a parameter that differs between the UDs has no single value for their
  # sum (it is NA, of the type of the parameter)
  sum_tbl <- sum_tbl[1, ]
  for (param in params) {
    if (dplyr::n_distinct(x[[param]]) > 1) {
      sum_tbl[[param]] <- sum_tbl[[param]][NA_integer_]
    }
  }
  # we can use the hr_tt_ud_sum.list method to sum the UDs
  sum_tbl$ud <- list(hr_tt_ud_sum(x$ud))

  return(sum_tbl)
}

#' @export
#' @rdname hr_tt_ud_sum
# Note that we have a generic method for a
# tibble as the hr_tt_ud_tbl class is lost on group_map operations
hr_tt_ud_sum.grouped_df <- function(x) {
  stopifnot_hr_tt_ud_table(x) # nolint: object_usage_linter.
  # Work with a plain list locally while preserving a loaded object's packing.
  x <- unwrap_ud_column(x) # nolint: object_usage_linter.

  # now we need to group_modify the tibble to sum the UDs for each group
  hr_tt_grouped_sum <- dplyr::group_modify(
    x,
    ~ hr_tt_ud_sum(.x)
  )
  class(hr_tt_grouped_sum) <- c("hr_tt_ud_tbl", class(hr_tt_grouped_sum))
  return(hr_tt_grouped_sum)
}


stopifnot_hr_tt_ud_table <- function(x) {
  # check that the ud column exists
  if (!"ud" %in% colnames(x)) {
    stop("x must have a column named 'ud'")
  }
  if (inherits(x$ud, "PackedSpatRaster_list")) {
    return(invisible(NULL))
  }
  # check that the ud column is a plain list of SpatRasters
  if (
    !is.list(x$ud) ||
      !all(vapply(x$ud, inherits, logical(1), "SpatRaster"))
  ) {
    stop("x$ud must be a list of SpatRaster objects")
  }
}

#' Check that there are UDs
#'
#' Internal function: an empty list or table of UDs (e.g. after filtering out
#' all its rows) has nothing to sum, draw or plot, and would otherwise fail
#' with an error from terra or sf that does not say why.
#'
#' @param x A list or table of UDs.
#' @returns `NULL`, invisibly, if `x` has at least one UD.
#' @keywords internal
#' @noRd
stopifnot_has_uds <- function(x) {
  if (NROW(x) == 0) {
    stop("x has no UDs")
  }
  invisible(NULL)
}

# deprecated function for backward compatibility
#' @rdname tidytracks-deprecated
#' @export
hr_ud_sum <- function(x) {
  warning(
    "hr_ud_sum is deprecated. Please use hr_tt_ud_sum instead.",
    call. = FALSE
  )
  hr_tt_ud_sum(x)
}

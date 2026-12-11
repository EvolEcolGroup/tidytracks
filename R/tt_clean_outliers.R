#' Clean a `move2` object of outliers (wraps
#' [move2utils][move2utils::move2utils-package])
#'
#' This function detects outlying locations with one of the methods of the
#' package `move2utils` (see [event_flag_outliers()] for the methods), and
#' removes them, sets their location to empty, or replaces their location by
#' interpolation. It requires the suggested package `move2utils` (install it
#' with `remotes::install_github("move2universe/move2utils")`). To flag the
#' outliers without acting on them, use [event_flag_outliers()]. Events
#' without a location (e.g. failed fixes) are flagged too (see
#' [event_flag_outliers()]), so they are removed, or their location is
#' interpolated, together with the outliers.
#'
#' @inheritParams event_flag_outliers
#' @param flag_action One of "remove", "null", or "interpolate", to either
#'   remove the outliers, keep their time stamp but set their location to
#'   NULL, or replace their location with a linearly interpolated location from
#'   the events that are not outliers.
#' @returns The `move2` object `x`, with the outliers acted on.
#' @references
#'   Kranstauber, B., Safi, K. & Scharf, A. (2026) move2utils: a utility toolkit
#'   for the move2 ecosystem. bioRxiv preprint. \doi{10.64898/2026.07.07.736908}
#'
#'   Safi, K. (2026) Self-thresholding hierarchical outlier-detection for animal
#'   movement tracks. bioRxiv preprint. \doi{10.64898/2026.07.11.737894}
#' @export
#' @examplesIf requireNamespace("move2utils", quietly = TRUE)
#' tt_clean_outliers(example_tt, method = "detour")
tt_clean_outliers <- function(
  x,
  method = c("clean_track", "speed_cap", "detour", "bridge", "probability"),
  ...,
  flag_action = c("remove", "interpolate", "null")
) {
  # flag_action comes after ..., so it must be given by its full name (an
  # abbreviation would be passed on to move2utils, which rejects it); it is
  # matched before detecting outliers so that a typo fails straight away
  flag_action <- match.arg(flag_action)
  # all other checks are done by event_flag_outliers(); valid has no NA
  # (events without a location are FALSE), as apply_flag_action() requires
  valid <- event_flag_outliers( # nolint: object_usage_linter.
    x,
    method = method,
    ...
  )
  apply_flag_action(x, valid, flag_action) # nolint: object_usage_linter.
}

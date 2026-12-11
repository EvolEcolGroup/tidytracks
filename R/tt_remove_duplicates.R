#' Remove duplicated events
#'
#' This function removes, within each track, the events that duplicate another
#' event with the same time stamp. By default, it removes the events that are
#' an exact copy or a subset of another event (an event whose values are the
#' same as those of the other event, or missing); the other criteria keep one
#' event per time stamp. See [event_flag_duplicates()] for details, and to
#' flag the duplicated events without removing them.
#'
#' @inheritParams event_flag_duplicates
#' @returns The `move2` object `x` without the duplicated events.
#' @export
#' @examples
#' # example_tt has no duplicated time stamps: add copies of its second and
#' # fourth events, and a column with a different value for each event
#' x <- example_tt[c(1:5, 2, 4), ]
#' x$n_satellites <- c(8, 7, 9, 6, 8, NA, 5)
#' # remove the copy of the second event, which is a subset of it; both
#' # records of the fourth event are kept, as they differ (with a warning)
#' tt_remove_duplicates(x)
#' # keep only the first event of each time stamp
#' tt_remove_duplicates(x, criterion = "first")
tt_remove_duplicates <- function(
  x,
  criterion = c("subsets", "first", "last", "sample"),
  additional_columns = NULL
) {
  # all the checks are done by event_flag_duplicates(); the flags have no NA,
  # so they can be used directly to subset x
  duplicate <- event_flag_duplicates(
    x,
    criterion = criterion,
    additional_columns = {{ additional_columns }}
  )
  x[!duplicate, ]
}

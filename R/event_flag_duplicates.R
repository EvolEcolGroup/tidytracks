#' Flag duplicated events
#'
#' This function flags, within each track, the events that duplicate another
#' event with the same time stamp: these are the events that
#' [tt_remove_duplicates()] removes. Note that, unlike the flags of the
#' cleaning functions (e.g. [event_flag_mcconnell()] or
#' [event_flag_thin_time()]), which are `TRUE` for the events to keep, `TRUE`
#' here marks the duplicates, i.e. the events to remove: use
#' `filter(x, !event_flag_duplicates(x))` to keep the other events. `x` does
#' not need to be ordered by time.
#'
#' Events are duplicated when they belong to the same track and have the same
#' time stamp (and the same values of `additional_columns`, if given). Events
#' with a location always take priority over events without one (see below).
#' Which of the duplicates are flagged depends on `criterion`:
#' * `"subsets"` (the default) flags the events that are an exact copy of
#'   another event (the first copy is not flagged), or a subset of another
#'   event: an event whose every value is either the same as that of the other
#'   event or missing (e.g. a record that was first transmitted with fewer
#'   columns). All the columns of the events are compared, except the track id.
#'   Events that differ in at least one value that is not missing are not
#'   flagged, so their time stamp is still duplicated, and a warning says how
#'   many such time stamps are left: look at their events (see the examples)
#'   to understand why they differ, then run the function again with one of the
#'   other criteria to choose which of the events to keep.
#' * `"first"` and `"last"` keep the first or the last of the events with the
#'   same time stamp, in the order of the rows of `x`, and flag the others.
#' * `"sample"` keeps one of the events with the same time stamp at random,
#'   and flags the others (call [set.seed()] first for reproducible results).
#'
#' An empty location counts as a missing value: an event without a location
#' is a subset of an event with a location at the same time stamp and with
#' the same values otherwise, and `"first"`, `"last"` and `"sample"` always
#' keep an event with a location, if the time stamp has one. Events without a
#' location are not flagged if their time stamp is not duplicated.
#'
#' The criteria are those of [move2::mt_unique()], and so are the results (but
#' with the opposite meaning of `TRUE`) for data without empty locations:
#' `event_flag_duplicates(x, criterion)` gives `!mt_unique(x, criterion)` for
#' `"subsets"`, `"first"` and `"last"` (for `"sample"`, the events that are
#' kept for a given seed differ). This function only compares the events whose
#' time stamp is duplicated, and is much faster: on a million events, 1% of
#' them duplicated, it takes 0.04 s instead of 11.5 s with `"subsets"`.
#' [move2::mt_unique()] also offers `criterion = "subsets_equal"`,
#' which compares numbers with a tolerance.
#'
#' @param x A `move2` object.
#' @param criterion How to choose which of the events with the same time stamp
#'   are duplicates: one of "subsets" (the default), "first", "last" or
#'   "sample" (see Details).
#' @param additional_columns <[`tidy-select`][dplyr::dplyr_tidy_select]>
#'   Columns of the events whose values must also be the same for events to
#'   be duplicated, e.g. the type of sensor, so that the records of different
#'   sensors at the same time are not duplicates. By default, `NULL`, only the
#'   track and the time stamp are used.
#' @returns A logical vector with one value per event of `x`, `TRUE` for the
#'   duplicated events, i.e. the events to remove.
#' @seealso [tt_remove_duplicates()] to remove the duplicated events;
#'   [move2::mt_has_unique_location_time_records()] to check whether a track
#'   has duplicated time stamps.
#' @export
#' @examples
#' # example_tt has no duplicated time stamps: add copies of its second and
#' # fourth events, and a column with a different value for each event
#' x <- example_tt[c(1:5, 2, 4), ]
#' x$n_satellites <- c(8, 7, 9, 6, 8, NA, 5)
#' # the copy of the second event is a subset of it (it has a missing number
#' # of satellites), and is flagged; the copy of the fourth event has a
#' # different number of satellites, and neither event is flagged (with a
#' # warning)
#' event_flag_duplicates(x)
#' # keep the first of the events with the same time stamp
#' event_flag_duplicates(x, criterion = "first")
#' # look at the events whose time stamp is duplicated, with the flags
#' x %>%
#'   dplyr::mutate(
#'     duplicate = event_flag_duplicates(., criterion = "first")
#'   ) %>%
#'   dplyr::group_by(track_id, date_time) %>%
#'   dplyr::filter(dplyr::n() > 1)
#' # keep only the events that are not duplicates
#' dplyr::filter(x, !event_flag_duplicates(x, criterion = "first"))
event_flag_duplicates <- function(
  x,
  criterion = c("subsets", "first", "last", "sample"),
  additional_columns = NULL
) {
  if (!inherits(x, "move2")) {
    stop("x must be a move2 object")
  }
  criterion <- match.arg(criterion)
  n_events <- nrow(x)
  # the columns of the events, without the geometry, as a plain data frame
  # (tidyselect needs a data frame to resolve additional_columns; the columns
  # are not copied)
  event_cols <- setdiff(names(x), attr(x, "sf_column"))
  events <- vctrs::new_data_frame(unclass(x)[event_cols], n = n_events)
  extra_cols <- names(dplyr::select(events, {{ additional_columns }}))

  # the key of each event: its track, its time stamp and the additional
  # columns; the columns are given plain names, as additional columns may
  # include the track id or the time column
  key <- c(
    list(move2::mt_track_id(x), move2::mt_time(x)),
    unclass(events)[extra_cols]
  )
  names(key) <- paste0("key_", seq_along(key))
  key <- vctrs::new_data_frame(key, n = n_events)

  # the events whose key is shared with another event; the key is hashed
  # (vctrs), so that this is fast on millions of events, and only these events
  # are compared below
  duplicate <- rep(FALSE, n_events)
  shared <- which(vctrs::vec_duplicate_detect(key))
  if (length(shared) == 0) {
    return(duplicate)
  }
  # the groups of events with the same key, and whether they have a location
  group <- vctrs::vec_group_id(vctrs::vec_slice(key, shared))
  geometry <- sf::st_geometry(x)[shared]
  located <- !sf::st_is_empty(geometry)

  if (criterion == "subsets") {
    # the columns compared: all the columns of the events except the track
    # id (which is the same within a group), as in move2::mt_unique()
    compared <- setdiff(event_cols, move2::mt_track_id_column(x))
    duplicate[shared] <- duplicates_subsets(
      values = lapply(unclass(events)[compared], vctrs::vec_slice, i = shared),
      geometry = geometry,
      located = located,
      group = group
    )
  } else {
    duplicate[shared] <- duplicates_choose_one(
      events = shared,
      located = located,
      group = group,
      criterion = criterion
    )
  }
  duplicate
}

#' Flag all but one event of each group of duplicated events
#'
#' The kept event is the first, the last or a random one, among the events
#' with a location if the group has any.
#'
#' @param events The row numbers of the events, used to order them.
#' @param located A logical vector, `TRUE` for the events with a location.
#' @param group An integer vector, the group of each event.
#' @param criterion One of "first", "last" or "sample".
#' @returns A logical vector, `TRUE` for the events that are not kept.
#' @keywords internal
#' @noRd
duplicates_choose_one <- function(events, located, group, criterion) {
  # within each group, the events with a location come first, and then the
  # order of the rows decides (reversed for "last", random for "sample")
  tie_break <- switch(
    criterion,
    first = events,
    last = -events,
    sample = stats::runif(length(events))
  )
  by_group <- order(group, !located, tie_break)
  # the first event of each group in this order is kept
  kept <- by_group[!duplicated(group[by_group])]
  duplicate <- rep(TRUE, length(events))
  duplicate[kept] <- FALSE
  duplicate
}

#' Flag the events that are copies or subsets of another event of their group
#'
#' An event is a subset of another if each of its values is the same as that
#' of the other event, or is missing; an empty location counts as missing.
#' Exact copies are flagged first (keeping the first copy), so that no two
#' remaining events are subsets of each other.
#'
#' @param values A list of the columns of the events to compare (without the
#'   geometry and the track id).
#' @param geometry The `sfc` of the locations of the events.
#' @param located A logical vector, `TRUE` for the events with a location.
#' @param group An integer vector, the group of each event.
#' @returns A logical vector, `TRUE` for the copies and the subsets.
#' @keywords internal
#' @noRd
duplicates_subsets <- function(values, geometry, located, group) {
  n_events <- length(group)
  # the locations are compared as well-known binary (raw vectors, which vctrs
  # can compare and hash); an empty location is NULL, i.e. missing
  wkb <- unclass(sf::st_as_binary(geometry))
  wkb[!located] <- list(NULL)
  attributes(wkb) <- NULL
  values <- c(values, list(wkb))
  names(values) <- paste0("value_", seq_along(values))

  # exact copies: all the values (and the group) are the same; the first copy
  # is kept. Values are compared exactly (move2::mt_unique() uses
  # duplicated.data.frame(), which compares numbers to 15 significant digits)
  with_group <- vctrs::new_data_frame(
    c(list(group = group), values),
    n = n_events
  )
  duplicate <- vctrs::vec_duplicate_id(with_group) != seq_len(n_events)

  # all the ordered pairs (a, b) of distinct events that are left in each
  # group: the events are sorted by group, and each event a is paired with
  # every event of its group
  left <- which(!duplicate)
  left <- left[order(group[left])]
  runs <- rle(group[left])
  # the size of the group of each event, and the position in `left` where
  # its group starts
  size <- rep(runs$lengths, runs$lengths)
  start <- rep(cumsum(runs$lengths) - runs$lengths, runs$lengths)
  a <- rep(left, size)
  b <- left[rep(start, size) + sequence(size)]
  not_self <- a != b
  a <- a[not_self]
  b <- b[not_self]

  # b is a subset of a if each value of b is the same as that of a, or is
  # missing; the pairs are checked one column at a time, and those that fail
  # are dropped, so that later columns compare fewer pairs
  for (value in values) {
    value_a <- vctrs::vec_slice(value, a)
    value_b <- vctrs::vec_slice(value, b)
    is_subset <- vctrs::vec_equal(value_a, value_b, na_equal = TRUE) |
      vctrs::vec_detect_missing(value_b)
    a <- a[is_subset]
    b <- b[is_subset]
  }
  duplicate[b] <- TRUE

  # events that differ from each other are all kept: their time stamp is
  # still duplicated
  n_left <- sum(tabulate(group[!duplicate]) > 1)
  if (n_left > 0) {
    rlang::warn(
      paste0(
        n_left,
        " time stamp(s) still have more than one event, as their events ",
        "differ (and none is a subset of another). Look at these events, and ",
        "run the function again with another `criterion` (e.g. \"first\") ",
        "to choose which one to keep."
      ),
      class = "tidytracks_warning_duplicates_remaining"
    )
  }
  duplicate
}

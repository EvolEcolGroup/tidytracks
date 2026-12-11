#' Read tracking data into a `move2` object
#'
#' @description Reads event data from a CSV file or a data frame, and converts
#' it into a `move2` object (a tibble of tracks). The data need at least:
#'
#' - a column with the track id, which groups the events into tracks;
#' - two columns with the x and y coordinates (e.g. longitude and latitude);
#' - a date-time column, or separate date and time columns.
#'
#' These columns can't have missing values (`NA`).
#'
#' Other columns are kept. Those whose values are the same for every event in
#' a track (e.g. bird id, sex or colony) are moved to the metadata table
#' (see `convert_meta`); the others stay in the events table.
#'
#' @details Common date-time formats are recognised automatically. See
#'   [datetime_formats] for the formats recognised, time zones, how to give
#'   the format yourself, and what to do if the date-times can't be read.
#'
#'   If your data don't fit the assumptions above, you may need to prepare
#'   them first, or create the `move2` object yourself with
#'   `move2::mt_as_move2()`. The article "Reading and cleaning data" on the
#'   package website has worked examples.
#'
#' @param events The event data: a path to a CSV file (read with
#'   [utils::read.csv()]), or a data frame.
#' @param col_track_id The name of the column with the track ids.
#' @param col_coords A vector of the names of the x and y coordinate columns,
#'   e.g. `c("lon", "lat")`.
#' @param col_date_time The name of the date-time column, or a vector of the
#'   names of separate date and time columns, e.g. `c("date", "time")`.
#' @param format_date_time Optional. The format of the date-times, written
#'   with the codes of [strptime()], e.g. `"%d/%m/%Y %H:%M:%S"`. For separate
#'   date and time columns, write the format for both, separated by a space. If
#'   `NULL` (the default), the format is detected automatically. Dates such as
#'   `03/04/2024` are read as day/month/year, so give the format if yours are
#'   month/day/year. See [datetime_formats].
#' @param crs The coordinate reference system of the coordinates, as an EPSG
#'   code or a proj4 string. Defaults to `4326` (WGS 84 longitude and
#'   latitude).
#' @param time_zone The time zone of the date-times, as one of
#'   [OlsonNames()]. Defaults to `"UTC"`. When the format is detected
#'   automatically, values with their own time zone marker (e.g. `Z` or
#'   `+02:00`) are read in that time zone instead. See [datetime_formats].
#' @param convert_meta If `TRUE` (the default), columns whose values are the
#'   same for every event in a track are moved to the metadata table.
#' @param meta Optional metadata, with one row per track: a path to a CSV
#'   file, or a data frame. It needs a column named as `col_track_id`, which
#'   should have all the track ids of the events: tracks missing from it get
#'   `NA` in its columns, with a warning, and rows for other tracks are
#'   dropped. If a column is in both the events and the metadata, and the
#'   values are the same, only one copy is kept. If the values differ, both
#'   are kept, with `.meta` added to the name of the metadata column, and a
#'   warning.
#' @return A `move2` object with the events and their metadata.
#' @seealso [datetime_formats] for how date-times are read.
#' @examples
#' small_example_csv <- system.file("extdata", "small_example.csv",
#'   package = "tidytracks"
#' )
#' small_example_read <- tt_read_data(small_example_csv,
#'   col_track_id = "track_id",
#'   col_coords = c("lon", "lat"),
#'   col_date_time = "date_time"
#' )
#' small_example_read
#' @export

tt_read_data <- function(
  events,
  col_track_id,
  col_coords,
  col_date_time,
  format_date_time = NULL,
  crs = 4326,
  time_zone = "UTC",
  convert_meta = TRUE,
  meta = NULL
) {
  # if events is a character string (i.e. a file path), read it as a data frame
  if (inherits(events, "character")) {
    events <- utils::read.csv(events, stringsAsFactors = FALSE)
  }

  # Ensure events is a data frame
  if (!inherits(events, "data.frame")) {
    stop("events must be a data frame or a path to a csv file.")
  }

  # Check if the required columns are present
  if (!col_track_id %in% names(events)) {
    stop(paste("Column", col_track_id, "not found in the events data."))
  } else {
    # keep the original ids, to match them with those in the metadata
    track_ids <- events[[col_track_id]]
    # Ensure col_track_id is a factor, without levels that have no events
    # (e.g. if events is a subset of a larger data frame), which are not tracks
    events[[col_track_id]] <- droplevels(as.factor(track_ids))
  }
  if (!all(col_coords %in% names(events))) {
    stop(paste(
      "Columns",
      paste(col_coords, collapse = ", "),
      "not found in the events data."
    ))
  }
  # check that the col_date_time exists
  if (length(col_date_time) == 1 && !col_date_time %in% names(events)) {
    stop(paste("Column", col_date_time, "not found in the events data."))
  } else if (
    length(col_date_time) == 2 &&
      (!col_date_time[1] %in% names(events) ||
         !col_date_time[2] %in% names(events))
  ) {
    stop(paste(
      "Columns",
      paste(col_date_time, collapse = ", "),
      "not found in the events data."
    ))
  }

  # check that col_date_time is either a single character or a vector of two
  # characters
  if (
    !is.character(col_date_time) ||
      length(col_date_time) < 1 ||
      length(col_date_time) > 2
  ) {
    stop("col_date_time must be a character vector of length 1 or 2.")
  }

  # check that time_zone is a known time zone: R reads date-times in an
  # unknown time zone (e.g. a misspelt one) as if they were in UTC, without a
  # warning ("" is the current time zone of the R session)
  if (
    !is.character(time_zone) ||
      length(time_zone) != 1 ||
      !time_zone %in% c("", "UTC", "GMT", OlsonNames())
  ) {
    stop(
      "time_zone '",
      paste(time_zone, collapse = "', '"),
      "' is not a known time zone: see OlsonNames() for their names (e.g. ",
      "\"UTC\" or \"Europe/London\").",
      call. = FALSE
    )
  }

  # check that format_date_time, if given, is a single format that gives a
  # full date
  check_format_date_time(format_date_time)

  # make sure there are no pre-existing NAs in any of the required columns
  # i.e. col_track_id, col_coords, col_date_time
  required_cols <- c(col_track_id, col_coords, col_date_time)
  for (col in required_cols) {
    if (any(is.na(events[[col]]))) {
      stop(paste(
        "Column",
        col,
        paste0(
          "contains missing values (NAs). Please remove or impute these ",
          "before proceeding."
        )
      ))
    }
  }

  # combine date/time columns if necessary before converting to POSIXct
  if (length(col_date_time) == 1) {
    # already a single date_time column
    date_time_raw <- events[[col_date_time]]
    # Store original name(s) for error messages.
    col_date_time_original <- col_date_time
  } else {
    # the combined column is called date_time: give an error rather than
    # replace another column of that name
    if ("date_time" %in% setdiff(names(events), col_date_time)) {
      stop(
        "The events already have a column 'date_time', which would be ",
        "replaced by the date-times combined from '",
        paste(col_date_time, collapse = "' and '"),
        "': rename it first.",
        call. = FALSE
      )
    }
    # combine separate date + time columns into one string, separated by a space
    date_time_raw <- paste(
      events[[col_date_time[1]]],
      events[[col_date_time[2]]]
    )

    # remove the old date/time columns
    events <- events %>%
      dplyr::select(-dplyr::all_of(col_date_time))

    # update col_date_time to the new column name
    # Store original name(s) for error messages.
    col_date_time_original <- col_date_time
    # Name the combined date-time field.
    col_date_time <- "date_time"
  }

  # read the date-times: text (with the given format, or detecting it),
  # factors, date-times or dates, with an error for values that cannot be
  # read
  events[[col_date_time]] <- parse_date_time_column(
    date_time_raw,
    format_date_time,
    time_zone,
    col_date_time_original
  )

  # Create a move2 object
  move2_obj <- move2::mt_as_move2(
    sf::st_as_sf(events, coords = col_coords, crs = crs),
    time_column = col_date_time,
    track_id_column = col_track_id
  )

  # Convert track-specific attributes to meta data if requested
  if (convert_meta) {
    # Identify columns that may contain track-specific information.
    candidate_cols <- setdiff(
      names(events),
      c(col_track_id, col_coords, col_date_time)
    )
    to_move_cols <- c()
    if (length(candidate_cols) > 0) {
      # Check if these columns are unique within each track
      for (col in candidate_cols) {
        # Check if the column is unique within each level of the track id column
        is_unique <- all(tapply(
          events[[col]],
          events[[col_track_id]],
          function(x) length(unique(x)) == 1
        ))
        if (is_unique) {
          # if unique within each track, add to list to move to meta
          to_move_cols <- c(to_move_cols, col)
        }
      }
      if (length(to_move_cols) > 0) {
        move2_obj <- move2::mt_as_track_attribute(
          move2_obj,
          dplyr::any_of(to_move_cols)
        )
      }
    }
  }

  # If meta is provided, read and merge meta data
  if (!is.null(meta)) {
    # if meta is a character string (i.e. filepath), read it as a data frame
    if (inherits(meta, "character")) {
      meta <- utils::read.csv(meta, stringsAsFactors = FALSE)
    } # if it was already a dataframe, keep it as a dataframe

    # Ensure meta is a data frame
    if (!inherits(meta, "data.frame")) {
      stop("meta must be either NULL, a data frame or a path to a csv file.")
    }

    # check meta has the track ID field
    if (!col_track_id %in% names(meta)) {
      stop(paste("Column", col_track_id, "not found in the meta data."))
    }

    # warn about tracks of the events that are not in the metadata, which
    # would get NA in its columns (ids matched by value, as below)
    missing_ids <- unique(track_ids[!track_ids %in% meta[[col_track_id]]])
    if (length(missing_ids) > 0) {
      warning(
        length(missing_ids),
        " track(s) in the events are not in the metadata, and will have NA ",
        "in its columns: ",
        paste(utils::head(missing_ids, 5), collapse = ", "),
        if (length(missing_ids) > 5) ", ...",
        ".",
        call. = FALSE
      )
    }

    # join new meta to old meta
    old_meta <- show_meta(move2_obj)
    # the track ids are a factor in the events; convert the ids in the
    # metadata to the same factor, as their types often differ (e.g. integer
    # ids read from a csv file) and they cannot be joined otherwise. The ids
    # are matched by value with the original ids of the events, rather than as
    # strings, as as.character() can write the same number differently (e.g.
    # "1e+05" for 100000 as a double, but "100000" as an integer)
    meta[[col_track_id]] <- events[[col_track_id]][
      match(meta[[col_track_id]], track_ids)
    ]
    updated_meta <- dplyr::left_join(
      old_meta,
      meta,
      by = col_track_id,
      suffix = c("", ".meta")
    )
    # Remove duplicate `.meta` columns that match their base columns.
    for (col in names(updated_meta)) {
      if (grepl("\\.meta$", col)) {
        base_col <- sub("\\.meta$", "", col)
        if (base_col %in% names(updated_meta)) {
          # compare the two columns (including NA patterns), after casting
          # them to a common type, as the same values can be stored with
          # different types (e.g. integer and double, or character and
          # factor); columns with incompatible types (e.g. character and
          # numeric) conflict
          same_values <- same_column_values( # nolint: object_usage_linter.
            updated_meta[[base_col]],
            updated_meta[[col]]
          )
          if (same_values) {
            # if identical, remove the .meta column
            updated_meta[[col]] <- NULL
          } else {
            # throw a warning that there will be a .meta column as the values
            # are conflicting between the two versions of the variable
            warning(paste0(
              "Conflicting values found for variable '",
              base_col,
              "' between events and metadata. ",
              "Keeping both versions with '.meta' suffix for metadata."
            ))
          }
        }
      }
    }
    # update the move2 object with the new meta data, which checks that the
    # metadata has a single row per track; a column of the metadata that is
    # also in the events (e.g. one that varies within tracks, or any column
    # if convert_meta is FALSE) is removed from the events if it has the same
    # values, or else renamed in the metadata with a '.meta' suffix, with a
    # warning, as the only column in both tables should be the track id
    show_meta(move2_obj) <- updated_meta
  }

  return(move2_obj)
}

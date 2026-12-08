#' Read data from a CSV file into a `move2` object
#'
#' @description This function reads a CSV file containing event data
#' (and possibly metadata)
#' and converts it into a `move2` object. The CSV file should contain contain at
#' least the following columns:
#'
#' - one column which is the `track_id` (i.e. the variable that groups
#' events into a track)
#' - two columns representing the x and y coordinates (e.g. longitude
#' and latitude)
#' - a date-time column (or separate date and time columns)
#'
#' Additional columns of data will be stored in the events table if they have
#' information that is specific to each event (i.e. the values are not unique
#' within a given track), or they will be moved to the meta data table if they
#' are track specific (e.g. bird_id, sex of the individual, colony coordinates,
#' breeding status, etc.).
#'
#' @details This function makes a number of assumptions about the data. If your
#'   data does not meet these assumptions, you may need to preprocess it before
#'   using this function, or create a `move2` object manually using the
#'   `move2::mt_as_move2()` function. See the article "Reading and cleaning
#'   data" on the package website for more details, including how to read
#'   date-times in different formats.
#'
#' @param events A path to a CSV file containing the event data, OR a dataframe
#'   in R containing the event data.
#' @param col_track_id The name of the column in the CSV file that contains the
#'   track id.
#' @param col_coords A vector of the x and y coordinate column names in the CSV
#'   file.
#' @param col_date_time The name of the column in the CSV file that contains the
#'   date-time information (or a vector of two elements, the names of separate
#'   date and time columns, which are combined into a column `date_time`; the
#'   events must not have another column of that name). Times are in
#'   `time_zone` (UTC by default), unless
#'   they give their own offset from UTC (see `format_date_time`). The column
#'   can have text, factors, date-times (`POSIXct` or `POSIXlt`, which keep
#'   their instants) or dates (`Date`, read as midnight in `time_zone`), but
#'   not numbers, which could be seconds since 1970 or days (e.g. the serial
#'   dates of Excel): convert them to date-times first.
#' @param format_date_time optional, a string containing the format of the
#'   date-time field(s): either the single date-time column, or the date and
#'   time columns separated by a space, for `as.POSIXct()` to parse the
#'   date-time. If `NULL` (default), a set of common formats will be tried:
#'   ISO 8601 date-times with a `T` between the date and the time
#'   (`%Y-%m-%dT%H:%M:%OS`, `%Y-%m-%dT%H:%M`, also with a lower-case `t`, or
#'   in the basic format without separators, e.g. `20240115T134530Z`), or a
#'   date in ISO format (`%Y-%m-%d`, `%Y/%m/%d`), DMY format (`%d/%m/%Y`,
#'   `%d-%m-%Y`, `%d.%m.%Y`, `%d/%m/%y`, `%d-%m-%y`, `%d.%m.%y`), or MDY
#'   format (`%m/%d/%Y`, `%m-%d-%Y`, `%m/%d/%y`,
#'   `%m-%d-%y`), followed by a space and a time in `%H:%M:%OS` or `%H:%M`
#'   (or in the 12-hour clock, followed by `AM` or `PM`, e.g. `1:45:30 PM`);
#'   the fractions of a second can follow a dot or a comma (`13:45:30,5`).
#'   A date alone among date-times is read as midnight (R >= 4.3.0 writes
#'   midnight as a date alone, e.g. with `write.csv()`), but a column of
#'   dates alone needs a format (e.g. `"%Y-%m-%d"`).
#'   Any of these can end with `Z` (or `z`), `UTC` or `GMT` for UTC, or with
#'   an offset
#'   from UTC (`+02:00`, `+0200` or `+02`, as in ISO 8601): such date-times
#'   are read as the instants that they give (e.g.
#'   `"2024-01-15T13:45:30+02:00"` is 11:45:30 UTC), whatever `time_zone`.
#'   Anything else after the time, such as a time zone name (e.g. `CEST`,
#'   which can be ambiguous), gives an error: remove it, and give the time
#'   zone with `time_zone`.
#'   DMY formats are tried before MDY formats, so a date that is ambiguous
#'   between the two (e.g. `"03/04/2024"`, where both day and month are valid
#'   as either) will be silently parsed as DMY (3 April 2024), not MDY (4
#'   March 2024). If your dates are in MDY format and could be
#'   ambiguous, specify `format_date_time` explicitly rather than relying on
#'   auto-detection. For help with specifying date-time formats, see
#'   `?strptime`. A format given with `format_date_time` must describe the
#'   whole date-time, as `as.POSIXct()` ignores anything after it (e.g.
#'   `"%Y-%m-%d %H:%M"` would drop the seconds of `"2024-01-15 13:45:30"`).
#'   It must give the year, the month and the day (or the year and the day
#'   of the year, as in `"%Y-%j"`, or the year, the week from Sunday and the
#'   day of the week, as in `"%Y %U %u"`): R would take those missing from
#'   the current date (e.g. with `"%H:%M:%S"`). It cannot use `%W` (the week
#'   from Monday), with which R reads Sundays a week early, nor `%s`
#'   (seconds since 1970), which can be misread in time zones other than
#'   UTC. R reads `%D` and `%x` as `%y/%m/%d`, not as `%m/%d/%y`: write
#'   `%m/%d/%y` for American dates.
#'   `%z` reads offsets from UTC without a colon (`+0200`), and a `Z` in the
#'   format (e.g. `"%Y-%m-%dT%H:%M:%SZ"`) is only text, so the date-times are
#'   read in `time_zone`: leave `format_date_time` as `NULL` to read the `Z`
#'   as UTC.
#' @param crs a proj4 string or EPSG code defining the coordinate reference
#'   system of the data. Defaults to `4326` (WGS 84).
#' @param time_zone a character string with the time zone of the date-times
#'   (one of [OlsonNames()]), used to read those that do not give their own
#'   offset from UTC, and to show them all. Defaults to `"UTC"`. Local times
#'   that do not exist in `time_zone`, as the clocks skip them when they go
#'   forward, give a warning (`time_zone` is probably wrong), and are read with
#'   the offset from UTC in use before the clocks went forward. Local times
#'   that happen twice, as the clocks go back, give a warning, and are read as
#'   the first of the two (with the offset from UTC in use before the clocks
#'   went back).
#' @param convert_meta a boolean on whether to attempt to transfer information
#'   in the events table that is track specific (e.g. bird id or colony
#'   coordinates) to the meta data table. Defaults to `TRUE`.
#' @param meta A path to a csv file containing the meta data, OR a dataframe in
#'   R containing the metadata. If provided, this will be used to populate the
#'   meta data table. It needs to have a column with the track ids which
#'   includes all the track ids in the events table (additional track ids will
#'   be discarded). If a column exists in both the events table and the metadata
#'   table, the values will be compared: when identical, the duplicate is
#'   removed; when values conflict, both versions are retained with a '.meta'
#'   suffix added to the metadata version.
#' @return A `move2` object containing the event data.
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

  # check that format_date_time, if given, is a single format: as.POSIXct()
  # reads any value with the empty format "" as the current date, and gives
  # unclear errors for the others
  is_one_format <- is.character(format_date_time) &&
    length(format_date_time) == 1 &&
    !is.na(format_date_time) &&
    nzchar(format_date_time)
  if (!is.null(format_date_time) && !is_one_format) {
    stop(
      "format_date_time must be NULL (to detect the format) or a single ",
      "format, e.g. \"%Y-%m-%d %H:%M:%S\" (see ?strptime).",
      call. = FALSE
    )
  }
  # and that it gives the year, the month and the day, which strptime() would
  # otherwise take from the current date (e.g. "%H:%M:%S" gives today's date,
  # and "%d/%m %H:%M" the current year): directly, through a conversion that
  # gives them all (%F, %D, %x, %c), as a year and the day of the year (%j),
  # or as a year, a week from Sunday (%U) and a day of the week (%u, %w, %a,
  # %A)
  if (!is.null(format_date_time)) {
    # without the literal "%" ("%%")
    conversions <- gsub("%%", "", format_date_time, fixed = TRUE)
    # %s (seconds since 1970) is for output only (see ?strptime): in time
    # zones other than UTC, fix_local_times() can take the instants for clock
    # times (moving them by the offset from UTC, with false warnings), and R
    # can read one of two repeated local times as the other, depending on
    # the value read before (in "UTC", rather than "Etc/UTC", R also reads
    # them in the time zone of the computer)
    if (grepl("%s", conversions, fixed = TRUE)) {
      stop(
        "format_date_time '",
        format_date_time,
        "' has %s (seconds since 1970), which can be misread in time ",
        "zones other than UTC: ",
        "convert them to date-times first, e.g. with ",
        "as.POSIXct(as.numeric(x), origin = \"1970-01-01\", tz = \"UTC\").",
        call. = FALSE
      )
    }
    # %W (the week of the year, from Monday): R reads Sundays a week early
    # (e.g. "2019 11 7" with "%Y %W %u" is 2019-03-17, not 2019-03-24), and
    # with %m or %d, wrong by up to a month. Reading such dates with %U
    # instead would be wrong too, as the weeks are numbered differently, and
    # so would converting them with as.Date(), strptime() or lubridate
    if (grepl("%O?W", conversions, perl = TRUE)) {
      stop(
        "format_date_time '",
        format_date_time,
        "' has %W (the week of the year, from Monday), with which R reads ",
        "Sundays a week early: convert the dates to the year, the month and ",
        "the day first, without %W (R's own conversions with %W have the same ",
        "problem).",
        call. = FALSE
      )
    }
    has_date <- grepl("%[EO]?[FDxc]", conversions, perl = TRUE)
    has_year <- grepl("%[EO]?[Yy]", conversions, perl = TRUE)
    has_month_day <- grepl("%[EO]?[mbBh]", conversions, perl = TRUE) &&
      grepl("%[EO]?[de]", conversions, perl = TRUE)
    has_day_of_year <- grepl("%j", conversions, fixed = TRUE)
    has_week_day <- grepl("%O?U", conversions, perl = TRUE) &&
      grepl("%(O?w|[uaA])", conversions, perl = TRUE)
    has_year_day <- has_month_day || has_day_of_year || has_week_day
    if (!(has_date || (has_year && has_year_day))) {
      stop(
        "format_date_time '",
        format_date_time,
        "' must give the year, the month and the day (e.g. \"%d/%m/%Y ",
        "%H:%M\"): R takes those missing from the current date.",
        call. = FALSE
      )
    }
  }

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

  # Attempt to parse date-time with as.POSIXct, wrapped in tryCatch.
  # block to provide informative error messages
  if (is.factor(date_time_raw)) {
    date_time_raw <- as.character(date_time_raw)
  }
  # numbers are not read as date-times: they could be seconds (or
  # milliseconds) since 1970, or days (e.g. the serial dates of Excel), and
  # as.POSIXct() would read them as seconds since 1970 (in R >= 4.3.0) or give
  # an error (in older versions)
  if (is.numeric(date_time_raw)) {
    stop(
      "Column '",
      col_date_time_original,
      "' has numbers rather than date-times, which could be seconds since ",
      "1970 or days (e.g. Excel dates).\nConvert them to date-times first, ",
      "e.g. with as.POSIXct(x, origin = \"1970-01-01\", tz = \"UTC\") for ",
      "seconds since 1970, or as.POSIXct(x * 86400, origin = ",
      "\"1899-12-30\", tz = \"UTC\") for Excel dates.",
      call. = FALSE
    )
  }
  events[[col_date_time]] <- tryCatch(
    {
      if (!is.null(format_date_time) && is.character(date_time_raw)) {
        # use the provided format (for text: date-times and dates are read
        # below)
        # NB. if the provided format is wrong, you'll silently get NAs here
        date_time <- read_date_time(date_time_raw, format_date_time, time_zone)
        # unless the format reads offsets from UTC, check for local times
        # that do not exist, or happen twice, in time_zone
        if (!grepl("%z", format_date_time, fixed = TRUE)) {
          date_time <- fix_local_times(
            date_time,
            date_time_raw,
            format_date_time,
            time_zone
          )
        }
        date_time
      } else if (is.character(date_time_raw)) {
        # try a set of common formats, reading the UTC designators and
        # offsets at the end of the date-times
        parse_date_time_auto(date_time_raw, time_zone)
      } else if (inherits(date_time_raw, "POSIXt")) {
        # already date-times: keep their instants, and show them in
        # time_zone (as.POSIXct(tz = time_zone) would read the clock times of
        # POSIXlt date-times in time_zone, moving them)
        date_time <- as.POSIXct(date_time_raw)
        attr(date_time, "tzone") <- time_zone
        date_time
      } else if (inherits(date_time_raw, "Date")) {
        # dates: midnight in time_zone, as for text read with the format
        # "%Y-%m-%d" (as.POSIXct() would give midnight UTC, and no time zone
        # in R < 4.3.0), with a warning for a midnight that the clocks skip
        # or repeat
        dates <- format(date_time_raw, "%Y-%m-%d")
        date_time <- read_date_time(dates, "%Y-%m-%d", time_zone)
        fix_local_times(date_time, dates, "%Y-%m-%d", time_zone)
      } else {
        stop(
          "its values are of class '",
          class(date_time_raw)[1],
          "', not text, dates or date-times"
        )
      }
    },
    error = function(e) {
      stop(
        "Failed to parse date-time field(s) '",
        paste(col_date_time_original, collapse = "', '"),
        # say why (e.g. which values match no format)
        "': ",
        conditionMessage(e),
        ".\nPlease check that the format is consistent and uses a ",
        "standard format (e.g. YYYY-mm-dd hh:mm:ss).\n",
        "You can specify a format with the format_date_time parameter.",
        call. = FALSE
      )
    }
  )

  # Check parsed date-time values for NAs, which indicate parsing failures.
  # Get the first two failing original character strings for the error message.
  idx_na <- which(is.na(events[[col_date_time]]))
  if (length(idx_na) > 0) {
    examples <- date_time_raw[utils::head(idx_na, 2)]
    # Adjust error message based on whether format_date_time was supplied or not
    if (!is.null(format_date_time)) {
      stop(
        "Some date-time values could not be parsed using ",
        "the provided format_date_time '",
        format_date_time,
        "'.\n",
        "Examples of unparsed date-time values: '",
        paste(examples, collapse = "', '"),
        "'.\nPlease check that the format_date_time parameter is correct ",
        "and the data are consistently formatted.",
        call. = FALSE
      )
    } else {
      stop(
        "Some date-time values could not be parsed using auto-detected ",
        "format.\n",
        "Examples of unparsed date-time values: '",
        paste(examples, collapse = "', '"),
        "'.\nPlease check that the date-time columns are consistently ",
        "formatted, or specify format_date_time.",
        call. = FALSE
      )
    }
  }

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

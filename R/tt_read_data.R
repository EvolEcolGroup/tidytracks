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

# Date-time formats tried by tt_read_data() when no format is given, in order,
# each with a regular expression that the whole value has to match (`regex`,
# made of the pattern of the date, `date_regex`, and of the time), as
# strptime() ignores any characters after its format (e.g. it would read
# "13:45:30" with "%H:%M", dropping the seconds, or "13:45:30 CEST" with
# "%H:%M:%OS", dropping the time zone). The values are matched without their
# UTC designator or offset (e.g. "Z" or "+02:00"), which
# split_date_time_zone() splits off first, and ISO 8601 date-times are
# matched with a space instead of the "T" (see normalise_iso_8601()). The
# pattern of the date fixes the number of digits of the year, as strptime()
# also accepts 2-digit years for "%Y" (e.g. "15/01/24" would be read as 24
# January of year 15 with "%Y/%m/%d"). NB. "%OS" accounts for fractional
# seconds but doesn't require them.

tt_date_time_formats <- data.frame(
  format = c(
    # --- ISO Formats (Unambiguous) ---
    "%Y-%m-%d %H:%M:%OS", # 2024-01-15 13:45:30.123 (or 2024-01-15T13:45:30.123)
    "%Y/%m/%d %H:%M:%OS", # 2024/01/15 13:45:30.123
    "%Y-%m-%d %H:%M", # 2024-01-15 13:45
    "%Y/%m/%d %H:%M", # 2024/01/15 13:45

    # --- 4-Digit Year: DMY (International) ---
    "%d/%m/%Y %H:%M:%OS", # 15/01/2024 13:45:30.123
    "%d-%m-%Y %H:%M:%OS", # 15-01-2024 13:45:30.123
    "%d/%m/%Y %H:%M", # 15/01/2024 13:45
    "%d-%m-%Y %H:%M", # 15-01-2024 13:45
    "%d.%m.%Y %H:%M:%OS", # 15.01.2024 13:45:30.123
    "%d.%m.%Y %H:%M", # 15.01.2024 13:45

    # --- 4-Digit Year: MDY (American) ---
    "%m/%d/%Y %H:%M:%OS", # 01/15/2024 13:45:30.123
    "%m-%d-%Y %H:%M:%OS", # 01-15-2024 13:45:30.123
    "%m/%d/%Y %H:%M", # 01/15/2024 13:45
    "%m-%d-%Y %H:%M", # 01-15-2024 13:45

    # --- 2-Digit Year: DMY (International) ---
    "%d/%m/%y %H:%M:%OS", # 15/01/24 13:45:30.123
    "%d-%m-%y %H:%M:%OS", # 15-01-24 13:45:30.123
    "%d/%m/%y %H:%M", # 15/01/24 13:45
    "%d-%m-%y %H:%M", # 15-01-24 13:45
    "%d.%m.%y %H:%M:%OS", # 15.01.24 13:45:30.123
    "%d.%m.%y %H:%M", # 15.01.24 13:45

    # --- 2-Digit Year: MDY (American) ---
    "%m/%d/%y %H:%M:%OS", # 01/15/24 13:45:30.123
    "%m-%d-%y %H:%M:%OS", # 01-15-24 13:45:30.123
    "%m/%d/%y %H:%M", # 01/15/24 13:45
    "%m-%d-%y %H:%M" # 01-15-24 13:45
  ),
  date_regex = paste0(
    c(
      # ISO
      "^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}",
      "^[0-9]{4}/[0-9]{1,2}/[0-9]{1,2}",
      "^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}",
      "^[0-9]{4}/[0-9]{1,2}/[0-9]{1,2}",
      # 4-Digit DMY
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}",
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}",
      "^[0-9]{1,2}[.][0-9]{1,2}[.][0-9]{4}",
      "^[0-9]{1,2}[.][0-9]{1,2}[.][0-9]{4}",
      # 4-Digit MDY
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}",
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}",
      # 2-Digit DMY
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{2}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{2}",
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{2}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{2}",
      "^[0-9]{1,2}[.][0-9]{1,2}[.][0-9]{2}",
      "^[0-9]{1,2}[.][0-9]{1,2}[.][0-9]{2}",
      # 2-Digit MDY
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{2}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{2}",
      "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{2}",
      "^[0-9]{1,2}-[0-9]{1,2}-[0-9]{2}"
    ),
    "[[:space:]]"
  )
)
# the pattern of the whole value: the date, spaces, then the hours and
# minutes, and the seconds (with or without a fraction) for the formats with
# "%OS", or nothing more for those without seconds
tt_date_time_formats$regex <- paste0(
  tt_date_time_formats$date_regex,
  "[[:space:]]*[0-9]{1,2}:[0-9]{1,2}",
  ifelse(
    endsWith(tt_date_time_formats$format, "%OS"),
    ":[0-9]{1,2}([.][0-9]+)?$",
    "$"
  )
)

#' Guess the format of date-time strings
#'
#' Returns the first of the common formats in `tt_date_time_formats` whose
#' pattern matches all the (non-missing) values in `x` as a whole, and which
#' parses all of them. As strptime() ignores trailing characters, the pattern
#' makes sure that nothing is left out: e.g. a format without seconds is not
#' used if any of the values has seconds (it would drop them), and values
#' with a time zone name (e.g. `"CEST"`) match no format. The date-times are
#' read in UTC to check the format, and returned, so that they are not read
#' twice.
#'
#' @param x A character vector of date-times, without leading or trailing
#'   whitespace.
#' @returns A list with `format`, the format, and `seconds`, the date-times
#'   read with it in UTC, in seconds since 1970 (`NA` where `x` is `NA`); or
#'   `NULL` if no format matches.
#' @keywords internal
#' @noRd
guess_date_time_format <- function(x) {
  not_na <- !is.na(x)
  for (i in seq_len(nrow(tt_date_time_formats))) {
    format <- tt_date_time_formats$format[i]
    if (all(grepl(tt_date_time_formats$regex[i], x[not_na], perl = TRUE))) {
      # read the date-times in UTC, which has no gaps: they are all read if the
      # format is right (e.g. not a day 15 read as a month)
      seconds <- as.numeric(read_date_time(x, format, "UTC"))
      if (!anyNA(seconds[not_na])) {
        return(list(format = format, seconds = seconds))
      }
    }
  }
  NULL
}

# time zones with no offset from UTC, which read_date_time() reads as
# "Etc/UTC", and in which no local time is skipped
utc_time_zones <- c("UTC", "GMT", "Etc/UTC", "Etc/GMT")

#' Read date-times with a format, in a time zone
#'
#' Reads date-times with as.POSIXct(), but in `"Etc/UTC"` rather than in
#' `"UTC"` or `"GMT"`, which gives the same instants several times faster (in
#' R 4.5.2, 0.4 rather than 2.1 seconds for a million date-times), and gives
#' them the time zone asked for.
#'
#' @param x A character vector of date-times.
#' @param format The format of `x`, for strptime().
#' @param time_zone The time zone of `x`, and of the result.
#' @returns A `POSIXct` vector in `time_zone`.
#' @keywords internal
#' @noRd
read_date_time <- function(x, format, time_zone) {
  time <- as.POSIXct(
    x,
    format = format,
    tz = if (time_zone %in% utc_time_zones) "Etc/UTC" else time_zone
  )
  attr(time, "tzone") <- time_zone
  time
}

#' Describe why no common format matches date-times
#'
#' When guess_date_time_format() finds no format that matches all the
#' date-times, says which date-times match none of the formats (or have the
#' pattern of one, but are not valid dates or times, e.g. 30 February or
#' 25:00), or, if each matches one, gives two date-times in different formats
#' (e.g. a DMY date and an MDY date, or a time with seconds and one without).
#'
#' @param x A character vector of date-times, as given.
#' @param date_time `x` as matched with the formats (without UTC designators
#'   and offsets, in the 24-hour clock, with a space instead of the `T`), `NA`
#'   for the date-times that cannot be read.
#' @returns A string, for an error message.
#' @keywords internal
#' @noRd
describe_unmatched_date_times <- function(x, date_time) {
  # whether a date-time matches the format of row i, as a whole, and is read
  # by it
  matches_format <- function(i, date_time) {
    matches <- !is.na(date_time) &
      grepl(tt_date_time_formats$regex[i], date_time, perl = TRUE)
    matches[matches] <- !is.na(read_date_time(
      date_time[matches],
      tt_date_time_formats$format[i],
      "UTC"
    ))
    matches
  }
  # find the date-times that match some format
  matches_any <- rep(FALSE, length(x))
  for (i in seq_len(nrow(tt_date_time_formats))) {
    matches_any[!matches_any] <- matches_format(i, date_time[!matches_any])
  }
  if (!all(matches_any)) {
    # of those that match no format, find those that do not even have the
    # pattern of one (the others are in a format, but are not valid dates or
    # times, e.g. 30 February or 25:00)
    no_format <- !matches_any
    for (i in seq_len(nrow(tt_date_time_formats))) {
      no_format[no_format] <- is.na(date_time[no_format]) |
        !grepl(tt_date_time_formats$regex[i], date_time[no_format], perl = TRUE)
    }
    if (any(no_format)) {
      return(paste0(
        "these values are not in any of the formats that are detected ",
        "automatically: '",
        paste(utils::head(x[no_format], 2), collapse = "', '"),
        "'"
      ))
    }
    return(paste0(
      "these values are not valid dates or times: '",
      paste(utils::head(x[!matches_any], 2), collapse = "', '"),
      "'"
    ))
  }
  # each date-time matches a format, but no format matches them all: give the
  # first date-time, and the first one that its format does not match
  for (i in seq_len(nrow(tt_date_time_formats))) {
    if (matches_format(i, date_time[1])) {
      other <- which(!matches_format(i, date_time))[1]
      break
    }
  }
  paste0(
    "the values are not all in the same format (e.g. '",
    x[1],
    "' and '",
    x[other],
    "')"
  )
}

#' Split the UTC designator or offset off date-time strings
#'
#' A date-time in ISO 8601 can end with `Z` for UTC, or with its offset from
#' UTC (`+02:00`, `+0200` or `+02`), as can those written by Python (e.g.
#' `"2024-01-15 13:45:30+02:00"`); tt_write_data() writes them with `UTC` at
#' the end. As strptime() ignores any characters after its format, these are
#' split off the date-times, and turned into offsets in seconds, so that each
#' date-time can be read as the instant that it gives.
#'
#' @param x A character vector of date-times, without leading or trailing
#'   whitespace.
#' @returns A list with `date_time`, the date-times without their designator or
#'   offset (`NA` if the offset is not valid), and `offset`, their offsets from
#'   UTC in seconds (`0` for `Z`, `z`, `UTC` and `GMT`), `NA` for the date-times
#'   without one.
#' @keywords internal
#' @noRd
split_date_time_zone <- function(x) {
  # find the designator or offset at the end of each value, and any spaces
  # before it
  # (PCRE is several times faster than the default regular expressions)
  pos <- regexpr(
    "[[:space:]]*([Zz]|UTC|GMT|[+-][0-9]{2}(:?[0-9]{2})?)$",
    x,
    perl = TRUE
  )
  has_zone <- !is.na(pos) & pos > 0
  # a date alone can end like an offset (e.g. the "-15" of "2024-01-15"): a
  # designator or offset follows a time, so a colon or (in the basic format
  # of ISO 8601) a "T" must come before it (the first one is found, which is
  # faster than looking in the text before the designator)
  if (any(has_zone)) {
    first_time_sign <- regexpr("[:Tt]", x[has_zone], perl = TRUE)
    has_zone[has_zone] <- first_time_sign > 0 &
      first_time_sign < pos[has_zone]
  }
  offset <- rep(NA_real_, length(x))
  if (any(has_zone)) {
    # split the designators and offsets off the date-times
    with_zone <- x[has_zone]
    zone <- trimws(substring(with_zone, pos[has_zone]))
    x[has_zone] <- substr(with_zone, 1, pos[has_zone] - 1)
    # "Z" (or "z"), "UTC" and "GMT" have no offset from UTC
    zone_offset <- numeric(length(zone))
    # an offset is a sign, two digits for the hours and, optionally, two for
    # the minutes (with or without a colon)
    is_offset <- startsWith(zone, "+") | startsWith(zone, "-")
    if (any(is_offset)) {
      digits <- sub(":", "", zone[is_offset], fixed = TRUE)
      hours <- as.numeric(substr(digits, 2, 3))
      minutes <- ifelse(nchar(digits) == 5, as.numeric(substr(digits, 4, 5)), 0)
      sign <- ifelse(startsWith(digits, "-"), -1, 1)
      # hours above 23 or minutes above 59 are not valid offsets
      zone_offset[is_offset] <- ifelse(
        hours <= 23 & minutes <= 59,
        sign * (hours * 3600 + minutes * 60),
        NA
      )
    }
    offset[has_zone] <- zone_offset
    # date-times with an offset that is not valid cannot be read
    x[has_zone][is.na(zone_offset)] <- NA
  }
  list(date_time = x, offset = offset)
}

#' Convert times of the 12-hour clock to the 24-hour clock
#'
#' Date-times with `AM` or `PM` after the time (e.g. `"1/15/2024 1:45:30 PM"`,
#' as written by spreadsheets in the United States) are converted to the
#' 24-hour clock (`"1/15/2024 13:45:30"`): strptime() would read the hour with
#' "%H" and ignore the `PM`, and "%p" depends on the locale. 12 AM is midnight
#' and 12 PM is noon. `AM` and `PM` can be in lower case, with dots (`p.m.`),
#' and with or without a space before them.
#'
#' @param x A character vector of date-times, without leading or trailing
#'   whitespace, nor UTC designators or offsets.
#' @returns `x`, with the times of the 12-hour clock converted to the 24-hour
#'   clock, and `NA` for those whose hour is not between 1 and 12. Values
#'   without a time in hours and minutes before `AM` or `PM` (e.g. `"1 PM"`)
#'   are left as they are, and so match no format.
#' @keywords internal
#' @noRd
to_24_hour <- function(x) {
  # find AM or PM at the end of the date-times, after a digit and any spaces
  # (not the end of a word, e.g. of "Europe/Amsterdam")
  pos <- regexpr("(?<=[0-9])[[:space:]]*[AaPp][.]?[Mm][.]?$", x, perl = TRUE)
  is_12_hour <- !is.na(pos) & pos > 0
  if (!any(is_12_hour)) {
    return(x)
  }
  date_time <- x[is_12_hour]
  is_pm <- grepl(
    "^[[:space:]]*[Pp]",
    substring(date_time, pos[is_12_hour]),
    perl = TRUE
  )
  date_time <- substr(date_time, 1, pos[is_12_hour] - 1)
  # split each date-time into what comes before the hour, the hour, and the
  # minutes and seconds that follow it
  time_regex <- "^(.*?)([0-9]{1,2})(:[0-9]{2}(?::[0-9]{2}(?:[.,][0-9]+)?)?)$"
  has_time <- grepl(time_regex, date_time, perl = TRUE)
  hours <- rep(NA_real_, length(date_time))
  hours[has_time] <- as.numeric(
    sub(time_regex, "\\2", date_time[has_time], perl = TRUE)
  )
  # only hours from 1 to 12 are in the 12-hour clock (values without a time
  # in hours and minutes are left as they are)
  valid <- has_time & hours >= 1 & hours <= 12
  # 12 AM is 00 and 12 PM is 12; the other PM hours are 12 hours later
  hours_24 <- hours %% 12 + 12 * is_pm
  date_time[valid] <- paste0(
    sub(time_regex, "\\1", date_time[valid], perl = TRUE),
    sprintf("%02d", as.integer(hours_24[valid])),
    sub(time_regex, "\\3", date_time[valid], perl = TRUE)
  )
  # the other date-times with a time cannot be read
  date_time[has_time & !valid] <- NA
  date_time[!has_time] <- x[is_12_hour][!has_time]
  x[is_12_hour] <- date_time
  x
}

#' Write ISO 8601 date-times in the form of the common formats
#'
#' ISO 8601 date-times in the basic format, without separators (e.g.
#' `"20240115T134530"`), are written in the extended format
#' (`"2024-01-15T13:45:30"`). ISO 8601 date-times are then written with a
#' space instead of the `T` between
#' the date and the time (`T` or `t`, as RFC 3339 allows lower case), so
#' that they match the formats of `tt_date_time_formats` (and can be mixed
#' with date-times written with a space). A comma before the fractions of a
#' second (preferred by ISO 8601) is replaced with a dot, the decimal sign
#' that strptime() reads (it would ignore the comma and the fraction).
#'
#' @param x A character vector of date-times, without leading or trailing
#'   whitespace, nor UTC designators or offsets.
#' @returns `x` in the extended format, with a space instead of the `T`, and
#'   a dot instead of a comma.
#' @keywords internal
#' @noRd
normalise_iso_8601 <- function(x) {
  # only the date-times with a "T" (or "t") are changed, and only those with a
  # comma have one replaced, as the replacements take most of the time
  has_t <- grepl("T", x, fixed = TRUE) | grepl("t", x, fixed = TRUE)
  if (any(has_t)) {
    iso <- x[has_t]
    # the basic format: year, month, day, "T", hours and minutes, followed by
    # the seconds (and their fractions) or not
    is_basic <- grepl("^[0-9]{8}[Tt]", iso, perl = TRUE)
    if (any(is_basic)) {
      basic_date_hours_minutes <- paste0(
        "^([0-9]{4})([0-9]{2})([0-9]{2})",
        "[Tt]([0-9]{2})([0-9]{2})"
      )
      iso <- sub(
        paste0(basic_date_hours_minutes, "([0-9]{2}([.,][0-9]+)?)$"),
        "\\1-\\2-\\3T\\4:\\5:\\6",
        iso,
        perl = TRUE
      )
      iso <- sub(
        paste0(basic_date_hours_minutes, "$"),
        "\\1-\\2-\\3T\\4:\\5",
        iso,
        perl = TRUE
      )
    }
    # a "T" (or "t") right after a date in year-month-day order
    x[has_t] <- sub(
      "^([0-9]{4}-[0-9]{1,2}-[0-9]{1,2})[Tt]",
      "\\1 ",
      iso,
      perl = TRUE
    )
  }
  # a comma between the seconds and their fraction, at the end of the value
  has_comma <- grepl(",", x, fixed = TRUE)
  if (any(has_comma)) {
    x[has_comma] <- sub(
      "(:[0-9]{2}),([0-9]+)$",
      "\\1.\\2",
      x[has_comma],
      perl = TRUE
    )
  }
  x
}

#' Read date-times in one of the common formats
#'
#' Reads date-times with the first of the common formats in
#' `tt_date_time_formats` that matches them all (see
#' guess_date_time_format()). Date-times that end with a UTC designator or an
#' offset from UTC (see split_date_time_zone()) are read as the instants that
#' they give; the others are read in `time_zone`.
#'
#' @param x A character vector of date-times.
#' @param time_zone The time zone of the date-times without a UTC designator
#'   or offset, and of the result.
#' @returns A `POSIXct` vector in `time_zone`, with `NA` for the date-times
#'   that could not be read. An error if no format matches all the date-times,
#'   or if some have an offset from UTC, or an hour of the 12-hour clock,
#'   that is not valid.
#' @keywords internal
#' @noRd
parse_date_time_auto <- function(x, time_zone) {
  # split the UTC designators and offsets off the date-times
  parts <- split_date_time_zone(trimws(x))
  # date-times with an offset that is not valid (e.g. "+25:00") cannot be
  # read: say which (anyNA() first, as it is faster)
  if (anyNA(parts$date_time) && any(is.na(parts$date_time) & !is.na(x))) {
    bad_offset <- is.na(parts$date_time) & !is.na(x)
    stop(
      "these values have an offset from UTC that is not valid: '",
      paste(utils::head(x[bad_offset], 2), collapse = "', '"),
      "'",
      call. = FALSE
    )
  }
  # convert times of the 12-hour clock (with AM or PM) to the 24-hour clock
  date_time <- to_24_hour(parts$date_time)
  # nor date-times with AM or PM, but not an hour from 1 to 12 (e.g. "13:45
  # PM")
  if (anyNA(date_time) && any(is.na(date_time) & !is.na(parts$date_time))) {
    bad_hour <- is.na(date_time) & !is.na(parts$date_time)
    stop(
      "these values have AM or PM, but not an hour from 1 to 12: '",
      paste(utils::head(x[bad_hour], 2), collapse = "', '"),
      "'",
      call. = FALSE
    )
  }
  # write ISO 8601 date-times with a space instead of the "T", and a dot as
  # the decimal sign of the seconds
  date_time <- normalise_iso_8601(date_time)
  # find the first format that matches all the date-times, and read them in
  # UTC with it
  guess <- guess_date_time_format(date_time)
  # R (>= 4.3.0) writes midnight as a date alone among date-times (e.g.
  # "2024-01-15" after "2024-01-14 23:00:00", with as.character() and
  # write.csv()), which no format matches: in a column with times, read dates
  # alone as midnight, with seconds if the first time has them (a column of
  # dates alone is not read)
  if (is.null(guess)) {
    no_time <- !is.na(date_time) & !grepl(":", date_time, fixed = TRUE)
    if (any(no_time) && !all(no_time | is.na(date_time))) {
      first_time <- date_time[!no_time & !is.na(date_time)][1]
      midnight <- if (grepl(":[0-9]{1,2}:", first_time, perl = TRUE)) {
        "00:00:00"
      } else {
        "00:00"
      }
      date_time[no_time] <- paste(date_time[no_time], midnight)
      guess <- guess_date_time_format(date_time)
    }
  }
  if (is.null(guess)) {
    stop(describe_unmatched_date_times(x, date_time), call. = FALSE)
  }
  seconds <- guess$seconds
  # date-times with a designator or offset are moved back by their offset
  # (e.g. 13:45 at +02:00 is 11:45 UTC)
  has_zone <- !is.na(parts$offset)
  seconds[has_zone] <- seconds[has_zone] - parts$offset[has_zone]
  # date-times without one are in time_zone: read them again in it, unless it
  # is UTC
  if (!time_zone %in% utc_time_zones && !all(has_zone)) {
    local_time <- read_date_time(
      date_time[!has_zone],
      guess$format,
      time_zone
    )
    local_time <- fix_local_times(
      local_time,
      date_time[!has_zone],
      guess$format,
      time_zone,
      original = x[!has_zone]
    )
    seconds[!has_zone] <- as.numeric(local_time)
  }
  .POSIXct(seconds, tz = time_zone)
}

#' Fix local date-times that do not exist, or happen twice, in a time zone
#'
#' Local times that are skipped when the clocks go forward (e.g. 01:30 on 31
#' March 2024 in `"Europe/London"`, when the clocks went from 01:00 GMT to
#' 02:00 BST) do not exist: the date-times were probably not recorded in
#' that time zone. What as.POSIXct() returns for them depends on the platform
#' (a time moved by an hour, or `NA`), so they are found by comparing the
#' clock times read in the time zone with those read in UTC (which has no
#' gaps), read with the offset from UTC in use before the clocks went forward
#' (as glibc does, and as the clock package does with
#' `nonexistent = "shift-forward"`), and reported with a warning.
#'
#' Local times that are repeated when the clocks go back (e.g. 01:30 on 27
#' October 2024 in `"Europe/London"`, first in BST, then in GMT) happen
#' twice. What as.POSIXct() returns for them depends on the platform and, with
#' glibc, on the date-time read before (so on the order of the data): they
#' are read as the first of the two, with the offset from UTC in use before
#' the clocks went back (as Python does, and as the clock package does with
#' `ambiguous = "earliest"`), and reported with a warning.
#'
#' The offsets on either side of a change are those a day before and a day
#' after the clock time (as offsets from UTC are less than a day; Samoa
#' skipped a whole day in 2011). Only the date-times within a day of a change
#' of the offset of the time zone (found from its offset at daily intervals),
#' or that could not be read in it, are compared, as comparing all of them
#' would take longer than reading them.
#'
#' @param time A `POSIXct` vector, `x` read with `format` in `time_zone`.
#' @param x A character vector of date-times.
#' @param format The format of `x`, without offsets from UTC (`%z`).
#' @param time_zone The time zone of `x`.
#' @param original The date-times to give as examples in the warnings.
#' @returns `time`, with the date-times that do not exist in `time_zone` read
#'   with the offset from UTC in use before the clocks went forward, and those
#'   that happen twice read as the first of the two.
#' @keywords internal
#' @noRd
fix_local_times <- function(
  time,
  x,
  format,
  time_zone,
  original = x
) {
  # UTC has no gaps, and no time happens twice
  if (time_zone %in% utc_time_zones || length(x) == 0) {
    return(time)
  }
  seconds <- as.numeric(time)
  clock_format <- "%Y-%m-%d %H:%M:%S"
  day <- 86400
  # the offset from UTC of time_zone at instants in whole seconds: the clock
  # time of each instant in time_zone, read in UTC, minus the instant
  offset_at <- function(instants) {
    as.numeric(read_date_time(
      format(.POSIXct(instants, tz = time_zone), clock_format),
      clock_format,
      "UTC"
    )) - instants
  }
  # the date-times to compare: those that could not be read in time_zone
  # (which, on some platforms, are those that do not exist)
  to_compare <- is.na(seconds) & !is.na(x)
  if (any(!is.na(seconds))) {
    # and those within a day of a change of the offset from UTC of time_zone,
    # found from its offset at daily intervals over the date-times (all of
    # them, if there would be more intervals than date-times)
    days <- seq(
      floor(min(seconds, na.rm = TRUE)) - 2 * day,
      max(seconds, na.rm = TRUE) + 2 * day,
      by = day
    )
    if (length(days) > length(seconds)) {
      to_compare <- !is.na(x)
    } else {
      offset <- offset_at(days)
      change <- which(diff(offset) != 0)
      if (length(change) > 0) {
        # the date-times from a day before to a day after each change (the
        # windows are in order, and do not overlap)
        window_start <- days[change] - day
        window_end <- days[change + 1] + day
        window <- findInterval(seconds, window_start)
        in_window <- !is.na(seconds) & window > 0
        in_window[in_window] <- seconds[in_window] <=
          window_end[window[in_window]]
        to_compare <- to_compare | in_window
      }
    }
  }
  if (!any(to_compare)) {
    return(time)
  }
  # the clock times, read as if they were in UTC
  clock_time <- read_date_time(x[to_compare], format, "UTC")
  # the offsets from UTC of time_zone a day before and a day after each clock
  # time (read in UTC), in whole seconds (the fraction of a second is kept in
  # clock_time): those before and after a change
  whole_seconds <- floor(as.numeric(clock_time))
  offset_before <- offset_at(whole_seconds - day)
  offset_after <- offset_at(whole_seconds + day)
  # date-times that were read (so they are valid), but whose clock time in
  # time_zone is not the one given, or that could not be read in time_zone
  nonexistent <- !is.na(clock_time) &
    (is.na(time[to_compare]) |
       format(time[to_compare], clock_format, tz = time_zone) !=
         format(clock_time, clock_format, tz = "UTC"))
  # date-times that happen twice: those whose clock time is that of an
  # instant with the offset before, and of another with the offset after
  # (the offset at each instant is the offset that gives it). An offset is
  # NA where the clock time of the instant cannot be read back (a day after
  # 9999-12-31, or before 0000-01-01): such date-times are not compared
  ambiguous <- !is.na(clock_time) & !nonexistent &
    (offset_before != offset_after) %in% TRUE
  if (any(ambiguous)) {
    at_before <- whole_seconds[ambiguous] - offset_before[ambiguous]
    at_after <- whole_seconds[ambiguous] - offset_after[ambiguous]
    valid_before <- offset_at(at_before) == offset_before[ambiguous]
    valid_after <- offset_at(at_after) == offset_after[ambiguous]
    ambiguous[ambiguous] <- (valid_before & valid_after) %in% TRUE
  }
  local_time <- time[to_compare]
  if (any(nonexistent)) {
    # read with the offset from UTC in use before the clocks went forward
    local_time[nonexistent] <- clock_time[nonexistent] -
      offset_before[nonexistent]
    warning(
      sum(nonexistent),
      " date-time(s) do not exist in time zone '",
      time_zone,
      "', as the clocks skip them when they go forward (e.g. '",
      original[to_compare][nonexistent][1],
      "'): check time_zone. They are read with the offset from UTC in use ",
      "before the clocks went forward.",
      call. = FALSE
    )
  }
  if (any(ambiguous)) {
    # read as the first of the two instants, with the larger offset
    local_time[ambiguous] <- clock_time[ambiguous] -
      pmax(offset_before[ambiguous], offset_after[ambiguous])
    warning(
      sum(ambiguous),
      " date-time(s) happen twice in time zone '",
      time_zone,
      "', as the clocks go back (e.g. '",
      original[to_compare][ambiguous][1],
      "'). They are read as the first of the two, with the offset from UTC ",
      "in use before the clocks went back; to avoid this, give date-times ",
      "in UTC, or with their offset from UTC.",
      call. = FALSE
    )
  }
  time[to_compare] <- local_time
  time
}

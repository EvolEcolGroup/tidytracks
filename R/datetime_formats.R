#' Date and time formats read by tt_read_data()
#'
#' @description [tt_read_data()] reads the date-times of the events from a
#'   single column, or from separate date and time columns. This page
#'   describes how they are read: the types of column accepted, the formats
#'   detected when `format_date_time` is `NULL`, offsets from UTC and the time
#'   zone, local times when the clocks change, and what a format given with
#'   `format_date_time` must contain.
#'
#' @section Types of column:
#'   The date-time column can have text, factors, date-times (`POSIXct` or
#'   `POSIXlt`, which keep their instants, and are shown in `time_zone`) or
#'   dates (`Date`, read as midnight in `time_zone`). It cannot have numbers,
#'   which could be seconds since 1970 or days (e.g. the serial dates of
#'   Excel): convert them to date-times first, e.g. with
#'   `as.POSIXct(x, origin = "1970-01-01", tz = "UTC")` for seconds since
#'   1970, or `as.POSIXct(x * 86400, origin = "1899-12-30", tz = "UTC")` for
#'   Excel dates.
#'
#'   Separate date and time columns are combined into a column called
#'   `date_time`, the date and the time separated by a space; the events must
#'   not have another column of that name.
#'
#' @section Formats detected:
#'   If `format_date_time` is `NULL` (the default), these formats are tried,
#'   in order, and the first that reads all the date-times is used:
#'   - ISO 8601 date-times with a `T` between the date and the time
#'     (`%Y-%m-%dT%H:%M:%OS`, `%Y-%m-%dT%H:%M`), also with a lower-case `t`,
#'     or in the basic format without separators (e.g. `20240115T134530Z`);
#'   - a date in ISO format (`%Y-%m-%d`, `%Y/%m/%d`), DMY format (`%d/%m/%Y`,
#'     `%d-%m-%Y`, `%d.%m.%Y`, `%d/%m/%y`, `%d-%m-%y`, `%d.%m.%y`), or MDY
#'     format (`%m/%d/%Y`, `%m-%d-%Y`, `%m/%d/%y`, `%m-%d-%y`), followed by a
#'     space and a time in `%H:%M:%OS` or `%H:%M`, or in the 12-hour clock,
#'     followed by `AM` or `PM` (e.g. `1:45:30 PM`).
#'
#'   The fractions of a second can follow a dot or a comma (`13:45:30,5`). A
#'   date alone among date-times is read as midnight (R >= 4.3.0 writes
#'   midnight as a date alone, e.g. with `write.csv()`), but a column of dates
#'   alone needs a format (e.g. `"%Y-%m-%d"`).
#'
#'   DMY formats are tried before MDY formats, so a date that is ambiguous
#'   between the two (e.g. `"03/04/2024"`, where both day and month are valid
#'   as either) will be silently parsed as DMY (3 April 2024), not MDY (4
#'   March 2024). If your dates are in MDY format and could be ambiguous,
#'   give `format_date_time` rather than relying on auto-detection.
#'
#' @section Offsets from UTC and time zones:
#'   The date-times are read in `time_zone` (UTC by default; one of
#'   [OlsonNames()]), and shown in it, unless they give their own offset from
#'   UTC. With the formats detected, any date-time can end with `Z` (or `z`),
#'   `UTC` or `GMT` for UTC, or with an offset from UTC (`+02:00`, `+0200` or
#'   `+02`, as in ISO 8601): such date-times are read as the instants that
#'   they give (e.g. `"2024-01-15T13:45:30+02:00"` is 11:45:30 UTC), whatever
#'   `time_zone`. Anything else after the time, such as a time zone name (e.g.
#'   `CEST`, which can be ambiguous), gives an error: remove it, and give the
#'   time zone with `time_zone`.
#'
#' @section Changes of the clocks:
#'   Local times that do not exist in `time_zone`, as the clocks skip them
#'   when they go forward, give a warning (`time_zone` is probably wrong), and
#'   are read with the offset from UTC in use before the clocks went forward.
#'   Local times that happen twice, as the clocks go back, give a warning, and
#'   are read as the first of the two (with the offset from UTC in use before
#'   the clocks went back).
#'
#' @section Giving a format:
#'   `format_date_time` is a single format, written with the conversions of
#'   [strptime()], of the date-time column (or of the date and time columns,
#'   separated by a space). It must describe the whole date-time, as
#'   `as.POSIXct()` ignores anything after it (e.g. `"%Y-%m-%d %H:%M"` would
#'   drop the seconds of `"2024-01-15 13:45:30"`).
#'
#'   It must give the year, the month and the day (or the year and the day
#'   of the year, as in `"%Y-%j"`, or the year, the week from Sunday and the
#'   day of the week, as in `"%Y %U %u"`): R would take those missing from
#'   the current date (e.g. with `"%H:%M:%S"`). It cannot use `%W` (the week
#'   from Monday), with which R reads Sundays a week early, nor `%s`
#'   (seconds since 1970), which can be misread in time zones other than
#'   UTC. R reads `%D` and `%x` as `%y/%m/%d`, not as `%m/%d/%y`: write
#'   `%m/%d/%y` for American dates.
#'
#'   `%z` reads offsets from UTC without a colon (`+0200`), and a `Z` in the
#'   format (e.g. `"%Y-%m-%dT%H:%M:%SZ"`) is only text, so the date-times are
#'   read in `time_zone`: leave `format_date_time` as `NULL` to read the `Z`
#'   as UTC.
#'
#' @seealso [tt_read_data()]; [strptime()] for the conversions of a format;
#'   the article "Reading and cleaning data" on the package website.
#' @examples
#' # date-times in UTC (Z) and with an offset from UTC (+02:00), shown in
#' # the time zone of London
#' events <- data.frame(
#'   track_id = "a",
#'   lon = c(0, 0.1),
#'   lat = c(51, 51.1),
#'   date_time = c("2024-01-15T13:45:30Z", "2024-01-15T16:00:00+02:00")
#' )
#' tracks <- tt_read_data(events,
#'   col_track_id = "track_id",
#'   col_coords = c("lon", "lat"),
#'   col_date_time = "date_time",
#'   time_zone = "Europe/London"
#' )
#' event_time(tracks)
#' @name datetime_formats
NULL

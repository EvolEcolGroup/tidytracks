#' Date and time formats read by tt_read_data()
#'
#' @description How [tt_read_data()] reads date-times, and what to do when it
#'   can't.
#'
#' @section Types of column:
#'   The date-time column can contain text, factors, date-times (`POSIXct` or
#'   `POSIXlt`, which keep the same moment in time, displayed in `time_zone`), or
#'   dates (`Date`, read as midnight in `time_zone`). 
#'   
#'   Numbers are not accepted, as they are ambiguous:
#'   they could be seconds since 1970 or days (e.g. the serial dates of
#'   Excel): convert them to date-times first, e.g. with
#'   `as.POSIXct(x, origin = "1970-01-01", tz = "UTC")` for seconds since
#'   1970, or `as.POSIXct(x * 86400, origin = "1899-12-30", tz = "UTC")` for
#'   Excel dates.
#'   
#'   The optional `format_date_time` parameter only applies to text and factor
#'   columns - it's ignored for `POSIXct` and `Date` columns.
#'
#'   Separate date and time columns are combined into a column called
#'   `date_time`, with date and time separated by a space. The events table
#'   should not already have another column of that name.
#'
#' @section Formats detected:
#'   If `format_date_time` is `NULL` (the default), these groups of formats
#'   are tried in this order, and the first format that matches all the
#'   date-times is used:
#'   - ISO 8601 date-times with a `T` between the date and the time
#'     (`%Y-%m-%dT%H:%M:%OS`, `%Y-%m-%dT%H:%M`), also with a lower-case `t`,
#'     or in the basic format without separators (e.g. `20240115T134530Z`)
#'   - TODO make it clear that this is just dates, then there are times.
#'   1. Year first: `%Y-%m-%d` or `%Y/%m/%d`.
#'   2. DMY, 4-digit year: `%d/%m/%Y`, `%d-%m-%Y` or `%d.%m.%Y`.
#'   3. MDY, 4-digit year: `%m/%d/%Y` or `%m-%d-%Y`.
#'   4. DMY, 2-digit year: `%d/%m/%y`, `%d-%m-%y` or `%d.%m.%y`.
#'   5. MDY, 2-digit year: `%m/%d/%y` or `%m-%d-%y`.
#'
#'   Each date is followed by a space and then a time in `%H:%M:%OS` (with or
#'   without fractional seconds) or `%H:%M`. Times can also use the 12-hour
#'   clock, followed by `AM` or `PM` in upper or lower case, with or without
#'   dots (e.g. `1:45:30 PM`).
#'   
#'   Dates in `%Y-%m-%d` form can be separated from the time by the ISO 8601
#'   `T` (or `t`) instead of a space, including in the basic format without
#'   separators (e.g. `20240115T134530Z`). 
#'   
#'   No two formats within a group
#'   can match the same date-time, so only the order of the groups matters.
#'
#'   Fractional seconds can use a dot or a comma (`13:45:30,5`). A
#'   date alone among date-times is read as midnight (R >= 4.3.0 writes
#'   midnight as a date alone, e.g. with `write.csv()`), but an entire column
#'   of dates alone needs a format (e.g. `"%Y-%m-%d"`).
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
#'   they give (e.g. `"2024-01-15T13:45:30+02:00"` is 11:45:30 UTC), regardless of
#'   `time_zone`. Anything else after the time, such as a time zone name (e.g.
#'   `CEST`, which can be ambiguous), gives an error: remove it, and give the
#'   time zone with `time_zone`.
#'
#' @section Daylight savings time (clock changes):
#'   Local times that do not exist in `time_zone`because they fall in the gap
#'   when the clocks go forward, give a warning (check `time_zone`), and
#'   are read with the offset from UTC in use before the clocks went forward.
#'   Local times that happen twice, as the clocks go back, give a warning, and
#'   are read as the first of the two (with the offset from UTC in use before
#'   the clocks went back).
#'
#' @section Specifying a format:
#'   `format_date_time` is a single [strptime()] format string for the 
#'   date-time column (or for the date and time columns,
#'   separated by a space). Make sure the format covers the whole date-time, as
#'   anything after it is silently ignored by `as.POSIXct()` (e.g. 
#'   `"%Y-%m-%d %H:%M"` would drop the seconds of `"2024-01-15 13:45:30"`).
#'
#'   It must give the year, month and day (or the year and day
#'   of the year, as in `"%Y-%j"`, or the year, the week from Sunday and the
#'   day of the week, as in `"%Y %U %u"`): any part that is missing is silently
#'   filled in from today's date (e.g. with `"%H:%M:%S"`). `%W` and `%s` are
#'   not supported. R reads `%D` and `%x` as `%y/%m/%d`, not as `%m/%d/%y`: write
#'   `%m/%d/%y` for American dates.
#'   
#'   Two things to watch for when reading offsets from UTC with a format:
#'   - `%z` reads offsets without a colony (`+0200`, not `+02:00`).
#'   - A `Z` in the format (e.g. `"%Y-%m-%dT%H:%M:%SZ"`) is matched literally as
#'     text, not used as a marker for UTC. With the default `time_zone` parameter
#'     of `"UTC"`, this makes no difference, as the date-times are read as UTC
#'     anyway. If you set a different `time_zone`, however, they would be read
#'     as local times in that zone, which is wrong for ISO formats ending in 
#'     `Z`. In that case, leave `format_date_time` as `NULL` so that the `Z` is
#'     read as UTC.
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
#' # the Europe/London time zone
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

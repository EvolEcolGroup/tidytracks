#' How tt_read_data() reads dates and times
#'
#' @description
#' [tt_read_data()] converts the date-time column of your data into R
#' date-times (`POSIXct`). This page explains which formats it recognises, how
#' it deals with time zones, how to give the format yourself, and what to do
#' if you get an error.
#'
#' In short:
#' - Common formats, such as `2024-01-15 13:45:30`, `15/01/2024 13:45` and
#'   `2024-01-15T13:45:30Z`, are recognised automatically.
#' - Every value in the column must be written the same way. A column that
#'   mixes formats, or has times both with and without seconds, gives an
#'   error.
#' - Date-times are read as UTC, unless you set `time_zone` or the values end
#'   with their own time zone marker (such as `Z` or `+02:00`).
#' - A date like `03/04/2024` is read as day/month/year (3 April). If your
#'   dates are month/day/year, give the format, e.g.
#'   `format_date_time = "%m/%d/%Y %H:%M:%S"`.
#'
#' @section Types of date-time column:
#' The date-time column can be:
#' - text (or a factor), e.g. as read from a CSV file;
#' - date-times (`POSIXct` or `POSIXlt`), which are kept as they are and
#'   displayed in `time_zone`;
#' - dates (`Date`), which are read as midnight in `time_zone`.
#'
#' `format_date_time` is only used for text and factors, and is ignored for
#' the other two.
#'
#' A column of numbers gives an error, because numbers are ambiguous: a number
#' could be seconds since 1970, or a spreadsheet date (e.g. Excel stores dates
#' as days). Convert numbers to date-times first:
#' ```
#' # seconds since 1970 (Unix time)
#' as.POSIXct(x, origin = "1970-01-01", tz = "UTC")
#' # Excel dates
#' as.POSIXct(x * 86400, origin = "1899-12-30", tz = "UTC")
#' ```
#'
#' If the date and the time are in separate columns, give both to
#' `col_date_time`, e.g. `col_date_time = c("date", "time")`. They are joined,
#' with a space between them, into a new column called `date_time`, so your
#' data can't already have a column with that name. If you give
#' `format_date_time`, write it for the joined value, e.g.
#' `"%d/%m/%Y %H:%M"`. If the date-time is split over more than two columns
#' (e.g. year, month, day, hour, minute and second), combine them first, e.g.
#' with [ISOdatetime()] - see the 'Reading and cleaning data' article
#' for an example of this.
#'
#' @section Formats recognised automatically:
#' When `format_date_time` is `NULL` (the default), `tt_read_data()` tries the
#' formats below in this order, and uses the first one that fits every value
#' in the column.
#'
#' The date can be written as:
#'
#' | Date                          | Examples                                 |
#' |-------------------------------|------------------------------------------|
#' | year-month-day                | `2024-01-15`, `2024/01/15`               |
#' | day/month/year (4-digit year) | `15/01/2024`, `15-01-2024`, `15.01.2024` |
#' | month/day/year (4-digit year) | `01/15/2024`, `01-15-2024`               |
#' | day/month/year (2-digit year) | `15/01/24`, `15-01-24`, `15.01.24`       |
#' | month/day/year (2-digit year) | `01/15/24`, `01-15-24`                   |
#'
#' The date is followed by a space and then the time, as hours:minutes:seconds
#' (`13:45:30`) or hours:minutes (`13:45`). Seconds can have a decimal part,
#' after a dot or a comma (`13:45:30.5` or `13:45:30,5`). Times can also use
#' the 12-hour clock, with `AM` or `PM` after them (`1:45 PM`, `1:45pm` or
#' `1:45 p.m.`). Days, months and hours can have one or two digits
#' (`1/5/2024 9:05`).
#'
#' Year-month-day dates can also be joined to the time with a `T`, as in the
#' ISO 8601 standard used by many loggers and online databases
#' (`2024-01-15T13:45:30`), including its compact form without separators
#' (`20240115T134530`). Any of these formats can end with a time zone marker,
#' such as `Z` or `+02:00` (see 'Time zones' below).
#'
#' Two-digit years from `00` to `68` are read as 2000 to 2068, and those from
#' `69` to `99` as 1969 to 1999.
#'
#' Things to watch out for:
#' - **One format per column.** All the values must fit the same format. A
#'   column that mixes `2024-01-15 13:45:30` and `2024-01-15 13:46` (with and
#'   without seconds), or `15/01/2024` and `2024-01-15`, gives an error. Values
#'   with a `T` or a space before the time can be mixed, as can values with
#'   and without a time zone marker.
#' - **Day/month or month/day?** A date like `03/04/2024` fits both
#'   day/month/year and month/day/year. Day/month/year is tried first, so it
#'   is read as 3 April 2024, without a warning. Month/day/year is only used
#'   if some of the dates can't be day/month/year (e.g. `04/13/2024`). If
#'   your dates are month/day/year, give the format, e.g.
#'   `format_date_time = "%m/%d/%Y %H:%M:%S"`.
#' - **Midnight without a time.** Some software (including R 4.3.0 and later,
#'   e.g. with [write.csv()]) writes midnight as the date alone: `2024-01-15`
#'   rather than `2024-01-15 00:00:00`. A date on its own in a column of
#'   date-times is read as midnight.
#' - **Dates only.** A column with no times at all is not recognised
#'   automatically. Give the format (e.g. `format_date_time = "%Y-%m-%d"`), or
#'   convert the column with [as.Date()] first. Each date is read as midnight.
#'
#' @section Time zones:
#' A date-time like `2024-01-15 13:45` doesn't say which time zone it's in, so
#' `tt_read_data()` reads it in `time_zone`, which is `"UTC"` by default. If
#' your data were recorded in local time, set `time_zone` to that time zone,
#' e.g. `time_zone = "Europe/London"`. [OlsonNames()] lists all the time zone
#' names.
#'
#' Values that end with their own time zone marker are read in that time zone,
#' whatever `time_zone` is set to:
#' - `Z`, `UTC` or `GMT` means UTC, e.g. `2024-01-15T13:45:30Z`.
#' - An offset from UTC (`+02:00`, `+0200` or `+02`) gives the number of
#'   hours ahead of UTC (or behind it, for `-`): `2024-01-15T13:45:30+02:00`
#'   is 11:45:30 UTC.
#'
#' Time zone abbreviations such as `CEST` or `AEST` give an error, as some are
#' ambiguous (`CST` could be in America or China). Remove them and set
#' `time_zone` instead.
#'
#' Markers are only read, and abbreviations only give an error, when
#' `format_date_time` is `NULL`. If you give a format, anything it doesn't
#' cover is ignored, so
#' `2024-01-15 13:45:30+02:00` read with `"%Y-%m-%d %H:%M:%S"` becomes
#' 13:45:30 in `time_zone`, and the `+02:00` is lost without a warning. (`%z`
#' can read offsets such as `+0200`: see 'Giving the format yourself'.)
#'
#' All the date-times are displayed in `time_zone`, including those that had
#' their own marker. This only changes how they are shown, not the moment in
#' time: with `time_zone = "Europe/Paris"`, `2024-01-15T13:45:30Z` is shown as
#' `2024-01-15 14:45:30 CET`.
#'
#' @section Clock changes (daylight saving time):
#' In time zones with daylight saving time, some local times are skipped or
#' repeated when the clocks change. This only matters if your date-times are
#' in local time, and you've set `time_zone` to such a time zone.
#' - When the clocks go forward, an hour is skipped: in `"Europe/London"`,
#'   01:30 on 31 March 2024 never happened. These times give a warning, as
#'   they usually mean that `time_zone` is wrong (e.g. the logger actually
#'   recorded UTC). They are read as if the clocks hadn't changed yet (01:30
#'   GMT, which is 02:30 BST).
#' - When the clocks go back, an hour happens twice: 01:30 on 27 October 2024
#'   happened first in BST, then again an hour later in GMT. These times give
#'   a warning, and are read as the first of the two (01:30 BST).
#'
#' Date-times in UTC, or with their offset from UTC, avoid both problems.
#'
#' @section Giving the format yourself:
#' If your date-times aren't in one of the formats above, or you want to be
#' sure how they are read, give the format with `format_date_time`. This uses
#' the codes of [strptime()], such as:
#'
#' | Code  | Meaning                               | Example |
#' |-------|---------------------------------------|---------|
#' | `%Y`  | year, 4 digits                        | `2024`  |
#' | `%y`  | year, 2 digits                        | `24`    |
#' | `%m`  | month, as a number                    | `01`    |
#' | `%b`  | month, as an abbreviated name         | `Jan`   |
#' | `%d`  | day of the month                      | `15`    |
#' | `%j`  | day of the year                       | `015`   |
#' | `%H`  | hour (24-hour clock)                  | `13`    |
#' | `%M`  | minute                                | `45`    |
#' | `%S`  | second                                | `30`    |
#' | `%OS` | second, with or without decimals      | `30.5`  |
#'
#' Anything else in the format, such as spaces, `/`, `-`, `:` or `T`, must
#' appear in the values exactly as written. For example:
#' - `01/15/2024 13:45:30` is `"%m/%d/%Y %H:%M:%S"`
#' - `15 Jan 2024 13:45` is `"%d %b %Y %H:%M"` (month names must be in the
#'   language of your R session)
#' - `2024-015 13:45` (the 15th day of 2024) is `"%Y-%j %H:%M"`
#'
#' When writing a format:
#' - **Include the year, month and day.** Otherwise R fills in the missing
#'   parts from today's date, so a format like `"%H:%M:%S"` gives an error.
#'   Instead of the month and day, you can give the day of the year (`%j`), or
#'   the week and day of the week (e.g. `"%Y %U %u"`) if that's the format of
#'   your raw data.
#' - **Cover the whole value.** R ignores anything after the end of the
#'   format, without a warning: `"%Y-%m-%d %H:%M"` reads `2024-01-15 13:45:30`
#'   as 13:45:00, dropping the seconds.
#' - **Offsets from UTC.** `%z` reads offsets without a colon (`+0200`), but
#'   not with one (`+02:00`). R can't read time zone names such as `CEST`
#'   (`%Z` only works for output), so remove them and set `time_zone`
#'   instead.
#' - **A `Z` at the end.** A `Z` in the format (e.g.
#'   `"%Y-%m-%dT%H:%M:%SZ"`) only matches the letter: it doesn't tell R that
#'   the times are in UTC. This makes no difference with the default
#'   `time_zone = "UTC"`, but with any other `time_zone` the times would be
#'   read as local times, which is wrong. Leave `format_date_time` as `NULL`
#'   instead, and the `Z` is read as UTC.
#' - **Codes that don't work.** `%W` (the week of the year, starting on
#'   Monday) gives an error, as R reads Sundays a week early. So does `%s`
#'   (seconds since 1970): convert these to date-times first (see 'Types of
#'   date-time column'). R reads `%D` and `%x` as year/month/day
#'   (`%y/%m/%d`), not month/day/year, so write `%m/%d/%y` for American dates.
#'
#' @section Troubleshooting:
#' Most errors about date-times start with "Failed to parse date-time
#' field(s)" or "Some date-time values could not be parsed", followed by the
#' reason and one or two of the values that caused it. The others name the
#' column or argument involved. The most common messages are:
#' - **"the values are not all in the same format"**: the column mixes
#'   formats, and the message shows two values written differently. Common
#'   causes are times with and without seconds, or dates in two different
#'   orders (e.g. after combining files from different loggers). Make the
#'   values consistent before reading them, e.g. by adding `:00` to the times
#'   without seconds. Giving `format_date_time` won't help, as one format
#'   can't match both.
#' - **"these values are not in any of the formats that are detected
#'   automatically"**: check the values in the message. They might use month
#'   names (`Jan 15 2024`), end with a time zone abbreviation
#'   (`13:45 CEST`), be dates without times, or be empty cells (shown as
#'   `''`). Give `format_date_time`, or fix those values first.
#' - **"these values are not valid dates or times"**: the values are in the
#'   right format, but don't exist, e.g. `2024-02-30` or `25:00`. Fix or
#'   remove them.
#' - **"could not be parsed using the provided format_date_time"**: the
#'   format doesn't match those values. Compare them with your format,
#'   character by character.
#' - **"has numbers rather than date-times"**: convert the numbers first (see
#'   'Types of date-time column').
#' - **"contains missing values (NAs)"**: some rows have no date-time. Remove
#'   them, or fill them in, before reading the data.
#' - **"must give the year, the month and the day"**: add the missing parts
#'   to `format_date_time`.
#' - **"is not a known time zone"**: check `time_zone` against
#'   [OlsonNames()]. Use a name like `"Europe/London"`, not `"London"` or
#'   `"BST"`.
#'
#' Warnings that some date-times "do not exist" or "happen twice" in the time
#' zone are explained under 'Clock changes'.
#'
#' Some problems don't cause an error, so it's worth checking the date-times
#' after reading them, e.g. with `range(event_time(tracks))`. Look out for:
#' - month/day/year dates read as day/month/year (see 'Formats recognised
#'   automatically');
#' - a `format_date_time` that stops before the end of the values, which
#'   drops the seconds;
#' - the wrong `time_zone`, which shifts all the times by the same amount.
#'
#' @seealso [tt_read_data()]; [strptime()] for all the format codes;
#'   the 'Reading and cleaning data' article for worked examples.
#' @examples
#' # date-times with their own time zone marker (Z for UTC, and +02:00),
#' # displayed in London time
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
#'
#' # month/day/year dates: without the format, "01/04/2024" would be read as
#' # 1 April rather than 4 January
#' events_mdy <- data.frame(
#'   track_id = "a",
#'   lon = c(0, 0.1),
#'   lat = c(51, 51.1),
#'   date_time = c("01/04/2024 13:45", "01/05/2024 08:30")
#' )
#' tracks_mdy <- tt_read_data(events_mdy,
#'   col_track_id = "track_id",
#'   col_coords = c("lon", "lat"),
#'   col_date_time = "date_time",
#'   format_date_time = "%m/%d/%Y %H:%M"
#' )
#' event_time(tracks_mdy)
#' @name datetime_formats
NULL

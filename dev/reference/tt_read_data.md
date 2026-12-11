# Read tracking data into a `move2` object

Reads event data from a CSV file or a data frame, and converts it into a
`move2` object (a tibble of tracks). The data need at least:

- a column with the track id, which groups the events into tracks;

- two columns with the x and y coordinates (e.g. longitude and
  latitude);

- a date-time column, or separate date and time columns.

These columns can't have missing values (`NA`).

Other columns are kept. Those whose values are the same for every event
in a track (e.g. bird id, sex or colony) are moved to the metadata table
(see `convert_meta`); the others stay in the events table.

## Usage

``` r
tt_read_data(
  events,
  col_track_id,
  col_coords,
  col_date_time,
  format_date_time = NULL,
  crs = 4326,
  time_zone = "UTC",
  convert_meta = TRUE,
  meta = NULL
)
```

## Arguments

- events:

  The event data: a path to a CSV file (read with
  [`utils::read.csv()`](https://rdrr.io/r/utils/read.table.html)), or a
  data frame.

- col_track_id:

  The name of the column with the track ids.

- col_coords:

  A vector of the names of the x and y coordinate columns, e.g.
  `c("lon", "lat")`.

- col_date_time:

  The name of the date-time column, or a vector of the names of separate
  date and time columns, e.g. `c("date", "time")`.

- format_date_time:

  Optional. The format of the date-times, written with the codes of
  [`strptime()`](https://rdrr.io/r/base/strptime.html), e.g.
  `"%d/%m/%Y %H:%M:%S"`. For separate date and time columns, write the
  format for both, separated by a space. If `NULL` (the default), the
  format is detected automatically. Dates such as `03/04/2024` are read
  as day/month/year, so give the format if yours are month/day/year. See
  [datetime_formats](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md).

- crs:

  The coordinate reference system of the coordinates, as an EPSG code or
  a proj4 string. Defaults to `4326` (WGS 84 longitude and latitude).

- time_zone:

  The time zone of the date-times, as one of
  [`OlsonNames()`](https://rdrr.io/r/base/timezones.html). Defaults to
  `"UTC"`. When the format is detected automatically, values with their
  own time zone marker (e.g. `Z` or `+02:00`) are read in that time zone
  instead. See
  [datetime_formats](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md).

- convert_meta:

  If `TRUE` (the default), columns whose values are the same for every
  event in a track are moved to the metadata table.

- meta:

  Optional metadata, with one row per track: a path to a CSV file, or a
  data frame. It needs a column named as `col_track_id`, which should
  have all the track ids of the events: tracks missing from it get `NA`
  in its columns, with a warning, and rows for other tracks are dropped.
  If a column is in both the events and the metadata, and the values are
  the same, only one copy is kept. If the values differ, both are kept,
  with `.meta` added to the name of the metadata column, and a warning.

## Value

A `move2` object with the events and their metadata.

## Details

Common date-time formats are recognised automatically. See
[datetime_formats](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md)
for the formats recognised, time zones, how to give the format yourself,
and what to do if the date-times can't be read.

If your data don't fit the assumptions above, you may need to prepare
them first, or create the `move2` object yourself with
[`move2::mt_as_move2()`](https://bartk.gitlab.io/move2/reference/mt_as_move2.html).
The article "Reading and cleaning data" on the package website has
worked examples.

## See also

[datetime_formats](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md)
for how date-times are read.

## Examples

``` r
small_example_csv <- system.file("extdata", "small_example.csv",
  package = "tidytracks"
)
small_example_read <- tt_read_data(small_example_csv,
  col_track_id = "track_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time"
)
small_example_read
#> A <move2> with `track_id_column` "track_id" and `time_column` "date_time"
#> Containing 3 tracks lasting on average 1.33 hours in a
#> Simple feature collection with 15 features and 2 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -5.5053 ymin: -1.9431 xmax: 5.5357 ymax: 3.5288
#> Geodetic CRS:  WGS 84
#> First 10 features:
#>    track_id           date_time                geometry
#> 1         a 2024-01-01 12:00:00   POINT (1.371 -0.0627)
#> 2         a 2024-01-01 12:20:00   POINT (1.1694 3.5288)
#> 3         a 2024-01-01 12:40:00   POINT (2.2065 1.8612)
#> 4         a 2024-01-01 13:00:00   POINT (3.6119 2.3638)
#> 5         a 2024-01-01 13:20:00  POINT (5.5357 -0.5769)
#> 6         b 2024-01-01 12:00:00 POINT (-2.4405 -1.7632)
#> 7         b 2024-01-01 12:20:00  POINT (-1.427 -1.9431)
#> 8         b 2024-01-01 12:40:00 POINT (-3.3802 -0.7828)
#> 9         b 2024-01-01 13:00:00 POINT (-0.2703 -0.3566)
#> 10        b 2024-01-01 13:20:00 POINT (-0.9581 -1.5686)
#> Track features:
#>   track_id    sex nest_lon nest_lat
#> 1        a   male     1.37     0.06
#> 2        b   male    -2.44    -1.76
#> 3        c female    -0.78     0.43
```

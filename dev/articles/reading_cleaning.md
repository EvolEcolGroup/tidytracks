# Reading and cleaning data

Data from tracking devices are rarely ready for analysis. Loggers may
fail to get a fix and record a dummy location instead, the same record
may be downloaded twice, some locations may be far from the true
position of the animal, and the interval between fixes may vary. This
article shows how to read tracking data into a tibble of tracks, and how
to find and fix these problems, one step at a time, inspecting the data
after each step.

We use the simulated Antarctic shag tracks from the main vignette
([`vignette("tidytracks")`](https://evolecolgroup.github.io/tidytracks/dev/articles/tidytracks.md)
or see the “Get started” page), to which we have added some of the
errors that are typical of raw tracking data. Remember that these are
simulated data, used to show the functionality of `tidytracks`, and
should not be used for analyses of shag movement. All the files used in
this article are in the directory `vignettes/articles/data` of the
source code of the package.

``` r

library(tidytracks)
library(dplyr)
library(ggplot2)
library(sf)
```

## Reading data

[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
reads a table of events from a CSV file (or from a `data.frame`). The
table must have a column identifying the track of each event, two
columns with the coordinates, and the date-time of each event, either in
a single column or in separate date and time columns (see the main
vignette for more details).

### Date-time formats

Date-times are stored in many different formats. If `format_date_time`
is not given,
[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
recognises the most common ones automatically: a date (year-month-day,
day/month/year or month/day/year) followed by a time, or an ISO 8601
date-time such as `2022-01-04T00:09:13Z`. The help page
[`?datetime_formats`](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md)
has the full list of formats, explains how time zones are handled, and
covers what to do if your date-times can’t be read.

To see how this works, we use three small files with the first five
locations of bird `kb_17`, each with its date-times in a different
format.

#### Separate date and time columns

In the first file, the date (as day/month/year) and the time are in
separate columns:

``` r

read.csv("data/shags_dates_dmy.csv")
#>   bird_id       date     time       lon       lat
#> 1   kb_17 04/01/2022 00:09:13 -68.06943 -67.57076
#> 2   kb_17 04/01/2022 00:19:11 -68.06959 -67.57079
#> 3   kb_17 04/01/2022 00:29:09 -68.06947 -67.57085
#> 4   kb_17 04/01/2022 00:39:06 -68.06942 -67.57077
#> 5   kb_17 04/01/2022 00:49:05 -68.06940 -67.57073
```

We give both columns to `col_date_time`, and they are combined into a
single `date_time` column:

``` r

shags_dmy <- tt_read_data(
  events = "data/shags_dates_dmy.csv",
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = c("date", "time")
)
```

``` r

event_time(shags_dmy)
#> [1] "2022-01-04 00:09:13 UTC" "2022-01-04 00:19:11 UTC"
#> [3] "2022-01-04 00:29:09 UTC" "2022-01-04 00:39:06 UTC"
#> [5] "2022-01-04 00:49:05 UTC"
```

The format was detected correctly. Note that, by default, date-times are
assumed to be in UTC (`time_zone = "UTC"`), and coordinates to be
longitude and latitude on WGS 84 (`crs = 4326`).

#### Date-times split across several columns

Some loggers write each part of the date-time in its own column (year,
month, day, hour, minute and second), sometimes with the year in two
digits:

``` r

shags_split <- data.frame(
  bird_id = "kb_17",
  year = 22,
  month = 1,
  day = 4,
  hour = 0,
  minute = c(9, 19, 29),
  second = c(13, 11, 9),
  lon = c(-68.069428, -68.069594, -68.06947),
  lat = c(-67.570761, -67.570788, -67.57085)
)
shags_split
#>   bird_id year month day hour minute second       lon       lat
#> 1   kb_17   22     1   4    0      9     13 -68.06943 -67.57076
#> 2   kb_17   22     1   4    0     19     11 -68.06959 -67.57079
#> 3   kb_17   22     1   4    0     29      9 -68.06947 -67.57085
```

[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
takes at most two date-time columns, so we first combine the parts into
a single date-time column with
[`ISOdatetime()`](https://rdrr.io/r/base/ISOdatetime.html) (giving the
time zone in which the date-times were recorded), and then give that
column to `col_date_time`:

``` r

shags_split <- shags_split %>%
  mutate(
    # add the century to the year
    date_time = ISOdatetime(
      2000 + year, month, day, hour, minute, second,
      tz = "UTC"
    )
  ) %>%
  # remove the columns that are no longer needed
  select(-c(year, month, day, hour, minute, second))
shags_split <- tt_read_data(
  events = shags_split,
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time"
)
```

``` r

event_time(shags_split)
#> [1] "2022-01-04 00:09:13 UTC" "2022-01-04 00:19:11 UTC"
#> [3] "2022-01-04 00:29:09 UTC"
```

#### Month/day/year dates

In the second file, the dates are given as month/day/year:

``` r

read.csv("data/shags_dates_mdy.csv")
#>   bird_id           date_time       lon       lat
#> 1   kb_17 01/04/2022 00:09:13 -68.06943 -67.57076
#> 2   kb_17 01/04/2022 00:19:11 -68.06959 -67.57079
#> 3   kb_17 01/04/2022 00:29:09 -68.06947 -67.57085
#> 4   kb_17 01/04/2022 00:39:06 -68.06942 -67.57077
#> 5   kb_17 01/04/2022 00:49:05 -68.06940 -67.57073
```

These dates are ambiguous: `01/04/2022` could be the 4th of January or
the 1st of April. Day/month/year formats are tried before month/day/year
formats, so the dates are read as the 1st of April, without any warning:

``` r

shags_mdy <- tt_read_data(
  events = "data/shags_dates_mdy.csv",
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time"
)
```

``` r

event_time(shags_mdy)
#> [1] "2022-04-01 00:09:13 UTC" "2022-04-01 00:19:11 UTC"
#> [3] "2022-04-01 00:29:09 UTC" "2022-04-01 00:39:06 UTC"
#> [5] "2022-04-01 00:49:05 UTC"
```

Month/day/year would be detected if any of the days was after the 12th
(e.g. `01/13/2022`), as that cannot be read as day/month/year. To avoid
any ambiguity, we give the format with `format_date_time`, using the
codes of [`strptime()`](https://rdrr.io/r/base/strptime.html): `%m` for
the month, `%d` for the day, `%Y` for the year (four digits), and `%H`,
`%M` and `%S` for hours, minutes and seconds (see
[`?datetime_formats`](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md)
for more codes):

``` r

shags_mdy <- tt_read_data(
  events = "data/shags_dates_mdy.csv",
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time",
  format_date_time = "%m/%d/%Y %H:%M:%S"
)
```

``` r

event_time(shags_mdy)
#> [1] "2022-01-04 00:09:13 UTC" "2022-01-04 00:19:11 UTC"
#> [3] "2022-01-04 00:29:09 UTC" "2022-01-04 00:39:06 UTC"
#> [5] "2022-01-04 00:49:05 UTC"
```

#### ISO 8601 date-times

Many devices and online databases use the ISO 8601 standard, with a `T`
between the date and the time, and a `Z` at the end for UTC:

``` r

read.csv("data/shags_dates_iso.csv")
#>   bird_id            date_time       lon       lat
#> 1   kb_17 2022-01-04T00:09:13Z -68.06943 -67.57076
#> 2   kb_17 2022-01-04T00:19:11Z -68.06959 -67.57079
#> 3   kb_17 2022-01-04T00:29:09Z -68.06947 -67.57085
#> 4   kb_17 2022-01-04T00:39:06Z -68.06942 -67.57077
#> 5   kb_17 2022-01-04T00:49:05Z -68.06940 -67.57073
```

This format is detected automatically, with or without the `Z`:

``` r

shags_iso <- tt_read_data(
  events = "data/shags_dates_iso.csv",
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time"
)
```

``` r

event_time(shags_iso)
#> [1] "2022-01-04 00:09:13 UTC" "2022-01-04 00:19:11 UTC"
#> [3] "2022-01-04 00:29:09 UTC" "2022-01-04 00:39:06 UTC"
#> [5] "2022-01-04 00:49:05 UTC"
```

The `Z` means that the date-times are in UTC. Date-times can also end
with their offset from UTC instead: `2022-01-04T02:09:13+02:00` is 2
hours ahead of UTC, so it is read as `2022-01-04 00:09:13` UTC.

Date-times without a `Z` or an offset are read in the time zone given by
`time_zone`, which is UTC by default. If your data were recorded in
local time rather than UTC, give their time zone with `time_zone` (e.g.
`time_zone = "Antarctica/Rothera"`; see
[`OlsonNames()`](https://rdrr.io/r/base/timezones.html) for the names of
all time zones). All the date-times, including those with a `Z` or an
offset, are then shown in that time zone. In time zones with daylight
saving time, some local times are skipped or repeated when the clocks
change: these give a warning, explained in
[`?datetime_formats`](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md).

#### If the date-times can’t be read

If
[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
can’t read the date-times, the error message says why, and shows one or
two of the values that caused the problem. The most common cause is a
column that mixes formats, e.g. times with and without seconds, or dates
in two different orders. The “Troubleshooting” section of
[`?datetime_formats`](https://evolecolgroup.github.io/tidytracks/dev/reference/datetime_formats.md)
lists the errors and how to fix them.

Some problems don’t give an error, such as month/day/year dates read as
day/month/year, or the wrong time zone, so check the date-times after
reading the data, e.g. with `range(event_time(shags_iso))`.

### The example dataset

The file `shag_tracks_raw.csv` has the tracks of the 9 shags used in the
main vignette, modified and in the state in which they could come from
the loggers. Its date-times are in the year-month-day format, which is
detected automatically:

``` r

shags_tt <- tt_read_data(
  events = "data/shag_tracks_raw.csv",
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time",
  time_zone = "UTC",
  crs = 4326
)
```

Many of the functions used below require the events to be ordered by
time within each track, so we start by ordering them:

``` r

shags_tt <- shags_tt %>% tt_order_time()
```

``` r

shags_tt
#> A <move2> with `track_id_column` "bird_id" and `time_column` "date_time"
#> Containing 9 tracks lasting on average 19.2 hours in a
#> Simple feature collection with 1671 features and 2 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -69.02297 ymin: -67.75215 xmax: 0 ymax: 0
#> Geodetic CRS:  WGS 84
#> First 10 features:
#>    bird_id           date_time                    geometry
#> 1    kb_17 2022-01-04 00:09:13 POINT (-68.06943 -67.57076)
#> 2    kb_17 2022-01-04 00:19:11 POINT (-68.06959 -67.57079)
#> 3    kb_17 2022-01-04 00:29:09 POINT (-68.06947 -67.57085)
#> 4    kb_17 2022-01-04 00:39:06 POINT (-68.06942 -67.57077)
#> 5    kb_17 2022-01-04 00:49:05  POINT (-68.0694 -67.57073)
#> 6    kb_17 2022-01-04 00:59:03 POINT (-68.06951 -67.57077)
#> 7    kb_17 2022-01-04 01:09:00 POINT (-68.06968 -67.57078)
#> 8    kb_17 2022-01-04 01:18:59 POINT (-68.06943 -67.57083)
#> 9    kb_17 2022-01-04 01:28:56 POINT (-68.06958 -67.57077)
#> 10   kb_17 2022-01-04 01:38:54  POINT (-68.0695 -67.57074)
#> Track features:
#>   bird_id    sex colony_lon colony_lat logger_model
#> 1   kb_17   male    -68.069    -67.571            B
#> 2   kb_19   male    -68.069    -67.571            B
#> 3   kb_27 female    -68.069    -67.571            A
#> 4   kb_29   male    -68.069    -67.571            A
#> 5   kb_38   male    -68.069    -67.571            A
#> 6   kb_40   male    -68.069    -67.571            A
#> 7   kb_42 female    -68.069    -67.571            A
#> 8   kb_43 female    -68.069    -67.571            A
#> 9   kb_45 female    -68.069    -67.571            A
```

### Events and metadata

A tibble of tracks has two tables: the events, with one row per
location, and the metadata, with one row per track. By default
(`convert_meta = TRUE`),
[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
moves the columns that have a single value within each track (here, the
sex of each bird, the location of its colony and the model of its
logger) to the metadata, which we can see with
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md)
(see below).

However, researchers often keep this metadata information in a separate
table (e.g. a deployments spreadsheet with animal details, logger
details etc). If you save this file as CSV or read it in as a data
frame, you can give it to
[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md)
as the `meta` argument. It will be joined to the `move2` object’s
metadata by the specified track id column:

``` r

# the events, without the columns about the birds
shags_events <- read.csv("data/shag_tracks_raw.csv") %>%
  select(bird_id, date_time, lon, lat)
# a metadata table with one row per bird including logger model
shags_birds <- read.csv("data/shag_tracks_raw.csv") %>%
  distinct(bird_id, sex, logger_model)
shags_birds
#>   bird_id    sex logger_model
#> 1   kb_17   male            B
#> 2   kb_19   male            B
#> 3   kb_27 female            A
#> 4   kb_29   male            A
#> 5   kb_38   male            A
#> 6   kb_40   male            A
#> 7   kb_42 female            A
#> 8   kb_43 female            A
#> 9   kb_45 female            A
shags_with_meta <- tt_read_data(
  events = shags_events,
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time",
  meta = shags_birds
)
```

Raw files from loggers often have many more columns than those needed
for an analysis. Before reading them into a `move2` object, think about
which columns to keep. Read your data in as a data frame, and use
`dplyr`’s
[`select()`](https://dplyr.tidyverse.org/reference/select.html): keep
columns that you may want to filter by, such as the quality of each fix
(e.g. number of GPS satellites or the Argos location class), and those
on the behaviour or environment of the animal that you will analyse;
drop those that you will not need. For example, for a file with the date
and time in separate columns and the number of satellites of each fix:

``` r

# not run: the file and its columns are only an example
raw_events <- read.csv("logger_download.csv") %>%
  # keep the columns needed to build the tracks, and the number of satellites
  # of each fix, to filter out poor fixes later
  select(bird_id, date, time, longitude, latitude, satellites)
tt_read_data(
  events = raw_events,
  col_track_id = "bird_id",
  col_coords = c("longitude", "latitude"),
  col_date_time = c("date", "time")
)
```

### Reading several files

Loggers often give one file per animal, or per download. To read them
all, list the files with
[`list.files()`](https://rdrr.io/r/base/list.files.html), read each one,
and bind them into a single table before giving it to
[`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md).
To show this, we first write the example data to one file per bird, in a
temporary directory:

``` r

files_dir <- file.path(tempdir(), "shags_raw")
dir.create(files_dir, showWarnings = FALSE)
shags_raw <- read.csv("data/shag_tracks_raw.csv")
for (bird in unique(shags_raw$bird_id)) {
  write.csv(
    filter(shags_raw, bird_id == bird),
    file.path(files_dir, paste0(bird, ".csv")),
    row.names = FALSE
  )
}
list.files(files_dir)
#> [1] "kb_17.csv" "kb_19.csv" "kb_27.csv" "kb_29.csv" "kb_38.csv" "kb_40.csv"
#> [7] "kb_42.csv" "kb_43.csv" "kb_45.csv"
```

We read all the files, and bind them:

``` r

# the full paths of all the CSV files in the directory
shags_files <- list.files(files_dir, pattern = "\\.csv$", full.names = TRUE)
# read each file, and bind them into a single data frame
shags_all <- lapply(shags_files, read.csv) %>%
  bind_rows()
# then give this data frame to tt_read_data()
shags_from_files <- tt_read_data(
  events = shags_all,
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time"
)
```

If the files do not have a column with the id of the animal, name the
list of data frames with the file names (e.g.
`names(shags_files) <- basename(shags_files)`), and give the name of the
new column to
[`bind_rows()`](https://dplyr.tidyverse.org/reference/bind_rows.html)
with `.id`.

The files must all have the same columns, with the same names: if they
come from different loggers, standardise the formats first before
binding them together. For example, you may need to rename the columns
(use `dplyr`’s
[`rename()`](https://dplyr.tidyverse.org/reference/rename.html)), and
convert their formats such as date-times (see above).

Keep the raw files as they came from the loggers, in a directory of
their own, and never edit them by hand: all the changes should be made
by code, which reads the raw files and writes the processed data to
another directory. The package
[`resrepo`](https://evolecolgroup.github.io/resrepo/) sets up a
repository with this structure (raw data, intermediate data, code and
results), and helps to keep large data files out of git.

### Data from online repositories

Tracking data are often shared through online repositories, each with
its own format.

[Movebank](https://www.movebank.org) data can be downloaded directly
into R as a `move2` object (ready to use with `tidytracks`) using
functions from `move2` (which is loaded with `tidytracks`). You need a
Movebank account, and to accept the licence of each study before
downloading it (see the `move2` article [“Downloading data from
movebank”](https://bartk.gitlab.io/move2/articles/movebank.html), or
[`vignette("movebank", package = "move2")`](https://bartk.gitlab.io/move2/articles/movebank.html)):

``` r

# not run: needs a Movebank account and access to the internet
# store your credentials (once per computer)
movebank_store_credentials("your_username")
# download the GPS locations of a study, by its name or id
albatrosses <- movebank_download_study(
  "Galapagos Albatrosses",
  sensor_type_id = "gps"
)
# or read a file downloaded from the Movebank website
albatrosses <- mt_read("Galapagos Albatrosses.csv")
```

The columns of Movebank data have standard names
(e.g. `gps_satellite_count` and `gps_dop` for the quality of GPS fixes,
which
[`move2utils::mt_filter_gps_quality()`](https://move2universe.github.io/move2utils/reference/mt_filter_gps_quality.html)
uses). As for any other data, order the events by time
([`tt_order_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_order_time.md))
and check them before the analyses.

The BirdLife International [Seabird Tracking
Database](https://www.seabirdtracking.org) gives datasets as CSV files
in a standardised format, with one row per location and all metadata
included: separate date and time columns in GMT, coordinates as
longitude and latitude, and a `track_id` column which depends on the
preprocessing: it may already be split into trips (for central-place
foragers) or by annual cycle stage (for year-round tracks), or may
represent one full deployment. A file downloaded from the database can
be read with:

``` r

# not run: the file is only an example
seabirds <- tt_read_data(
  events = "stdb_download.csv",
  col_track_id = "track_id",
  col_coords = c("longitude", "latitude"),
  col_date_time = c("date_gmt", "time_gmt")
)
```

The columns that have a single value within each track (e.g. `bird_id`,
`sex`, `age`, `breed_stage` and the location of the colony) are moved to
the metadata, while those that change between locations
(e.g. `argos_quality`) stay with the events. Check that the date-times
were parsed correctly, and give `format_date_time` if needed (see
above).

Data received from colleagues may already have been processed, for
example filtered, split into trips, or converted to local time. Ask how
they were processed, and inspect them as shown below before using them.

## Inspecting the raw data

Let us plot the locations of all the events:

``` r

ggplot() +
  geom_event_point(data = shags_tt, aes(colour = bird_id))
```

![](reading_cleaning_files/figure-html/plot_raw-1.png)

All the birds were tracked from a colony in Antarctica, but some events
are on the equator, at 0° longitude and 0° latitude: a point known as
“null island”. Some loggers record a location of (0, 0) when they fail
to get a fix, and missing coordinates can also be turned into zeros when
data are processed.

[`track_summary_health()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_health.md)
gives an overview of the sampling of each track:

``` r

# print all the columns (by default, a tibble only shows the columns that fit
# the width of the console)
track_summary_health(shags_tt) %>% print(width = Inf)
#> # A tibble: 9 × 6
#>   bird_id median_sampling_interval track_duration expected_points actual_points
#>   <fct>                        [s]            [s]           <int>         <int>
#> 1 kb_17                        598          72957             123           123
#> 2 kb_19                        598          78639             134           134
#> 3 kb_27                        299          98369             330           330
#> 4 kb_29                        299          85516             287           218
#> 5 kb_38                        299          35581             120            46
#> 6 kb_40                        300          34985             118            96
#> 7 kb_42                        299          49333             168           168
#> 8 kb_43                        299         109432             367           367
#> 9 kb_45                        299          56810             191           189
#>   proportion_missing
#>                <dbl>
#> 1             0     
#> 2             0     
#> 3             0     
#> 4             0.240 
#> 5             0.617 
#> 6             0.186 
#> 7             0     
#> 8             0     
#> 9             0.0105
```

For each track, we get the median interval between events and the
duration of the track (both in seconds), the number of events expected
given that interval and duration, the actual number of events, and the
proportion of the expected events that are missing. Most birds were
tracked every 5 minutes, but two of them (`kb_17` and `kb_19`) were
tracked every 10 minutes. Most tracks miss only a few events or none,
but `kb_40` misses almost a fifth of them, and `kb_29` and `kb_38` have
long gaps (of 6 hours each), so that they miss about a quarter and about
60% of their events. Note that, at this stage, the failed fixes and the
duplicated records are counted as events, so the proportions of missing
events are underestimated.

### Your own checks

[`track_summary_health()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_health.md)
gives a fixed set of summaries, but it is easy to compute your own. A
tibble of tracks (a `move2` object) is a tibble with one row per event,
so we can add columns to it with
[`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html), group
it by track, or by any other column, with
[`group_by()`](https://dplyr.tidyverse.org/reference/group_by.html), and
summarise each group with
[`summarise()`](https://dplyr.tidyverse.org/reference/summarise.html),
as with any other tibble. The columns that have a single value per track
are in the metadata (see “Events and metadata” above):

``` r

show_meta(shags_tt)
#>   bird_id    sex colony_lon colony_lat logger_model
#> 1   kb_17   male    -68.069    -67.571            B
#> 2   kb_19   male    -68.069    -67.571            B
#> 3   kb_27 female    -68.069    -67.571            A
#> 4   kb_29   male    -68.069    -67.571            A
#> 5   kb_38   male    -68.069    -67.571            A
#> 6   kb_40   male    -68.069    -67.571            A
#> 7   kb_42 female    -68.069    -67.571            A
#> 8   kb_43 female    -68.069    -67.571            A
#> 9   kb_45 female    -68.069    -67.571            A
```

To summarise the events by a column of the metadata, we can turn the
tracks into a plain data frame that includes the metadata (dropping the
geometry, which we do not need here and which would slow down the
summaries). Let us add the interval between each event and the next one
in the same track, with
[`event_interval()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_interval.md):

``` r

shags_intervals <- shags_tt %>%
  # the interval to the next event of the same track (NA for the last event)
  mutate(interval = event_interval(., units = "min")) %>%
  # a plain data frame, with the metadata and without the geometry
  as.data.frame(include_meta = TRUE, drop_geometry = TRUE)
```

A first summary tells us how many birds and events there are for each
model of logger and each sex (a useful first look at any dataset, in
particular if it was processed by someone else):

``` r

shags_intervals %>%
  group_by(logger_model, sex) %>%
  summarise(n_birds = n_distinct(bird_id), n_events = n(), .groups = "drop")
#> # A tibble: 3 × 4
#>   logger_model sex    n_birds n_events
#>   <chr>        <chr>    <int>    <int>
#> 1 A            female       4     1054
#> 2 A            male         3      360
#> 3 B            male         2      257
```

We can then summarise the intervals of each track, choosing the
statistics we are interested in:

``` r

shags_intervals %>%
  group_by(logger_model, bird_id) %>%
  summarise(
    median = median(interval, na.rm = TRUE),
    max = max(interval, na.rm = TRUE),
    # intervals of 0 are duplicated time stamps
    n_zero = sum(interval == as_units(0, "min"), na.rm = TRUE),
    # gaps of more than an hour
    n_gaps = sum(interval > as_units(1, "h"), na.rm = TRUE),
    .groups = "drop"
  )
#> # A tibble: 9 × 6
#>   logger_model bird_id median    max n_zero n_gaps
#>   <chr>        <fct>    [min]  [min]  <int>  <int>
#> 1 A            kb_27     4.98   9.97      3      0
#> 2 A            kb_29     4.98 364.        3      1
#> 3 A            kb_38     4.98 369.        0      1
#> 4 A            kb_40     5     24.9       2      0
#> 5 A            kb_42     4.98   9.95      4      0
#> 6 A            kb_43     4.98   9.98      4      0
#> 7 A            kb_45     4.98   9.98      0      0
#> 8 B            kb_17     9.97  15.0       1      0
#> 9 B            kb_19     9.97  15.0       3      0
```

and plot the distribution of the intervals for each model of logger
(zooming in on intervals shorter than half an hour, to leave out the
long gaps):

``` r

ggplot(
  filter(shags_intervals, !is.na(interval)),
  aes(x = as.numeric(interval))
) +
  geom_histogram(binwidth = 1) +
  facet_wrap(
    ~logger_model,
    ncol = 1, scales = "free_y", labeller = label_both
  ) +
  coord_cartesian(xlim = c(0, 30)) +
  labs(x = "Interval to the next event (min)", y = "Number of intervals")
```

![](reading_cleaning_files/figure-html/intervals_hist-1.png)

The loggers of model A recorded every 5 minutes, and those of model B
every 10 minutes. Longer intervals are missing events, and intervals of
0 are records with the same time stamp as the previous one, which we
deal with below. To group the tracks themselves (rather than a separate
data frame) by a column of the metadata, use
[`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md).

## Removing locations at null island

We find the events at null island from their coordinates:

``` r

# the coordinates (longitude and latitude) of each event
coords <- st_coordinates(shags_tt)
# the events at null island
at_null_island <- coords[, "X"] == 0 & coords[, "Y"] == 0
sum(at_null_island)
#> [1] 38
```

“Null island” is a specific logger error to look out for, especially if
(0, 0) is within your study area, where these locations could be
mistaken for real ones. If you know the expected extent of your tracking
data, a simple filter on the longitude and latitude with `dplyr`s
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html) removes
all the locations outside this extent, including those at null island.
Our shags were all tracked within about 100 km of their colony, so we
could keep only the locations between 66° and 70° W, and between 67° and
68° S:

``` r

# filter to specific latitude and longitude extents
shags_extent <- shags_tt %>%
  filter(
    between(st_coordinates(.)[, "X"], -70, -66),
    between(st_coordinates(.)[, "Y"], -68, -67)
  )
# the number of events outside the extent
nrow(shags_tt) - nrow(shags_extent)
#> [1] 38
```

Here, the events outside the extent are exactly those at null island,
but such a filter would also remove any other impossible location.
Choose the extent generously, so that it does not remove real locations
of animals that travelled further than expected.

We remove the events at null island:

``` r

shags_tt <- shags_tt %>% filter(!at_null_island)
```

To plot the locations around the colony, we use the Lambert azimuthal
equal-area projection centred on the colony from the main vignette:

``` r

shags_crs <- paste0(
  "+proj=laea +lon_0=-68.0 +lat_0=-67.6 ",
  "+units=m +datum=WGS84 +no_defs"
)
```

``` r

ggplot() +
  geom_event_point(data = shags_tt, aes(colour = bird_id)) +
  coord_sf(crs = shags_crs) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](reading_cleaning_files/figure-html/plot_no_null_island-1.png)

All the locations are now around the colony. The failed fixes left gaps
in the tracks:

``` r

track_summary_health(shags_tt) %>% print(width = Inf)
#> # A tibble: 9 × 6
#>   bird_id median_sampling_interval track_duration expected_points actual_points
#>   <fct>                        [s]            [s]           <int>         <int>
#> 1 kb_17                        598          72957             123           122
#> 2 kb_19                        598          78639             133           133
#> 3 kb_27                        299          98369             330           324
#> 4 kb_29                        299          85516             287           214
#> 5 kb_38                        299          35581             120            46
#> 6 kb_40                        300          34985             118            93
#> 7 kb_42                        299          49333             166           163
#> 8 kb_43                        299         109432             367           350
#> 9 kb_45                        299          56810             191           188
#>   proportion_missing
#>                <dbl>
#> 1            0.00813
#> 2            0      
#> 3            0.0182 
#> 4            0.254  
#> 5            0.617  
#> 6            0.212  
#> 7            0.0181 
#> 8            0.0463 
#> 9            0.0157
```

The proportion of missing events has increased for most tracks, in
particular for `kb_43` (from 0 to about 5%), which now has a gap of more
than an hour (we will come back to it when resampling the tracks).

Locations at null island are an extreme case of poor fixes. If the
loggers report the quality of each fix, poor fixes can be removed too:
you can apply your own filtering rules using
[`dplyr::filter()`](https://dplyr.tidyverse.org/reference/filter.html),
or use pre-existing functions, for example:
[`move2utils::mt_filter_gps_quality()`](https://move2universe.github.io/move2utils/reference/mt_filter_gps_quality.html)
removes fixes with fewer than 5 satellites, a dilution of precision
above 10, or an estimated horizontal accuracy above 100 m, from the
columns named as in Movebank (`gps_satellite_count`, `gps_dop` and
`eobs_horizontal_accuracy_estimate`).

## Removing duplicated records

Some records may be duplicated, for example if the data were downloaded
twice from a logger. Many methods require each track to have at most one
location per time stamp, which we can check with
[`mt_has_unique_location_time_records()`](https://bartk.gitlab.io/move2/reference/assertions.html)
from `move2` (which is loaded with `tidytracks`):

``` r

mt_has_unique_location_time_records(shags_tt)
#> [1] FALSE
```

There are duplicated time stamps. Before removing anything, it is worth
looking at the records that share their time stamp with another record
of the same track, to understand why they are duplicated:

``` r

shags_tt %>%
  # group the records by track and time stamp, and keep the groups with more
  # than one record
  group_by(bird_id, date_time) %>%
  filter(n() > 1) %>%
  ungroup()
#> A <move2> with `track_id_column` "bird_id" and `time_column` "date_time"
#> Containing 7 tracks lasting on average 7.81 hours in a
#> Simple feature collection with 30 features and 2 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -68.22461 ymin: -67.57567 xmax: -67.69971 ymax: -67.38128
#> Geodetic CRS:  WGS 84
#> # A tibble: 30 × 3
#>    bird_id date_time                        geometry
#>    <fct>   <dttm>                        <POINT [°]>
#>  1 kb_17   2022-01-04 12:21:45 (-68.06945 -67.57082)
#>  2 kb_17   2022-01-04 12:21:45 (-68.06945 -67.57082)
#>  3 kb_19   2022-01-04 03:51:28 (-67.77999 -67.55789)
#>  4 kb_19   2022-01-04 03:51:28 (-67.77999 -67.55789)
#>  5 kb_19   2022-01-04 08:05:39    (-67.85411 -67.55)
#>  6 kb_19   2022-01-04 08:05:39    (-67.85411 -67.55)
#>  7 kb_19   2022-01-04 16:48:51 (-68.21336 -67.54956)
#>  8 kb_19   2022-01-04 16:48:51 (-68.21336 -67.54956)
#>  9 kb_27   2022-01-04 05:36:36  (-67.71358 -67.5605)
#> 10 kb_27   2022-01-04 05:36:36  (-67.71358 -67.5605)
#> # ℹ 20 more rows
#> Track features:
#>   bird_id    sex colony_lon colony_lat logger_model
#> 1   kb_17   male    -68.069    -67.571            B
#> 2   kb_19   male    -68.069    -67.571            B
#> 3   kb_27 female    -68.069    -67.571            A
#> 4   kb_29   male    -68.069    -67.571            A
#> 5   kb_40   male    -68.069    -67.571            A
#> 6   kb_42 female    -68.069    -67.571            A
#> 7   kb_43 female    -68.069    -67.571            A
```

[`event_flag_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_duplicates.md)
flags, within each track, the records that are copies or subsets of
another record with the same time stamp (`TRUE`), so we can count them:

``` r

sum(event_flag_duplicates(shags_tt))
#> [1] 15
```

Note that, unlike the flags of the cleaning functions such as
[`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md),
which are `TRUE` for the events to keep,
[`event_flag_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_duplicates.md)
is `TRUE` for the duplicates, i.e. the events to remove. It returns one
value per event, so it can be used with
[`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html) to add a
column of flags, or with `filter(x, !event_flag_duplicates(x))`. Its
`criterion` argument chooses which of the records with the same time
stamp are duplicates (see its documentation).

[`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md)
removes the duplicated records, and
[`mt_has_unique_location_time_records()`](https://bartk.gitlab.io/move2/reference/assertions.html)
checks that there are no more duplicates:

``` r

shags_tt <- shags_tt %>% tt_remove_duplicates()
```

``` r

mt_has_unique_location_time_records(shags_tt)
#> [1] TRUE
```

By default (`criterion = "subsets"`),
[`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md)
only removes the records that are identical to (or a subset of) another
record with the same time stamp: a subset is a record whose values are
all either the same as those of the other record or missing, e.g. a
record without a location. In these data, some of the duplicated time
stamps had a second record at null island, which we have already
removed, so all the remaining duplicates were exact copies. When records
with the same time stamp differ (e.g. in their location),
[`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md)
keeps them all and gives a warning: we then have to decide which record
to keep, with `criterion = "first"`, `"last"` or `"sample"`. Records
from different sensors at the same time are not duplicates: give the
column with the sensor to `additional_columns`.

[`event_flag_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_duplicates.md)
and
[`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md)
give the same results as
[`mt_unique()`](https://bartk.gitlab.io/move2/reference/mt_filter_unique.html)
and
[`mt_filter_unique()`](https://bartk.gitlab.io/move2/reference/mt_filter_unique.html)
from `move2` when every record has a location (otherwise, they keep a
record with a location rather than one without), but are much faster on
large datasets.

``` r

track_summary_health(shags_tt) %>% print(width = Inf)
#> # A tibble: 9 × 6
#>   bird_id median_sampling_interval track_duration expected_points actual_points
#>   <fct>                        [s]            [s]           <int>         <int>
#> 1 kb_17                        598          72957             123           121
#> 2 kb_19                        598          78639             133           130
#> 3 kb_27                        299          98369             330           323
#> 4 kb_29                        299          85516             287           211
#> 5 kb_38                        299          35581             120            46
#> 6 kb_40                        300          34985             118            92
#> 7 kb_42                        299          49333             166           160
#> 8 kb_43                        299         109432             367           347
#> 9 kb_45                        299          56810             191           188
#>   proportion_missing
#>                <dbl>
#> 1             0.0163
#> 2             0.0226
#> 3             0.0212
#> 4             0.265 
#> 5             0.617 
#> 6             0.220 
#> 7             0.0361
#> 8             0.0545
#> 9             0.0157
```

The tracks that had duplicated records now have fewer events, and a
higher proportion of missing events (e.g. `kb_42`, from about 1.8% to
3.6%).

## Removing outliers

### Speeds

Locations that are far from the true position of the animal result in
unrealistic speeds. Let us compute the speed of each step (in km/h):

``` r

shags_tt <- shags_tt %>%
  mutate(speed = event_speed(., units = as_units("km/h")))
```

``` r

summary(shags_tt$speed)
#>      Min.   1st Qu.    Median      Mean   3rd Qu.      Max.       NAs 
#>   0.00107   0.09107   0.25455   5.88627   0.76603 518.57498         9
```

and plot it along the tracks:

``` r

ggplot() +
  geom_event_path(data = shags_tt, aes(colour = speed)) +
  facet_wrap(~bird_id) +
  coord_sf(crs = shags_crs) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](reading_cleaning_files/figure-html/plot_speed-1.png)

Some steps are far faster than a shag can fly (the fastest is about 519
km/h, whereas shags have been observed flying at 58 km/h, see the main
vignette).

### Choosing a maximum speed

Speed filters need a maximum speed which you should choose based on
prior knowledge of the species and its typical behaviour, such as from
published literature.

When no published value is available for a species, consider using
[`move2utils::v_phys_estimate()`](https://move2universe.github.io/move2utils/reference/v_phys_estimate.html)
to predict the maximum speed of an animal from its body mass and mode of
locomotion (Hirt et al. 2017). For a flying bird of about 2.5 kg:

``` r

# move2utils takes the mass as a plain number in kg; the prediction is
# printed in both m/s and km/h
move2utils::v_phys_estimate(mass = 2.5, mode = "flying")
#> v_max (allometric, Hirt et al. 2017): 35.13 m/s  (126.48 km/h)
#>   95% parameter CI: [11.79, 58.47] m/s
#>   inputs:  mass = 2.5 kg, mode = flying
#>   source:  Hirt et al. (2017) Nat. Ecol. Evol., doi:10.1038/s41559-017-0241-4
```

This is a ceiling on what an animal of that mass can physically do, and
a published, species-specific value should be preferred when available.

Alternatively,
[`track_suggest_max_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_suggest_max_speed.md)
looks, in each track, for a break in the distribution of speeds that
separates plausible steps from outliers:

``` r

# one suggestion per track (NA if no break is found)
track_suggest_max_speed(shags_tt, units = as_units("km/h"))
#> Units: [km/h]
#>    kb_17    kb_19    kb_27    kb_29    kb_38    kb_40    kb_42    kb_43 
#>       NA       NA 199.4025       NA       NA       NA 145.4633       NA 
#>    kb_45 
#>       NA
```

Data-driven suggestions must always be checked against the biology of
the species. Here, a break is only found in two tracks (`kb_27` and
`kb_42`, the ones with the fastest steps), and the suggested speeds
(about 199 and 145 km/h) are far higher than the speeds at which shags
fly. In the other tracks, no break is found (including `kb_38`, which
hardly moved: where a break exists in such a track, it is more likely to
separate resting from moving than plausible steps from outliers). We use
the maximum speed of 60 km/h from the main vignette.

### Comparing methods to detect outliers

[`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
flags outliers with McConnell’s filter (McConnell et al. 1992), and
[`event_flag_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_outliers.md)
uses one of the methods of `move2utils` (described by Safi 2026); both
return `TRUE` for valid events. Let us compare McConnell’s filter with
three of these methods: a hard speed cap at the same maximum speed, the
detour method (which flags out-and-back spikes) and `mt_clean_track()`,
the default, which combines several methods and iterates until no more
outliers are found. Most of these methods choose their thresholds from
the data, but `move2utils` suggests giving `mt_clean_track()` the top
speed of the animal when it is known (with `v_max`, or with the body
`mass` and `mode` of locomotion, from which it predicts one with
`v_phys_estimate()`): otherwise, it chooses a maximum speed from the
data, which can be too low for animals that alternate between slow and
fast behaviours, such as shags resting at the colony and flying at sea.

``` r

shags_flags <- shags_tt %>%
  mutate(
    # McConnell's filter
    mcconnell = event_flag_mcconnell(., max_speed = as_units(60, "km/h")),
    # a fixed speed cap at the same speed, rather than one chosen from the data
    speed_cap = event_flag_outliers(
      .,
      method = "speed_cap",
      v_max = as_units(60, "km/h"),
      threshold_type = "hard"
    ),
    # ignore spikes with legs shorter than 100 m, to avoid flagging GPS jitter
    # while the birds rest
    detour = event_flag_outliers(
      .,
      method = "detour",
      min_leg = as_units(100, "m")
    ),
    # the default method, with the same maximum speed
    clean_track = event_flag_outliers(., v_max = as_units(60, "km/h"))
  )
```

``` r

# count the events flagged (FALSE) by each method
shags_flags %>%
  as.data.frame(drop_geometry = TRUE) %>%
  summarise(across(c(mcconnell, speed_cap, detour, clean_track), ~ sum(!.x)))
#>   mcconnell speed_cap detour clean_track
#> 1         5        25      3          30
```

The methods flag very different numbers of events. Let us look at where
they are, for three of the birds:

``` r

shags_flags_long <- shags_flags %>%
  filter(bird_id %in% c("kb_27", "kb_42", "kb_45")) %>%
  # project the data (azimuthal equidistant) to avoid distance distortion
  st_transform(paste0(
    "+proj=aeqd +lon_0=-68.0 +lat_0=-67.6 ",
    "+units=m +datum=WGS84 +no_defs"
  )) %>%
  mutate(
    x = st_coordinates(.)[, 1],
    y = st_coordinates(.)[, 2]
  ) %>%
  as.data.frame(drop_geometry = TRUE) %>%
  # one row per event and method, to plot the methods in separate panels
  tidyr::pivot_longer(
    c(mcconnell, speed_cap, detour, clean_track),
    names_to = "method",
    values_to = "valid"
  )
```

``` r

ggplot(shags_flags_long, aes(x, y)) +
  geom_path(colour = "grey60") +
  # flagged events in red
  geom_point(
    data = filter(shags_flags_long, !valid),
    colour = "red",
    size = 1.5
  ) +
  facet_grid(method ~ bird_id, scales = "free") +
  theme(axis.text = element_blank(), axis.ticks = element_blank())
```

![](reading_cleaning_files/figure-html/plot_outliers-1.png)

The speed cap flags the events at both ends of every step faster than 60
km/h, whilst McConnell’s filter, which uses the speeds to the
neighbouring events, flags a single event per spike (the one at the tip,
in `kb_27` and `kb_42`), and keeps steps that are only just too fast.
The fast flight of `kb_45` is flagged by the speed cap,
`mt_clean_track()` and McConnell’s filter, but not by the detour method,
as it is not an out-and-back spike. Whatever the method, look at the
flagged events before removing them.

For more details on detecting outliers, including more advanced methods
such as cleaning different behavioural states within the same track
separately, see the documentation and vignettes of the `move2utils`
package.

### Removing outliers with McConnell’s filter

We remove the outliers with McConnell’s filter, as in the main vignette:

``` r

shags_clean <- shags_tt %>%
  tt_clean_mcconnell(max_speed = as_units(60, "km/h"))
```

``` r

# the number of events removed
nrow(shags_tt) - nrow(shags_clean)
#> [1] 5
```

We recompute the speeds, as removing events changes the steps:

``` r

shags_clean <- shags_clean %>%
  mutate(speed = event_speed(., units = as_units("km/h")))
```

``` r

summary(shags_clean$speed)
#>      Min.   1st Qu.    Median      Mean   3rd Qu.      Max.       NAs 
#>  0.001071  0.090947  0.251546  4.582559  0.755503 79.970152         9
```

``` r

ggplot() +
  geom_event_path(data = shags_clean, aes(colour = speed)) +
  facet_wrap(~bird_id) +
  coord_sf(crs = shags_crs) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](reading_cleaning_files/figure-html/plot_speed_clean-1.png)

The spikes with unrealistic speeds have gone. Note that McConnell’s
filter uses the speeds to the previous and next events, so it can keep a
step that is just above the maximum speed, and can miss one of two
consecutive outliers; recomputing the speeds and running the filter
again would remove the latter.

``` r

track_summary_health(shags_clean) %>% print(width = Inf)
#> # A tibble: 9 × 6
#>   bird_id median_sampling_interval track_duration expected_points actual_points
#>   <fct>                        [s]            [s]           <int>         <int>
#> 1 kb_17                        598          72957             123           121
#> 2 kb_19                        598          78639             133           130
#> 3 kb_27                        299          98369             330           322
#> 4 kb_29                        299          85516             287           211
#> 5 kb_38                        299          35581             120            46
#> 6 kb_40                        300          34985             118            92
#> 7 kb_42                        299          49333             166           159
#> 8 kb_43                        299         109432             367           347
#> 9 kb_45                        299          56810             191           185
#>   proportion_missing
#>                <dbl>
#> 1             0.0163
#> 2             0.0226
#> 3             0.0242
#> 4             0.265 
#> 5             0.617 
#> 6             0.220 
#> 7             0.0422
#> 8             0.0545
#> 9             0.0314
```

Removing the outliers has increased the proportion of missing events, in
particular for `kb_45` (from about 1.6% to 3.1%), from which McConnell’s
filter removed 3 consecutive events (we look at them below).

## Interpolating missing locations

Removing outliers leaves gaps in the tracks. Alternatively, we can keep
the time stamps of the outliers, and move them to a location
interpolated between the previous and the next valid locations. To see
which events are moved, we first flag the outliers:

``` r

shags_flagged <- shags_tt %>%
  mutate(outlier = !event_flag_mcconnell(., max_speed = as_units(60, "km/h")))
```

and then interpolate their locations with `flag_action = "interpolate"`:

``` r

shags_interpolated <- shags_flagged %>%
  tt_clean_mcconnell(
    max_speed = as_units(60, "km/h"),
    flag_action = "interpolate"
  )
```

Now we still have the original number of points - instead of removing
the outliers, we have interpolated their locations:

``` r

nrow(shags_interpolated) == nrow(shags_tt)
#> [1] TRUE
```

Plotting the interpolated events in red:

``` r

ggplot() +
  geom_event_path(data = shags_interpolated, colour = "grey60") +
  geom_event_point(
    data = filter(shags_interpolated, outlier),
    colour = "red"
  ) +
  facet_wrap(~bird_id) +
  coord_sf(crs = shags_crs) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](reading_cleaning_files/figure-html/plot_interpolated-1.png)

Look at `kb_45`: McConnell’s filter flagged 3 consecutive events, and
interpolation moved them only slightly (by less than 200 m, as they were
already almost on a straight line). Let us compare the speeds along this
stretch before and after interpolation:

``` r

shags_interpolated %>%
  # speed holds the speeds before interpolation
  mutate(speed_interpolated = event_speed(., units = as_units("km/h"))) %>%
  filter(
    bird_id == "kb_45",
    date_time >= as.POSIXct("2022-12-31 01:44", tz = "UTC"),
    date_time <= as.POSIXct("2022-12-31 02:05", tz = "UTC")
  ) %>%
  as.data.frame(drop_geometry = TRUE) %>%
  select(date_time, outlier, speed, speed_interpolated)
#>             date_time outlier           speed speed_interpolated
#> 1 2022-12-31 01:44:43   FALSE 79.99439 [km/h]    79.96942 [km/h]
#> 2 2022-12-31 01:49:40    TRUE 79.98423 [km/h]    79.96991 [km/h]
#> 3 2022-12-31 01:54:39    TRUE 79.99213 [km/h]    79.97040 [km/h]
#> 4 2022-12-31 01:59:38    TRUE 79.96942 [km/h]    79.97088 [km/h]
#> 5 2022-12-31 02:04:36   FALSE 17.98189 [km/h]    17.98189 [km/h]
```

These events are not spikes: the bird was flying back to the colony at a
steady 80 km/h. Interpolation did not make it any slower, as the valid
events on either side of the run are about 26.5 km and 20 minutes apart:
whatever its path, the bird must have flown faster than our maximum
speed. These are likely to be good data. GPS loggers measure the speed
over the ground, which includes the wind, so a shag flying with a
tailwind can be much faster than its usual flight speed, and 60 km/h is
too low a maximum for this flight. By contrast, the detour method, which
looks for out-and-back spikes rather than fast steps, flagged none of
these events. The single events flagged in `kb_27` and `kb_42` (with
steps of over 400 km/h) are of a different kind: they are out-and-back
spikes, which are likely to be errors. Removing the events of `kb_45`,
as we did above, is no better than interpolating: it leaves a single
step across the gap, the fastest (80 km/h) in `shags_clean`. So, before
removing or interpolating outliers, check that they are not real
movements; if they are, use a higher maximum speed, or a method that
does not rely on speed alone.

[`tt_clean_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_outliers.md)
interpolates outliers in the same way:

``` r

shags_interpolated_cap <- shags_tt %>%
  tt_clean_outliers(
    method = "speed_cap",
    v_max = as_units(60, "km/h"),
    threshold_type = "hard",
    # move the outliers to an interpolated location, rather than removing them
    flag_action = "interpolate"
  )
```

With `flag_action = "null"`, both functions keep the time stamps of the
outliers but leave them without a location, which can be interpolated
later with
[`move2::mt_interpolate()`](https://bartk.gitlab.io/move2/reference/mt_interpolate.html).

## Resampling tracks to a regular interval

After cleaning, the intervals between events are irregular:

``` r

summary(event_interval(shags_clean, units = as_units("min")))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.     NAs 
#>   4.917   4.967   4.983   6.459   5.017 368.783       9
```

Most intervals are about 5 or 10 minutes, the two sampling schedules of
the loggers, but the failed fixes and the outliers that we removed left
longer intervals, and some tracks have gaps of several hours (the `NA`s
are the last event of each track). Many analyses need regular tracks,
with the same interval between all events.
[`tt_regular_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_regular_time.md)
resamples each track at a regular interval, interpolating the locations
along the track. Let us resample all the tracks every 10 minutes:

``` r

shags_regular <- shags_clean %>%
  tt_regular_time(interval = as_units(10, "min"))
```

``` r

track_summary_health(shags_regular) %>% print(width = Inf)
#> # A tibble: 9 × 6
#>   bird_id median_sampling_interval track_duration expected_points actual_points
#>   <fct>                        [s]            [s]           <int>         <int>
#> 1 kb_17                        600          72600             122           122
#> 2 kb_19                        600          78600             132           132
#> 3 kb_27                        600          97800             164           164
#> 4 kb_29                        600          85200             143           143
#> 5 kb_38                        600          35400              60            60
#> 6 kb_40                        600          34800              59            59
#> 7 kb_42                        600          49200              83            83
#> 8 kb_43                        600         109200             183           183
#> 9 kb_45                        600          56400              95            95
#>   proportion_missing
#>                <dbl>
#> 1                  0
#> 2                  0
#> 3                  0
#> 4                  0
#> 5                  0
#> 6                  0
#> 7                  0
#> 8                  0
#> 9                  0
```

All tracks now have an event every 10 minutes (600 seconds), and no
missing events. Let us compare the original (black) and resampled (red)
events of `kb_43`:

``` r

ggplot() +
  geom_event_point(
    data = filter(shags_clean, bird_id == "kb_43"),
    size = 0.5
  ) +
  geom_event_point(
    data = filter(shags_regular, bird_id == "kb_43"),
    colour = "red"
  ) +
  coord_sf(crs = shags_crs) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
```

![](reading_cleaning_files/figure-html/plot_regular-1.png)

The resampled events follow the track, but they also fill, with a
straight line, the gap of about 70 minutes left by the failed fixes of
`kb_43`. A straight line is a reasonable guess for short gaps, but the
longer the gap, the less likely it is to be the path that the bird took.
`max_time_lag` sets the longest gap to interpolate over; no events are
created in longer gaps:

``` r

shags_regular <- shags_clean %>%
  tt_regular_time(
    interval = as_units(10, "min"),
    max_time_lag = as_units(1, "h")
  )
```

``` r

ggplot() +
  geom_event_point(
    data = filter(shags_clean, bird_id == "kb_43"),
    size = 0.5
  ) +
  geom_event_point(
    data = filter(shags_regular, bird_id == "kb_43"),
    colour = "red"
  ) +
  coord_sf(crs = shags_crs) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
```

![](reading_cleaning_files/figure-html/plot_regular_max_lag-1.png)

``` r

track_summary_health(shags_regular) %>% print(width = Inf)
#> # A tibble: 9 × 6
#>   bird_id median_sampling_interval track_duration expected_points actual_points
#>   <fct>                        [s]            [s]           <int>         <int>
#> 1 kb_17                        600          72600             122           122
#> 2 kb_19                        600          78600             132           132
#> 3 kb_27                        600          97800             164           164
#> 4 kb_29                        600          85200             143           106
#> 5 kb_38                        600          35400              60            23
#> 6 kb_40                        600          34800              59            59
#> 7 kb_42                        600          49200              83            83
#> 8 kb_43                        600         109200             183           176
#> 9 kb_45                        600          56400              95            95
#>   proportion_missing
#>                <dbl>
#> 1             0     
#> 2             0     
#> 3             0     
#> 4             0.259 
#> 5             0.617 
#> 6             0     
#> 7             0     
#> 8             0.0383
#> 9             0
```

The gaps longer than one hour are now missing events again: about a
quarter of the events of `kb_29` and about 60% of those of `kb_38`, and
a few events of `kb_43`. Each track is resampled from its first event,
so the time stamps of different tracks do not match; with
`snap_times = TRUE`, all tracks are resampled at whole multiples of the
interval (e.g. at 10:00, 10:10, 10:20…), so that tracks recorded at the
same time share their time stamps.

### Thinning tracks

[`tt_regular_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_regular_time.md)
creates new locations by interpolation. To keep the original locations
instead,
[`tt_thin_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_thin_time.md)
keeps the largest subset of events whose intervals are within a
tolerance of the target interval (by default, a tenth of it). It
requires the suggested package `move2utils`. We thin all the tracks to
10 minutes:

``` r

# keep events 10 minutes apart (9 to 11 minutes, with the default tolerance)
shags_10min <- shags_clean %>%
  tt_thin_time(interval = as_units(10, "min"))
```

``` r

# the intervals between the events kept
summary(event_interval(shags_10min, units = as_units("min")))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.     NAs 
#>   9.883   9.950   9.967  11.524   9.983 373.767       9
```

The longer intervals are gaps in the data, which thinning never bridges.
No interval is shorter than 9 minutes. By contrast,
[`mt_filter_per_interval()`](https://bartk.gitlab.io/move2/reference/mt_filter_per_interval.html)
from `move2` keeps one event per window of time (e.g. with
`unit = "10 min"`), but, as the windows are aligned on the clock (10:00,
10:10, …), two events kept in consecutive windows can be much less than
10 minutes apart.
[`tt_thin_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_thin_distance.md)
thins tracks by the distance travelled along them (it requires the
suggested package `move2utils`; see its help page).

## Summary

A typical workflow to read and clean tracking data is:

1.  read the data with
    [`tt_read_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_read_data.md),
    checking that the date-times have been parsed correctly (and giving
    `format_date_time` if needed);
2.  order the events by time within each track with
    [`tt_order_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_order_time.md);
3.  remove impossible locations (e.g. those at “null island”), and, if
    the loggers report the quality of each fix, the poor fixes
    (e.g. with
    [`move2utils::mt_filter_gps_quality()`](https://move2universe.github.io/move2utils/reference/mt_filter_gps_quality.html));
4.  remove duplicated records with
    [`tt_remove_duplicates()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_remove_duplicates.md);
5.  remove, or interpolate, outliers with
    [`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
    or
    [`tt_clean_outliers()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_outliers.md),
    giving the top speed of the animal when it is known, and checking
    that the flagged events are not real movements;
6.  if needed, resample the tracks at a regular interval with
    [`tt_regular_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_regular_time.md),
    or thin them with
    [`tt_thin_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_thin_time.md).

After each step, plots and
[`track_summary_health()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_health.md)
help to check what has changed.

## References

Hirt, M. R., Jetz, W., Rall, B. C. & Brose, U. (2017). A general scaling
law reveals why the largest animals are not the fastest. *Nature Ecology
& Evolution*, 1, 1116-1122.

McConnell, B. J., Chambers, C. & Fedak, M. A. (1992). Foraging ecology
of southern elephant seals in relation to the bathymetry and
productivity of the Southern Ocean. *Antarctic Science*, 4, 393-398.

Safi, K. (2026). Self-thresholding hierarchical outlier-detection for
animal movement tracks. *bioRxiv*.
<https://doi.org/10.64898/2026.07.11.737894>

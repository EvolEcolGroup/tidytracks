test_that("tt_read_data throws error if NAs in events table", {
  example_df <- data.frame(
    track_id = c(1, 1, 2, 2),
    lon = c(10, NA, 20, 21),
    lat = c(50, 51, NA, 52),
    date_time = c(
      "2024-01-01 12:00:00",
      "2024-01-01 12:10:00",
      "2024-01-02 13:00:00",
      "2024-01-02 13:10:00"
    )
  )
  expect_error(
    tt_read_data(
      events = example_df,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = paste0(
      "Column lon contains missing values (NAs). Please remove or ",
      "impute these before proceeding."
    ),
    fixed = TRUE
  )
})

# test with events CSV and meta CSV
test_that("tt_read_data works with events CSV and meta CSV", {
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_simple.csv"),
    meta = test_path("testdata/test_tt_read_data_meta.csv"),
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))
  # Check that the meta data is correctly populated
  expect_true(length(names(show_meta(example_tt))) == 4)
  # expect that the meta data has the correct columns
  expect_true(
    all(
      c("track_id", "age", "sex", "location") %in%
        names(show_meta(example_tt))
    )
  )
})

# test with events CSV only, simple version
#   (shouldn't make any extra metadata)
test_that("tt_read_data works with events CSV and no meta", {
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_simple.csv"),
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))
  # Check that the meta data is correctly populated
  expect_true(length(names(show_meta(example_tt))) == 1)
  # expect that the meta data has the correct columns
  expect_true(
    all(
      c("track_id") %in%
        names(show_meta(example_tt))
    )
  )
})

# test with events CSV only, verbose version
#   (should move extra columns to metadata)
test_that("tt_read_data works with verbose events CSV and no meta", {
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_verbose.csv"),
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))
  # Check that the meta data is correctly populated
  expect_true(length(names(show_meta(example_tt))) == 4)
  # expect that the meta data has the correct columns
  expect_true(
    all(
      c("track_id", "age", "sex", "location") %in%
        names(show_meta(example_tt))
    )
  )
})

# test with events dataframe only, simple version
#   (shouldn't make any extra metadata)
test_that("tt_read_data works with events dataframe", {
  df <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))

  example_tt <- tt_read_data(
    events = df,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))
  # Check that the meta data is correctly populated
  expect_true(length(names(show_meta(example_tt))) == 1)
  # expect that the meta data has the correct columns
  expect_true(
    all(
      c("track_id") %in%
        names(show_meta(example_tt))
    )
  )
})


# test with events dataframe and meta dataframe
test_that("tt_read_data works with dataframes for both events and meta", {
  df <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  df_meta <- read.csv(test_path("testdata/test_tt_read_data_meta.csv"))

  example_tt <- tt_read_data(
    events = df,
    meta = df_meta,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))
  # Check that the meta data is correctly populated
  expect_true(length(names(show_meta(example_tt))) == 4)
  # expect that the meta data has the correct columns
  expect_true(
    all(
      c("track_id", "age", "sex", "location") %in%
        names(show_meta(example_tt))
    )
  )
})


# test with events dataframe only, verbose version
#   (should move extra columns to metadata)
test_that("tt_read_data works with verbose events dataframe and no meta", {
  df <- read.csv(test_path("testdata/test_tt_read_data_verbose.csv"))

  example_tt <- tt_read_data(
    events = df,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))
  # Check that the meta data is correctly populated
  expect_true(length(names(show_meta(example_tt))) == 4)
  # expect that the meta data has the correct columns
  expect_true(
    all(
      c("track_id", "age", "sex", "location") %in%
        names(show_meta(example_tt))
    )
  )
})

# test with events CSV with separate date and time fields
test_that("tt_read_data combines separate CSV date and time fields", {
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_separate_date_time.csv"),
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = c("date", "time")
  )

  # NB. when tt_read_data is given separate date and time columns, it combines
  # them into a single date_time column in the resulting object.

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))

  # check that the date and time in the first row are correct
  expect_equal(
    example_tt$date_time[1],
    as.POSIXct(
      "2024-01-01 12:00:00",
      format = "%Y-%m-%d %H:%M:%S",
      tz = "UTC"
    )
  )

  # another column called date_time would be replaced: an error
  events <- read.csv(
    test_path("testdata/test_tt_read_data_separate_date_time.csv")
  )
  events$date_time <- "a column of the user"
  expect_error(
    tt_read_data(
      events = events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = c("date", "time")
    ),
    regexp = paste0(
      "The events already have a column 'date_time', which would be ",
      "replaced by the date-times combined from 'date' and 'time'"
    ),
    fixed = TRUE
  )
})

# test errors if you try to parse a dataframe that doesn't have the correct
# fields
test_that("tt_read_data gives errors for missing or incorrect fields", {
  # no track_id field
  df_no_id <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  df_no_id$track_id <- NULL
  expect_error(
    tt_read_data(
      events = df_no_id,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "Column track_id not found in the events data."
  )

  # no date_time field
  df_no_date_time <- read.csv(test_path(
    "testdata/test_tt_read_data_simple.csv"
  ))
  df_no_date_time$date_time <- NULL
  expect_error(
    tt_read_data(
      events = df_no_date_time,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "Column date_time not found in the events data."
  )

  # no coord field
  df_no_coords <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  df_no_coords$lon <- NULL
  expect_error(
    tt_read_data(
      events = df_no_coords,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "Columns lon, lat not found in the events data."
  )

  # no track_id field in meta
  df <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  df_meta_no_id <- read.csv(test_path("testdata/test_tt_read_data_meta.csv"))
  df_meta_no_id$track_id <- NULL

  expect_error(
    tt_read_data(
      events = df,
      meta = df_meta_no_id,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "Column track_id not found in the meta data."
  )

  # date_time not given as a character of length 1 or 2
  df <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  expect_error(
    tt_read_data(
      events = df,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = c("date_time", "extra", "field")
    ),
    "col_date_time must be a character vector of length 1 or 2."
  )
})


# test with un-parse-able date_time field(s)

test_that("tt_read_data gives error for un-parse-able date_time field(s)", {
  # with date_time that's just another character string
  df_bad_date_time <- read.csv(test_path(
    "testdata/test_tt_read_data_simple.csv"
  ))
  df_bad_date_time$date_time <- "not a date"
  expect_error(
    tt_read_data(
      events = df_bad_date_time,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = "Failed to parse date-time field(s) 'date_time'",
    fixed = TRUE
  )

  # with multiple different date_time formats in the same field
  df_bad_date_time <- read.csv(test_path(
    "testdata/test_tt_read_data_simple.csv"
  ))
  df_bad_date_time$date_time[2] <- "01/01/2024 12:10" # different format
  expect_error(
    tt_read_data(
      events = df_bad_date_time,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = "Failed to parse date-time field(s) 'date_time'",
    fixed = TRUE
  )

  # test for separate date and time fields where one is bad
  df_diff_date_time <- read.csv(test_path(
    "testdata/test_tt_read_data_separate_date_time.csv"
  ))
  df_diff_date_time$date[2] <- "not a date" # not parse-able
  expect_error(
    tt_read_data(
      events = df_diff_date_time,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = c("date", "time")
    ),
    regexp = "Failed to parse date-time field(s) 'date', 'time'",
    fixed = TRUE
  )
})


# test with different but parse-able date_time field(s)
test_that("tt_read_data works with a variety of date_time field(s) formats", {
  # test with date_time formats starting with dd instead of yyyy
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_diff_date_times.csv"),
    col_track_id = "trackid",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time_posix"
  )
  expect_s3_class(example_tt, "move2")
  expect_equal(
    # check first date_time parsed correctly
    example_tt$date_time_posix[1],
    as.POSIXct("2008-02-12 14:30:00", format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
  )
  expect_equal(
    colnames(example_tt),
    c("trackid", "date_time_posix", "geometry")
  )

  # check it works on separate date and time fields with different formats
  df_diff_date_time <- read.csv(test_path(
    "testdata/test_tt_read_data_separate_date_time.csv"
  ))
  df_diff_date_time$date <- "01/01/2024" # different date format
  example_tt <- tt_read_data(
    events = df_diff_date_time,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = c("date", "time")
  )
  expect_s3_class(example_tt, "move2")
  expect_equal(
    example_tt$date_time[2],
    as.POSIXct("2024-01-01 12:10:00", format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
  )
})


test_that("tt_read_data reads 2-digit years in auto-detected formats", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ))
  }
  expected <- as.POSIXct(
    c("2024-01-15 13:45:30", "2024-02-01 14:45:00"),
    tz = "UTC"
  )

  expect_equal(
    read_date_times(c("15/01/24 13:45:30", "01/02/24 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("15-01-24 13:45:30", "01-02-24 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("15/01/24 13:45", "01/02/24 14:45")),
    expected - c(30, 0)
  )
  # 4-digit years are still read as before
  expect_equal(
    read_date_times(c("15/01/2024 13:45:30", "01/02/2024 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("2024/01/15 13:45:30", "2024/02/01 14:45:00")),
    expected
  )
})

test_that("tt_read_data does not drop seconds of auto-detected times", {
  # only some of the times have seconds: no format matches all of them (a
  # format without seconds would parse them, but drop the seconds)
  events <- data.frame(
    track_id = "a",
    lon = 1:3,
    lat = 0,
    date_time = c(
      "2024-01-15 13:45:30",
      "2024-01-15 13:46",
      "2024-01-15 13:47:59"
    )
  )
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = "Failed to parse date-time field(s) 'date_time'",
    fixed = TRUE
  )
})

test_that("tt_read_data does not ignore the end of auto-detected values", {
  # strptime() ignores any characters after its format: anything after the
  # time, other than a UTC designator or offset, must give an error
  for (end in c(" CEST", "abc", " +02:00 BST", ".")) {
    events <- data.frame(
      track_id = "a",
      lon = 1:2,
      lat = 0,
      date_time = paste0(c("2024-07-15 13:45:30", "2024-07-16 14:45:00"), end)
    )
    expect_error(
      tt_read_data(
        events,
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time"
      ),
      regexp = "Failed to parse date-time field(s) 'date_time'",
      fixed = TRUE
    )
  }
})

test_that("tt_read_data gives examples of date-times it cannot detect", {
  events <- data.frame(
    track_id = "a",
    lon = 1:3,
    lat = 0,
    date_time = c("2024-07-15 13:45:30", "2024-07-16 14:45:00 CEST", "15 July")
  )
  # values in none of the formats
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = paste0(
      "not in any of the formats that are detected automatically: ",
      "'2024-07-16 14:45:00 CEST', '15 July'"
    ),
    fixed = TRUE
  )
  # values in different formats (DMY and MDY)
  events$date_time <- c(
    "15/01/2024 13:45",
    "01/15/2024 13:45",
    "16/01/2024 9:45"
  )
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = paste0(
      "not all in the same format ",
      "(e.g. '15/01/2024 13:45' and '01/15/2024 13:45')"
    ),
    fixed = TRUE
  )
  # values in a format, but not valid dates or times, and values with an
  # offset from UTC, or an hour of the 12-hour clock, that is not valid
  for (case in list(
    c("2024-02-30 13:45", "not valid dates or times: '2024-02-30 13:45'"),
    c("2024-02-01 25:45", "not valid dates or times: '2024-02-01 25:45'"),
    c(
      "2024-02-01T13:45+25:00",
      "offset from UTC that is not valid: '2024-02-01T13:45+25:00'"
    ),
    c(
      "2/1/2024 13:45 PM",
      "AM or PM, but not an hour from 1 to 12: '2/1/2024 13:45 PM'"
    ),
    # not AM or PM, and AM or PM without minutes: in no format
    c(
      "2024-02-01 13:45 Europe/Amsterdam",
      "not in any of the formats that are detected automatically: ",
      "'2024-02-01 13:45 Europe/Amsterdam'"
    ),
    c(
      "2024-02-01 1 PM",
      "not in any of the formats that are detected automatically: ",
      "'2024-02-01 1 PM'"
    )
  )) {
    events$date_time <- c("2024-01-15 13:45", case[1], "2024-03-01 13:45")
    expect_error(
      tt_read_data(
        events,
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time"
      ),
      regexp = paste0(case[-1], collapse = ""),
      fixed = TRUE
    )
  }
})

test_that("tt_read_data gives an error for numeric date-times", {
  # Excel dates, seconds since 1970, and date-times without separators
  for (date_times in list(
    c(45306.573, 45323.615),
    c(1705326330, 1706798700),
    c(20240115134530, 20240201144500)
  )) {
    events <- data.frame(
      track_id = "a",
      lon = 1:2,
      lat = 0,
      date_time = date_times
    )
    expect_error(
      tt_read_data(
        events,
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time"
      ),
      regexp = "Column 'date_time' has numbers rather than date-times",
      fixed = TRUE
    )
  }
})

test_that("tt_read_data keeps the instants of date-times", {
  date_times <- as.POSIXlt(
    c("2024-07-15 13:45:30", "2024-07-16 14:45:00"),
    tz = "Europe/London"
  )
  events <- data.frame(track_id = "a", lon = 1:2, lat = 0)
  # POSIXlt (kept by $<-) and POSIXct date-times, in another time zone, with
  # or without a format (which is for text)
  for (date_times in list(date_times, as.POSIXct(date_times))) {
    events$date_time <- date_times
    for (format_date_time in list(NULL, "%Y-%m-%d %H:%M:%S")) {
      read <- event_time(tt_read_data(
        events,
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time",
        format_date_time = format_date_time
      ))
      expect_equal(as.numeric(read), as.numeric(as.POSIXct(date_times)))
      expect_equal(attr(read, "tzone"), "UTC")
    }
  }
  # dates are midnight in time_zone
  events$date_time <- as.Date(c("2024-07-15", "2024-07-16"))
  read <- event_time(tt_read_data(
    events,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time",
    time_zone = "Europe/London"
  ))
  expect_equal(
    format(read, "%Y-%m-%d %H:%M:%S %Z"),
    c("2024-07-15 00:00:00 BST", "2024-07-16 00:00:00 BST")
  )
  # values that are not text, dates or date-times
  events$date_time <- c(TRUE, FALSE)
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = "its values are of class 'logical'",
    fixed = TRUE
  )
})

test_that("tt_read_data gives an error for unknown time zones", {
  events <- data.frame(
    track_id = "a",
    lon = 1:2,
    lat = 0,
    date_time = c("2024-07-15 13:45:30", "2024-07-16 14:45:00")
  )
  # R would read the date-times in UTC, without a warning
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      time_zone = "Europe/Lodnon"
    ),
    regexp = "time_zone 'Europe/Lodnon' is not a known time zone",
    fixed = TRUE
  )
})

test_that("tt_read_data warns about times that do not exist in time_zone", {
  # 01:30 did not exist in London on 31 March 2024, when the clocks went from
  # 01:00 GMT to 02:00 BST: it is read in GMT, on all platforms, with its
  # fraction of a second
  events <- data.frame(
    track_id = "a",
    lon = 1:3,
    lat = 0,
    date_time = c(
      "2024-03-31 00:30:00",
      "2024-03-31 01:30:00",
      "2024-03-31 01:45:30.75"
    )
  )
  for (format_date_time in list(NULL, "%Y-%m-%d %H:%M:%OS")) {
    expect_warning(
      read <- event_time(tt_read_data(
        events,
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time",
        format_date_time = format_date_time,
        time_zone = "Europe/London"
      )),
      regexp = paste0(
        "2 date-time(s) do not exist in time zone 'Europe/London', as the ",
        "clocks skip them when they go forward (e.g. '2024-03-31 01:30:00')"
      ),
      fixed = TRUE
    )
    expect_equal(
      as.numeric(read),
      as.numeric(as.POSIXct(events$date_time, tz = "UTC")),
      tolerance = 0
    )
  }
  # Samoa skipped 30 December 2011, when it went from UTC-10 to UTC+14: a gap
  # of a whole day, read at UTC-10
  events$date_time <- c(
    "2011-12-29 12:00:00",
    "2011-12-30 12:00:00",
    "2011-12-31 18:00:00"
  )
  expect_warning(
    read <- event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      time_zone = "Pacific/Apia"
    )),
    regexp = "1 date-time(s) do not exist in time zone 'Pacific/Apia'",
    fixed = TRUE
  )
  expect_equal(
    format(read, "%Y-%m-%d %H:%M:%S", tz = "UTC"),
    c("2011-12-29 22:00:00", "2011-12-30 22:00:00", "2011-12-31 04:00:00")
  )
})

test_that("tt_read_data reads times that happen twice as the first", {
  # 01:30 happened twice in London on 27 October 2024, at 00:30 UTC (BST),
  # then at 01:30 UTC (GMT): it is read as the first, whatever the date-time
  # before it (with glibc, as.POSIXct() took the offset of the one before)
  for (before in c("2024-07-01 12:00:00", "2024-12-01 12:00:00")) {
    events <- data.frame(
      track_id = "a",
      lon = 1:2,
      lat = 0,
      date_time = c(before, "2024-10-27 01:30:00")
    )
    for (format_date_time in list(NULL, "%Y-%m-%d %H:%M:%S")) {
      expect_warning(
        read <- event_time(tt_read_data(
          events,
          col_track_id = "track_id",
          col_coords = c("lon", "lat"),
          col_date_time = "date_time",
          format_date_time = format_date_time,
          time_zone = "Europe/London"
        )),
        regexp = paste0(
          "1 date-time(s) happen twice in time zone 'Europe/London', as the ",
          "clocks go back (e.g. '2024-10-27 01:30:00')"
        ),
        fixed = TRUE
      )
      expect_contains(
        format(read, "%Y-%m-%d %H:%M", tz = "UTC"),
        "2024-10-27 00:30"
      )
    }
  }
  # the offsets a day after 9999-12-31 cannot be found: no error
  events$date_time <- c("2024-07-01 12:00:00", "9999-12-31 12:00:00")
  read <- event_time(tt_read_data(
    events,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time",
    time_zone = "Europe/London"
  ))
  expect_contains(
    format(read, "%Y-%m-%d %H:%M %Z"),
    "9999-12-31 12:00 GMT"
  )
})

test_that("tt_read_data auto-detects ISO 8601 date_time formats", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ))
  }
  expected <- as.POSIXct(
    c("2024-01-15 13:45:30", "2024-02-01 14:45:00"),
    tz = "UTC"
  )

  # with "Z" for UTC
  expect_equal(
    read_date_times(c("2024-01-15T13:45:30Z", "2024-02-01T14:45:00Z")),
    expected
  )
  # without "Z"
  expect_equal(
    read_date_times(c("2024-01-15T13:45:30", "2024-02-01T14:45:00")),
    expected
  )
  # fractional seconds are kept (tolerance = 0, as the default tolerance of
  # expect_equal() is relative, about 25 seconds for date-times of 2024)
  expect_equal(
    read_date_times(c("2024-01-15T13:45:30.5Z", "2024-02-01T14:45:00Z")),
    expected + c(0.5, 0),
    tolerance = 0
  )
  # without seconds, with and without "Z"
  expect_equal(
    read_date_times(c("2024-01-15T13:45Z", "2024-02-01T14:45")),
    expected - c(30, 0)
  )
})

test_that("tt_read_data reads offsets from UTC of auto-detected formats", {
  read_date_times <- function(date_times, time_zone = "UTC") {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      time_zone = time_zone
    ))
  }
  expected <- as.POSIXct(
    c("2024-01-15 11:45:30", "2024-02-01 12:45:00"),
    tz = "UTC"
  )

  # the date-times are moved by their offset, in any of its ISO 8601 forms
  for (offset in c("+02:00", "+0200", "+02")) {
    expect_equal(
      read_date_times(
        paste0(c("2024-01-15T13:45:30", "2024-02-01T14:45:00"), offset)
      ),
      expected
    )
  }
  # negative offsets with minutes, also after a space (as written by Python)
  expect_equal(
    read_date_times(c("2024-01-15 08:15:30-03:30", "2024-02-01 09:15:00-0330")),
    expected
  )
  # the offset can change within a track (e.g. with daylight saving time)
  expect_equal(
    read_date_times(
      c("2024-03-31T00:30:00+00:00", "2024-03-31T02:30:00+01:00")
    ),
    as.POSIXct(c("2024-03-31 00:30:00", "2024-03-31 01:30:00"), tz = "UTC")
  )
  # date-times in UTC ("Z", or "UTC" as written by tt_write_data()) stay in
  # UTC whatever time_zone, which is used for those without an offset, and to
  # show them all
  in_london <- read_date_times(
    c("2024-07-15T13:45:30Z", "2024-07-15T15:45:00"),
    time_zone = "Europe/London"
  )
  expect_equal(attr(in_london, "tzone"), "Europe/London")
  expect_equal(
    as.numeric(in_london),
    as.numeric(as.POSIXct(
      c("2024-07-15 13:45:30", "2024-07-15 14:45:00"),
      tz = "UTC"
    ))
  )
  expect_equal(
    read_date_times(
      c("2024-07-15 13:45:30 UTC", "2024-07-15 15:45:00 UTC"),
      time_zone = "Europe/London"
    ),
    as.POSIXct(
      c("2024-07-15 14:45:30", "2024-07-15 16:45:00"),
      tz = "Europe/London"
    )
  )
  # an offset that is not valid gives an error
  expect_error(
    read_date_times(
      c("2024-01-15T13:45:30+25:00", "2024-02-01T14:45:00+02:00")
    ),
    regexp = paste0(
      "these values have an offset from UTC that is not valid: ",
      "'2024-01-15T13:45:30+25:00'"
    ),
    fixed = TRUE
  )
})

test_that("tt_read_data reads auto-detected times of the 12-hour clock", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ))
  }

  # as written by spreadsheets in the United States; 12 AM is midnight
  expect_equal(
    read_date_times(
      c("1/15/2024 1:45:30 PM", "2/1/2024 12:05:00 AM", "2/1/2024 12:45:00 PM")
    ),
    as.POSIXct(
      c("2024-01-15 13:45:30", "2024-02-01 00:05:00", "2024-02-01 12:45:00"),
      tz = "UTC"
    )
  )
  # in lower case, with or without dots or a space, without seconds, and with
  # an offset from UTC
  expect_equal(
    read_date_times(c("15/01/2024 1:45pm", "01/02/2024 2:45 p.m. +01:00")),
    as.POSIXct(c("2024-01-15 13:45:00", "2024-02-01 13:45:00"), tz = "UTC")
  )
  # hours above 12 are not in the 12-hour clock
  expect_error(
    read_date_times(c("2024-01-15 13:45:30 PM", "2024-02-01 2:45:00 PM")),
    regexp = paste0(
      "these values have AM or PM, but not an hour from 1 to 12: ",
      "'2024-01-15 13:45:30 PM'"
    ),
    fixed = TRUE
  )
})

test_that("tt_read_data reads other forms of ISO 8601 date-times", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ))
  }
  expected <- as.POSIXct(
    c("2024-01-15 13:45:30.5", "2024-02-01 14:45:00"),
    tz = "UTC"
  )

  # "T" and "Z" in lower case (as RFC 3339 allows), and a comma before the
  # fraction of a second (as ISO 8601 prefers)
  expect_equal(
    read_date_times(c("2024-01-15t13:45:30,5z", "2024-02-01t14:45:00z")),
    expected,
    tolerance = 0
  )
  # with a "T" or a space in the same column
  expect_equal(
    read_date_times(c("2024-01-15T13:45:30.5Z", "2024-02-01 14:45:00")),
    expected,
    tolerance = 0
  )
  # the fraction after a comma is not dropped in other formats either
  expect_equal(
    read_date_times(c("15/01/2024 13:45:30,5", "01/02/2024 14:45:00")),
    expected,
    tolerance = 0
  )
  # the basic format, without separators
  expect_equal(
    read_date_times(c("20240115T134530,5Z", "20240201T164500+0200")),
    expected,
    tolerance = 0
  )
  expect_equal(
    read_date_times(c("20240115T1345", "20240201t1445z")),
    expected - c(30.5, 0)
  )
})

test_that("tt_read_data does not drop seconds of auto-detected ISO 8601", {
  events <- data.frame(
    track_id = "a",
    lon = 1:2,
    lat = 0,
    date_time = c("2024-01-15T13:45:30Z", "2024-01-15T13:46Z")
  )
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = "Failed to parse date-time field(s) 'date_time'",
    fixed = TRUE
  )
})

test_that("tt_read_data auto-detects dates with dots", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ))
  }
  expected <- as.POSIXct(
    c("2024-01-15 13:45:30", "2024-02-01 14:45:00"),
    tz = "UTC"
  )

  # day.month.year, as in much of Europe
  expect_equal(
    read_date_times(c("15.01.2024 13:45:30", "01.02.2024 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("15.1.24 13:45", "1.2.24 14:45")),
    expected - c(30, 0)
  )
})

test_that("tt_read_data reads dates alone among date-times as midnight", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    format(
      event_time(tt_read_data(
        events,
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time"
      )),
      "%Y-%m-%d %H:%M:%S"
    )
  }
  # as R (>= 4.3.0) writes midnight, e.g. with write.csv(), with or without
  # seconds, in other date formats, and with a "T"
  expected <- c("2024-01-14 23:00:00", "2024-01-15 00:00:00")
  for (date_times in list(
    c("2024-01-14 23:00:00", "2024-01-15"),
    c("2024-01-14 23:00", "2024-01-15"),
    c("14/01/2024 23:00", "15/01/2024"),
    c("14-01-2024 23:00", "15-01-2024"),
    c("2024-01-14T23:00Z", "2024-01-15")
  )) {
    expect_equal(read_date_times(date_times), expected)
  }
  # a column of dates alone needs a format, and a designator or offset must
  # follow a time
  for (date_times in list(
    c("2024-01-14", "2024-01-15"),
    c("2024-01-14 23:00:00", "2024-01-15 UTC"),
    c("14/01/2024 23:00", "15/01/2024Z")
  )) {
    expect_error(
      read_date_times(date_times),
      regexp = "not in any of the formats that are detected automatically",
      fixed = TRUE
    )
  }
})

test_that("tt_read_data auto-detects MDY (American) date_time formats", {
  read_date_times <- function(date_times) {
    events <- data.frame(
      track_id = "a",
      lon = seq_along(date_times),
      lat = 0,
      date_time = date_times
    )
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ))
  }
  # unambiguous MDY: day (15) is not a valid month, so these can only be
  # parsed as month/day, not day/month
  expected <- as.POSIXct(
    c("2024-01-15 13:45:30", "2024-02-01 14:45:00"),
    tz = "UTC"
  )

  expect_equal(
    read_date_times(c("01/15/24 13:45:30", "02/01/24 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("01-15-24 13:45:30", "02-01-24 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("01/15/2024 13:45:30", "02/01/2024 14:45:00")),
    expected
  )
  expect_equal(
    read_date_times(c("01-15-2024 13:45:30", "02-01-2024 14:45:00")),
    expected
  )

  # ambiguous day/month (both <= 12): DMY is tried before MDY, so these
  # should be parsed as day/month, not month/day
  expect_equal(
    read_date_times(c("01/02/2024 13:45:30", "02/01/2024 14:45:00")),
    as.POSIXct(
      c("2024-02-01 13:45:30", "2024-01-02 14:45:00"),
      tz = "UTC"
    )
  )
})

# test with specifying the format_date_time parameter
test_that("tt_read_data works with format_date_time parameter", {
  # test with date_time formats starting with dd instead of yyyy
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_diff_date_times.csv"),
    col_track_id = "trackid",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time_posix",
    format_date_time = "%d/%m/%Y %H:%M"
  )
  expect_s3_class(example_tt, "move2")
  expect_equal(
    # check first date_time parsed correctly
    example_tt$date_time_posix[1],
    as.POSIXct("2008-02-12 14:30:00", format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
  )
  expect_equal(
    colnames(example_tt),
    c("trackid", "date_time_posix", "geometry")
  )

  # Repeat without format_date_time to check auto-detection.
  example_tt <- tt_read_data(
    events = test_path("testdata/test_tt_read_data_diff_date_times.csv"),
    col_track_id = "trackid",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time_posix"
  )
  expect_s3_class(example_tt, "move2")
  expect_equal(
    # check first date_time parsed correctly
    example_tt$date_time_posix[1],
    as.POSIXct("2008-02-12 14:30:00", format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
  )
  expect_equal(
    colnames(example_tt),
    c("trackid", "date_time_posix", "geometry")
  )

  # test with the wrong format_date_time parameter
  expect_error(
    tt_read_data(
      events = test_path("testdata/test_tt_read_data_diff_date_times.csv"),
      col_track_id = "trackid",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time_posix",
      # This subtle format difference is intentional.
      format_date_time = "%d-%m-%Y %H:%M"
    ),
    regexp = paste0(
      "Some date-time values could not be parsed using the provided ",
      "format_date_time"
    ),
    fixed = TRUE
  )
})

# test with multiple date_time fields, make sure the correct one is chosen
test_that("tt_read_data works with multiple date_time_xyz fields", {
  test_df <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  test_df$date_time_posix <- "not the real date_time field"
  test_df$date_time_old <- "also not the real date_time field"

  example_tt <- tt_read_data(
    events = test_df,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )

  # Check that the move2 object is created correctly
  expect_s3_class(example_tt, "move2")
  # only have date and locations as event specific variables
  expect_true(length(names(example_tt)) == 3)
  expect_true(all(
    c("track_id", "date_time", "geometry") %in% names(example_tt)
  ))

  # check that the date and time in the first row are correct
  expect_equal(
    example_tt$date_time[1],
    as.POSIXct("2024-01-01 12:00:00", format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
  )

  # Repeat when date_time is absent but multiple date_time_xyz fields exist.
  test_df <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  test_df$date_time_real <- test_df$date_time
  test_df$date_time <- NULL
  test_df$date_time_abc <- "not the real date_time field"
  test_df$date_time_old <- "also not the real date_time field"

  expect_error(
    tt_read_data(
      events = test_df,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    regexp = "Column date_time not found in the events data.",
    fixed = TRUE
  )
})

# test error when some date_times have a different format
test_that("tt_read_data rejects an incorrect date_time format", {
  expect_error(
    tt_read_data(
      events = read.csv(test_path("testdata/test_tt_read_data_simple.csv")),
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      format_date_time = "%d/%m/%Y %H:%M:%S"
    ),
    regexp = paste0(
      "Some date-time values could not be parsed using the provided ",
      "format_date_time"
    ),
    fixed = TRUE
  )
  # formats that are not a single string (as.POSIXct() reads any value with
  # "" as the current date)
  for (format_date_time in list("", NA_character_, NA, 1, c("%Y", "%m"))) {
    expect_error(
      tt_read_data(
        events = read.csv(test_path("testdata/test_tt_read_data_simple.csv")),
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time",
        format_date_time = format_date_time
      ),
      regexp = "format_date_time must be NULL (to detect the format) or a",
      fixed = TRUE
    )
  }
  # formats without the year, the month or the day (R takes them from the
  # current date)
  for (format_date_time in list(" ", "%H:%M:%S", "%d/%m %H:%M")) {
    expect_error(
      tt_read_data(
        events = read.csv(test_path("testdata/test_tt_read_data_simple.csv")),
        col_track_id = "track_id",
        col_coords = c("lon", "lat"),
        col_date_time = "date_time",
        format_date_time = format_date_time
      ),
      regexp = "' must give the year, the month and the day",
      fixed = TRUE
    )
  }
  # seconds since 1970 (%s), which can be misread in time zones other than
  # UTC
  expect_error(
    tt_read_data(
      events = read.csv(test_path("testdata/test_tt_read_data_simple.csv")),
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      format_date_time = "%s"
    ),
    regexp = paste0(
      "format_date_time '%s' has %s (seconds since 1970), which can be ",
      "misread in time zones other than UTC: convert them to date-times first"
    ),
    fixed = TRUE
  )
  # a year, a week from Sunday and a day of the week give the date (a
  # Thursday and a Sunday)
  events <- data.frame(
    track_id = "a",
    lon = 1:2,
    lat = 0,
    date_time = c("2019 11 4 13:45", "2019 11 7 13:45")
  )
  expect_equal(
    event_time(tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      format_date_time = "%Y %U %u %H:%M"
    )),
    as.POSIXct(c("2019-03-21 13:45", "2019-03-17 13:45"), tz = "UTC")
  )
  # but with a week from Monday, R reads Sundays a week early
  expect_error(
    tt_read_data(
      events,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time",
      format_date_time = "%Y %W %u %H:%M"
    ),
    regexp = paste0(
      "format_date_time '%Y %W %u %H:%M' has %W (the week of the year, from ",
      "Monday), with which R reads Sundays a week early: convert the dates to ",
      "the year, the month and the day first, without %W (R's own conversions ",
      "with %W have the same problem)."
    ),
    fixed = TRUE
  )
})

# test that tracks missing from the metadata give a warning
test_that("tt_read_data warns about tracks missing from meta", {
  test_meta <- read.csv(test_path("testdata/test_tt_read_data_meta.csv"))
  # drop tracks "b" and "d" from the metadata
  test_meta_missing <- test_meta[test_meta$track_id %in% c("a", "c"), ]
  expect_warning(
    missing_tt <- tt_read_data(
      events = test_path("testdata/test_tt_read_data_simple.csv"),
      meta = test_meta_missing,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    paste0(
      "2 track(s) in the events are not in the metadata, and will have NA ",
      "in its columns: b, d."
    ),
    fixed = TRUE
  )
  # the missing tracks are kept, with NA in the columns of the metadata
  meta_out <- show_meta(missing_tt)
  expect_equal(nrow(meta_out), 4)
  expect_true(all(is.na(meta_out$age[meta_out$track_id %in% c("b", "d")])))
  # extra tracks in the metadata (not in the events) give no warning
  test_meta_extra <- rbind(
    test_meta,
    data.frame(track_id = "z", age = 1, sex = "f", location = "island")
  )
  expect_no_warning(
    tt_read_data(
      events = test_path("testdata/test_tt_read_data_simple.csv"),
      meta = test_meta_extra,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    )
  )
})

# test how duplicated columns in the event and meta data are handled
test_that("tt_read_data handles duplicated columns in event and meta data", {
  test_event <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  test_meta <- read.csv(test_path("testdata/test_tt_read_data_meta.csv"))
  # create a base tt object with tt_read_data
  base_tt <- tt_read_data(
    events = test_event,
    meta = test_meta,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )
  # now create a version with the metadata in the main table
  complete_tt <- base_tt |>
    move2::mt_as_event_attribute(dplyr::any_of(names(show_meta(base_tt))))
  # move the location column to the main table
  test_event$location <- complete_tt$location
  # read it in again
  duplicated_tt <- tt_read_data(
    events = test_event,
    meta = test_meta,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )
  # check that there is only one location column in the final object
  expect_false("location.meta" %in% names(show_meta(duplicated_tt)))
  expect_true("location" %in% names(show_meta(duplicated_tt)))
  expect_equal(
    show_meta(duplicated_tt)$location,
    show_meta(base_tt)$location
  )
  # now we rename a location in the meta table so that the two duplicated
  # columns are different
  test_meta_changed <- test_meta
  test_meta_changed$location[1] <- "new_location"
  expect_warning(
    duplicated2_tt <- tt_read_data(
      events = test_event,
      meta = test_meta_changed,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "Conflicting values found"
  )
  # check that both location columns are present in the final object
  expect_true("location" %in% names(show_meta(duplicated2_tt)))
  expect_true("location.meta" %in% names(show_meta(duplicated2_tt)))
  # expect the location columns to be the same in base and duplicated2 tt
  expect_equal(
    show_meta(duplicated2_tt)$location,
    show_meta(base_tt)$location
  )
  expect_equal(
    show_meta(duplicated2_tt)$`location.meta`,
    test_meta_changed$location
  )
  # test case where duplicated columns differ only in NA patterns
  test_meta_na <- test_meta
  test_meta_na$location[1] <- NA
  expect_warning(
    duplicated3_tt <- tt_read_data(
      events = test_event,
      meta = test_meta_na,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "Conflicting values found"
  )
  # check that both location columns are present when NA patterns differ
  expect_true("location" %in% names(show_meta(duplicated3_tt)))
  expect_true("location.meta" %in% names(show_meta(duplicated3_tt)))
})

test_that("tt_read_data keeps columns of the events and the metadata apart", {
  test_event <- read.csv(test_path("testdata/test_tt_read_data_simple.csv"))
  test_meta <- read.csv(test_path("testdata/test_tt_read_data_meta.csv"))
  base_tt <- tt_read_data(
    events = test_event,
    meta = test_meta,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )
  # a column of the events with the same values as in the metadata, not
  # moved to the metadata (convert_meta = FALSE), is kept in the metadata
  # only, as the only column in both tables is the track id
  test_event$location <- base_tt |>
    as_event_column(location) |>
    dplyr::pull(location)
  no_convert_tt <- tt_read_data(
    events = test_event,
    meta = test_meta,
    col_track_id = "track_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time",
    convert_meta = FALSE
  )
  expect_false("location" %in% names(no_convert_tt))
  expect_equal(show_meta(no_convert_tt)$location, show_meta(base_tt)$location)
  # a column that varies within tracks is kept in the events, and the version
  # in the metadata is renamed
  test_event$location <- NULL
  test_event$counter <- seq_len(nrow(test_event))
  test_meta$counter <- seq_len(nrow(test_meta))
  expect_warning(
    varying_tt <- tt_read_data(
      events = test_event,
      meta = test_meta,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "'counter' are both in the events and in the metadata"
  )
  expect_equal(varying_tt$counter, test_event$counter)
  expect_false("counter" %in% names(show_meta(varying_tt)))
  expect_true("counter.meta" %in% names(show_meta(varying_tt)))
})

# tests for giving the wrong type of objects
test_that("tt_read_data gives errors for wrong input types", {
  expect_error(
    tt_read_data(
      events = 12345,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "events must be a data frame or a path to a csv file."
  )

  expect_error(
    tt_read_data(
      events = test_path("testdata/test_tt_read_data_simple.csv"),
      meta = 12345,
      col_track_id = "track_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "meta must be either NULL, a data frame or a path to a csv file."
  )
})

test_that("tt_read_data joins metadata with numeric track ids", {
  events <- data.frame(
    bird_id = c(1, 1, 2, 2),
    lon = c(0, 1, 0, 1),
    lat = 0,
    date_time = rep(c("2024-01-01 00:00:00", "2024-01-01 01:00:00"), 2)
  )
  # integer ids (as read by read.csv), in a different order, and with an extra
  # track that is not in the events
  meta <- data.frame(bird_id = c(2L, 3L, 1L), sex = c("m", "f", "f"))

  test_tt <- tt_read_data(
    events = events,
    meta = meta,
    col_track_id = "bird_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )
  test_meta <- show_meta(test_tt)
  expect_s3_class(test_meta$bird_id, "factor")
  expect_equal(as.character(test_meta$bird_id), c("1", "2"))
  expect_equal(test_meta$sex, c("f", "m"))
})

test_that("tt_read_data joins metadata with large numeric track ids", {
  # as.character() gives "1e+05" for 100000 as a double, but "100000" as an
  # integer (as read from a csv file)
  events <- data.frame(
    bird_id = c(100000, 100000, 200000, 200000),
    lon = c(0, 1, 0, 1),
    lat = 0,
    date_time = rep(c("2024-01-01 00:00:00", "2024-01-01 01:00:00"), 2)
  )
  meta <- data.frame(bird_id = c(200000L, 100000L), sex = c("m", "f"))

  test_tt <- tt_read_data(
    events = events,
    meta = meta,
    col_track_id = "bird_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )
  expect_equal(show_meta(test_tt)$sex, c("f", "m"))
})

test_that("tt_read_data rejects metadata with duplicated track ids", {
  events <- data.frame(
    bird_id = c("a", "a", "b", "b"),
    lon = c(0, 1, 0, 1),
    lat = 0,
    date_time = rep(c("2024-01-01 00:00:00", "2024-01-01 01:00:00"), 2)
  )
  meta <- data.frame(bird_id = c("a", "a", "b"), sex = c("f", "m", "m"))

  expect_error(
    tt_read_data(
      events = events,
      meta = meta,
      col_track_id = "bird_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    ),
    "The metadata has more than one row for track(s) a",
    fixed = TRUE
  )
})

test_that("tt_read_data compares duplicated columns of different types", {
  # age is moved from the events (as an integer, as read from a csv file) to
  # the metadata, and is also in the metadata (as a double)
  events <- data.frame(
    bird_id = c("a", "a", "b", "b"),
    lon = c(0, 1, 0, 1),
    lat = 0,
    age = c(1L, 1L, 3L, 3L),
    date_time = rep(c("2024-01-01 00:00:00", "2024-01-01 01:00:00"), 2)
  )
  meta <- data.frame(bird_id = c("a", "b"), age = c(1, 3))

  expect_no_warning(
    test_tt <- tt_read_data(
      events = events,
      meta = meta,
      col_track_id = "bird_id",
      col_coords = c("lon", "lat"),
      col_date_time = "date_time"
    )
  )
  expect_named(show_meta(test_tt), c("bird_id", "age"))
  expect_equal(show_meta(test_tt)$age, c(1, 3))
})

test_that("tt_read_data drops unused levels of factor track ids", {
  # e.g. a subset of a data frame with the track ids stored as a factor
  events <- data.frame(
    bird_id = factor(c("a", "a", "b", "b"), levels = c("a", "b", "c")),
    lon = c(0, 1, 0, 1),
    lat = 0,
    sex = c("f", "f", "m", "m"),
    date_time = rep(c("2024-01-01 00:00:00", "2024-01-01 01:00:00"), 2)
  )

  test_tt <- tt_read_data(
    events = events,
    col_track_id = "bird_id",
    col_coords = c("lon", "lat"),
    col_date_time = "date_time"
  )
  expect_equal(levels(event_track_id(test_tt)), c("a", "b"))
  expect_equal(show_meta(test_tt)$sex, c("f", "m"))
})

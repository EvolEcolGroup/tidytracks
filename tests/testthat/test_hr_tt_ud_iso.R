test_that("hr_tt_ud_iso converts a table of utilisation distributions", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  boar_iso <- hr_tt_ud_iso(boar_kde, levels = c(0.95, 0.5))

  expect_s3_class(boar_iso, "hr_tt_poly_tbl")
  expect_s3_class(boar_iso, "sf")
  expect_equal(nrow(boar_iso), nrow(boar_kde) * 2)
  expect_false("ud" %in% names(boar_iso))
  expect_true(
    all(
      c("name", "method", "level", "area", "geometry") %in%
        names(boar_iso)
    )
  )
  expect_true(all(sf::st_geometry_type(boar_iso) == "MULTIPOLYGON"))

  levels_by_track <- split(boar_iso$level, boar_iso$name)
  expect_true(all(vapply(
    levels_by_track,
    identical,
    logical(1),
    c(0.5, 0.95)
  )))
  areas_by_track <- split(as.numeric(boar_iso$area), boar_iso$name)
  expect_true(all(vapply(
    areas_by_track,
    function(area) area[1] <= area[2],
    logical(1)
  )))

  # the same isopleths (including the attributes of the sf table) as those
  # returned by hr_tt_kde() with levels
  expect_equal(
    boar_iso,
    hr_tt_kde(boar_tt, levels = c(0.5, 0.95), res = as_units(50, "m"))
  )
})

test_that("hr_tt_ud_iso converts grouped tables of utilisation distributions", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  boar_kde$sex <- c("male", "female", "female", "male")
  # hr_tt_ud_sum() returns a grouped table, with one UD per group
  sex_kde <- hr_tt_ud_sum(dplyr::group_by(boar_kde, sex))
  sex_iso <- hr_tt_ud_iso(sex_kde, levels = c(0.5, 0.95))

  expect_s3_class(sex_iso, "hr_tt_poly_tbl")
  expect_equal(nrow(sex_iso), 4)
  expect_equal(sex_iso$sex, rep(c("female", "male"), each = 2))
  expect_equal(sex_iso$level, rep(c(0.5, 0.95), 2))
  # each UD gives the same isopleths as on its own
  for (i in seq_len(nrow(sex_kde))) {
    expect_equal(
      as.numeric(sex_iso$area[sex_iso$sex == sex_kde$sex[i]]),
      as.numeric(hr_tt_ud_iso(sex_kde$ud[[i]], levels = c(0.5, 0.95))$area)
    )
  }
})

test_that("hr_tt_ud_iso converts a single utilisation distribution", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  boar_iso <- hr_tt_ud_iso(boar_kde$ud[[1]], levels = c(0.95, 0.5))

  expect_s3_class(boar_iso, "sf")
  expect_equal(names(boar_iso), c("level", "area", "geometry"))
  expect_equal(boar_iso$level, c(0.5, 0.95))
  expect_true(all(sf::st_geometry_type(boar_iso) == "MULTIPOLYGON"))
  expect_true(all(as.numeric(boar_iso$area) > 0))
  expect_true(boar_iso$area[1] < boar_iso$area[2])
})

test_that("hr_tt_ud_iso validates input tables, raster layers, and levels", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  raster_without_ud <- boar_kde$ud[[1]]
  names(raster_without_ud) <- "not_ud"

  expect_error(
    hr_tt_ud_iso(tibble::tibble()),
    "x must have a column named 'ud'"
  )
  expect_error(
    hr_tt_ud_iso(tibble::tibble(ud = list("not a raster"))),
    "x\\$ud must be a list of SpatRaster objects"
  )
  expect_error(
    hr_tt_ud_iso(raster_without_ud),
    "x must have a layer named 'ud'"
  )
  expect_error(
    hr_tt_ud_iso(boar_kde$ud[[1]], levels = -0.1),
    "levels should be between 0 and 1"
  )
  expect_error(
    hr_tt_ud_iso(boar_kde$ud[[1]], levels = 1.1),
    "levels should be between 0 and 1"
  )
  # a table without UDs (e.g. after filtering out all its rows)
  expect_error(hr_tt_ud_iso(boar_kde[0, ]), "x has no UDs")
  # a column named like a column of the isopleths would be ambiguous
  boar_kde$area <- 1
  expect_error(
    hr_tt_ud_iso(boar_kde, levels = 0.5),
    "rename \"area\" first"
  )
})

test_that("hr_tt_ud_iso returns empty isopleths without contours", {
  # a uniform UD: every cell is above the 50% level
  uniform_ud <- terra::rast(nrows = 2, ncols = 2, vals = rep(1, 4))
  names(uniform_ud) <- "ud"

  expect_warning(
    result <- hr_tt_ud_iso(uniform_ud, levels = 0.5),
    "Some isopleths cannot be drawn"
  )
  expect_s3_class(result, "sf")
  expect_equal(nrow(result), 1)
  expect_equal(names(result), c("level", "area", "geometry"))
  expect_true(sf::st_is_empty(result))
  expect_true(is.na(result$area))
})

test_that("hr_tt_ud_iso keeps the levels that cannot be drawn on the grid", {
  # a UD with 90% of it in a single cell: its 50% isopleth contains no cell
  ud <- terra::rast(
    nrows = 3, ncols = 3, xmin = 0, xmax = 300, ymin = 0, ymax = 300,
    crs = "EPSG:32630"
  )
  terra::values(ud) <- c(rep(0.1 / 8, 4), 0.9, rep(0.1 / 8, 4))
  names(ud) <- "ud"
  expect_warning(
    iso <- hr_tt_ud_iso(ud, levels = c(0.5, 0.95)),
    paste(
      "* 50%: the cells with the highest value of the UD hold more of it",
      "than the level (the smallest level that can be drawn is 90%)"
    ),
    fixed = TRUE
  )
  # one row per level, with an empty geometry and no area for the 50%
  expect_equal(iso$level, c(0.5, 0.95))
  expect_equal(sf::st_is_empty(iso), c(TRUE, FALSE))
  expect_true(is.na(iso$area[1]))
  expect_gt(as.numeric(iso$area[2]), 0)
  expect_true(all(sf::st_geometry_type(iso) == "MULTIPOLYGON"))
  # the empty isopleth does not stop the isopleths from being plotted
  p <- ggplot2::ggplot(iso) +
    ggplot2::geom_sf(ggplot2::aes(fill = factor(level)))
  expect_no_error(ggplot2::ggplot_build(p))
  # if no level can be drawn, there is one row per level, and no other
  # warning
  warnings <- testthat::capture_warnings(
    iso <- hr_tt_ud_iso(ud, levels = c(0.25, 0.5))
  )
  expect_length(warnings, 1)
  expect_match(warnings, "* 25%, 50%: the cells with", fixed = TRUE)
  expect_equal(iso$level, c(0.25, 0.5))
  expect_true(all(sf::st_is_empty(iso)))

  # in a table of UDs, the warning names the UDs (here, the 50% isopleth of
  # track a, which stays at one place for most of its events, with a
  # bandwidth that is small relative to the cells; track b has a larger
  # bandwidth)
  set.seed(1)
  df <- data.frame(
    id = rep(c("a", "b"), c(60, 20)),
    x = c(
      rnorm(40, 0, 5),
      seq(500, 5000, length.out = 20),
      seq(500, 5000, length.out = 20)
    ),
    y = c(
      rnorm(40, 0, 5),
      seq(500, 3000, length.out = 20),
      seq(3000, 500, length.out = 20)
    ),
    time = as.POSIXct("2024-01-01", tz = "UTC") +
      c(seq_len(60), seq_len(20)) * 600
  )
  x <- move2::mt_as_move2(
    sf::st_as_sf(df, coords = c("x", "y"), crs = 32630),
    time_column = "time",
    track_id_column = "id"
  )
  h <- as_units(c(50, 2000), "m")
  res <- as_units(1000, "m")
  kde <- hr_tt_kde(x, h = h, res = res, method = "exact")
  warnings <- testthat::capture_warnings(
    iso <- hr_tt_ud_iso(kde, levels = c(0.5, 0.95))
  )
  expect_length(warnings, 1)
  expect_match(warnings, "* 'a', 50%: the cells with", fixed = TRUE)
  expect_no_match(warnings, "'b'", fixed = TRUE)
  expect_equal(iso$id, c("a", "a", "b", "b"))
  expect_equal(iso$level, c(0.5, 0.95, 0.5, 0.95))
  expect_equal(sf::st_is_empty(iso), c(TRUE, FALSE, FALSE, FALSE))
  expect_equal(is.na(iso$area), c(TRUE, FALSE, FALSE, FALSE))
  # and so does hr_tt_kde() with levels, which gives the same isopleths
  expect_warning(
    direct <- hr_tt_kde(
      x,
      h = h, res = res, method = "exact", levels = c(0.5, 0.95)
    ),
    "* 'a', 50%: the cells with", fixed = TRUE
  )
  expect_equal(direct, iso)
})

test_that("hr_tt_ud_iso says why an isopleth cannot be drawn", {
  ud <- terra::rast(
    nrows = 3, ncols = 3, xmin = 0, xmax = 300, ymin = 0, ymax = 300,
    crs = "EPSG:32630"
  )
  terra::values(ud) <- c(1, 2, 3, 2, 8, 2, 3, 2, 1) / 24
  names(ud) <- "ud"
  # a 0% isopleth
  expect_warning(
    iso <- hr_tt_ud_iso(ud, levels = c(0, 0.5)),
    "* 0%: a 0% isopleth encloses none of the UD; use a level above 0",
    fixed = TRUE
  )
  expect_equal(sf::st_is_empty(iso), c(TRUE, FALSE))
  # a UD without values (and no other warning, e.g. from the contours)
  terra::values(ud) <- NA
  warnings <- testthat::capture_warnings(
    iso <- hr_tt_ud_iso(ud, levels = c(0.5, 0.95))
  )
  expect_length(warnings, 1)
  expect_match(warnings, "* 50%, 95%: the UD has no values", fixed = TRUE)
  expect_true(all(sf::st_is_empty(iso)))
  expect_true(all(is.na(iso$area)))
  # with many UDs, the list in the warning is cut short
  not_drawn <- rep(list(isopleths_not_drawn(0.5, "zero_level")), 12)
  expect_warning(
    warn_isopleths_not_drawn(not_drawn, labels = letters[1:12]),
    "\\* 'j', 50%: a 0% isopleth[^*]*\\* \\.\\.\\. and 2 more$"
  )
})

test_that("hr_tt_ud_iso keeps the levels as they are given", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  # levels that are not written exactly as decimals
  iso <- hr_tt_ud_iso(boar_kde, levels = c(1 / 3, 2 / 3))
  expect_identical(unique(iso$level), c(1 / 3, 2 / 3))
})

test_that("hr_tt_ud_iso keeps holes in isopleths", {
  # a ring-shaped UD, with a low density in the centre
  ud <- terra::rast(
    nrows = 100,
    ncols = 100,
    xmin = -50,
    xmax = 50,
    ymin = -50,
    ymax = 50,
    crs = "EPSG:32630"
  )
  xy <- terra::crds(ud)
  dist_centre <- sqrt(xy[, 1]^2 + xy[, 2]^2)
  density <- exp(-((dist_centre - 25)^2) / (2 * 4^2))
  terra::values(ud) <- density / sum(density)
  names(ud) <- "ud"

  iso <- hr_tt_ud_iso(ud, levels = 0.5)
  # the isopleth is a single polygon with a hole
  polygons <- sf::st_geometry(iso)[[1]]
  expect_length(polygons, 1)
  expect_length(polygons[[1]], 2)
  centre <- sf::st_sfc(sf::st_point(c(0, 0)), crs = 32630)
  expect_false(sf::st_intersects(centre, iso, sparse = FALSE)[1, 1])
  # its area matches the area of the cells within the 50% isopleth
  cells_within <- sum(terra::values(hr_tt_cud(ud)) <= 0.5)
  expect_equal(
    as.numeric(iso$area),
    cells_within * prod(terra::res(ud)),
    tolerance = 0.02
  )
})

test_that("hr_tt_ud_iso closes isopleths along the edges of the grid", {
  # UDs cut by the edges of the grid: a band that crosses the grid from south
  # to north, and a bump centred on its north-east corner (with more than
  # 100,000 cells, whose contours are computed on a sample of the cells)
  for (n_cells in c(100, 400)) {
    ud <- terra::rast(
      nrows = n_cells,
      ncols = n_cells,
      xmin = -50,
      xmax = 50,
      ymin = -50,
      ymax = 50,
      crs = "EPSG:32630"
    )
    xy <- terra::crds(ud)
    levels <- c(0.5, 0.95)
    for (shape in c("band", "bump")) {
      density <- switch(
        shape,
        band = exp(-(xy[, 1]^2) / (2 * 10^2)),
        bump = exp(-((xy[, 1] - 50)^2 + (xy[, 2] - 50)^2) / (2 * 20^2))
      )
      terra::values(ud) <- density / sum(density)
      names(ud) <- "ud"
      iso <- hr_tt_ud_iso(ud, levels = levels)
      expect_true(all(sf::st_is_valid(iso)))
      # the isopleths cover the area within them, up to the edges
      expected <- switch(
        shape,
        # the band is normal along x, with a standard deviation of 10, so its
        # isopleths span qnorm((1 + level) / 2) standard deviations on each
        # side of x = 0, along the 100 m of the grid (all the cells of a
        # column of the grid have the same UD, so they share their
        # cumulative UD, and the cells within an isopleth are whole columns)
        band = 2 * 10 * stats::qnorm((1 + levels) / 2) * 100,
        # the cells within the isopleths
        bump = vapply(
          levels,
          function(level) {
            sum(terra::values(hr_tt_cud(ud)) <= level) * prod(terra::res(ud))
          },
          numeric(1)
        )
      )
      expect_equal(as.numeric(iso$area), expected, tolerance = 0.02)
    }
  }
})

test_that("hr_tt_ud_iso ignores duplicated levels", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  expect_equal(
    hr_tt_ud_iso(boar_kde, levels = c(0.5, 0.95, 0.5)),
    hr_tt_ud_iso(boar_kde, levels = c(0.5, 0.95))
  )
  # including when computed directly by hr_tt_kde()
  expect_equal(
    hr_tt_kde(boar_tt, res = as_units(50, "m"), levels = c(0.5, 0.95, 0.5)),
    hr_tt_kde(boar_tt, res = as_units(50, "m"), levels = c(0.5, 0.95))
  )
})

test_that("raster_xy_matrix and xy_matrix_values convert between layouts", {
  # a raster of 2 rows and 3 columns, filled row by row from the north-west
  r <- terra::rast(
    nrows = 2,
    ncols = 3,
    xmin = 0,
    xmax = 3,
    ymin = 0,
    ymax = 2,
    vals = c(1, 2, 3, 4, 5, 6)
  )
  m <- raster_xy_matrix(r)
  # one row per column of cells, from the west, and one column per row of
  # cells, from the south
  expect_equal(m, matrix(c(4, 5, 6, 1, 2, 3), 3, 2))
  # as grDevices::contourLines() expects it, for the centres of the cells
  lines <- grDevices::contourLines(
    x = terra::xFromCol(r, 1:3),
    y = terra::yFromRow(r, 2:1),
    z = m,
    levels = 3.5
  )
  # the contour crosses each column of cells between the centres of its
  # northern (1 to 3, at y = 1.5) and southern (4 to 6, at y = 0.5) cells,
  # where their values interpolate to 3.5
  contour <- lines[[1]]
  expect_equal(contour$y[order(contour$x)], c(2 / 3, 1, 4 / 3))
  # and back, in the order of the cells of the raster
  expect_equal(xy_matrix_values(m), c(1, 2, 3, 4, 5, 6))
  expect_equal(
    terra::values(terra::setValues(r, xy_matrix_values(m)), mat = FALSE),
    terra::values(r, mat = FALSE)
  )
})

test_that("isopleth_table() combines UDs and isopleths as tidyr::unnest()", {
  skip_if_not_installed("tidyr")
  # the implementation with tidyr::unnest() that isopleth_table() replaced
  unnest_table <- function(x, iso) {
    x$iso <- iso
    res <- tidyr::unnest(x, dplyr::any_of("iso"))
    res <- sf::st_as_sf(res, sf_column_name = "geometry")
    if (nrow(res) > 0) {
      res$area <- sf::st_area(res)
      res$area[sf::st_is_empty(res)] <- NA
    }
    class(res) <- c("hr_tt_poly_tbl", class(res))
    res
  }
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  # the isopleths of the four UDs, and the table without the UDs
  iso <- lapply(
    boar_kde$ud,
    raster_isopleths,
    levels = c(0.5, 0.95),
    crs_cache = new.env()
  )
  x <- boar_kde
  x$ud <- NULL

  # an ungrouped table
  expect_identical(isopleth_table(x, iso), unnest_table(x, iso))
  # a grouped table keeps its groups
  x_grouped <- dplyr::group_by(x, name)
  expect_identical(
    isopleth_table(x_grouped, iso),
    unnest_table(x_grouped, iso)
  )
  # and their .drop, with a group without UDs
  x_factor <- x
  x_factor$sex <- factor(c("f", "f", "m", "m"), levels = c("f", "m", "u"))
  x_factor <- dplyr::group_by(x_factor, sex, .drop = FALSE)
  expect_identical(
    isopleth_table(x_factor, iso),
    unnest_table(x_factor, iso)
  )
  # a key column of locations (e.g. from group_by_meta())
  x_sfc <- x
  x_sfc$centre <- sf::st_sfc(lapply(1:4, function(i) sf::st_point(c(i, i))))
  expect_identical(isopleth_table(x_sfc, iso), unnest_table(x_sfc, iso))
  # a UD without isopleths has no rows
  iso_one_empty <- iso
  iso_one_empty[[2]] <- iso_one_empty[[2]][0, ]
  expect_identical(
    isopleth_table(x, iso_one_empty),
    unnest_table(x, iso_one_empty)
  )
  expect_equal(nrow(isopleth_table(x, iso_one_empty)), 6)
  # nor does a table whose UDs have no isopleths
  iso_all_empty <- lapply(iso, function(i) i[0, ])
  expect_identical(
    isopleth_table(x, iso_all_empty),
    unnest_table(x, iso_all_empty)
  )
  expect_equal(nrow(isopleth_table(x, iso_all_empty)), 0)
})

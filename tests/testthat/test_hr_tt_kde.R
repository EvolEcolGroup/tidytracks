test_that("hr_tt_kde works with multiple tracks", {
  # load a simple dataset originally from adehabitat
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # group by name
  boar_tt <- boar_tt %>%
    dplyr::group_by(name)
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  # we expect 4 rows, one per group
  expect_equal(nrow(boar_kde), 4)
  # this should be  a hr_tt_kde_tbl object
  expect_true(inherits(boar_kde, "hr_tt_ud_tbl"))
  # UDs are stored as live SpatRasters during analysis
  expect_false(inherits(boar_kde$ud, "PackedSpatRaster_list"))
  expect_true(all(vapply(boar_kde$ud, inherits, logical(1), "SpatRaster")))
  # the track id column comes first, with the ids of the tracks
  expect_true("name" %in% names(boar_kde))
  expect_equal(length(unique(boar_kde$xmin)), 1)
  expect_equal(length(unique(boar_kde$ymin)), 1)
  expect_equal(length(unique(boar_kde$xmax)), 1)
  expect_equal(length(unique(boar_kde$ymax)), 1)
  expect_equal(length(unique(boar_kde$res)), 1)

  # test autoplot for the hr_tt_ud_tbl object
  p <- autoplot(boar_kde)
  expect_true(inherits(p, "ggplot"))
  # one layer (and panel) per UD
  expect_length(p$layers, 4)
  # plot just two UDs
  p2 <- autoplot(boar_kde, id_to_plot = c(1, 3))
  expect_length(p2$layers, 2)
  # now plot just one
  p3 <- autoplot(boar_kde, id_to_plot = 2)
  expect_length(p3$layers, 1)

  # use a tt that is not grouped
  boar_tt2 <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_kde2 <- hr_tt_kde(boar_tt2, res = as_units(50, "m"))
  # this should be the same as the previous one
  # test updated to check all 4 UDs are the same, rather than just the first
  expect_equal(
    stats::setNames(lapply(boar_kde$ud, terra::values), boar_kde$name),
    stats::setNames(lapply(boar_kde2$ud, terra::values), boar_kde2$name)
  )
})

test_that("hr_tt_kde bbox columns are always numeric (not list-cols)", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_tt <- boar_tt %>% dplyr::group_by(name)

  # Call with default (NULL) bbox — internally uses sf::st_bbox()
  boar_kde <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  expect_true(is.numeric(boar_kde$xmin))
  expect_true(is.numeric(boar_kde$xmax))
  expect_true(is.numeric(boar_kde$ymin))
  expect_true(is.numeric(boar_kde$ymax))

  # Call with bbox supplied as a named list
  ext <- sf::st_bbox(boar_tt)
  bbox_list <- list(
    xmin = unname(ext["xmin"]) - 1000,
    ymin = unname(ext["ymin"]) - 1000,
    xmax = unname(ext["xmax"]) + 1000,
    ymax = unname(ext["ymax"]) + 1000
  )
  boar_kde_list <- hr_tt_kde(boar_tt, res = as_units(50, "m"), bbox = bbox_list)
  expect_true(is.numeric(boar_kde_list$xmin))
  expect_true(is.numeric(boar_kde_list$xmax))
  expect_true(is.numeric(boar_kde_list$ymin))
  expect_true(is.numeric(boar_kde_list$ymax))
})

test_that("hr_tt_kde accepts a separate grid for each group", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds")) %>%
    dplyr::group_by(name)
  group_names <- dplyr::group_keys(boar_tt)$name
  # grids within reach of the kernels of the locations of every group
  bbox <- lapply(seq_along(group_names), function(i) {
    c(
      xmin = 699000 + i * 200,
      ymin = 3159800,
      xmax = 699000 + i * 200 + 500,
      ymax = 3160800
    )
  })

  boar_kde <- hr_tt_kde(
    boar_tt,
    bbox = bbox,
    res = as_units(c(25, 50, 100, 125), "m")
  )

  expect_equal(boar_kde$xmin, c(699200, 699400, 699600, 699800))
  expect_equal(boar_kde$xmax, c(699700, 699900, 700100, 700300))
  expect_equal(boar_kde$res, as_units(c(25, 50, 100, 125), "m"))
  expect_equal(
    unname(vapply(boar_kde$ud, terra::ncell, numeric(1))),
    c(800, 200, 50, 32)
  )
})

test_that("hr_tt_kde validates a collection of group-specific grids", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds")) %>%
    dplyr::group_by(name)
  bbox <- list(c(xmin = 0, ymin = 0, xmax = 100, ymax = 100))

  expect_error(
    hr_tt_kde(boar_tt, bbox = bbox, res = as_units(10, "m")),
    "one named vector per group"
  )
  expect_error(
    hr_tt_kde(boar_tt, bbox = rep(bbox, 4), res = as_units(c(10, 10), "m")),
    "one value per group"
  )
})

test_that("hr_tt_kde takes h and res as distances with units", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # the same distances in different units give the same UDs, with h and res
  # returned in the units of the coordinates (metres)
  kde_m <- hr_tt_kde(boar_tt, h = as_units(200, "m"), res = as_units(50, "m"))
  kde_km <- hr_tt_kde(
    boar_tt,
    h = as_units(0.2, "km"),
    res = as_units(0.05, "km")
  )
  expect_equal(kde_km$h, as_units(rep(200, 4), "m"))
  expect_equal(kde_km$res, as_units(rep(50, 4), "m"))
  expect_equal(
    lapply(kde_km$ud, terra::values),
    lapply(kde_m$ud, terra::values)
  )
  # the reference bandwidth and the default resolution also have units
  kde_default <- hr_tt_kde(boar_tt)
  expect_s3_class(kde_default$h, "units")
  expect_s3_class(kde_default$res, "units")
  expect_equal(units::deparse_unit(kde_default$res), "m")

  # plain numbers are no longer taken in the units of the coordinates
  expect_error(
    hr_tt_kde(boar_tt, res = 50),
    "res must be a distance with units"
  )
  expect_error(
    hr_tt_kde(boar_tt, h = 200),
    "h must be \"h_ref_mean\", \"h_ref_indiv\" or a distance with units"
  )
  # and the units must be those of a distance
  expect_error(
    hr_tt_kde(boar_tt, res = as_units(50, "s")),
    "res must be in units that can be converted to those of the coordinates"
  )

  # without a coordinate reference system, the units are unknown
  no_crs <- sf::st_set_crs(boar_tt, NA)
  expect_error(
    hr_tt_kde(no_crs, res = as_units(50, "m")),
    "x has no coordinate reference system"
  )
})

test_that("hr_tt_kde gives an error for longitude/latitude data", {
  # in degrees, the kernel would be distorted, so the error asks for an
  # equal-area projection, whatever h and res
  expect_error(
    hr_tt_kde(example_tt),
    paste0(
      "x is in longitude/latitude, but hr_tt_kde\\(\\) needs it in an ",
      "equal-area projection"
    )
  )
  expect_error(
    hr_tt_kde(example_tt, res = as_units(6, "arcmin")),
    "x is in longitude/latitude"
  )
  # it suggests a Lambert azimuthal equal-area projection centred on the
  # data, which works
  expect_error(
    hr_tt_kde(example_tt, h = as_units(50, "km")),
    "sf::st_transform(x, \"+proj=laea +lon_0=-1 +lat_0=0\")",
    fixed = TRUE
  )
  expect_s3_class(
    hr_tt_kde(sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")),
    "hr_tt_ud_tbl"
  )
  # the centre is found on the sphere, so it works across the antimeridian
  expect_equal(lonlat_centre(cbind(c(179, -179), c(-50, -52))), c(180, -51))
})

test_that("the deprecated hr_kde takes h and res in the units of the CRS", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  expect_warning(
    old <- hr_kde(boar_tt, h = 200, res = 50),
    "hr_kde is deprecated"
  )
  new <- hr_tt_kde(boar_tt, h = as_units(200, "m"), res = as_units(50, "m"))
  expect_equal(old$h, new$h)
  expect_equal(old$res, new$res)
  expect_equal(lapply(old$ud, terra::values), lapply(new$ud, terra::values))
})

test_that("hr_tt_kde returns the groups in the order of the group keys", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # a grouping factor whose levels are in the reverse order of the
  # appearance of the groups in the data
  animals <- c("Jean", "Chou", "Calou", "Brock")
  boar_tt$animal <- factor(as.character(boar_tt$name), levels = animals)
  boar_grouped <- dplyr::group_by(boar_tt, animal)
  kde <- hr_tt_kde(boar_grouped, res = as_units(50, "m"))
  expect_equal(kde$animal, factor(animals, levels = animals))
  expect_equal(names(kde$ud), animals)
  # each with its own UD
  kde_by_name <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  expect_equal(
    lapply(kde$ud, terra::values),
    lapply(kde_by_name$ud, terra::values)[animals]
  )
  # and so are the isopleths
  iso <- hr_tt_kde(boar_grouped, res = as_units(50, "m"), levels = 0.5)
  expect_equal(iso$animal, factor(animals, levels = animals))
})

test_that("hr_tt_kde rejects grids beyond the reach of a group's kernels", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds")) %>%
    dplyr::group_by(name)
  # the grid of the second group (Calou) is far from its locations, so the
  # UD is 0 on all its cells, and cannot be standardised to sum to 1
  ext <- sf::st_bbox(boar_tt)
  bbox <- rep(list(ext), 4)
  bbox[[2]] <- c(xmin = 0, ymin = 0, xmax = 1000, ymax = 1000)
  for (method in c("binned", "exact")) {
    expect_error(
      hr_tt_kde(boar_tt, bbox = bbox, res = as_units(50, "m"), method = method),
      "the UD of group Calou is 0 on the whole grid"
    )
  }
})

test_that("hr_tt_kde matches individual bandwidths to the right group", {
  # track "b" is stored before track "a", so the order in which the groups
  # appear in the data differs from the order of the group keys
  set.seed(1)
  coords <- data.frame(
    id = rep(c("b", "a"), each = 50),
    x = stats::rnorm(100, 0, rep(c(10000, 100), each = 50)),
    y = stats::rnorm(100, 0, rep(c(10000, 100), each = 50))
  )
  coords$time <- as.POSIXct("2024-01-01", tz = "UTC") +
    seq_len(nrow(coords)) * 60
  tracks <- move2::mt_as_move2(
    sf::st_as_sf(coords, coords = c("x", "y"), crs = 32630),
    time_column = "time",
    track_id_column = "id"
  )
  expected_h_ref <- function(id) {
    xy <- coords[coords$id == id, ]
    sqrt(0.5 * (stats::var(xy$x) + stats::var(xy$y))) * nrow(xy)^(-1 / 6)
  }

  # the default grid is shared by the two tracks, so its cells are too large
  # for the bandwidth of track "a", whose locations are much closer together
  expect_warning(
    kde <- hr_tt_kde(tracks, h = "h_ref_indiv"),
    "the bandwidth \\(h\\) of 1 group\\(s\\) is too small"
  )
  expect_equal(kde$h[kde$id == "a"], as_units(expected_h_ref("a"), "m"))
  expect_equal(kde$h[kde$id == "b"], as_units(expected_h_ref("b"), "m"))

  # the internal helper returns bandwidths in group index order
  xy <- sf::st_coordinates(tracks)
  group_index <- ifelse(coords$id == "a", 1L, 2L)
  expect_equal(
    h_ref_indiv(xy, group_index),
    c(expected_h_ref("a"), expected_h_ref("b"))
  )

  # a vector of bandwidths is matched to the tracks in the order of the
  # metadata (b, then a), in which they are returned
  expect_warning(
    kde_h <- hr_tt_kde(tracks, h = as_units(c(10, 20), "m")),
    "the bandwidth \\(h\\) of 2 group\\(s\\) is too small"
  )
  expect_equal(kde_h$h[kde_h$id == "b"], as_units(10, "m"))
  expect_equal(kde_h$h[kde_h$id == "a"], as_units(20, "m"))
})

test_that("hr_tt_kde returns the tracks of ungrouped data in metadata order", {
  # the events are in the order a, b, c, whilst the metadata is in the order
  # b, a, c
  x <- tt_order_time(
    readRDS(file.path(test_path("testdata"), "example_tt_2.rds"))
  )
  x <- sf::st_transform(x, "+proj=laea +lon_0=0 +lat_0=0")
  kde <- hr_tt_kde(x, h = as_units(c(100, 200, 300), "km"))
  expect_s3_class(kde$track_id, "factor")
  expect_equal(as.character(kde$track_id), c("b", "a", "c"))
  expect_equal(names(kde$ud), c("b", "a", "c"))
  # per-track values are matched in the same order
  expect_equal(kde$h, as_units(c(1e5, 2e5, 3e5), "m"))
  # each track with its own UD
  kde_by_key <- hr_tt_kde(
    dplyr::group_by(x, track_id),
    h = as_units(c(200, 100, 300), "km")
  )
  expect_equal(as.character(kde_by_key$track_id), c("a", "b", "c"))
  expect_equal(
    lapply(kde$ud, terra::values),
    lapply(kde_by_key$ud, terra::values)[c("b", "a", "c")]
  )
  # and so are the isopleths
  iso <- hr_tt_kde(x, h = as_units(c(100, 200, 300), "km"), levels = 0.5)
  expect_equal(as.character(iso$track_id), c("b", "a", "c"))
})

test_that("hr_tt_kde ignores events without a location", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_tt_empty <- boar_tt
  sf::st_geometry(boar_tt_empty)[5] <- sf::st_point()

  kde_empty <- hr_tt_kde(boar_tt_empty, res = as_units(50, "m"))
  kde_removed <- hr_tt_kde(boar_tt[-5, ], res = as_units(50, "m"))
  expect_equal(kde_empty$h, kde_removed$h)
  expect_equal(
    lapply(kde_empty$ud, terra::values),
    lapply(kde_removed$ud, terra::values)
  )

  # a group without any location cannot be estimated
  boar_tt_empty <- boar_tt
  first_track <- event_track_id(boar_tt) == event_track_id(boar_tt)[1]
  sf::st_geometry(boar_tt_empty)[first_track] <- sf::st_point()
  expect_error(
    hr_tt_kde(boar_tt_empty, res = as_units(50, "m")),
    "each group must contain at least one event with a location"
  )
  # nor can x without any location, or without events
  sf::st_geometry(boar_tt_empty) <- sf::st_sfc(
    rep(list(sf::st_point()), nrow(boar_tt_empty)),
    crs = sf::st_crs(boar_tt)
  )
  expect_error(
    hr_tt_kde(boar_tt_empty, res = as_units(50, "m")),
    "x has no events with a location"
  )
  expect_error(
    hr_tt_kde(boar_tt[0, ], res = as_units(50, "m")),
    "x has no events with a location"
  )
})

test_that("hr_tt_kde handles groups with a single location", {
  set.seed(2)
  coords <- data.frame(
    id = c(rep("a", 20), "b"),
    x = c(stats::rnorm(20, 0, 100), 50),
    y = c(stats::rnorm(20, 0, 100), 50)
  )
  coords$time <- as.POSIXct("2024-01-01", tz = "UTC") +
    seq_len(nrow(coords)) * 60
  tracks <- move2::mt_as_move2(
    sf::st_as_sf(coords, coords = c("x", "y"), crs = 32630),
    time_column = "time",
    track_id_column = "id"
  )

  # the mean reference bandwidth is computed from the groups for which it is
  # defined, and used for all groups
  kde <- hr_tt_kde(tracks)
  h_ref_a <- h_ref_indiv(sf::st_coordinates(tracks)[1:20, ], rep(1, 20))
  expect_equal(kde$h, as_units(rep(h_ref_a, 2), "m"))
  expect_equal(
    unname(unlist(terra::global(kde$ud[[2]], "sum"))),
    1
  )
  # a numeric bandwidth can be used for a single location (this one is
  # smaller than the cells of the default grid)
  expect_warning(hr_tt_kde(tracks, h = as_units(10, "m")), "is too small")
  # but the reference bandwidth of a single location is undefined
  expect_error(
    hr_tt_kde(tracks, h = "h_ref_indiv"),
    "fewer than two distinct locations"
  )
})

test_that("hr_tt_kde returns isopleths of class hr_tt_poly_tbl", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  boar_iso <- hr_tt_kde(boar_tt, levels = c(0.5, 0.95), res = as_units(50, "m"))
  expect_s3_class(boar_iso, "hr_tt_poly_tbl")
  expect_identical(
    class(boar_iso),
    class(hr_tt_ud_iso(
      hr_tt_kde(boar_tt, res = as_units(50, "m")),
      levels = c(0.5, 0.95)
    ))
  )

  # including for a single group
  first_track <- event_track_id(boar_tt) == event_track_id(boar_tt)[1]
  one_iso <- hr_tt_kde(
    boar_tt[first_track, ],
    levels = 0.5,
    res = as_units(50, "m")
  )
  expect_identical(class(one_iso), class(boar_iso))
})

test_that("hr_tt_kde rejects groups without events", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # a grouping factor with an unused level, kept as a group with .drop = FALSE
  boar_tt$group <- factor(
    as.character(boar_tt$name),
    levels = c("unused", levels(boar_tt$name))
  )
  boar_grouped <- dplyr::group_by(boar_tt, group, .drop = FALSE)
  expect_error(
    hr_tt_kde(boar_grouped, res = as_units(50, "m")),
    "groups without events \\(unused\\).*group_by\\(x, group, .drop = TRUE\\)"
  )
  # the suggested regrouping removes them
  expect_equal(
    hr_tt_kde(
      dplyr::group_by(boar_grouped, group, .drop = TRUE),
      levels = 0.5,
      res = as_units(50, "m")
    ),
    hr_tt_kde(
      dplyr::group_by(boar_tt, group),
      levels = 0.5,
      res = as_units(50, "m")
    )
  )

  # groups emptied by filter(.preserve = TRUE)
  boar_filtered <- boar_tt |>
    dplyr::group_by(name) |>
    dplyr::filter(name != "Brock", .preserve = TRUE)
  expect_error(
    hr_tt_kde(boar_filtered, res = as_units(50, "m")),
    "groups without events \\(Brock\\).*group_by\\(x, name, .drop = TRUE\\)"
  )

  # the names of grouping variables that are not syntactic are quoted
  boar_tt$`life stage` <- boar_tt$group
  expect_error(
    hr_tt_kde(dplyr::group_by(boar_tt, `life stage`, .drop = FALSE)),
    "group_by(x, `life stage`, .drop = TRUE)",
    fixed = TRUE
  )
})

test_that("hr_tt_kde gives nearly the same UD with both methods", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # the bandwidths (about 210 m) span about 4 cells
  binned <- hr_tt_kde(boar_tt, res = as_units(50, "m"))
  exact <- hr_tt_kde(boar_tt, res = as_units(50, "m"), method = "exact")
  # the same groups, bandwidths and grids
  expect_equal(binned$h, exact$h)
  expect_equal(
    lapply(binned$ud, function(ud) as.vector(terra::ext(ud))),
    lapply(exact$ud, function(ud) as.vector(terra::ext(ud)))
  )
  # UDs that differ by less than 1% (they each sum to 1)
  ud_difference <- mapply(
    function(b, e) sum(abs(terra::values(b) - terra::values(e))),
    binned$ud,
    exact$ud
  )
  expect_true(all(ud_difference < 0.01))
  # and so do the areas of their isopleths
  binned_iso <- hr_tt_ud_iso(binned, levels = c(0.5, 0.95))
  exact_iso <- hr_tt_ud_iso(exact, levels = c(0.5, 0.95))
  expect_equal(
    as.numeric(binned_iso$area),
    as.numeric(exact_iso$area),
    tolerance = 0.01
  )
  # the isopleths can also be computed directly
  expect_equal(
    hr_tt_kde(boar_tt, res = as_units(50, "m"), levels = c(0.5, 0.95))$area,
    binned_iso$area
  )
  # an unknown method is rejected
  expect_error(hr_tt_kde(boar_tt, method = "fast"), "should be one of")
})

test_that("the binned UD is centred on the cells of the grid", {
  # a single location at the centre of a cell
  one <- move2::mt_as_move2(
    sf::st_as_sf(
      data.frame(
        id = "a",
        x = 1025,
        y = 2075,
        time = as.POSIXct("2024-01-01", tz = "UTC")
      ),
      coords = c("x", "y"),
      crs = 32630
    ),
    time_column = "time",
    track_id_column = "id"
  )
  bbox <- c(xmin = 0, ymin = 0, xmax = 2000, ymax = 4000)
  h <- as_units(100, "m")
  res <- as_units(50, "m")
  binned <- hr_tt_kde(one, h = h, res = res, bbox = bbox)$ud[[1]]
  exact <- hr_tt_kde(one, h = h, res = res, bbox = bbox, method = "exact")
  exact <- exact$ud[[1]]
  # the UD peaks at the cell of the location
  expect_equal(
    unname(terra::xyFromCell(binned, which.max(terra::values(binned)))[1, ]),
    c(1025, 2075)
  )
  # and is symmetric around it (it would be stretched if the grid points of
  # bkde2D() were not at the centres of the cells)
  ud <- terra::as.matrix(binned, wide = TRUE)
  window <- ud[
    terra::rowFromY(binned, 2075) + (-8:8),
    terra::colFromX(binned, 1025) + (-8:8)
  ]
  expect_equal(window, window[17:1, ])
  expect_equal(window, window[, 17:1])
  # as the exact UD
  expect_equal(
    terra::values(binned),
    terra::values(exact),
    tolerance = 0.01
  )
})

test_that("the binned UD includes the locations outside the grid", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # a grid that leaves out most of the locations of some of the animals,
  # which still add the tails of their kernels to the cells of the grid
  ext <- sf::st_bbox(boar_tt)
  bbox <- c(
    xmin = ext[["xmin"]] + 500,
    ymin = ext[["ymin"]] + 500,
    xmax = ext[["xmax"]] - 500,
    ymax = ext[["ymax"]] - 500
  )
  binned <- hr_tt_kde(boar_tt, res = as_units(50, "m"), bbox = bbox)
  exact <- hr_tt_kde(
    boar_tt,
    res = as_units(50, "m"),
    bbox = bbox,
    method = "exact"
  )
  ud_difference <- mapply(
    function(b, e) sum(abs(terra::values(b) - terra::values(e))),
    binned$ud,
    exact$ud
  )
  expect_true(all(ud_difference < 0.01))
  # so is the sum of the density, before standardisation
  density_sum <- function(ud) {
    as.numeric(terra::metags(ud)[terra::metags(ud)$name == "density_sum", 2])
  }
  expect_equal(
    vapply(binned$ud, density_sum, numeric(1)),
    vapply(exact$ud, density_sum, numeric(1)),
    tolerance = 0.01
  )
})

test_that("the binned UD warns of bandwidths too small for the grid", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # once for all the groups
  expect_warning(
    hr_tt_kde(boar_tt, h = as_units(10, "m"), res = as_units(50, "m")),
    "the bandwidth \\(h\\) of 4 group\\(s\\) is too small"
  )
  # the exact method evaluates the kernel at the centre of each cell
  expect_no_warning(hr_tt_kde(
    boar_tt,
    h = as_units(10, "m"),
    res = as_units(50, "m"),
    method = "exact"
  ))
})

test_that("kde_linbin_cpp splits each location between its grid points", {
  # a 3 x 2 grid of points, 10 apart, from (0, 100)
  bin <- function(x, y) kde_linbin_cpp(x, y, 0, 100, 10, 3L, 2L)
  # a location on a grid point is all on it
  expect_equal(bin(10, 100), matrix(c(0, 1, 0, 0, 0, 0), 3, 2))
  # a location between grid points is split in proportion to how close it is
  # to each of them
  expect_equal(bin(2.5, 105), matrix(c(0.375, 0.125, 0, 0.375, 0.125, 0), 3, 2))
  # a location on the last grid point is all on it
  expect_equal(bin(20, 110), matrix(c(0, 0, 0, 0, 0, 1), 3, 2))
  # locations outside the grid are moved to its nearest edge
  expect_equal(bin(-50, 200), bin(0, 110))
  # the counts sum to the number of locations
  set.seed(5)
  x <- stats::runif(100, 0, 20)
  y <- stats::runif(100, 100, 110)
  expect_equal(sum(bin(x, y)), 100)
  # a grid with a single point along an axis
  expect_equal(
    kde_linbin_cpp(c(3, 7), c(100, 100), 0, 100, 10, 2L, 1L),
    matrix(c(1, 1), 2, 1)
  )
})

test_that("kde_convolve_cpp is the product with the kernel matrices", {
  # the convolution as products with the (banded) kernel matrices along x and
  # along y, each with one row per cell and one column per grid point of the
  # binned counts, the centre of cell i being grid point i + offset
  kernel_matrix <- function(weights, n_cells, n_bins, offset) {
    distance <- abs(outer(seq_len(n_cells) + offset, seq_len(n_bins), "-"))
    kernel <- matrix(0, n_cells, n_bins)
    in_band <- distance < length(weights)
    kernel[in_band] <- weights[distance[in_band] + 1]
    kernel
  }
  check_convolution <- function(nbx, nby, ncx, ncy, offx, offy, lx, ly) {
    # sparse counts, as from the binning of a few locations
    counts <- matrix(
      stats::rexp(nbx * nby) * (stats::runif(nbx * nby) < 0.3),
      nbx,
      nby
    )
    wx <- stats::runif(lx + 1)
    wy <- stats::runif(ly + 1)
    expect_equal(
      kde_convolve_cpp(counts, wx, wy, ncx, ncy, offx, offy),
      kernel_matrix(wx, ncx, nbx, offx) %*%
        counts %*%
        t(kernel_matrix(wy, ncy, nby, offy)),
      tolerance = 1e-12
    )
  }
  set.seed(42)
  # grid points of the binned counts on both sides of the cells
  check_convolution(30, 25, 20, 15, 4, 6, 3, 5)
  # a kernel wider than the grid
  check_convolution(12, 10, 10, 8, 1, 2, 11, 9)
  # a kernel of a single grid point
  check_convolution(12, 10, 10, 8, 1, 2, 0, 0)
  # no grid points beyond the cells, and a single one along y
  check_convolution(10, 1, 10, 1, 0, 0, 2, 0)
  # no locations
  expect_equal(
    kde_convolve_cpp(matrix(0, 5, 4), 1, 1, 3, 2, 1, 1),
    matrix(0, 3, 2)
  )
})

test_that("kde_kernel_weights integrate to 1 over the band", {
  # 3.4 bandwidths of 25 are 85, i.e. 8 cells of 10
  weights <- kde_kernel_weights(n_bins = 100, h = 25, res = 10)
  expect_length(weights, 9)
  expect_equal(10 * (2 * sum(weights) - weights[1]), 1)
  expect_true(all(diff(weights) < 0))
  # at most as wide as the grid of binned counts
  expect_length(kde_kernel_weights(n_bins = 5, h = 25, res = 10), 5)
})

test_that("the binned UD is the KDE of KernSmooth::bkde2D()", {
  skip_if_not_installed("KernSmooth")
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  first_track <- event_track_id(boar_tt) == event_track_id(boar_tt)[1]
  xy <- sf::st_coordinates(boar_tt[first_track, ])
  res <- 50
  bbox <- align_kde_bbox(expand_kde_bbox(sf::st_bbox(boar_tt)), res)
  h <- h_ref_indiv(xy, rep(1, nrow(xy)))
  binned <- kde_density_binned(xy, bbox, res, h)

  # bkde2D() on the centres of the cells (which contain all the locations)
  n_cells <- round(c(
    bbox[["xmax"]] - bbox[["xmin"]],
    bbox[["ymax"]] - bbox[["ymin"]]
  ) / res)
  bkde <- KernSmooth::bkde2D(
    xy,
    bandwidth = c(h, h),
    gridsize = n_cells,
    range.x = list(
      c(bbox[["xmin"]] + res / 2, bbox[["xmax"]] - res / 2),
      c(bbox[["ymin"]] + res / 2, bbox[["ymax"]] - res / 2)
    )
  )
  expect_equal(binned, kde_ud_standardise(bkde$fhat), tolerance = 1e-10)
})

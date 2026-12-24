# a KDE needs projected data
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")

test_that("autoplot selects the UDs of a grouped tibble", {
  # the UDs summed by sex, as a grouped tibble
  kde_by_sex <- hr_tt_kde(example_proj) %>%
    dplyr::left_join(show_meta(example_tt), by = "track_id") %>%
    dplyr::group_by(sex) %>%
    hr_tt_ud_sum()
  p <- ggplot2::autoplot(kde_by_sex, id_to_plot = "male")
  expect_length(p$layers, 1)
  # the panel shows the UD of the males (the second group)
  expect_equal(
    p$layers[[1]]$data$value,
    terra::values(kde_by_sex$ud[[2]])[, 1]
  )
})

test_that("autoplot identifies the UDs by all the grouping variables", {
  # one UD per track, grouped by sex and track id: female_c, male_a, male_b
  kde <- hr_tt_kde(group_by_meta(example_proj, sex, track_id))
  p <- ggplot2::autoplot(kde, id_to_plot = "male_b")
  expect_length(p$layers, 1)
  expect_equal(
    p$layers[[1]]$data$value,
    terra::values(kde$ud[[3]])[, 1]
  )
  # a table without UDs has nothing to plot
  expect_error(ggplot2::autoplot(kde[0, ]), "x has no UDs")
  # an id must identify a UD
  expect_error(
    ggplot2::autoplot(kde, id_to_plot = "male"),
    "all id_to_plot must be ids of the UDs"
  )
})

test_that("raster_cells() samples rasters with more cells than max_cells", {
  r <- terra::rast(
    nrows = 100, ncols = 200, xmin = 0, xmax = 200, ymin = 0, ymax = 100,
    crs = "EPSG:32630"
  )
  terra::values(r) <- seq_len(terra::ncell(r))
  names(r) <- "ud"
  # a raster within max_cells: every cell, at its centre, with its value
  cells <- raster_cells(r, id = "a")
  expect_named(cells, c("x", "y", "value", "id"))
  expect_equal(nrow(cells), terra::ncell(r))
  expect_equal(cells$value, terra::values(r)[, 1])
  expect_equal(range(cells$x), c(0.5, 199.5))
  expect_true(all(cells$id == "a"))
  # a raster with more cells: sampled on a regular grid of coarser cells,
  # with about max_cells cells, still covering the whole raster
  sampled <- raster_cells(r, id = "a", max_cells = 2000)
  expect_lte(nrow(sampled), 2000 * 1.1)
  expect_gte(nrow(sampled), 2000 * 0.9)
  expect_equal(length(unique(diff(sort(unique(sampled$x))))), 1)
  expect_gt(min(diff(sort(unique(sampled$x)))), 1)
  expect_lt(min(sampled$x), 5)
  expect_gt(max(sampled$x), 195)
  # cells without a value (NA) are not plotted
  r[1:10] <- NA
  expect_equal(nrow(raster_cells(r, id = "a")), terra::ncell(r) - 10)
})

test_that("autoplot draws UDs with different resolutions in their panels", {
  # the UDs of two tracks on grids with different resolutions
  kde_coarse <- hr_tt_kde(
    example_proj %>% filter_by_meta(track_id == "a"),
    res = units::as_units(100000, "m")
  )
  kde_fine <- hr_tt_kde(
    example_proj %>% filter_by_meta(track_id == "b"),
    res = units::as_units(50000, "m")
  )
  kde <- rbind(kde_coarse, kde_fine)
  p <- ggplot2::autoplot(kde)
  # one layer and one panel per UD, in the order of the table
  expect_s3_class(p, "ggplot")
  expect_length(p$layers, 2)
  built <- ggplot2::ggplot_build(p)
  expect_equal(nrow(built$layout$layout), 2)
  expect_equal(as.character(built$layout$layout$id), c("a", "b"))
  # each UD is drawn with its own cells
  expect_equal(
    nrow(ggplot2::layer_data(p, 1)),
    terra::ncell(hr_tt_ud_unwrap(kde)$ud[[1]])
  )
  expect_equal(
    nrow(ggplot2::layer_data(p, 2)),
    terra::ncell(hr_tt_ud_unwrap(kde)$ud[[2]])
  )
  # the layout gives the rows and columns of the panels
  p_layout <- ggplot2::autoplot(kde, layout = c(1, 2))
  layout <- ggplot2::ggplot_build(p_layout)$layout$layout
  expect_equal(layout$ROW, c(1, 1))
  expect_equal(layout$COL, c(1, 2))
})

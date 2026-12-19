test_that("hr_group_labels() pastes the keys as tidyr::unite()", {
  skip_if_not_installed("tidyr")
  # factors, numbers, logicals and missing values, as unite() writes them
  keys <- tibble::tibble(
    sex = factor(c("f", NA, "m")),
    size = c(1.5, 2, NA),
    adult = c(TRUE, FALSE, NA)
  )
  expect_identical(
    hr_group_labels(keys),
    tidyr::unite(keys, col = "labels")$labels
  )
  expect_identical(
    hr_group_labels(keys),
    c("f_1.5_TRUE", "NA_2_FALSE", "m_NA_NA")
  )
  # a single key is written as it is
  expect_identical(hr_group_labels(keys["sex"]), c("f", "NA", "m"))
  # a key of locations is written as WKT, each distinct location once
  keys$centre <- sf::st_sfc(
    sf::st_point(c(0, 1)),
    sf::st_point(c(0, 1)),
    sf::st_point(c(2, 3))
  )
  expect_identical(
    hr_group_labels(keys),
    c("f_1.5_TRUE_POINT (0 1)", "NA_2_FALSE_POINT (0 1)", "m_NA_NA_POINT (2 3)")
  )
  # a grouped table is labelled by all its columns
  expect_identical(
    hr_group_labels(dplyr::group_by(keys, sex)),
    hr_group_labels(keys)
  )
  # a table without columns gives empty labels, as unite() does
  expect_identical(
    hr_group_labels(keys[0]),
    tidyr::unite(keys[0], col = "labels")$labels
  )
  # a table without rows gives no labels
  expect_identical(hr_group_labels(keys[0, ]), character(0))
})

test_that("check_no_empty_groups() names the empty groups by all their keys", {
  boar_tt <- readRDS(file.path(test_path("testdata"), "wildboar_tt.rds"))
  # two grouping factors, with an unused level kept as groups (.drop = FALSE)
  boar_tt$group <- factor(
    as.character(boar_tt$name),
    levels = c("unused", levels(boar_tt$name))
  )
  boar_tt$period <- factor("day", levels = c("day", "night"))
  boar_grouped <- dplyr::group_by(boar_tt, group, period, .drop = FALSE)
  # the empty groups, labelled as group_period
  expect_error(
    check_no_empty_groups(boar_grouped),
    "groups without events \\(unused_day, unused_night, [^)]*_night\\)"
  )
  # groups that all have events pass
  expect_null(check_no_empty_groups(dplyr::group_by(boar_tt, group)))
})

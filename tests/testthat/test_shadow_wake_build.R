test_that("set_alpha() sets the opacity of colours as scales::alpha()", {
  skip_if_not_installed("scales")
  set.seed(1)
  # colour names, hex colours with and without alpha, and missing colours
  colours <- c(
    sample(grDevices::colors(), 50),
    grDevices::rgb(runif(50), runif(50), runif(50), runif(50)),
    "#FF0000",
    "#FF000080",
    NA
  )
  alpha <- c(runif(length(colours) - 3), 1, 0, 0.5)
  expect_identical(set_alpha(colours, alpha), scales::alpha(colours, alpha))
  # opaque colours have no alpha, transparent ones do
  expect_identical(set_alpha("red", 1), "#FF0000")
  expect_identical(set_alpha("red", 0), "#FF000000")
  # a missing colour stays missing
  expect_identical(set_alpha(NA_character_, 0.5), NA_character_)
  # a missing alpha keeps the alpha of the colour
  expect_identical(
    set_alpha(c("#FF000080", "blue"), NA),
    scales::alpha(c("#FF000080", "blue"), NA)
  )
  expect_identical(set_alpha("#FF000080", NA), "#FF000080")
  # one alpha is recycled over the colours
  expect_identical(
    set_alpha(c("red", "blue"), 0.5),
    scales::alpha(c("red", "blue"), 0.5)
  )
  # no colours give no colours
  expect_identical(set_alpha(character(0), numeric(0)), character(0))
})

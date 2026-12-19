# Creates the bathymetry basemap of the Southern Ocean used in the article
# "Animations and maps" (animations.Rmd, in the parent directory of this
# script), and stores it in the folder vignettes/articles/data as
# southern_ocean_bathymetry.tif.
#
# The basemap is cropped from the "Ocean Bottom" raster of Natural Earth
# (1:50m, version 3.2.0; blended depth colours and relief shading of the ocean
# bottom derived from CleanTOPO2 data), which is in the public domain:
# https://www.naturalearthdata.com/downloads/50m-raster-data/50m-ocean-bottom/
# https://www.naturalearthdata.com/about/terms-of-use/
# Note that the ocean colour extends beneath the land as a flat tint, so land
# should be masked by drawing a land polygon layer on top of the raster.
#
# The raster is projected here, once, to the south polar projection used by
# the maps of the article (my_crs in animations.Rmd), at a resolution that
# matches that of the animations (they are about 570 pixels wide, and the
# raster is a disc that covers most of that: 400 columns is plenty).
# ggplot2 reprojects a raster that is not in the projection of the map every
# time it builds the plot, and a larger raster takes longer to draw: with the
# cropped raster in longitude and latitude instead, the third animation of the
# article (with daily steps) took about 15% longer to render (tidytracks
# 0.3.0.9003, December 2026; animate_map() draws the basemap only once, not
# for every frame).
# If you change my_crs in the article, change it here too.
#
# Run from the directory of the article (vignettes/articles), with terra
# available; you only need to do this if you want to change the extent,
# projection or resolution of the basemap:
#
#   cd vignettes/articles
#   Rscript code/southern_ocean_bathymetry.R

library(terra)

# the whole Southern Ocean, up to 15 degrees north of the northernmost
# location of the wandering albatross tracks (-30.57 degrees)
ext_so <- ext(-180, 180, -90, -15)

# south polar LAEA projection of the maps in the article
my_crs <- paste0(
  "+proj=laea +lat_0=-90 +lon_0=0 +x_0=0 +y_0=0 +datum=WGS84 +units=m +no_defs"
)

# number of columns of the projected raster
n_cols <- 400

# download and unzip the Natural Earth raster (49 MB)
url <- "https://naturalearth.s3.amazonaws.com/50m_raster/OB_50M.zip"
zip_file <- tempfile(fileext = ".zip")
old_options <- options(timeout = max(600, getOption("timeout")))
download.file(url, zip_file, mode = "wb")
options(old_options)
unzip(zip_file, exdir = tempdir())
ocean_bottom <- rast(file.path(tempdir(), "OB_50M", "OB_50M.tif"))

# crop and halve the resolution (to 1/15 degree)
bathymetry <- crop(ocean_bottom, ext_so) |>
  aggregate(fact = 2, fun = "mean")

# project to the projection of the maps, on a template of `n_cols` columns
# that covers the raster (the corners outside of the disc are NA)
extent_proj <- ext(project(bathymetry[[1]], my_crs))
template <- rast(
  extent_proj,
  ncols = n_cols,
  nrows = round(
    n_cols * (ymax(extent_proj) - ymin(extent_proj)) /
      (xmax(extent_proj) - xmin(extent_proj))
  ),
  crs = my_crs
)
bathymetry <- project(bathymetry, template, method = "bilinear") |>
  round() # keep it as an 8 bit RGB image

# lossless compression, as JPEG compression does not keep the NA corners (the
# colours are at most 229, so 255 is safe to use as the NA value)
writeRaster(
  bathymetry,
  "data/southern_ocean_bathymetry.tif",
  datatype = "INT1U",
  NAflag = 255,
  gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2", "ZLEVEL=9"),
  overwrite = TRUE
)

unlink(c(zip_file, file.path(tempdir(), "OB_50M")), recursive = TRUE)

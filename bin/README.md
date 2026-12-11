# Installing `tidytracks` from Local Package Archives

This directory contains pre-built binary packages for Windows and macOS, as well
as the source tarball for Linux (or source installs on any platform):

| Operating system | File | Type |
| --- | --- | --- |
| Windows | `tidytracks_<version>.zip` | Pre-built binary (no Rtools required) |
| macOS (Apple Silicon & Intel) | `tidytracks_<version>.tgz` | Pre-built binary (no Xcode tools required) |
| Linux (or any OS from source) | `tidytracks_<version>.tar.gz` | Source tarball (pure R, no compiler needed for `tidytracks` itself) |

## 1. Install CRAN dependencies

Because `install.packages(..., repos = NULL)` installs a local archive without
fetching dependencies from CRAN, install the required CRAN packages first
(requires **R >= 4.1.0**):

```r
install.packages(c(
  "cli", "dplyr", "foreach", "geodist", "gganimate", "ggplot2",
  "MASS", "move2", "patchwork", "purrr", "rlang", "s2", "scales",
  "sf", "terra", "tibble", "tidyr", "tidyterra", "tweenr",
  "units", "vctrs"
))
```

On **Linux**, the spatial dependencies (`sf`, `s2`, `terra`, `units`) require
system GIS libraries (`GDAL`, `GEOS`, `PROJ`, `UDUNITS`, and `sqlite3`), or can
be installed as pre-compiled binaries via Posit Package Manager / `r2u`.

Optional packages used by some examples, animations, or home-range comparisons
can also be installed if needed:

```r
install.packages(c(
  "adehabitatHR", "av", "basemaps", "emdist", "lwgeom",
  "reshape2", "rnaturalearth", "sp", "track2KBA", "trip"
))
```

## 2. Install `tidytracks`

Run the command for your operating system in R. The first form assumes your
working directory is the repository root; if you downloaded only the archive
file, pass its path directly (replacing `<version>` with the version number in
the filename).

### Windows

```r
# From the repository root:
install.packages(
  list.files("bin", pattern = "\\.zip$", full.names = TRUE),
  repos = NULL,
  type = "win.binary"
)

# Or using the file path directly:
# install.packages("path/to/tidytracks_<version>.zip", repos = NULL, type = "win.binary")
```

### macOS

`tidytracks` is a pure R package with no compiled code, so the `.tgz` binary
works on both Apple Silicon (`arm64`) and Intel (`x86_64`) Macs.

```r
# From the repository root:
install.packages(
  list.files("bin", pattern = "\\.tgz$", full.names = TRUE),
  repos = NULL,
  type = "mac.binary"
)

# Or using the file path directly:
# install.packages("path/to/tidytracks_<version>.tgz", repos = NULL, type = "mac.binary")
```

### Linux (or source install on any OS)

From R:

```r
# From the repository root:
install.packages(
  list.files("bin", pattern = "\\.tar\\.gz$", full.names = TRUE),
  repos = NULL,
  type = "source"
)

# Or using the file path directly:
# install.packages("path/to/tidytracks_<version>.tar.gz", repos = NULL, type = "source")
```

Or from a terminal:

```bash
R CMD INSTALL bin/tidytracks_*.tar.gz
```

## 3. Verify the installation

```r
library(tidytracks)
vignette("tidytracks")
```

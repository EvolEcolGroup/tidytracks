# Installing `tidytracks` from Local Package Archives

This directory contains pre-built binary packages for Windows and macOS (both
Apple Silicon and Intel), as well as the source tarball for Linux or source
installs on any platform:

| Operating system | Location | Type |
| --- | --- | --- |
| Windows | `bin/windows/tidytracks_<version>.zip` | Pre-built binary (no Rtools required) |
| macOS (Apple Silicon: M1–M4) | `bin/macos-arm64/tidytracks_<version>.tgz` | Pre-built binary (no Xcode tools required) |
| macOS (Intel) | `bin/macos-x86_64/tidytracks_<version>.tgz` | Pre-built binary (no Xcode tools required) |
| Linux (or any OS from source) | `bin/source/tidytracks_<version>.tar.gz` | Source tarball |

## Quick install with `pak` (recommended)

Install directly from the anonymised repository with one command; `pak`
installs the required CRAN dependencies automatically. If needed, first run
`install.packages("pak")`.

```r
# Windows
pak::pak("url::https://anonymous.4open.science/api/repo/tidytracks-3AEB/file/bin/windows/tidytracks_0.3.0.zip")

# macOS (Apple Silicon: M1–M4)
pak::pak("url::https://anonymous.4open.science/api/repo/tidytracks-3AEB/file/bin/macos-arm64/tidytracks_0.3.0.tgz")

# macOS (Intel)
pak::pak("url::https://anonymous.4open.science/api/repo/tidytracks-3AEB/file/bin/macos-x86_64/tidytracks_0.3.0.tgz")

# Linux (or source install on any OS)
pak::pak("url::https://anonymous.4open.science/api/repo/tidytracks-3AEB/file/bin/source/tidytracks_0.3.0.tar.gz")
```

The binary packages were built with R 4.6. If installation fails on another
version of R, use the source package instead (this needs Rtools on Windows, or
the Xcode command line tools on macOS).

Then open the bundled documentation website with
`tidytracks::tt_browse_site()` (see section 3).

Alternatively, to install from a downloaded copy of this repository, follow
the steps below.

## 1. Install CRAN dependencies

Because `install.packages(..., repos = NULL)` installs a local archive without
fetching dependencies from CRAN, install the required CRAN packages first
(requires **R >= 4.1.0**):

```r
install.packages(c(
  "cli", "dplyr", "foreach", "geodist", "gganimate", "ggplot2",
  "httpuv", "lifecycle", "lwgeom", "MASS", "move2", "patchwork",
  "purrr", "Rcpp", "rlang", "s2", "scales", "sf", "terra", "tibble",
  "tidyr", "tidyterra", "tweenr", "units", "vctrs"
))
```

On **Linux**, the spatial dependencies (`lwgeom`, `sf`, `s2`, `terra`, `units`)
require system GIS libraries (`GDAL`, `GEOS`, `PROJ`, `UDUNITS`, and `sqlite3`),
and installing `tidytracks` from the source tarball requires a C++ compiler
(e.g. `g++`). Pre-compiled CRAN binaries can be installed via Posit Package
Manager / `r2u`.

Optional packages used by some examples, animations, or home-range methods
can also be installed if needed:

```r
install.packages(c(
  "adehabitatHR", "amt", "av", "basemaps", "crstools", "ctmm",
  "emdist", "KernSmooth", "quadprog", "reshape2", "rnaturalearth",
  "sp", "track2KBA", "trip"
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
  list.files("bin/windows", pattern = "\\.zip$", full.names = TRUE),
  repos = NULL,
  type = "win.binary"
)

# Or using the file path directly:
# install.packages("path/to/tidytracks_<version>.zip", repos = NULL, type = "win.binary")
```

### macOS

Choose the folder matching your Mac's architecture (`arm64` for Apple Silicon
M1–M4, `x86_64` for Intel):

```r
# From the repository root (auto-selects Apple Silicon vs Intel):
arch_dir <- if (R.version$arch == "aarch64") "bin/macos-arm64" else "bin/macos-x86_64"
install.packages(
  list.files(arch_dir, pattern = "\\.tgz$", full.names = TRUE),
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
  list.files("bin/source", pattern = "\\.tar\\.gz$", full.names = TRUE),
  repos = NULL,
  type = "source"
)

# Or using the file path directly:
# install.packages("path/to/tidytracks_<version>.tar.gz", repos = NULL, type = "source")
```

Or from a terminal:

```bash
R CMD INSTALL bin/source/tidytracks_*.tar.gz
```

## 3. Verify the installation & browse offline documentation

```r
library(tidytracks)

# Open the bundled offline documentation website in your browser:
tt_browse_site()

# Stop the local documentation server when finished:
tt_stop_site()

# Or view the package vignette directly:
vignette("tidytracks")
```

# Scripts that we run ourselves

Some results are too slow to compute on CI, so scripts compute them, and we
commit their output. This note says which scripts to run before merging
`dev` into `main`, how to run them and what they produce. It also lists the
scripts in this folder, which rebuild the example data.

`data-raw/`, `vignettes/articles/` (articles are built only by pkgdown),
`dev_notes/` and `bench/` are in `.Rbuildignore`, so none of these scripts
or their outputs go into the package tarball (checked with
`R CMD build --no-build-vignettes`, 3 Dec 2026; `^\.git$` is there too, for
the `.git` file of a git worktree).

## Before merging `dev` into `main`

Run these with the `dev` code that will be merged, installed with
`R CMD INSTALL` (not `devtools::load_all()`, which compiles the C++ code
without optimisation), then commit their outputs and render the articles.

| article | script | how long | output (in `vignettes/articles/`) |
|---|---|---|---|
| Movement models with ctmm | `code/precompile_ctmm_models.R` | not recorded | `ctmm_models.Rmd`, `figures/ctmm_models/*.png` |
| Benchmark of common track operations | `code/operations_benchmark.R` | about 2.25 h, up to 70 GB of memory | `data/operations_benchmark_{timings,checks,session}.csv` |
| Benchmark of home range estimators | `code/hr_benchmark.R` | about 25 min | `data/hr_benchmark_{areas,timings,locoh_scaling,session}.csv` |

### Movement models with ctmm

The article is written in `vignettes/articles/ctmm_models.Rmd.orig`; edit
that file, never `ctmm_models.Rmd`. The script knits it into
`ctmm_models.Rmd` (code and output), and writes the figures to
`figures/ctmm_models/` (it deletes the old ones first). pkgdown then only
converts `ctmm_models.Rmd` to html. Run it from the root of the package,
with ctmm installed:

    Rscript vignettes/articles/code/precompile_ctmm_models.R

Rerun it whenever `ctmm_models.Rmd.orig`, the ctmm functions of tidytracks
(`ctmm_tt_*()`, `hr_tt_akde()`, `hr_tt_akde_pop()`, `mt_as_telemetry()`),
the functions the article uses to read and plot the data, or ctmm itself
change. Commit `ctmm_models.Rmd` and the figures (including deleted ones).

### The two benchmarks

The articles read the results from `data/*.csv`, and show the code of the
scripts with `knitr::read_chunk()`: so they must be rerun when the timed
functions change, and the article text checked against the new numbers.
Both scripts are run from `vignettes/articles/`, on an otherwise idle
machine, on a single performance core (see the header of each script, and
the `benchmarking` skill):

    cd vignettes/articles
    taskset -c 4 Rscript code/operations_benchmark.R
    taskset -c 4 Rscript --max-ppsize=500000 code/hr_benchmark.R

`Rscript code/<script>.R quick` runs a script on a few locations, to check
that it works, and writes to a temporary directory.

The simulated tracks are stored in `data/operations_benchmark_tracks.rds`
and `data/hr_benchmark_tracks.rds`. Simulate them again (with
`code/operations_benchmark_tracks.R`, a few seconds, and
`code/hr_benchmark_tracks.R`, about 8 minutes on 4 cores) only if the
simulation changes.

### Status on 3 December 2026

- **ctmm:** knitted on 19 Nov (`9bcc317`, after the units of #103). Rerun
  before the merge, as the ctmm sections of #90 will change the article.
- **Benchmark of common track operations:** run on 30 Oct (tidytracks
  0.2.1.9004). Since then `tt_split_trips()` has a `boundary_events`
  argument (#91), and the McConnell filter flags events without a location
  (#104): rerun before the merge, after the benchmark items of #90.
- **Benchmark of home range estimators:** run on 13 Nov. Since then the MCP
  and LoCoH code was rewritten (#102) and distances need units (#103; the
  script was updated in `d1d4cd9`): rerun before the merge.

## Articles that pkgdown renders

`Reading and cleaning data`, `Animations and maps` and the main vignette run
their code when the site is built, so they need no script; they must only
render without errors. "Animations and maps" downloads land polygons
(rnaturalearth) and an Esri basemap (basemaps), and renders three videos
with av: it needs a network connection and takes a few minutes. Its
`figures/animations/*.png` are written by every render (`fig.path`), and
nothing reads the committed copies.

## Data scripts in this folder

Run them from the root of the package. Rerun one only when its input or its
code changes; each writes files that are committed.

| script | input | output |
|---|---|---|
| `make_example_tt.R` | `raw_csv/example_tt.csv` | `data/example_tt.rda` (the `example_tt` dataset) |
| `make_example_tt_2.R` | `raw_csv/example_tt_2.csv` | `tests/testthat/testdata/example_tt_2.rds` |
| `make_testdata/make_test_tt_read_data.R` | simulated with move2 | `tests/testthat/testdata/test_tt_read_data_*.csv` |
| `make_testdata/make_boar.R` | `adehabitatHR::puechabonsp` | `tests/testthat/testdata/wildboar_tt.rds` |
| `make_buffalo_csv.R` | `ctmm::buffalo` | `vignettes/articles/data/buffalo_tracks.csv` (ctmm article) |
| `make_simulated_shag_tracks.R` | simulated; needs a high-resolution coastline, not distributed | `inst/extdata/shag_tracks.csv` (the example shag tracks) |
| `make_reading_cleaning_data.R` | `inst/extdata/shag_tracks.csv` | `vignettes/articles/data/shag_tracks_raw.csv` and `shags_dates_*.csv` ("Reading and cleaning data") |

If `make_buffalo_csv.R` is rerun, rerun the ctmm precompilation too; if
`inst/extdata/shag_tracks.csv` changes, rerun `make_reading_cleaning_data.R`.

`make_simulated_shag_tracks.R` cannot be rerun as it is: set `coast_dsn`
and `coast_layer` to a coastline of your own. Even with the same coastline,
other versions of R, sf or terra may give slightly different tracks.

Not here: the scripts of `tests/testthat/testdata/mt_sim1.rds` and
`test_tt_read_data_diff_date_times.csv`.

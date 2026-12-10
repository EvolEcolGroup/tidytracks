# time one call of mt_unique() or event_flag_duplicates() on simulated tracks
# usage: Rscript bench_dup.R <impl: mt|tt> <n_tracks> <n_per_track> <p_dup> <criterion>
args <- commandArgs(trailingOnly = TRUE)
impl <- args[1]
n_tracks <- as.integer(args[2])
n_per_track <- as.integer(args[3])
p_dup <- as.numeric(args[4])
criterion <- args[5]
lib <- Sys.getenv("TT_LIB")
suppressPackageStartupMessages(library(tidytracks, lib.loc = lib))

make_data <- function(n_tracks, n_per_track, p_dup, n_extra = 8) {
  n <- n_tracks * n_per_track
  df <- data.frame(
    track = rep(sprintf("bird_%03d", seq_len(n_tracks)), each = n_per_track),
    time = rep(
      as.POSIXct("2024-01-01", tz = "UTC") + (seq_len(n_per_track) - 1) * 300,
      n_tracks
    ),
    x = cumsum(stats::rnorm(n)),
    y = cumsum(stats::rnorm(n))
  )
  for (k in seq_len(n_extra)) {
    df[[paste0("v", k)]] <- switch(
      k %% 3 + 1,
      sample(letters, n, TRUE),
      stats::runif(n),
      sample.int(20L, n, TRUE)
    )
  }
  # copies of random events: exact, subsets (two missing values) or
  # conflicting (another location)
  dup_rows <- sample.int(n, round(n * p_dup))
  dups <- df[dup_rows, ]
  type <- sample(
    c("exact", "subset", "conflict"),
    length(dup_rows),
    TRUE,
    prob = c(0.5, 0.25, 0.25)
  )
  dups$v1[type == "subset"] <- NA
  dups$v2[type == "subset"] <- NA
  dups$x[type == "conflict"] <- dups$x[type == "conflict"] + 1
  df <- rbind(df, dups)
  df <- df[sample.int(nrow(df)), ]
  df <- df[order(df$track, df$time), ]
  rownames(df) <- NULL
  move2::mt_as_move2(
    df,
    coords = c("x", "y"),
    time_column = "time",
    track_id_column = "track",
    crs = 3857
  )
}

set.seed(1)
x <- make_data(n_tracks, n_per_track, p_dup)
flag_fun <- switch(
  impl,
  mt = function(x) !move2::mt_unique(x, criterion = criterion),
  tt = function(x) event_flag_duplicates(x, criterion = criterion)
)
# warm up on a few events
invisible(suppressWarnings(flag_fun(x[1:200, ])))
invisible(gc())
elapsed <- system.time(flag <- suppressWarnings(flag_fun(x)))[["elapsed"]]
cat(sprintf(
  "%s\t%d\t%.2f\t%s\t%.4f\t%d\t%.0f\n",
  impl, nrow(x), p_dup, criterion, elapsed, sum(flag), sum(as.numeric(which(flag)))
))

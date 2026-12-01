# data_clean.R
# trims the raw NFL play-by-play data (Horowitz, 2009-2016) down to the
# pass/run plays and columns used in the modeling vignette and API.
#
# input:  raw_data/nfl_pbp_2009_2016.csv
# output: data/nfl_pass_run.csv           

library(tidyverse)

raw_path <- "raw_data/nfl_pbp_2009_2016.csv"
out_path <- "cleaned_data/nfl_pass_run.csv"

raw <- read_csv(raw_path, na = c("NA", ""), show_col_types = FALSE,
                col_select = c(GameID, Season, qtr, down, ydstogo,
                               yrdline100, ScoreDiff, TimeSecs, PlayType))
nfl <- raw |>
  # response: keep only pass and run plays (sacks, kneels, punts, etc. dropped)
  filter(PlayType %in% c("Pass", "Run")) |>
  # drop rows with missing values in any kept column
  drop_na() |>
  mutate(
    PlayType = factor(PlayType, levels = c("Pass", "Run")),
    qtr      = as.integer(qtr),
    down     = as.integer(down)
  )

dir.create("cleaned_data", showWarnings = FALSE)
write_csv(nfl, out_path)

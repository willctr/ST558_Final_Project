# api.R
# plumber API serving the best model from index.qmd: a random forest
# (mtry = 2, 300 trees) that predicts Pass vs. Run from the game situation.
#

suppressPackageStartupMessages({
  library(plumber)
  library(tidymodels)
  library(ranger)
})

# read data and fit the best model on the data set

nfl <- readr::read_csv("cleaned_data/nfl_pass_run.csv", show_col_types = FALSE)

down_levels <- as.character(sort(unique(nfl$down)))
qtr_levels  <- as.character(sort(unique(nfl$qtr)))

nfl <- nfl |>
  dplyr::mutate(
    PlayType = factor(PlayType, levels = c("Pass", "Run")),
    down     = factor(down, levels = down_levels),
    qtr      = factor(qtr,  levels = qtr_levels)
  ) |>
  dplyr::select(PlayType, down, ydstogo, yrdline100, qtr, ScoreDiff, TimeSecs)

rf_spec <- rand_forest(mtry = 2, trees = 300) |>
  set_engine("ranger", num.threads = parallel::detectCores()) |>
  set_mode("classification")

set.seed(558)
final_fit <- workflow() |>
  add_recipe(recipe(PlayType ~ down + ydstogo + yrdline100 + qtr +
                      ScoreDiff + TimeSecs, data = nfl)) |>
  add_model(rf_spec) |>
  fit(data = nfl)

# default predictor values: mean (numeric) or most common class (factor)

most_common <- function(x) names(which.max(table(x)))

default_down       <- most_common(nfl$down)
default_qtr        <- most_common(nfl$qtr)
default_ydstogo    <- mean(nfl$ydstogo)
default_yrdline100 <- mean(nfl$yrdline100)
default_ScoreDiff  <- mean(nfl$ScoreDiff)
default_TimeSecs   <- mean(nfl$TimeSecs)

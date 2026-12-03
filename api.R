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

# endpoints

#* Predict whether a play will be a pass or a run
#* @param down Down (1-4). Default is the most common down.
#* @param ydstogo Yards needed for a first down. Default is the mean.
#* @param yrdline100 Yards from the opponent's end zone (1-99). Default is the mean.
#* @param qtr Quarter (1-4, 5 = overtime). Default is the most common quarter.
#* @param ScoreDiff Offense score minus defense score. Default is the mean.
#* @param TimeSecs Seconds remaining in the game. Default is the mean.
#* @get /pred
function(res,
         down       = default_down,
         ydstogo    = default_ydstogo,
         yrdline100 = default_yrdline100,
         qtr        = default_qtr,
         ScoreDiff  = default_ScoreDiff,
         TimeSecs   = default_TimeSecs) {
  
  down <- as.character(down)
  qtr  <- as.character(qtr)
  
  if (!(down %in% down_levels) || !(qtr %in% qtr_levels)) {
    res$status <- 400
    return(list(error = paste0(
      "down must be one of: ", paste(down_levels, collapse = ", "),
      "; qtr must be one of: ", paste(qtr_levels, collapse = ", "))))
  }
  
  new_play <- tibble::tibble(
    down       = factor(down, levels = down_levels),
    ydstogo    = as.numeric(ydstogo),
    yrdline100 = as.numeric(yrdline100),
    qtr        = factor(qtr, levels = qtr_levels),
    ScoreDiff  = as.numeric(ScoreDiff),
    TimeSecs   = as.numeric(TimeSecs)
  )
  
  if (anyNA(new_play)) {
    res$status <- 400
    return(list(error = "ydstogo, yrdline100, ScoreDiff and TimeSecs must be numbers."))
  }
  
  class_pred <- predict(final_fit, new_play, type = "class")
  prob_pred  <- predict(final_fit, new_play, type = "prob")
  
  list(
    prediction = as.character(class_pred$.pred_class),
    prob_pass  = round(prob_pred$.pred_Pass, 4),
    prob_run   = round(prob_pred$.pred_Run, 4),
    inputs     = as.list(new_play)
  )
}


#* author info
#* @get /info
function() {
  list(
    message = paste(
      "Name: Will Carter.",
      "Rendered site: https://willctr.github.io/ST558_Final_Project/"
    )
  )
}
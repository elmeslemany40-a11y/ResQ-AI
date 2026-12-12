# Next-shift forecast, over-capacity risk and team exports
source("R/common/setup.R", encoding = "UTF-8")
source("R/common/features.R", encoding = "UTF-8")
source("R/common/models.R", encoding = "UTF-8")
keras <- load_keras()

series <- readRDS("data/processed/shift_series.rds")
features <- readRDS("data/processed/model_table.rds")
bundle <- readRDS("outputs/models/forecast_bundle.rds")
pred <- fread("outputs/tables/07_predictions_all.csv")
best <- bundle$best_model
scaler <- bundle$scaler

# ---- Features for the next shift ----
last_date <- max(series$date)
last_no <- max(match(series[date == last_date]$shift, SHIFTS))
next_shift <- SHIFTS[last_no %% 3 + 1]
next_date <- if (last_no == 3) last_date + 1 else last_date
future <- data.table(borough = BOROUGHS, date = next_date, shift = next_shift,
                     calls = NA_integer_)
full <- rbind(series[, .(borough, date, shift, calls)], future)
ft <- add_features(full)
row <- ft[date == next_date & shift == next_shift]
row <- row[match(BOROUGHS, borough)]

predict_next <- function(model) {
  if (model == "Baseline")
    return(bundle$base_tab[row, on = .(borough, dow, shift), avg])
  i <- match(row$borough, scaler$borough)
  if (model == "LSTM") {
    s <- sequence_array(full, scaler, CFG$seq_len)
    ord <- match(paste(row$borough, row$date, row$shift),
                 paste(s$meta$borough, s$meta$date, s$meta$shift))
    z <- keras$models$load_model("outputs/models/LSTM.keras")$predict(
      s$x[ord, , , drop = FALSE], verbose = 0L)
  } else if (model == "MLP") {
    z <- keras$models$load_model("outputs/models/MLP.keras")$predict(
      tabular_matrix(row, scaler), verbose = 0L)
  } else {
    data <- features[complete.cases(features[, c(LAG_COLS, "sd_21"), with = FALSE])]
    setorder_series(data)
    tr <- data[split == "train"]
    j <- match(tr$borough, scaler$borough)
    z <- FNN::knn.reg(tabular_matrix(tr, scaler), tabular_matrix(row, scaler),
                      (tr$calls - scaler$mu[j]) / scaler$sigma[j], k = bundle$best_k)$pred
  }
  pmax(0, as.numeric(z) * scaler$sigma[i] + scaler$mu[i])
}

# ---- Uncertainty and capacity ----
size <- pred[split == "valid", .(size = estimate_size(actual, get(best))), by = borough]
capacity <- compute_capacity(features[split == "train"])

# ---- Probability calibration on the test set ----
test <- merge(merge(pred[split == "test"], size, by = "borough"),
              capacity[, .(borough, shift, capacity)], by = c("borough", "shift"))
test[, p_over := p_exceed(capacity, get(best), size)]
test[, over := as.integer(actual > capacity)]
save_table(data.table(
  brier_model = test[, mean((p_over - over)^2)],
  brier_constant_rate = test[, mean((mean(over) - over)^2)],
  mean_predicted_probability = mean(test$p_over),
  observed_rate = mean(test$over)), "08_risk_calibration")

# ---- Next-shift forecast and probability ----
out <- data.table(borough = BOROUGHS, date = next_date, shift = next_shift,
                  model = best, forecast_calls = round(predict_next(best), 1))
out <- merge(out, capacity[, .(borough, shift, capacity)], by = c("borough", "shift"))
setcolorder(out, c("borough", "date", "shift", "model", "forecast_calls", "capacity"))
out <- merge(out, size, by = "borough")
out[, p_over_capacity := round(p_exceed(capacity, forecast_calls, size), 4)]
q <- function(p) ifelse(is.finite(out$size),
  qnbinom(p, size = pmin(out$size, 1e7), mu = out$forecast_calls),
  qpois(p, out$forecast_calls))
out[, `:=`(lower_90 = q(0.05), upper_90 = q(0.95))]
out[, risk_level := fifelse(p_over_capacity >= 0.5, "High",
                    fifelse(p_over_capacity >= 0.2, "Medium", "Low"))]
# Inputs for the what-if capacity analysis
saveRDS(list(forecast = out[, .(borough, date, shift, forecast_calls, size)],
             base = capacity[shift == next_shift, .(borough, mean_train)]),
        "outputs/dashboard/risk_inputs.rds")
out[, size := NULL]
save_table(out, "next_shift_forecast", "outputs/team")
print(out)

# ---- Exports for Operations Research ----
save_table(test[, .(borough, date, shift, actual, forecast = round(get(best), 2),
                    capacity, p_over_capacity = round(p_over, 4))],
           "test_forecasts_for_OR", "outputs/team")
save_table(features[split == "train", .(historical_mean = mean(calls)),
                    by = .(borough, shift)], "historical_demand_by_shift", "outputs/team")

save_plot(ggplot(out, aes(borough, forecast_calls, fill = risk_level)) + geom_col() +
  geom_errorbar(aes(ymin = lower_90, ymax = upper_90), width = 0.25) +
  geom_point(aes(y = capacity), shape = 95, size = 14) +
  scale_fill_manual(values = RISK_COLS) +
  labs(title = paste("Next shift:", next_shift, next_date),
       subtitle = "Dash = simulated capacity; error bar = 90% interval",
       x = NULL, y = "Expected calls", fill = "Risk"), "18_next_shift_risk")

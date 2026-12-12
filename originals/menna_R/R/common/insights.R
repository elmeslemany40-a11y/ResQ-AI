# Key findings generated from the result files in `root`
build_insights <- function(root = ".") {
  read <- function(name, folder = "outputs/tables")
    data.table::fread(file.path(root, folder, paste0(name, ".csv")))
  pct <- function(x) paste0(formatC(100 * x, format = "f", digits = 1), "%")
  big <- function(x) format(round(x), big.mark = ",")
  num <- function(x, d = 2) formatC(x, format = "f", digits = d)
  out <- list()
  add <- function(title, expr) {
    text <- tryCatch(expr, error = function(e) NULL)
    if (length(text) == 1 && !is.na(text)) out[[title]] <<- text
  }

  add("Demand by area", {
    x <- read("04_borough_summary")[order(-calls)]
    sprintf("%s has the highest demand (%s of %s calls); %s has the lowest (%s).",
            x$borough[1], pct(x$share[1]), big(sum(x$calls)),
            x$borough[nrow(x)], pct(x$share[nrow(x)]))
  })
  add("Peak times", {
    h <- read("04_busiest_hours")[order(-calls)]
    d <- read("04_busiest_days")[order(-mean_daily_calls)]
    sprintf("Peak hour %02d:00, quietest hour %02d:00. Busiest weekday: %s (%s calls per day).",
            h$hour[1], h$hour[nrow(h)], d$dow[1], big(d$mean_daily_calls[1]))
  })
  add("Poisson fit", {
    f <- read("05_poisson_fit")
    sprintf(paste("Poisson is acceptable for %d of %d area-shift groups.",
                  "Dispersion index ranges from %s to %s."),
            sum(f$decision == "Poisson acceptable"), nrow(f),
            num(min(f$dispersion_index)), num(max(f$dispersion_index)))
  })
  add("Delay association", {
    a <- read("05_association_with_delay")[order(-cramers_v)]
    v <- a$cramers_v[1]
    strength <- if (v < 0.1) "very weak" else if (v < 0.3) "weak to moderate" else "strong"
    sprintf("Strongest association with delay: %s (Cramer's V = %s, %s).",
            tolower(label_values(a$variable[1])), num(v, 3), strength)
  })
  add("Historical over-capacity risk", {
    o <- read("05_over_capacity_historical")[order(-p_over_selected)]
    sprintf("Highest: %s, %s shift, %s (simulated capacity of %s calls).",
            o$borough[1], o$shift[1], pct(o$p_over_selected[1]), big(o$capacity[1]))
  })
  add("Demand pressure levels", {
    p <- read("06_kmeans_profiles")[order(pressure_level)]
    top <- p[nrow(p)]
    sprintf("K-Means found %d levels. The highest averages %s calls per hour with a %s delay rate.",
            nrow(p), num(top$mean_calls, 1), pct(top$delay_rate))
  })
  add("KNN classification", {
    r <- read("07_knn_classification_test")
    base <- r$accuracy[nrow(r)]
    note <- if (r$accuracy[1] <= base)
      "Accuracy does not exceed the naive baseline, so predictive value is limited."
      else "Accuracy exceeds the naive baseline."
    sprintf("%s: precision %s, recall %s, F1 %s, accuracy %s (naive %s). %s",
            r$model[1], pct(r$precision[1]), pct(r$recall[1]), num(r$f1[1]),
            pct(r$accuracy[1]), pct(base), note)
  })
  add("Forecasting", {
    m <- read("07_metrics_overall")
    valid <- m[split == "valid"][order(MAE)]
    test <- m[split == "test"]
    best <- valid$model[1]
    b <- test[model == best]
    gain <- 1 - b$MAE / test[model == "Baseline", MAE]
    note <- if (test[order(MAE)]$model[1] == best) "It is also the best on the test set." else
      sprintf("The lowest test error belongs to %s.", test[order(MAE)]$model[1])
    sprintf("%s selected on validation: test MAE %s, RMSE %s, %s %s than the baseline. %s",
            best, num(b$MAE), num(b$RMSE), pct(abs(gain)),
            if (gain >= 0) "better" else "worse", note)
  })
  add("Overfitting check", {
    l <- read("07_loss_history")
    best <- l[, .SD[which.min(Validation)], by = model]
    gap <- best$Validation / best$Training
    sprintf("Validation / training loss at the best epoch: %s. %s",
            paste(best$model, num(gap), collapse = ", "),
            if (all(gap < 1.2)) "No clear sign of overfitting."
            else "The gap is noticeable.")
  })
  add("Probability calibration", {
    c1 <- read("08_risk_calibration")
    sprintf("Brier score %s (constant rate %s). Predicted %s vs observed %s.",
            num(c1$brier_model, 3), num(c1$brier_constant_rate, 3),
            pct(c1$mean_predicted_probability), pct(c1$observed_rate))
  })
  add("Next shift", {
    n <- read("next_shift_forecast", "outputs/team")
    top <- n[order(-p_over_capacity, -forecast_calls)][1]
    holiday <- if (format(as.Date(n$date[1]), "%m-%d") %in% c("01-01", "07-04", "12-25", "12-31"))
      " This is a holiday, which the model does not account for." else ""
    sprintf("%s shift, %s: %s calls expected. Highest risk: %s (%s over capacity).%s",
            n$shift[1], n$date[1], big(sum(n$forecast_calls)), top$borough,
            pct(top$p_over_capacity), holiday)
  })
  out
}

# Display names for columns and coded values (dashboard and report)
COLUMN_LABELS <- c(
  borough = "Area", shift = "Shift", date = "Date", model = "Model", split = "Set",
  column = "Column", type = "Type", missing = "Missing", unique = "Unique values",
  missing_pct = "Missing %", step = "Step", removed = "Removed", remaining = "Remaining",
  shifts = "Shifts", mean = "Mean", variance = "Variance", sd = "Std. dev.",
  median = "Median", min = "Min", max = "Max", cv = "CV",
  dispersion_index = "Dispersion index", calls = "Calls", share = "Share",
  median_response_min = "Median response (min)", mean_calls_per_day = "Mean calls / day",
  mean_daily_calls = "Mean daily calls", dow = "Weekday", hour = "Hour",
  prior = "P(area)", likelihood = "P(delayed | area)", posterior = "P(area | delayed)",
  direct_check = "Direct estimate", p_call_from_borough = "P(call from area)",
  p_high_severity = "P(high severity)", n = "Records", lambda = "Mean (lambda)",
  chi_square = "Chi-square", df = "df", p_value = "p-value", aic_poisson = "AIC Poisson",
  aic_negbin = "AIC Neg. Binomial", nb_size = "NB size", decision = "Selected distribution",
  capacity = "Capacity", mean_train = "Mean training demand",
  p_over_empirical = "Empirical", p_over_poisson = "Poisson",
  p_over_negbin = "Neg. Binomial", p_over_selected = "Selected probability",
  scenario = "Scenario", variable = "Variable", cramers_v = "Cramer's V", pair = "Variables",
  pressure_level = "Pressure level", slots = "Time slots", mean_calls = "Mean calls / hour",
  sd_calls = "Std. dev.", high_severity_rate = "High-severity share",
  delay_rate = "Delay rate", severity = "Severity", accuracy = "Accuracy",
  precision = "Precision", recall = "Recall", f1 = "F1", WAPE_pct = "WAPE %",
  valid_MAE = "Validation MAE", from = "From", to = "To", rows = "Rows",
  forecast_calls = "Expected calls", p_over = "P(over capacity)",
  p_over_capacity = "P(over capacity)", lower_90 = "Lower 90%", upper_90 = "Upper 90%",
  risk_level = "Risk level", level = "Risk level", brier_model = "Brier score (model)",
  brier_constant_rate = "Brier score (constant rate)",
  mean_predicted_probability = "Mean predicted probability",
  observed_rate = "Observed rate", k = "K", wss = "Within-cluster SS",
  silhouette = "Silhouette", f1_majority = "F1 (majority vote)", threshold = "Threshold", p_delayed = "P(delayed)", value = "Value"
)
VALUE_LABELS <- c(
  severity = "Severity", borough = "Area", shift = "Shift", dow = "Weekday",
  hour = "Hour", is_weekend = "Weekend", hourly_load = "Hourly load",
  call_type = "Call type", dispatch_valid = "Dispatch time valid",
  dispatch_sec = "Dispatch time", onscene = "First on scene",
  response_valid = "Response time valid", dispatch_area = "Dispatch area",
  zipcode = "ZIP code", response_sec = "Response time", delayed = "Delayed", datetime = "Date and time",
  incident_id = "Incident ID", train = "Train", valid = "Validation", test = "Test"
)
PERCENT_COLUMNS <- c("share", "prior", "likelihood", "posterior", "direct_check",
                     "p_call_from_borough", "p_high_severity", "p_over_empirical",
                     "p_over_poisson", "p_over_negbin", "p_over_selected", "p_over",
                     "p_over_capacity", "delay_rate", "high_severity_rate", "accuracy",
                     "precision", "recall", "p_delayed", "mean_predicted_probability",
                     "observed_rate")

label_values <- function(x) {
  x <- as.character(x)
  vapply(strsplit(x, " "), function(words) {
    hit <- words %in% names(VALUE_LABELS)
    words[hit] <- VALUE_LABELS[words[hit]]
    paste(words, collapse = " ")
  }, character(1))
}

label_columns <- function(names_in) {
  ifelse(names_in %in% names(COLUMN_LABELS), COLUMN_LABELS[names_in], names_in)
}

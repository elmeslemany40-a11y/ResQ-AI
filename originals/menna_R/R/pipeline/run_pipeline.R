# Runs all pipeline steps in order
source("R/common/report.R", encoding = "UTF-8")

STEPS <- c("01_download", "02_audit_clean", "03_features", "04_eda", "05_probability",
           "06_kmeans", "07_forecasting", "08_forecast_risk")

run_pipeline <- function(report = TRUE) {
  for (step in STEPS) {
    message("========== ", step, " ==========")
    source(file.path("R/pipeline", paste0(step, ".R")), local = new.env(), encoding = "UTF-8")
  }
  if (report) {
    message("========== report ==========")
    build_report()
  }
  writeLines("complete", "outputs/COMPLETE")
  message("Finished successfully.")
}

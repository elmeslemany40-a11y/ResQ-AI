# Creates a six-month file to demonstrate running the dashboard on new data
# Run from the project folder after run_all.R
library(data.table)
x <- fread("data/processed/ems_clean_shared.csv")
x <- x[as.Date(date) > max(as.Date(date)) - 183]
demo <- x[, .(cad_incident_id = incident_id, incident_datetime = datetime, borough,
              initial_severity_level_code = severity,
              incident_response_seconds_qy = response_sec)]
fwrite(demo, "data/demo_sample.csv")
message("Saved data/demo_sample.csv with ", format(nrow(demo), big.mark = ","), " rows")

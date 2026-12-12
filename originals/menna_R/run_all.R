# Runs the full analysis. Set the working directory to the project folder first.
source("R/pipeline/run_pipeline.R", encoding = "UTF-8")
unlink("outputs/COMPLETE")
run_pipeline()
message("Open the dashboard with: shiny::runApp()")

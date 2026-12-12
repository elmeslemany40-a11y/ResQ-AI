# Run once on a new computer
# Run the commands one at a time: RStudio may restart R after the first one
install.packages(c("data.table", "ggplot2", "scales", "MASS", "FNN", "class",
                   "cluster", "reticulate", "rmarkdown", "knitr",
                   "shiny", "bslib", "DT", "plotly", "callr"))

# TensorFlow / Keras backend (requires Python 3.11)
library(reticulate)
if (!virtualenv_exists("r-resq")) {
  virtualenv_create("r-resq", version = "3.11")
  virtualenv_install("r-resq", c("tensorflow", "keras"))
}
# Restart R when finished

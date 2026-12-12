# ResQ AI — Emergency Demand Forecasting & Probabilistic Risk Analysis

Data Science Practice module of the ResQ AI project, written in R.

## Run
```r
source("install_packages.R")                 # first time only
source("run_all.R", encoding = "UTF-8")      # full analysis
shiny::runApp()                              # dashboard
```

## Structure
```
config.R                 settings
run_all.R                runs the full analysis
app.R                    dashboard entry point
R/common/                shared setup, theme, features, models, findings
R/pipeline/              01 download -> 08 forecast and risk
R/dashboard/             dashboard layout, server and one file per page
assets/                  borough boundaries for the Map page
reports/report.Rmd       report template
tools/                   report rebuild and demo sample
data/, outputs/, runs/   created when the project runs
```

The dashboard has a Light/Dark switch (top right), a Map page by borough, and a short loading screen.

## Method
- Data: NYC EMS Incident Dispatch Data (FDNY).
- Statistics: descriptive, empirical and conditional probability, Bayes, Poisson fit, correlation.
- Clustering: K-Means.
- Forecasting: historical average, KNN, MLP, LSTM (Keras through reticulate).
- Classification: KNN over-capacity alarm.
- Capacity values are simulated.

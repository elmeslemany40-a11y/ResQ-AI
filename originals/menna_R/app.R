# ResQ AI dashboard. Run from the project folder: shiny::runApp()
Sys.setlocale("LC_TIME", "C")   # English day and month names
library(shiny)
library(bslib)
library(data.table)
library(plotly)
library(DT)

for (file in c("R/common/theme.R", "R/common/labels.R", "R/common/insights.R",
               "R/common/models.R", "R/dashboard/helpers.R",
               list.files("R/dashboard/pages", full.names = TRUE),
               "R/dashboard/ui.R", "R/dashboard/server.R"))
  source(file, encoding = "UTF-8")

options(shiny.maxRequestSize = 3 * 1024^3)   # allow large CSV uploads
shinyApp(ui, server)

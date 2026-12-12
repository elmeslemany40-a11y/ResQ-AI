risk_ui <- function() nav_panel("Next Shift Risk",
  sliderInput("what_if", "What-if capacity factor", 0.5, 2, 1.15, 0.05, width = "100%"),
  uiOutput("risk_cards"),
  panel("Expected demand vs capacity", graph("risk_plot", "420px")),
  panel("Details", DTOutput("risk_table")),
  panel("Downloads",
        div(class = "downloads",
            downloadButton("dl_next", "Next-shift forecast"),
            downloadButton("dl_or", "Test scenarios"),
            downloadButton("dl_hist", "Historical demand"),
            downloadButton("dl_levels", "Pressure levels"),
            downloadButton("dl_report", "Full report"))))

risk_server <- function(input, output, session, data) {
  risk <- reactive({
    r <- data$rds("outputs/dashboard/risk_inputs.rds")
    x <- merge(r$forecast, r$base, by = "borough")
    x[, capacity := as.integer(ceiling(input$what_if * mean_train))]
    x[, p_over := p_exceed(capacity, forecast_calls, size)]
    x[, level := fifelse(p_over >= 0.5, "High", fifelse(p_over >= 0.2, "Medium", "Low"))]
    x[]
  })
  output$risk_cards <- renderUI({
    x <- risk()
    do.call(layout_columns, lapply(seq_len(nrow(x)), function(i)
      kpi(x$borough[i], round(x$forecast_calls[i]),
          sprintf("%s risk | P(over %d) = %.1f%%", x$level[i], x$capacity[i], 100 * x$p_over[i]),
          RISK_COLS[[x$level[i]]])))
  })
  output$risk_plot <- renderPlotly(risk_chart(risk()))
  output$risk_table <- renderDT(show_table(
    risk()[, .(borough, date, shift, forecast_calls, capacity, p_over, level)], 1))

  download <- function(...) {
    parts <- file.path(...)
    downloadHandler(filename = function() basename(parts),
                    content = function(file) file.copy(data$path(parts), file))
  }
  output$dl_next <- download("outputs/team", "next_shift_forecast.csv")
  output$dl_or <- download("outputs/team", "test_forecasts_for_OR.csv")
  output$dl_hist <- download("outputs/team", "historical_demand_by_shift.csv")
  output$dl_levels <- download("outputs/team", "pressure_levels_by_slot.csv")
  output$dl_report <- download("report.html")
}

forecasting_ui <- function() nav_panel("Forecasting",
  two(panel("Test MAE by model (lower is better)", graph("model_mae", "320px")),
      panel("Training and validation loss",
            radioButtons("loss_model", NULL, c("LSTM", "MLP"), inline = TRUE),
            graph("loss", "280px"))),
  panel("Actual vs predicted",
        layout_columns(selectInput("f_model", "Model", names(MODEL_COLS), "LSTM"),
                       selectInput("f_area", "Area", NULL),
                       sliderInput("f_days", "Last days of the test set", 7, 90, 30)),
        graph("actual_pred")),
  two(panel("Residual distribution", graph("residuals", "320px")),
      panel("Metrics", DTOutput("metrics"))))

forecasting_server <- function(input, output, session, data) {
  predictions <- reactive(data$tbl("07_predictions_all"))
  observeEvent(data$root(), {       # preselect the model chosen on validation
    metrics <- data$tbl("07_metrics_overall")
    updateSelectInput(session, "f_model",
                      selected = metrics[split == "valid"][which.min(MAE), model])
  })
  output$model_mae <- renderPlotly({
    x <- data$tbl("07_metrics_overall")[split == "test"]
    plot_ly(x, x = ~factor(model, names(MODEL_COLS)), y = ~MAE, type = "bar",
            marker = list(color = unname(MODEL_COLS[x$model])),
            text = ~sprintf("%.2f", MAE), textposition = "outside") |>
      style_plot("", "MAE (calls)") |>
      layout(yaxis = list(range = c(0, 1.15 * max(x$MAE))))
  })
  output$loss <- renderPlotly({
    x <- data$tbl("07_loss_history")[model == input$loss_model]
    plot_ly(x, x = ~epoch) |>
      add_lines(y = ~Training, name = "Training", line = list(color = COL$blue)) |>
      add_lines(y = ~Validation, name = "Validation", line = list(color = COL$accent)) |>
      style_plot("Epoch", "Loss (MSE)")
  })
  test_rows <- reactive({
    req(input$f_area %in% data$areas())
    predictions()[split == "test" & borough == input$f_area]
  })
  output$actual_pred <- renderPlotly({
    x <- test_rows()[as.Date(date) > max(as.Date(date)) - input$f_days]
    x[, time := as.POSIXct(as.character(date), tz = "UTC") +
        (match(shift, SHIFT_LEVELS) - 1) * 8 * 3600]
    setorder(x, time)
    plot_ly(x, x = ~time) |>
      add_lines(y = ~actual, name = "Actual", line = list(color = COL$navy)) |>
      add_lines(y = x[[input$f_model]], name = input$f_model,
                line = list(color = COL$accent, dash = "dot")) |>
      style_plot("", "Calls per shift")
  })
  output$residuals <- renderPlotly({
    x <- test_rows()
    plot_ly(x = x$actual - x[[input$f_model]], type = "histogram",
            marker = list(color = COL$blue)) |> style_plot("Actual - predicted", "Shifts")
  })
  output$metrics <- renderDT(show_table(data$tbl("07_metrics_overall"), 2, 12))
}

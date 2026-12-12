knn_ui <- function() nav_panel("KNN",
  two(panel("Regression: validation MAE by K", graph("knn_reg", "320px")),
      panel("Classification: validation F1 by K", graph("knn_f1", "320px"))),
  two(panel("Over-capacity confusion matrix (test set)", graph("confusion", "340px")),
      panel("Classification results (test set)", DTOutput("knn_test"))))

knn_server <- function(input, output, session, data) {
  output$knn_reg <- renderPlotly({
    x <- data$tbl("07_knn_regression_k")
    line_k(x$k, x$valid_MAE, COL$teal, "Validation MAE")
  })
  output$knn_f1 <- renderPlotly({
    x <- data$tbl("07_knn_classification_k")
    plot_ly(x, x = ~k) |>
      add_trace(y = ~f1_majority, name = "Majority vote", type = "scatter",
                mode = "lines+markers", line = list(color = COL$grey),
                marker = list(color = COL$grey)) |>
      add_trace(y = ~f1, name = "Tuned threshold", type = "scatter", mode = "lines+markers",
                line = list(color = COL$amber), marker = list(color = COL$amber)) |>
      style_plot("K", "Validation F1")
  })
  output$confusion <- renderPlotly({
    r <- data$tbl("07_knn_classification_test")[1]
    z <- matrix(c(r$TN, r$FN, r$FP, r$TP), 2)   # rows = actual, columns = predicted
    labels <- c("Not over", "Over")
    heat_plot(labels, labels, z, "Predicted", "Actual", colours = c("#FBF3E8", COL$accent),
              text = z, texttemplate = "%{text}")
  })
  output$knn_test <- renderDT(show_table(data$tbl("07_knn_classification_test")))
}

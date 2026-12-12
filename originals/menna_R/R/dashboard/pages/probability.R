probability_ui <- function() nav_panel("Probability",
  navset_card_tab(
    nav_panel("Descriptive statistics", DTOutput("desc")),
    nav_panel("Conditional probability",
      selectInput("condition", "Condition on", c("Area" = "borough", "Shift" = "shift",
                                                 "Severity" = "severity", "Weekday" = "dow")),
      graph("conditional"),
      h5("Bayes theorem"), DTOutput("bayes"),
      h5("High-severity probability by area and shift"), DTOutput("high_sev")),
    nav_panel("Poisson fit",
      two(selectInput("p_area", "Area", NULL), selectInput("p_shift", "Shift", SHIFT_LEVELS)),
      uiOutput("poisson_text"), graph("poisson"), DTOutput("poisson_table")),
    nav_panel("Over-capacity",
      h5("Capacity scenarios"), graph("sensitivity"),
      h5("Probability by area and shift"), DTOutput("over_table")),
    nav_panel("Correlation",
      radioButtons("cor_method", NULL, c("Spearman" = "spearman", "Pearson" = "pearson"),
                   inline = TRUE),
      graph("correlation", "460px"),
      h5("Association with delay"), DTOutput("assoc_delay"),
      h5("Severity, place and time"), DTOutput("assoc_other"))))

probability_server <- function(input, output, session, data) {
  output$desc <- renderDT(show_table(data$tbl("05_descriptive_stats"), 2, 15))
  output$conditional <- renderPlotly({
    x <- data$tbl("05_p_delay_given")[condition == input$condition]
    x[, value := as.character(value)]
    levels <- switch(input$condition, dow = DAY_LEVELS, shift = SHIFT_LEVELS, unique(x$value))
    plot_ly(x, x = ~factor(value, levels), y = ~p_delayed, type = "bar",
            marker = list(color = COL$accent)) |>
      style_plot("", "P(delayed)") |> layout(yaxis = list(tickformat = ".0%"))
  })
  output$bayes <- renderDT(show_table(data$tbl("05_bayes_borough_given_delayed")))
  output$high_sev <- renderDT(show_table(data$tbl("05_p_high_severity_given_borough_shift")))

  poisson_row <- reactive({
    req(input$p_area %in% data$areas())
    data$tbl("05_poisson_fit")[borough == input$p_area & shift == input$p_shift]
  })
  output$poisson_text <- renderUI({
    r <- poisson_row()
    req(nrow(r) == 1)
    p(strong(r$decision), sprintf(
      "  |  Mean %.1f  |  Dispersion %.2f  |  p-value %.2g  |  AIC: Poisson %.0f, NegBin %.0f",
      r$lambda, r$dispersion_index, r$p_value, r$aic_poisson, r$aic_negbin))
  })
  output$poisson <- renderPlotly({
    r <- poisson_row()
    req(nrow(r) == 1)
    y <- data$rds("outputs/dashboard/train_series.rds")[
      borough == input$p_area & shift == input$p_shift, calls]
    k <- seq(min(y), max(y))
    plot_ly(x = k) |>
      add_bars(y = tabulate(y - min(y) + 1, length(k)) / length(y), name = "Observed",
               marker = list(color = "rgba(140,150,170,.45)")) |>
      add_lines(y = dpois(k, r$lambda), name = "Poisson", line = list(color = COL$accent)) |>
      add_lines(y = dnbinom(k, size = r$nb_size, mu = r$lambda), name = "Negative Binomial",
                line = list(color = COL$teal)) |>
      style_plot("Calls per shift", "Probability")
  })
  output$poisson_table <- renderDT(show_table(data$tbl("05_poisson_fit")))
  output$sensitivity <- renderPlotly({
    x <- data$tbl("05_capacity_sensitivity")[, .(p_over = mean(p_over)),
                                             by = .(borough, scenario)]
    plot_ly(x, x = ~borough, y = ~p_over, type = "bar",
            color = ~factor(scenario, c("tight", "base", "relaxed")),
            colors = c(COL$accent, COL$amber, COL$teal)) |>
      style_plot("", "Share of shifts over capacity") |>
      layout(yaxis = list(tickformat = ".0%"))
  })
  output$over_table <- renderDT(show_table(data$tbl("05_over_capacity_historical"), 2, 15))
  output$correlation <- renderPlotly({
    x <- data$tbl(paste0("05_correlation_", input$cor_method))
    m <- as.matrix(x[, -1])
    heat_plot(label_values(colnames(m)), label_values(x$variable), m,
              colours = c(COL$accent, "#FBF3E8", COL$blue), zmin = -1, zmax = 1,
              text = round(m, 2), texttemplate = "%{text}")
  })
  output$assoc_delay <- renderDT(show_table(data$tbl("05_association_with_delay"), 4))
  output$assoc_other <- renderDT(show_table(data$tbl("05_association_severity_place_time"), 4))
}

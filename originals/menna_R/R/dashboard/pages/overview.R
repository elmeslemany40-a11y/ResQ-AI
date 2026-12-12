overview_ui <- function() nav_panel("Overview",
  uiOutput("hero"),
  uiOutput("kpis"),
  h4(class = "section", "Next shift by area"),
  layout_columns(col_widths = c(5, 7),
    uiOutput("risk_tiles"),
    panel("Expected demand vs capacity", graph("overview_risk", "400px"))),
  h4(class = "section", "Demand patterns"),
  layout_columns(col_widths = c(4, 8),
    panel("Share of calls by area", graph("overview_share", "340px")),
    panel("Daily calls with 7-day average", graph("overview_trend", "340px"))),
  h4(class = "section", "Key findings"),
  uiOutput("findings"))

overview_server <- function(input, output, session, data) {
  forecast <- reactive(data$tbl("next_shift_forecast", "outputs/team"))
  best_model <- reactive({
    metrics <- data$tbl("07_metrics_overall")
    metrics[split == "valid"][which.min(MAE), model]
  })

  output$hero <- renderUI({
    a <- data$agg()
    f <- forecast()
    div(class = "hero",
        tags$svg(class = "ecg", viewBox = "0 0 600 80", preserveAspectRatio = "none",
                 tags$path(d = paste("M0 40 H120 L135 40 L150 10 L170 70 L185 40 H300",
                                     "L315 40 L330 14 L350 66 L365 40 H600"))),
        div(class = "hero-text",
            div(class = "hero-eyebrow", "ResQ AI"),
            h1("Emergency Demand & Risk Analytics"),
            p(sprintf("%s emergency calls across %d areas, %s to %s",
                      format(sum(a$calls), big.mark = ","), uniqueN(a$borough),
                      format(min(a$date), "%b %Y"), format(max(a$date), "%b %Y")))),
        div(class = "hero-next",
            shift_dial(f$shift[1], sum(f$forecast_calls)),
            div(class = "hero-next-text",
                div(class = "chip-label", span(class = "live-dot"), "Next shift"),
                div(class = "chip-value", f$shift[1]),
                div(class = "chip-label", format(as.Date(f$date[1]), "%A, %d %b %Y")))))
  })

  output$kpis <- renderUI({
    a <- data$agg()
    metrics <- data$tbl("07_metrics_overall")
    test <- metrics[split == "test" & model == best_model()]
    base <- metrics[split == "test" & model == "Baseline", MAE]
    f <- forecast()
    total <- sum(a$calls)
    delayed <- 100 * sum(a$delayed) / sum(a$with_response)
    layout_columns(
      kpi("Emergency calls", format(total, big.mark = ","),
          sprintf("%s calls per day", format(round(total / uniqueN(a$date)), big.mark = ",")),
          COL$accent, "phone-volume", count = total),
      kpi("Delayed responses", sprintf("%.1f%%", delayed), "Above the delay threshold",
          COL$amber, "hourglass-half", count = delayed, decimals = 1, suffix = "%"),
      kpi("Selected model", best_model(), "Lowest validation error", COL$teal, "brain"),
      kpi("Test MAE", sprintf("%.2f", test$MAE),
          sprintf("%.0f%% %s than baseline", abs(100 * (1 - test$MAE / base)),
                  if (test$MAE <= base) "better" else "worse"),
          COL$blue, "bullseye", count = test$MAE, decimals = 2),
      kpi("Expected next shift", format(round(sum(f$forecast_calls)), big.mark = ","),
          "Calls, all areas", "#9B7EBD", "chart-line", count = round(sum(f$forecast_calls))))
  })

  risk <- reactive({
    x <- copy(forecast())
    x[, `:=`(p_over = p_over_capacity, level = risk_level)]
    x
  })
  output$risk_tiles <- renderUI({
    x <- risk()
    div(class = "tiles", lapply(seq_len(nrow(x)), function(i)
      risk_tile(x$borough[i], x$forecast_calls[i], x$capacity[i], x$p_over[i], x$level[i])))
  })
  output$overview_risk <- renderPlotly(risk_chart(risk()))

  output$overview_share <- renderPlotly({
    x <- data$agg()[, .(calls = sum(calls)), by = borough][order(-calls)]
    plot_ly(x, labels = ~borough, values = ~calls, type = "pie", hole = 0.62,
            marker = list(colors = AREA_COLS[seq_len(nrow(x))],
                          line = list(color = "rgba(140,150,170,.35)", width = 2)),
            textinfo = "percent", sort = FALSE) |>
      layout(showlegend = TRUE, legend = list(orientation = "h", y = -0.05),
             paper_bgcolor = CLEAR) |>
      config(displaylogo = FALSE)
  })
  output$overview_trend <- renderPlotly({
    x <- data$agg()[, .(calls = sum(calls)), by = date][order(date)]
    x[, average := frollmean(calls, 7, align = "right")]
    plot_ly(x, x = ~date) |>
      add_lines(y = ~calls, name = "Daily calls", line = list(color = "rgba(140,150,170,.45)", width = 1)) |>
      add_lines(y = ~average, name = "7-day average", line = list(color = COL$accent, width = 3)) |>
      style_plot("", "Calls")
  })

  output$findings <- renderUI({
    folder <- data$root()   # evaluate before use
    items <- build_insights(folder)
    div(class = "findings", lapply(names(items), function(n)
      div(class = "finding", div(class = "finding-title", n), div(items[[n]]))))
  })
}

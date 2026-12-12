exploration_ui <- function() nav_panel("Exploration",
  layout_sidebar(
    sidebar = sidebar(width = 310, uiOutput("eda_filters")),
    two(panel("Calls by area", graph("eda_area")), panel("Calls by hour", graph("eda_hour"))),
    two(panel("Average calls by weekday and hour", graph("eda_heat")),
        panel("Daily rhythm (24 hours)", graph("eda_clock"))),
    panel("Daily demand", graph("eda_daily")),
    two(panel("Delay rate by severity (1 = most urgent)", graph("eda_sev")),
        panel("Delay rate by area", graph("eda_delay_area")))))

exploration_server <- function(input, output, session, data) {
  output$eda_filters <- renderUI({
    a <- data$agg()
    tagList(checkboxGroupInput("eda_areas", "Areas", data$areas(), data$areas()),
            dateRangeInput("eda_dates", "Period", min(a$date), max(a$date),
                           min(a$date), max(a$date)))
  })
  filtered <- reactive({
    req(input$eda_dates)
    x <- data$agg()[borough %in% input$eda_areas &
                      date >= input$eda_dates[1] & date <= input$eda_dates[2]]
    validate(need(nrow(x) > 0, "No calls for this selection."))
    x
  })
  output$eda_area <- renderPlotly({
    x <- filtered()[, .(calls = sum(calls)), by = borough][order(calls)]
    plot_ly(x, x = ~calls, y = ~factor(borough, borough), type = "bar", orientation = "h",
            marker = list(color = COL$blue)) |> style_plot("Calls")
  })
  output$eda_hour <- renderPlotly({
    x <- filtered()[, .(calls = sum(calls)), by = hour][order(hour)]
    plot_ly(x, x = ~hour, y = ~calls, type = "bar", marker = list(color = COL$accent)) |>
      style_plot("Hour", "Calls")
  })
  output$eda_heat <- renderPlotly({
    x <- copy(filtered())
    x[, dow := factor(DAY_LEVELS[as.integer(format(date, "%u"))], DAY_LEVELS)]
    days <- unique(x[, .(date, dow)])[, .(days = .N), by = dow]
    m <- merge(x[, .(calls = sum(calls)), by = .(dow, hour)], days, by = "dow")
    heat_plot(m$hour, factor(m$dow, rev(DAY_LEVELS)), m$calls / m$days, "Hour")
  })
  output$eda_clock <- renderPlotly({
    x <- filtered()[, .(calls = sum(calls)), by = hour][order(hour)]
    plot_ly(x, type = "barpolar", r = ~calls, theta = ~hour * 15, width = NULL,
            marker = list(color = ~calls, colorscale = list(c(0, "#9FB8D0"), c(1, COL$accent)),
                          line = list(color = "#fff", width = 1)),
            text = ~sprintf("%02d:00", hour), hoverinfo = "text+r") |>
      layout(polar = list(angularaxis = list(direction = "clockwise", rotation = 90,
                                             tickvals = seq(0, 345, 45),
                                             ticktext = sprintf("%02d:00", seq(0, 23, 3))),
                          radialaxis = list(showticklabels = FALSE)),
             paper_bgcolor = CLEAR) |>
      config(displaylogo = FALSE)
  })
  output$eda_daily <- renderPlotly({
    x <- filtered()[, .(calls = sum(calls)), by = .(date, borough)][order(date)]
    plot_ly(x, x = ~date, y = ~calls, color = ~borough, type = "scatter", mode = "lines",
            colors = AREA_COLS, line = list(width = 1)) |> style_plot("", "Calls per day")
  })
  delay_bar <- function(by, colour, xlab) {
    x <- filtered()[!is.na(get(by)), .(rate = sum(delayed) / sum(with_response)), by = by]
    setnames(x, by, "group")
    plot_ly(x, x = ~as.character(group), y = ~rate, type = "bar",
            marker = list(color = colour)) |>
      style_plot(xlab, "Share delayed") |> layout(yaxis = list(tickformat = ".0%"))
  }
  output$eda_sev <- renderPlotly(delay_bar("severity", COL$amber, "Severity"))
  output$eda_delay_area <- renderPlotly(delay_bar("borough", COL$teal, ""))
}

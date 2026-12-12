# Borough map: one indicator at a time, coloured by value
MAP_FILE <- file.path("assets", "nyc_boroughs.geojson")
MAP_INDICATORS <- list(
  total     = list(label = "Total calls", fmt = "%s", scale = c("#FBF3E8", "#FFC79A", "#FE7522", "#8A2C0D")),
  per_day   = list(label = "Calls per day", fmt = "%.0f", scale = c("#FBF3E8", "#FFC79A", "#FE7522", "#8A2C0D")),
  delay     = list(label = "Delayed responses", fmt = "%.1f%%", scale = c("#FBF3E8", "#F2B01E", "#D62839", "#6E1220")),
  high_sev  = list(label = "High-severity calls (levels 1-3)", fmt = "%.1f%%", scale = c("#E6F0F7", "#7FB2D8", "#3E7CB1", "#0E3655")),
  next_calls = list(label = "Expected calls, next shift", fmt = "%.0f", scale = c("#E6F0F7", "#7FB2D8", "#3E7CB1", "#0E3655")),
  next_risk = list(label = "Over-capacity probability, next shift", fmt = "%.1f%%", scale = c("#2E9E83", "#F2B01E", "#D62839"))
)

map_ui <- function() nav_panel("Map",
  layout_columns(col_widths = c(8, 4),
    panel("City map",
          selectInput("map_indicator", "Indicator",
                      setNames(names(MAP_INDICATORS), vapply(MAP_INDICATORS, `[[`, "", "label"))),
          graph("map", "560px")),
    div(panel("Ranking", DTOutput("map_table")),
        uiOutput("map_cards"))))

map_server <- function(input, output, session, data) {
  geo <- jsonlite::read_json(file.path(APP_DIR, MAP_FILE))
  geo_areas <- vapply(geo$features, function(f) f$properties$area, "")
  centres <- data.table(borough = geo_areas,
                        lon = vapply(geo$features, function(f) f$properties$lon, 0),
                        lat = vapply(geo$features, function(f) f$properties$lat, 0))

  values <- reactive({
    a <- data$agg()
    validate(need(all(unique(a$borough) %in% geo_areas),
                  "The map is available for the five NYC boroughs."))
    x <- a[, .(total = sum(calls), per_day = sum(calls) / uniqueN(a$date),
               delay = 100 * sum(delayed) / sum(with_response),
               high_sev = 100 * sum(calls[severity <= 3]) / sum(calls)), by = borough]
    f <- data$tbl("next_shift_forecast", "outputs/team")
    x <- merge(x, f[, .(borough, next_calls = forecast_calls,
                        next_risk = 100 * p_over_capacity)], by = "borough", all.x = TRUE)
    merge(centres, x, by = "borough")
  })

  # Polygon outlines as x/y vectors; longitude is scaled so shapes keep their proportions
  lat0 <- mean(centres$lat)
  outline <- function(feature) {
    rings <- lapply(feature$geometry$coordinates, function(polygon) {
      xy <- do.call(rbind, lapply(polygon[[1]], function(p) c(p[[1]], p[[2]])))
      rbind(xy, c(NA, NA))
    })
    xy <- do.call(rbind, rings)
    list(x = xy[, 1] * cos(lat0 * pi / 180), y = xy[, 2])
  }
  shapes <- setNames(lapply(geo$features, outline), geo_areas)

  blend <- function(scale, t) {                  # colour at position t in [0, 1]
    rgb <- colorRamp(scale)(t)
    rgb(rgb[1], rgb[2], rgb[3], maxColorValue = 255)
  }

  output$map <- renderPlotly({
    spec <- MAP_INDICATORS[[input$map_indicator]]
    x <- values()
    z <- x[[input$map_indicator]]
    shown <- sprintf(spec$fmt, if (grepl("^%s", spec$fmt)) format(round(z), big.mark = ",") else z)
    span <- range(z)
    position <- if (diff(span) > 0) (z - span[1]) / diff(span) else rep(0.5, length(z))
    names_title <- tools::toTitleCase(tolower(x$borough))
    p <- plot_ly()
    for (i in seq_len(nrow(x))) {
      shape <- shapes[[x$borough[i]]]
      p <- add_trace(p, x = shape$x, y = shape$y, type = "scatter", mode = "lines",
                     fill = "toself", fillcolor = blend(spec$scale, position[i]),
                     line = list(color = "rgba(255,255,255,.9)", width = 1.5),
                     text = paste0(names_title[i], ": ", shown[i]), hoverinfo = "text",
                     hoveron = "fills", showlegend = FALSE)
    }
    p |>
      add_trace(x = x$lon * cos(lat0 * pi / 180), y = x$lat, type = "scatter", mode = "text",
                text = paste0("<b>", names_title, "</b><br>", shown),
                textfont = list(size = 13, color = ifelse(position > 0.55, "#FFFFFF", "#1F1F1F")),
                hoverinfo = "none", showlegend = FALSE) |>
      layout(xaxis = list(visible = FALSE, scaleanchor = "y", scaleratio = 1),
             yaxis = list(visible = FALSE), paper_bgcolor = CLEAR, plot_bgcolor = CLEAR,
             margin = list(l = 0, r = 0, t = 0, b = 0)) |>
      config(displaylogo = FALSE, scrollZoom = FALSE)
  })

  output$map_table <- renderDT({
    spec <- MAP_INDICATORS[[input$map_indicator]]
    x <- values()
    out <- data.table(Area = tools::toTitleCase(tolower(x$borough)), Value = x[[input$map_indicator]])
    out <- out[order(-Value)]
    setnames(out, "Value", spec$label)
    datatable(out, rownames = FALSE, class = "compact stripe hover",
              options = list(dom = "t", pageLength = 10)) |>
      formatRound(spec$label, if (grepl("%\\.1f", spec$fmt)) 1 else 0)
  })

  output$map_cards <- renderUI({
    x <- values()
    spec <- MAP_INDICATORS[[input$map_indicator]]
    z <- x[[input$map_indicator]]
    top <- which.max(z); low <- which.min(z)
    fmt <- function(v) if (grepl("^%s", spec$fmt)) format(round(v), big.mark = ",") else sprintf(spec$fmt, v)
    tagList(
      kpi("Highest", tools::toTitleCase(tolower(x$borough[top])), fmt(z[top]), COL$accent, "arrow-up"),
      kpi("Lowest", tools::toTitleCase(tolower(x$borough[low])), fmt(z[low]), COL$blue, "arrow-down"))
  })
}

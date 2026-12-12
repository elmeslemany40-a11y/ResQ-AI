clustering_ui <- function() nav_panel("K-Means",
  two(panel("Elbow method", graph("elbow", "300px")),
      panel("Silhouette score", graph("silhouette", "300px"))),
  panel("Cluster profiles (level 1 = lowest demand)", DTOutput("profiles")),
  panel("Pressure map", selectInput("k_area", "Area", NULL), graph("pressure")))

clustering_server <- function(input, output, session, data) {
  output$elbow <- renderPlotly({
    x <- data$tbl("06_kmeans_k_selection")
    line_k(x$k, x$wss, COL$navy, "Within-cluster sum of squares")
  })
  output$silhouette <- renderPlotly({
    x <- data$tbl("06_kmeans_k_selection")
    line_k(x$k, x$silhouette, COL$accent, "Silhouette")
  })
  output$profiles <- renderDT(show_table(data$tbl("06_kmeans_profiles")))
  output$pressure <- renderPlotly({
    req(input$k_area %in% data$areas())
    x <- data$tbl("pressure_levels_by_slot", "outputs/team")
    top <- max(x$pressure_level)
    x <- x[borough == input$k_area]
    heat_plot(x$hour, factor(x$dow, rev(DAY_LEVELS)), x$pressure_level, "Hour",
              zmin = 1, zmax = top)
  })
}

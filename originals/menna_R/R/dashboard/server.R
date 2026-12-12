server <- function(input, output, session) {
  several <- reactiveVal(FALSE)
  refresh <- function(selected = NULL) {
    found <- list_results()
    several(length(found) > 1)
    updateSelectInput(session, "results", choices = found,
                      selected = selected %||% head(found, 1))
  }
  refresh()
  output$several <- reactive(several())
  outputOptions(output, "several", suspendWhenHidden = FALSE)

  # Shared access to the selected result folder
  root <- reactive({
    validate(need(nzchar(input$results %||% ""),
                  "No results yet. Run an analysis from the Data page."))
    input$results
  })
  path <- function(...) file.path(root(), ...)
  existing <- function(file) {
    validate(need(file.exists(file), "Not available for this dataset."))
    file
  }
  data <- list(
    root = root,
    path = path,
    refresh = refresh,
    tbl = function(name, folder = "outputs/tables")
      fread(existing(path(folder, paste0(name, ".csv")))),
    rds = function(...) readRDS(existing(path(...)))
  )
  data$agg <- reactive(data$rds("outputs/dashboard/agg.rds"))
  data$areas <- reactive(sort(unique(data$agg()$borough)))
  observe({
    for (id in c("p_area", "k_area", "f_area"))
      updateSelectInput(session, id, choices = data$areas())
  })

  for (page in list(overview_server, data_server, exploration_server, map_server,
                    probability_server, clustering_server, knn_server, forecasting_server, risk_server))
    page(input, output, session, data)
}

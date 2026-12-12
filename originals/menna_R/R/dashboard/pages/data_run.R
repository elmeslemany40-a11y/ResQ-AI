# Data page: run the pipeline on a new file and review data quality
FIELDS <- list(
  datetime     = list(label = "Date and time of call *", names = "incident_datetime"),
  borough      = list(label = "Area / borough *", names = "borough"),
  severity     = list(label = "Severity level, 1-8 *",
                      names = c("initial_severity_level_code", "initial_severity_level")),
  response_sec = list(label = "Response time in seconds *",
                      names = c("incident_response_seconds_qy", "incident_response_time")),
  incident_id  = list(label = "Incident ID",
                      names = c("cad_incident_id", "incident_id"))
)
guess_column <- function(header, accepted) {
  clean <- gsub("^_|_$", "", gsub("[^a-z0-9]+", "_", tolower(header)))
  hit <- header[clean %in% accepted]
  if (length(hit)) hit[1] else ""
}

data_ui <- function() nav_panel("Data",
  layout_columns(col_widths = c(4, 8),
    card(card_header("New analysis"), card_body(
      radioButtons("source", "Data source",
                   c("Main dataset" = "project", "Upload CSV file" = "upload",
                     "File path on this computer" = "path")),
      conditionalPanel("input.source == 'upload'", fileInput("upload", NULL, accept = ".csv")),
      conditionalPanel("input.source == 'path'",
                       textInput("path", NULL, placeholder = "D:/data/calls.csv")),
      uiOutput("mapping"),
      numericInput("delay_min", "Delay threshold (minutes)", 10, 1, 120),
      sliderInput("cap_factor_run", "Capacity factor", 1, 1.6, 1.15, 0.05),
      selectInput("cap_mode", "Capacity definition",
                  c("Per area and shift" = "borough_shift", "Per area" = "borough")),
      radioButtons("epochs", "Training", c("Full (up to 150 epochs)" = 150,
                                           "Quick (up to 30 epochs)" = 30)),
      actionButton("run", "Run analysis", class = "btn-run"))),
    div(
      panel("Progress", uiOutput("progress"), uiOutput("failure")),
      panel("Data audit (before cleaning)", DTOutput("audit")),
      panel("Cleaning log", DTOutput("cleaning")))))

data_server <- function(input, output, session, data) {
  job <- reactiveValues(process = NULL, dir = NULL, log = NULL, status = "idle")

  input_file <- reactive({
    switch(input$source,
           project = file.path(APP_DIR, "data/raw/ems_raw.csv"),
           upload = input$upload$datapath,
           path = trimws(gsub('"', "", input$path)))
  })
  header <- reactive({
    f <- input_file()
    req(length(f) == 1, nzchar(f), file.exists(f), !dir.exists(f))
    names(fread(f, nrows = 0))
  })
  output$mapping <- renderUI({
    h <- header()
    tagList(strong("Column mapping"),
            lapply(names(FIELDS), function(field)
              selectInput(paste0("map_", field), FIELDS[[field]]$label,
                          c("(none)" = "", h), guess_column(h, FIELDS[[field]]$names))))
  })

  observeEvent(input$run, {
    fail <- function(text) showNotification(text, type = "error")
    if (!is.null(job$process) && job$process$is_alive())
      return(fail("An analysis is already running."))
    file <- input_file()
    if (length(file) != 1 || !nzchar(file) || !file.exists(file))
      return(fail("Data file not found."))
    map <- lapply(setNames(names(FIELDS), names(FIELDS)),
                  function(f) input[[paste0("map_", f)]] %||% "")
    if (any(!nzchar(unlist(map[setdiff(names(FIELDS), "incident_id")]))))
      return(fail("Select all columns marked with *."))
    if (!isTRUE(input$delay_min > 0)) return(fail("The delay threshold must be positive."))

    dir <- file.path(APP_DIR, "runs", sprintf("analysis_%02d", length(list.dirs(file.path(APP_DIR, "runs"), recursive = FALSE)) + 1))
    dir.create(file.path(dir, "data", "raw"), recursive = TRUE)
    file.copy(file.path(APP_DIR, c("R", "reports", "config.R")), dir, recursive = TRUE)
    if (input$source == "upload") {          # the temporary upload is removed later
      file.copy(file, file.path(dir, "data/raw/ems_raw.csv"))
      file <- file.path(dir, "data/raw/ems_raw.csv")
    }
    source_name <- if (input$source == "upload") input$upload$name else basename(file)
    saveRDS(list(raw_file = normalizePath(file, winslash = "/"), source_name = source_name,
                 auto_period = TRUE,
                 column_map = map[nzchar(unlist(map))],
                 delay_sec = input$delay_min * 60, cap_factor = input$cap_factor_run,
                 cap_mode = input$cap_mode, epochs = as.integer(input$epochs)),
            file.path(dir, "settings.rds"))
    job$dir <- dir
    job$log <- file.path(dir, "run.log")
    job$status <- "running"
    job$process <- callr::r_bg(function(dir) {   # background process keeps the app responsive
      setwd(dir)
      source("R/pipeline/run_pipeline.R", encoding = "UTF-8")
      run_pipeline()
    }, args = list(dir = dir), stdout = job$log, stderr = "2>&1")
  })

  log_lines <- reactive({
    req(job$log)
    if (job$status == "running") invalidateLater(2000)
    if (file.exists(job$log)) readLines(job$log, warn = FALSE) else character()
  })
  observe({
    req(job$status == "running")
    invalidateLater(2000)
    if (!job$process$is_alive()) {
      ok <- file.exists(file.path(job$dir, "outputs", "COMPLETE"))
      job$status <- if (ok) "done" else "failed"
      if (ok) {
        data$refresh(job$dir)
        showNotification("Analysis complete.", duration = 8)
      } else showNotification("Analysis stopped. See the log.", type = "error",
                              duration = NULL)
    }
  })
  output$progress <- renderUI({
    if (job$status == "idle") return(p("No analysis running."))
    steps <- grep("^=+ ", log_lines(), value = TRUE)
    done <- if (job$status == "done") 100 else round(100 * max(length(steps) - 1, 0) / 9)
    current <- if (length(steps)) gsub("=| ", "", tail(steps, 1)) else "starting"
    label <- switch(job$status, running = paste("Running:", current),
                    done = "Finished", failed = paste("Stopped at:", current))
    tagList(strong(label),
            div(class = "progress", div(class = "progress-bar bg-danger",
                                        style = paste0("width:", done, "%"))))
  })
  output$failure <- renderUI({
    req(job$status == "failed")
    pre(class = "log", paste(tail(log_lines(), 12), collapse = "\n"))
  })
  output$audit <- renderDT(show_table(data$tbl("01_audit_columns"), 2, 15))
  output$cleaning <- renderDT(show_table(data$tbl("02_cleaning_log"), 0))
}

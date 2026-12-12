# Reusable dashboard components
`%||%` <- function(a, b) if (is.null(a)) b else a

APP_DIR <- normalizePath(getwd())
SHIFT_LEVELS <- c("Night", "Morning", "Evening")
DAY_LEVELS <- c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
AREA_COLS <- c(COL$accent, COL$blue, COL$amber, COL$teal, "#9B7EBD", "#C9A27A", COL$grey)
CLEAR <- "rgba(0,0,0,0)"   # transparent plot background, so charts follow the page theme

# Finished result folders: the main dataset and analyses started from the dashboard
list_results <- function() {
  dirs <- sort(list.dirs(file.path(APP_DIR, "runs"), recursive = FALSE), decreasing = TRUE)
  dirs <- c(APP_DIR, dirs)
  dirs <- dirs[file.exists(file.path(dirs, "outputs", "COMPLETE"))]
  labels <- vapply(dirs, function(d) {
    if (d == APP_DIR) return("Main dataset")
    file <- tryCatch(readRDS(file.path(d, "settings.rds"))$source_name,
                     error = function(e) NULL) %||% "analysis"
    paste("Uploaded:", file)
  }, character(1))
  labels <- ave(labels, labels, FUN = function(x)
    if (length(x) > 1) paste0(x, " (", rev(seq_along(x)), ")") else x)
  setNames(dirs, labels)
}

# `count` makes the number animate from zero when it appears
kpi <- function(title, value, note = NULL, colour = COL$blue, icon_name = "chart-simple",
                count = NULL, decimals = 0, suffix = "") {
  div(class = "kpi", style = paste0("--accent:", colour),
      div(class = "kpi-icon", icon(icon_name)),
      div(class = "kpi-title", title),
      div(class = "kpi-value", `data-count` = count, `data-decimals` = decimals,
          `data-suffix` = suffix, value),
      if (!is.null(note)) div(class = "kpi-note", note))
}
panel <- function(title, ...) card(full_screen = TRUE, card_header(title), card_body(...))
two <- function(...) layout_columns(col_widths = c(6, 6), ...)
graph <- function(id, height = "380px") plotlyOutput(id, height = height)

show_table <- function(x, digits = 3, page = 10) {
  x <- copy(x)
  for (col in intersect(names(x), c("variable", "pair", "split", "column")))
    x[, (col) := label_values(get(col))]
  original <- names(x)
  numeric_cols <- original[vapply(x, function(v) is.double(v) && !inherits(v, "Date"),
                                  logical(1))]
  counts <- original[vapply(x, is.integer, logical(1))]
  setnames(x, unname(label_columns(original)))
  shown <- function(cols) unname(label_columns(cols))
  percent <- intersect(numeric_cols, PERCENT_COLUMNS)
  p_values <- intersect(numeric_cols, "p_value")
  decimals <- setdiff(numeric_cols, c(percent, p_values))

  table <- datatable(x, rownames = FALSE, class = "compact stripe hover",
                     options = list(pageLength = page, scrollX = TRUE,
                                    dom = if (nrow(x) > page) "ftp" else "t"))
  if (length(counts)) table <- formatRound(table, shown(counts), 0)
  if (length(decimals)) table <- formatRound(table, shown(decimals), digits)
  if (length(percent)) table <- formatPercentage(table, shown(percent), 1)
  if (length(p_values)) table <- formatSignif(table, shown(p_values), 3)
  table
}

style_plot <- function(p, x = "", y = "") {
  layout(p, xaxis = list(title = x, automargin = TRUE),
         yaxis = list(title = y, automargin = TRUE),
         paper_bgcolor = CLEAR, plot_bgcolor = CLEAR,
         legend = list(orientation = "h", y = 1.12)) |>
    config(displaylogo = FALSE)
}

heat_plot <- function(x, y, z, xlab = "", ylab = "", colours = HEAT_COLS, ...) {
  plot_ly(x = x, y = y, z = z, type = "heatmap", colors = colorRamp(colours), ...) |>
    style_plot(xlab, ylab)
}

line_k <- function(x, y, colour, ylab) {
  plot_ly(x = x, y = y, type = "scatter", mode = "lines+markers",
          line = list(color = colour), marker = list(color = colour, size = 8)) |>
    style_plot("K", ylab)
}

risk_chart <- function(x) {
  plot_ly(x, x = ~borough) |>
    add_bars(y = ~forecast_calls, name = "Expected calls",
             marker = list(color = unname(RISK_COLS[x$level]))) |>
    add_text(y = pmax(x$forecast_calls, x$capacity) + 0.05 * max(x$capacity),
             text = paste0(x$level, " risk: ", sprintf("%.1f%%", 100 * x$p_over)),
             textposition = "top center", showlegend = FALSE) |>
    add_markers(y = ~capacity, name = "Capacity",
                marker = list(symbol = "line-ew-open", size = 40, color = COL$grey,
                              line = list(width = 4, color = COL$grey))) |>
    style_plot("", "Calls")
}

# One tile per area: expected demand, capacity and probability of exceeding it
risk_tile <- function(area, calls, capacity, p_over, level) {
  colour <- RISK_COLS[[level]]
  div(class = "tile", style = paste0("--accent:", colour),
      div(class = "tile-head", span(class = "tile-area", area),
          span(class = "badge-risk", level)),
      div(class = "tile-value", round(calls), span(class = "tile-unit", " calls")),
      div(class = "tile-meta", paste("Capacity", capacity)),
      div(class = "tile-bar", div(style = sprintf("width:%.1f%%", min(100, 100 * p_over)))),
      div(class = "tile-prob", sprintf("%.1f%% chance of exceeding capacity", 100 * p_over)))
}

# Radial 24-hour dial: the three shifts as arcs, the next one highlighted
shift_dial <- function(shift, calls) {
  circumference <- 2 * pi * 52
  arc <- 1 / 3 * circumference
  shifts <- c(Night = 0, Morning = 1, Evening = 2)
  colours <- c(Night = "#4F86B3", Morning = COL$amber, Evening = COL$accent)
  arcs <- vapply(names(shifts), function(s) {
    sprintf('<circle class="dial-arc %s" cx="70" cy="70" r="52" stroke="%s"
              stroke-dasharray="%.1f %.1f" stroke-dashoffset="%.1f"/>',
            if (s == shift) "active" else "", colours[[s]], arc - 4, circumference - arc + 4,
            -shifts[[s]] * arc)
  }, character(1))
  angle <- shifts[[shift]] * 120 + 60
  HTML(sprintf('
    <div class="dial">
      <svg viewBox="0 0 140 140">
        <g transform="rotate(-90 70 70)">%s</g>
        <g class="dial-hand" style="--angle:%ddeg"><line x1="70" y1="70" x2="70" y2="26"/></g>
        <circle cx="70" cy="70" r="5" class="dial-pin"/>
      </svg>
      <div class="dial-label">%s<span>%s calls</span></div>
    </div>', paste(arcs, collapse = ""), angle, shift, format(round(calls), big.mark = ",")))
}

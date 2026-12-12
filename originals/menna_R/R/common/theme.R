# Colour palette shared by the figures and the dashboard
COL <- list(
  navy = "#0E3655", accent = "#FE7522", cream = "#E8D5BF", charcoal = "#1F1F1F",
  amber = "#F2B01E", teal = "#1B998B", blue = "#3E7CB1", green = "#2E9E83",
  danger = "#D62839", grey = "#8D99AE", light = "#F6EFE5"
)
MODEL_COLS <- c(Baseline = COL$grey, KNN = COL$amber, MLP = COL$teal, LSTM = COL$accent)
SHIFT_COLS <- c(Night = COL$navy, Morning = COL$amber, Evening = COL$accent)
RISK_COLS  <- c(Low = COL$green, Medium = COL$amber, High = COL$danger)
HEAT_COLS  <- c("#FBF3E8", "#FFC79A", "#FE7522", "#8A2C0D")

ggplot2::theme_set(
  ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", colour = COL$navy),
      strip.text = ggplot2::element_text(face = "bold", colour = COL$navy),
      panel.grid.minor = ggplot2::element_blank()
    )
)

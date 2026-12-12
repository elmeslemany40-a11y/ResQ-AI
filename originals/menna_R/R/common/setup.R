# Shared setup for every pipeline step
invisible(Sys.setlocale("LC_TIME", "C"))   # English day and month names
suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})

source("config.R", encoding = "UTF-8")
if (file.exists("settings.rds")) CFG <- modifyList(CFG, readRDS("settings.rds"))
source("R/common/theme.R", encoding = "UTF-8")

NYC_BOROUGHS <- c("BRONX", "BROOKLYN", "MANHATTAN", "QUEENS", "STATEN ISLAND")
AREAS_FILE <- "data/processed/areas.rds"
BOROUGHS <- if (file.exists(AREAS_FILE)) readRDS(AREAS_FILE) else NYC_BOROUGHS
SHIFTS <- c("Night", "Morning", "Evening")   # order within one calendar day
DAYS <- c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")

for (d in c("data/raw", "data/processed", "outputs/tables", "outputs/figures",
            "outputs/models", "outputs/team", "outputs/dashboard"))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)

save_table <- function(x, name, folder = "outputs/tables") {
  fwrite(x, file.path(folder, paste0(name, ".csv")))
  invisible(x)
}

save_plot <- function(p, name, w = 9, h = 5) {
  ggsave(file.path("outputs/figures", paste0(name, ".png")), p,
         width = w, height = h, dpi = 150, bg = "white")
  invisible(p)
}

# Simulated capacity (calls per shift), learned from the training period only
compute_capacity <- function(train, factor = CFG$cap_factor, mode = CFG$cap_mode) {
  cap <- train[, .(mean_train = mean(calls)), by = .(borough, shift)]
  if (mode == "borough") cap[, mean_train := mean(mean_train), by = borough]
  cap[, capacity := ceiling(factor * mean_train)]
  cap[]
}

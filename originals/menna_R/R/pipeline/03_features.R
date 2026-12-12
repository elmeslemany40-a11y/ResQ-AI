# Feature engineering and data preparation
source("R/common/setup.R", encoding = "UTF-8")
source("R/common/features.R", encoding = "UTF-8")
dt <- readRDS("data/processed/ems_clean.rds")

# ---- Demand per area, date and shift ----
counts <- dt[, .(calls = .N), by = .(borough, date, shift)]
grid <- CJ(borough = BOROUGHS,
           date = seq(min(dt$date), max(dt$date), by = "day"),
           shift = SHIFTS, sorted = FALSE)
# Remove incomplete shifts at both ends of the data
shift_start <- as.numeric(as.POSIXct(format(grid$date), tz = "UTC")) +
  (match(grid$shift, SHIFTS) - 1) * 8 * 3600
grid <- grid[shift_start >= as.numeric(min(dt$datetime)) - 3600 &
             shift_start + 8 * 3600 <= as.numeric(max(dt$datetime)) + 3600]
series <- merge(grid, counts, by = c("borough", "date", "shift"), all.x = TRUE)

# A shift with no calls in any area indicates missing data
gaps <- series[, .(total = sum(calls, na.rm = TRUE)), by = .(date, shift)][total == 0]
if (nrow(gaps)) warning(nrow(gaps), " shifts have no data at all; check the download.")
series[is.na(calls), calls := 0L]
setorder_series(series)

# ---- Chronological split ----
dates <- sort(unique(series$date))
train_end <- dates[floor(length(dates) * CFG$train_share)]
valid_end <- dates[floor(length(dates) * (CFG$train_share + CFG$valid_share))]
split_of <- function(d) fifelse(d <= train_end, "train",
                                fifelse(d <= valid_end, "valid", "test"))

# ---- Lag features and saved datasets ----
features <- add_features(series)
features[, split := split_of(date)]

saveRDS(series, "data/processed/shift_series.rds")
saveRDS(features, "data/processed/model_table.rds")
saveRDS(list(train_end = train_end, valid_end = valid_end), "data/processed/split.rds")
fwrite(features, "data/processed/model_table.csv")
save_table(features[, .(from = min(date), to = max(date), rows = .N), by = split],
           "03_split_summary")

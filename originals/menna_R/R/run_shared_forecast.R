# Optional adapter: run from originals/menna_R. Requires installed R, packages and Keras.
# Not executed in the build environment (R unavailable). Does not replace original pipeline.
source("R/common/setup.R", encoding="UTF-8")
source("R/common/features.R", encoding="UTF-8")
s <- fread("../../outputs/shift_series.csv")
s[, date := as.Date(date)]
stopifnot(nrow(s) == 731L*15L, all(s$borough %in% NYC_BOROUGHS))
BOROUGHS <- sort(unique(s$borough)); saveRDS(BOROUGHS, AREAS_FILE)
series <- s[, .(borough,date,shift,calls)]
features <- add_features(series)
features <- merge(features,s[,.(borough,date,shift,split)],by=c("borough","date","shift"),sort=FALSE)
setorder_series(features); setorder_series(series)
saveRDS(series,"data/processed/shift_series.rds")
saveRDS(features,"data/processed/model_table.rds")
saveRDS(list(train_end=as.Date("2025-05-25"), valid_end=as.Date("2025-09-12")),"data/processed/split.rds")
source("R/pipeline/07_forecasting.R", encoding="UTF-8")

# Data auditing and cleaning
source("R/common/setup.R", encoding = "UTF-8")
if (!file.exists(CFG$raw_file)) stop("Put the CSV at ", CFG$raw_file, " or run 01_download.R")

# ---- Read and standardise column names ----
header <- names(fread(CFG$raw_file, nrows = 0))
clean_name <- function(x) gsub("^_|_$", "", gsub("[^a-z0-9]+", "_", tolower(x)))
aliases <- list(
  incident_id    = c("cad_incident_id", "incident_id"),
  datetime      = c("incident_datetime"),
  call_type     = c("initial_call_type"),
  severity      = c("initial_severity_level_code", "initial_severity_level"),
  dispatch_valid = c("valid_dispatch_rspns_time_indc"),
  dispatch_sec  = c("dispatch_response_seconds_qy", "dispatch_response_time"),
  onscene       = c("first_on_scene_datetime"),
  response_valid = c("valid_incident_rspns_time_indc"),
  response_sec  = c("incident_response_seconds_qy", "incident_response_time"),
  borough       = c("borough"),
  dispatch_area = c("dispatch_area", "incident_dispatch_area"),
  zipcode       = c("zipcode", "zip_code")
)
found <- vapply(aliases, function(a) {
  hit <- header[clean_name(header) %in% a]
  if (length(hit)) hit[1] else NA_character_
}, character(1))
for (field in names(CFG$column_map))     # manual choices from the dashboard win
  if (CFG$column_map[[field]] %in% header) found[field] <- CFG$column_map[[field]]
need <- c("datetime", "severity", "response_sec", "borough")
if (any(is.na(found[need])))
  stop("Missing required columns: ", paste(need[is.na(found[need])], collapse = ", "),
       "\nColumns in your file: ", paste(header, collapse = ", "))
found <- found[!is.na(found)]
dt <- fread(CFG$raw_file, select = unname(found), colClasses = "character",
            na.strings = c("", "NA"))
setnames(dt, unname(found), names(found))
for (col in setdiff(names(aliases), names(dt))) dt[, (col) := NA_character_]
# Without an ID column every row counts as a separate call
if (!"incident_id" %in% names(found)) dt[, incident_id := as.character(.I)]

# ---- Parse data types ----
# Local times are parsed as UTC to avoid daylight-saving gaps
parse_time <- function(x) {
  first <- x[!is.na(x)][1]
  fmt <- if (grepl("^\\d{4}-\\d{2}-\\d{2}T", first)) "%Y-%m-%dT%H:%M:%OS" else
         if (grepl("^\\d{4}-", first)) "%Y-%m-%d %H:%M:%OS" else
         if (grepl("[AP]M$", first)) "%m/%d/%Y %I:%M:%S %p" else "%m/%d/%Y %H:%M:%S"
  as.POSIXct(x, format = fmt, tz = "UTC")
}
num <- function(x) suppressWarnings(as.numeric(gsub(",", "", x)))
raw_n <- nrow(dt)
dt[, datetime := parse_time(datetime)]
dt[, severity := suppressWarnings(as.integer(severity))]
dt[, response_sec := num(response_sec)]
dt[, dispatch_sec := num(dispatch_sec)]
dt[, borough := toupper(trimws(borough))]
dt[grepl("STATEN", borough), borough := "STATEN ISLAND"]

# ---- Audit before cleaning ----
audit <- data.table(
  column  = names(dt),
  type    = vapply(dt, function(x) class(x)[1], character(1)),
  missing = vapply(dt, function(x) sum(is.na(x)), numeric(1)),
  unique  = vapply(dt, uniqueN, numeric(1))
)
audit[, missing_pct := round(100 * missing / raw_n, 2)]
save_table(audit, "01_audit_columns")

# ---- Cleaning with a removal log ----
log_dt <- data.table(step = "Raw rows", removed = 0, remaining = raw_n)
drop_rows <- function(keep, step) {
  before <- nrow(dt)
  dt <<- dt[which(keep)]
  log_dt <<- rbind(log_dt, data.table(step = step, removed = before - nrow(dt),
                                      remaining = nrow(dt)))
}
drop_rows(!is.na(dt$datetime), "Unparseable incident datetime")
drop_rows(!duplicated(dt, by = "incident_id"), "Duplicated incident ID")
if (!CFG$auto_period) {
  day <- as.Date(dt$datetime, tz = "UTC")
  drop_rows(day >= as.Date(CFG$start_date) & day <= as.Date(CFG$end_date), "Outside study period")
}
# NYC data: keep the five boroughs; other data: keep every named area
known <- !is.na(dt$borough) & !dt$borough %in% c("", "UNKNOWN", "N/A", "NA")
areas <- if (mean(dt$borough %in% NYC_BOROUGHS) > 0.5) NYC_BOROUGHS else
  sort(unique(dt$borough[known]))
if (length(areas) < 2 || length(areas) > 30)
  stop("Expected 2 to 30 areas, found ", length(areas), ". Check the area column.")
drop_rows(dt$borough %in% areas, "Unknown / invalid area")
BOROUGHS <- sort(unique(dt$borough))
saveRDS(BOROUGHS, AREAS_FILE)
if (!nrow(dt)) stop("No rows left after cleaning. Check the date and area columns.")
if (uniqueN(as.Date(dt$datetime, tz = "UTC")) < 90)
  stop("At least 90 days of data are needed to train and test the forecasting models.")

# An invalid response time does not remove the call: it is still demand
valid_flag <- function(flag) is.na(flag) | toupper(substr(flag, 1, 1)) != "N"
dt[!valid_flag(response_valid) | response_sec <= 0 | response_sec > 4 * 3600,
   response_sec := NA]
dt[!valid_flag(dispatch_valid) | dispatch_sec < 0 | dispatch_sec > 4 * 3600,
   dispatch_sec := NA]
dt[!severity %between% c(1L, 8L), severity := NA]
save_table(log_dt, "02_cleaning_log")

# ---- Row-level features and shared dataset ----
setorder(dt, datetime)
dt[, date := as.Date(datetime, tz = "UTC")]
dt[, hour := as.integer(format(datetime, "%H", tz = "UTC"))]
dt[, shift := fifelse(hour < 8, "Night", fifelse(hour < 16, "Morning", "Evening"))]
dt[, dow := DAYS[as.integer(format(date, "%u"))]]
dt[, month := as.integer(format(date, "%m"))]
dt[, is_weekend := as.integer(dow %in% c("Sat", "Sun"))]
dt[, delayed := as.integer(response_sec > CFG$delay_sec)]   # NA stays NA

saveRDS(dt, "data/processed/ems_clean.rds")
fwrite(dt[, .(incident_id, datetime, date, hour, shift, dow, month, is_weekend,
              borough, dispatch_area, zipcode, call_type, severity,
              dispatch_sec, response_sec, delayed)],
       "data/processed/ems_clean_shared.csv", dateTimeAs = "write.csv")
message("Clean rows: ", format(nrow(dt), big.mark = ","))
print(log_dt)

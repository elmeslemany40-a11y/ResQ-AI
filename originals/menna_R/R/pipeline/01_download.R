# Data collection: NYC Open Data (76xm-jjuj), month by month
source("R/common/setup.R", encoding = "UTF-8")

if (file.exists(CFG$raw_file)) {
  message("Raw file already exists, download skipped: ", CFG$raw_file)
} else {
  options(timeout = 1800)
  base <- "https://data.cityofnewyork.us/resource/76xm-jjuj.csv"
  cols <- paste(c("cad_incident_id", "incident_datetime", "initial_call_type",
                  "initial_severity_level_code", "valid_dispatch_rspns_time_indc",
                  "dispatch_response_seconds_qy", "first_on_scene_datetime",
                  "valid_incident_rspns_time_indc", "incident_response_seconds_qy",
                  "borough", "dispatch_area", "zipcode"), collapse = ",")
  months <- seq(as.Date(CFG$start_date), as.Date(CFG$end_date), by = "month")
  parts <- vector("list", length(months))

  parts_dir <- file.path(dirname(CFG$raw_file), "monthly_parts")   # finished months are kept
  dir.create(parts_dir, showWarnings = FALSE, recursive = TRUE)
  fetch <- function(url, file) {
    for (attempt in 1:4) {
      ok <- tryCatch(download.file(url, file, mode = "wb", quiet = TRUE) == 0,
                     error = function(e) FALSE, warning = function(w) FALSE)
      if (ok) return(TRUE)
      Sys.sleep(5 * attempt)
    }
    FALSE
  }

  for (i in seq_along(months)) {
    from <- months[i]
    to   <- seq(from, by = "month", length.out = 2)[2]
    file <- file.path(parts_dir, paste0(format(from, "%Y-%m"), ".csv"))
    if (!file.exists(file)) {
      where <- sprintf("incident_datetime >= '%sT00:00:00' AND incident_datetime < '%sT00:00:00'",
                       from, to)
      query <- paste0("$where=", URLencode(where, reserved = TRUE), "&$limit=500000")
      tmp <- tempfile(fileext = ".csv")
      # Fall back to all columns if a column name has changed
      if (!fetch(paste0(base, "?$select=", cols, "&", query), tmp) &&
          !fetch(paste0(base, "?", query), tmp))
        stop("Download failed at ", format(from, "%Y-%m"), ". Run again to resume, or save ",
             "the CSV as ", CFG$raw_file)
      file.copy(tmp, file)
      unlink(tmp)
    }
    parts[[i]] <- fread(file, colClasses = "character")
    message(format(from, "%Y-%m"), ": ", format(nrow(parts[[i]]), big.mark = ","), " rows")
    if (nrow(parts[[i]]) >= 500000) stop("Month truncated at the API limit.")
    if (nrow(parts[[i]]) == 0) stop("No data for ", format(from, "%Y-%m"),
                                    ": change start_date / end_date in config.R")
  }
  fwrite(rbindlist(parts, fill = TRUE), CFG$raw_file)
  message("Saved: ", CFG$raw_file)
}

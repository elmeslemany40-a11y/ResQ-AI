# Project settings
CFG <- list(
  seed          = 42L,
  start_date    = "2024-01-01",        # study period used for the download
  end_date      = "2025-12-31",
  auto_period   = FALSE,               # TRUE: use every date found in the file
  raw_file      = "data/raw/ems_raw.csv",
  column_map    = NULL,                # manual column names (set by the dashboard)
  train_share   = 0.70,                # chronological train / validation / test
  valid_share   = 0.15,
  delay_sec     = 600,                 # a response above 10 minutes is "delayed"
  seq_len       = 21L,                 # LSTM look-back: 21 shifts = 1 week
  epochs        = 150L,
  batch         = 32L,
  cap_factor    = 1.15,                # simulated capacity = factor x mean demand
  cap_mode      = "borough_shift",     # "borough_shift" or "borough"
  cap_scenarios = c(tight = 1.05, base = 1.15, relaxed = 1.30)
)

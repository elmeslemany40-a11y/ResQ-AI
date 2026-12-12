# Feature construction shared by training and forecasting
setorder_series <- function(x) {
  x[, shift_no := match(shift, SHIFTS)]
  setorder(x, borough, date, shift_no)
  invisible(x)
}

# Lag and rolling features use past shifts only (no data leakage)
add_features <- function(series) {
  x <- copy(series)
  setorder_series(x)
  past_roll <- function(v, n, f) shift(frollapply(v, n, f), 1L)
  x[, `:=`(
    lag_1  = shift(calls, 1L),   # previous shift
    lag_2  = shift(calls, 2L),
    lag_3  = shift(calls, 3L),   # same shift yesterday
    lag_6  = shift(calls, 6L),
    lag_21 = shift(calls, 21L),  # same shift last week
    mean_3  = past_roll(calls, 3L, mean),
    mean_21 = past_roll(calls, 21L, mean),
    sd_21   = past_roll(calls, 21L, sd)
  ), by = borough]
  x[, dow := DAYS[as.integer(format(date, "%u"))]]
  x[, month := as.integer(format(date, "%m"))]
  x[, is_weekend := as.integer(dow %in% c("Sat", "Sun"))]
  x[]
}

LAG_COLS <- c("lag_1", "lag_2", "lag_3", "lag_6", "lag_21", "mean_3", "mean_21")

# Per-area scaling learned from the training period
fit_scaler <- function(features) {
  features[split == "train", .(mu = mean(calls), sigma = max(sd(calls), 1)), by = borough]
}

calendar_matrix <- function(x) {
  cbind(
    sapply(SHIFTS, function(s) as.numeric(x$shift == s)),
    sapply(DAYS, function(d) as.numeric(x$dow == d)),
    month_sin = sin(2 * pi * x$month / 12),
    month_cos = cos(2 * pi * x$month / 12)
  )
}

borough_matrix <- function(x) sapply(BOROUGHS, function(b) as.numeric(x$borough == b))

# Tabular input for KNN and MLP
tabular_matrix <- function(x, scaler) {
  i <- match(x$borough, scaler$borough)
  lags <- sapply(LAG_COLS, function(col) (x[[col]] - scaler$mu[i]) / scaler$sigma[i])
  lags <- matrix(lags, nrow = nrow(x), dimnames = list(NULL, LAG_COLS))
  m <- cbind(lags, sd_21 = x$sd_21 / scaler$sigma[i])
  cal <- matrix(calendar_matrix(x), nrow = nrow(x))
  bor <- matrix(borough_matrix(x), nrow = nrow(x))
  cbind(m, cal, bor)
}

# LSTM input: [samples, time steps, features]
# Each step holds a past demand value and the calendar of the following shift
sequence_array <- function(x, scaler, seq_len) {
  x <- copy(x)
  setorder_series(x)
  x[, `:=`(dow = DAYS[as.integer(format(date, "%u"))],
           month = as.integer(format(date, "%m")))]
  i <- match(x$borough, scaler$borough)
  z <- (x$calls - scaler$mu[i]) / scaler$sigma[i]
  cal <- matrix(calendar_matrix(x), nrow = nrow(x))
  bor <- matrix(borough_matrix(x), nrow = nrow(x))
  pos <- x[, .(row = .I, k = seq_len(.N)), by = borough]
  targets <- pos[k > seq_len, row]
  nf <- 1L + ncol(cal) + ncol(bor)
  arr <- array(0, dim = c(length(targets), seq_len, nf))
  for (j in seq_len(seq_len)) {
    past <- targets - seq_len + j - 1L
    arr[, j, ] <- cbind(z[past], cal[past + 1L, ], bor[past, ])
  }
  list(x = arr, meta = x[targets, .(borough, date, shift, calls)])
}

# Keras loader, error metrics and over-capacity probability
load_keras <- function() {
  suppressPackageStartupMessages(library(reticulate))
  if (Sys.getenv("RETICULATE_PYTHON") == "" && virtualenv_exists("r-resq"))
    use_virtualenv("r-resq", required = TRUE)
  if (!py_module_available("keras"))
    stop("Keras not found. Run install_packages.R once.")
  import("keras")
}

mae  <- function(y, p) mean(abs(y - p))
rmse <- function(y, p) sqrt(mean((y - p)^2))

# Demand ~ Negative Binomial(mean = forecast), or Poisson without extra variance
estimate_size <- function(y, mu) {
  extra <- sum((y - mu)^2 - mu)
  if (extra <= 0) Inf else sum(mu^2) / extra
}
p_exceed <- function(capacity, mu, size) {
  mu <- pmax(mu, 0.01)
  ifelse(is.finite(size),
         pnbinom(capacity, size = pmin(size, 1e7), mu = mu, lower.tail = FALSE),
         ppois(capacity, mu, lower.tail = FALSE))
}

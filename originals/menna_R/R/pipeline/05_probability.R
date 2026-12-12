# Probability and statistical analysis
source("R/common/setup.R", encoding = "UTF-8")
source("R/common/labels.R", encoding = "UTF-8")
dt <- readRDS("data/processed/ems_clean.rds")
series <- readRDS("data/processed/shift_series.rds")
split <- readRDS("data/processed/split.rds")
train <- series[date <= split$train_end]

# ---- Descriptive statistics ----
desc <- series[, .(shifts = .N, mean = mean(calls), variance = var(calls), sd = sd(calls),
                   median = median(calls), min = min(calls), max = max(calls)),
               by = .(borough, shift)]
desc[, `:=`(cv = sd / mean, dispersion_index = variance / mean)]
save_table(desc, "05_descriptive_stats")

# ---- Simulated capacity ----
capacity <- compute_capacity(train)
save_table(capacity, "05_capacity_assumption")

# ---- Empirical and conditional probability ----
save_table(dt[, .(p_call_from_borough = .N / nrow(dt)), by = borough], "05_p_borough")
cond <- function(by_col) {
  out <- dt[!is.na(delayed) & !is.na(get(by_col)),
            .(n = .N, p_delayed = mean(delayed)), by = by_col]
  setnames(out, by_col, "value")
  out[, value := as.character(value)]
  cbind(condition = by_col, out[order(value)])
}
save_table(rbindlist(lapply(c("borough", "shift", "severity", "dow"), cond)),
           "05_p_delay_given")

high <- dt[!is.na(severity), .(p_high_severity = mean(severity <= 3)), by = .(borough, shift)]
save_table(high, "05_p_high_severity_given_borough_shift")

# ---- Bayes theorem ----
# P(area | delayed) = P(delayed | area) P(area) / P(delayed)
d <- dt[!is.na(delayed)]
bayes <- d[, .(prior = .N / nrow(d), likelihood = mean(delayed)), by = borough]
bayes[, posterior := likelihood * prior / mean(d$delayed)]
bayes[, direct_check := d[delayed == 1, .N, by = borough][
  match(bayes$borough, borough), N] / sum(d$delayed)]
save_table(bayes, "05_bayes_borough_given_delayed")

emp <- merge(series, capacity[, .(borough, shift, capacity)], by = c("borough", "shift"))
over_emp <- emp[, .(capacity = capacity[1], p_over_empirical = mean(calls > capacity)),
                by = .(borough, shift)]

# ---- Poisson goodness of fit ----
gof <- function(y) {
  lambda <- mean(y)
  nb <- tryCatch(suppressWarnings(MASS::fitdistr(y, "negative binomial")), error = function(e) NULL)
  # Bins with approximately equal Poisson probability
  breaks <- unique(c(-1, qpois(seq(0.1, 0.9, 0.1), lambda), Inf))
  obs <- as.numeric(table(cut(y, breaks)))
  p <- diff(ppois(breaks, lambda))
  chi <- sum((obs - length(y) * p)^2 / (length(y) * p))
  df <- max(length(obs) - 2, 1)
  pval <- pchisq(chi, df, lower.tail = FALSE)
  aic_p <- 2 - 2 * sum(dpois(y, lambda, log = TRUE))
  aic_nb <- if (is.null(nb)) NA_real_ else 4 - 2 * nb$loglik
  list(n = length(y), lambda = lambda, dispersion_index = var(y) / lambda,
       chi_square = chi, df = df, p_value = pval, aic_poisson = aic_p,
       aic_negbin = aic_nb, nb_size = if (is.null(nb)) NA_real_ else nb$estimate[["size"]])
}
fit <- train[, gof(calls), by = .(borough, shift)]
fit[, decision := fifelse(!is.na(p_value) & p_value >= 0.05 & dispersion_index < 1.5,
                          "Poisson acceptable",
                   fifelse(!is.na(aic_negbin) & aic_negbin < aic_poisson,
                           "Use Negative Binomial", "Use empirical probability"))]
save_table(fit, "05_poisson_fit")

over <- merge(over_emp, fit[, .(borough, shift, lambda, nb_size, decision)],
              by = c("borough", "shift"))
over[, p_over_poisson := ppois(capacity, lambda, lower.tail = FALSE)]
over[, p_over_negbin := pnbinom(capacity, size = nb_size, mu = lambda, lower.tail = FALSE)]
saveRDS(train, "outputs/dashboard/train_series.rds")
over[, p_over_selected := fifelse(decision == "Poisson acceptable", p_over_poisson,
                           fifelse(decision == "Use Negative Binomial", p_over_negbin,
                                   p_over_empirical))]
save_table(over, "05_over_capacity_historical")

scen <- rbindlist(lapply(names(CFG$cap_scenarios), function(s) {
  cp <- compute_capacity(train, CFG$cap_scenarios[[s]])[, .(borough, shift, cap = capacity)]
  merge(series, cp, by = c("borough", "shift"))[, .(scenario = s, capacity = cap[1],
                                        p_over = mean(calls > cap)), by = .(borough, shift)]
}))
save_table(scen, "05_capacity_sensitivity")

# ---- Fitted distributions ----
curves <- rbindlist(lapply(seq_len(nrow(fit)), function(i) {
  r <- fit[i]
  y <- train[borough == r$borough & shift == r$shift, calls]
  k <- seq(min(y), max(y))
  data.table(borough = r$borough, shift = r$shift, k = k,
             Poisson = dpois(k, r$lambda),
             NegBinomial = dnbinom(k, size = r$nb_size, mu = r$lambda))
}))
long <- melt(curves, id.vars = c("borough", "shift", "k"), variable.name = "model")
save_plot(ggplot(train, aes(calls)) +
  geom_histogram(aes(y = after_stat(density)), bins = 30, fill = "#E8D5BF") +
  geom_line(data = long, aes(k, value, colour = model)) +
  facet_wrap(borough ~ shift, scales = "free", ncol = 3) +
  scale_colour_manual(values = c(Poisson = COL$accent, NegBinomial = COL$teal)) +
  labs(title = "Poisson fit check (training period)", x = "Calls per shift", y = "Density"),
  "07_poisson_fit", w = 11, h = 12)

# ---- Correlation analysis ----
load_h <- dt[, .(hourly_load = .N), by = .(borough, date, hour)]
num2 <- merge(dt[!is.na(delayed) & !is.na(severity),
                 .(borough, date, hour, severity, is_weekend, response_sec, delayed)],
              load_h, by = c("borough", "date", "hour"))
num2 <- num2[, .(severity, hour, is_weekend, hourly_load, response_sec, delayed)]
for (m in c("pearson", "spearman")) {
  x <- if (nrow(num2) > 200000) { set.seed(CFG$seed); num2[sample(.N, 200000)] } else num2
  cm <- cor(x, method = m)
  save_table(data.table(variable = rownames(cm), cm), paste0("05_correlation_", m))
  if (m == "spearman") {
    cl <- as.data.table(as.table(cm))
    cl[, `:=`(V1 = label_values(V1), V2 = label_values(V2))]
    save_plot(ggplot(cl, aes(V1, V2, fill = N)) + geom_tile(colour = "white") +
      geom_text(aes(label = sprintf("%.2f", N))) +
      scale_fill_gradient2(low = COL$accent, mid = "white", high = COL$blue, limits = c(-1, 1)) +
      labs(title = "Spearman correlation", x = NULL, y = NULL, fill = "rho"),
      "08_correlation_heatmap", w = 8, h = 6)
  }
}
# ---- Association between categorical variables ----
cramers_v <- function(col) {
  tab <- table(d[[col]], d$delayed)
  test <- suppressWarnings(chisq.test(tab, correct = FALSE))
  data.table(variable = col, chi_square = unname(test$statistic), p_value = test$p.value,
             cramers_v = sqrt(unname(test$statistic) / (sum(tab) * (min(dim(tab)) - 1))))
}
save_table(rbindlist(lapply(c("borough", "shift", "severity", "dow"), cramers_v)),
           "05_association_with_delay")

pair_v <- function(a, b) {
  tab <- table(dt[[a]], dt[[b]])
  test <- suppressWarnings(chisq.test(tab, correct = FALSE))
  data.table(pair = paste(a, "vs", b), p_value = test$p.value,
             cramers_v = sqrt(unname(test$statistic) / (sum(tab) * (min(dim(tab)) - 1))))
}
save_table(rbindlist(list(pair_v("severity", "borough"), pair_v("severity", "shift"),
                          pair_v("severity", "dow"), pair_v("borough", "shift"))),
           "05_association_severity_place_time")

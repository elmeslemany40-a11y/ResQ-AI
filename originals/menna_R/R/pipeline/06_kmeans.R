# K-Means clustering of area / weekday / hour slots
source("R/common/setup.R", encoding = "UTF-8")
dt <- readRDS("data/processed/ems_clean.rds")
split <- readRDS("data/processed/split.rds")
tr <- dt[date <= split$train_end]

# ---- Build one row per area, weekday and hour ----
hourly <- merge(
  CJ(borough = BOROUGHS, date = seq(min(tr$date), max(tr$date), by = "day"), hour = 0:23),
  tr[, .(calls = .N), by = .(borough, date, hour)],
  by = c("borough", "date", "hour"), all.x = TRUE)
hourly[is.na(calls), calls := 0L]
hourly[, dow := DAYS[as.integer(format(date, "%u"))]]
slots <- hourly[, .(mean_calls = mean(calls), sd_calls = sd(calls)), by = .(borough, dow, hour)]
quality <- tr[, .(high_severity_rate = mean(severity <= 3, na.rm = TRUE),
                  delay_rate = mean(delayed, na.rm = TRUE)), by = .(borough, dow, hour)]
slots <- merge(slots, quality, by = c("borough", "dow", "hour"), all.x = TRUE)
vars <- c("mean_calls", "sd_calls", "high_severity_rate", "delay_rate")
for (v in vars) slots[!is.finite(get(v)), (v) := median(slots[[v]], na.rm = TRUE)]
X <- scale(as.matrix(slots[, ..vars]))   # K-Means is distance based: scaling is required
X[!is.finite(X)] <- 0                    # a constant column carries no information

# ---- Select K: elbow and silhouette ----
D <- dist(X)
select_k <- rbindlist(lapply(2:8, function(k) {
  set.seed(CFG$seed)
  km <- kmeans(X, k, nstart = 25, iter.max = 100)
  data.table(k = k, wss = km$tot.withinss,
             silhouette = mean(cluster::silhouette(km$cluster, D)[, 3]))
}))
save_table(select_k, "06_kmeans_k_selection")
# K = 2 is too coarse for operations, so K is chosen from 3 to 6
best_k <- select_k[k %in% 3:6][which.max(silhouette), k]

# ---- Final model and pressure levels ----
set.seed(CFG$seed)
km <- kmeans(X, best_k, nstart = 25, iter.max = 100)
slots[, cluster := km$cluster]
rank_of <- slots[, .(m = mean(mean_calls)), by = cluster][order(m)][, level := seq_len(.N)]
slots[, pressure_level := rank_of$level[match(cluster, rank_of$cluster)]]
slots[, cluster := NULL]
profile <- slots[, c(list(slots = .N), lapply(.SD, mean)), by = pressure_level,
                 .SDcols = vars][order(pressure_level)]
save_table(profile, "06_kmeans_profiles")
save_table(slots, "pressure_levels_by_slot", "outputs/team")

# ---- Figures ----
long <- melt(select_k, id.vars = "k")
long[, variable := factor(variable, c("wss", "silhouette"),
                         c("Within-cluster sum of squares", "Silhouette score"))]
save_plot(ggplot(long, aes(k, value)) + geom_line() + geom_point() +
  geom_vline(xintercept = best_k, linetype = 2) + facet_wrap(~variable, scales = "free_y") +
  labs(title = sprintf("Choosing K (selected K = %d)", as.integer(best_k)), x = "K", y = NULL),
  "09_kmeans_choose_k")
save_plot(ggplot(slots, aes(mean_calls, delay_rate, colour = factor(pressure_level))) +
  geom_point(alpha = 0.7) +
  scale_colour_manual(values = setNames(colorRampPalette(HEAT_COLS[-1])(best_k), seq_len(best_k))) +
  scale_y_continuous(labels = scales::percent) +
  labs(title = "K-Means clusters (1 = lowest demand)", x = "Mean calls per hour",
       y = "Delay rate", colour = "Level"), "10_kmeans_clusters")
save_plot(ggplot(slots, aes(hour, factor(dow, rev(DAYS)), fill = factor(pressure_level))) +
  geom_tile(colour = "white") + facet_wrap(~borough, ncol = 1) +
  scale_fill_manual(values = setNames(colorRampPalette(HEAT_COLS)(best_k), seq_len(best_k))) +
  labs(title = "Pressure level by borough, weekday and hour", x = "Hour", y = NULL,
       fill = "Level"), "11_kmeans_pressure_map", h = 11)

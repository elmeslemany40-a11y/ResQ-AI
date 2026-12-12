# Exploratory data analysis
source("R/common/setup.R", encoding = "UTF-8")
dt <- readRDS("data/processed/ems_clean.rds")
fill <- COL$blue

# Compact aggregate for the interactive filters
agg <- dt[, .(calls = .N, with_response = sum(!is.na(delayed)),
              delayed = sum(delayed, na.rm = TRUE)),
          by = .(date, borough, hour, severity)]
saveRDS(agg, "outputs/dashboard/agg.rds")

# ---- Summary tables ----
by_borough <- dt[, .(calls = .N,
                     median_response_min = median(response_sec, na.rm = TRUE) / 60,
                     delay_rate = mean(delayed, na.rm = TRUE)), by = borough][order(-calls)]
by_borough[, share := calls / sum(calls)]
save_table(by_borough, "04_borough_summary")
series <- readRDS("data/processed/shift_series.rds")
save_table(series[, .(calls = sum(calls)), by = .(borough, date)]
           [, .(mean_calls_per_day = mean(calls)), by = borough], "04_mean_daily_by_borough")
save_table(dt[, .(calls = .N), by = hour][order(-calls)], "04_busiest_hours")
save_table(dt[, .(calls = .N), by = .(date, dow)][, .(mean_daily_calls = mean(calls)), by = dow]
           [order(-mean_daily_calls)], "04_busiest_days")

# ---- Figures ----
save_plot(ggplot(by_borough, aes(reorder(borough, calls), calls)) +
  geom_col(fill = fill) + coord_flip() + scale_y_continuous(labels = scales::comma) +
  labs(title = "Emergency calls by borough", x = NULL, y = "Calls"), "01_calls_by_borough")

save_plot(ggplot(dt[, .N, by = hour], aes(hour, N)) + geom_col(fill = fill) +
  scale_x_continuous(breaks = 0:23) + scale_y_continuous(labels = scales::comma) +
  labs(title = "Calls by hour of day", x = "Hour", y = "Calls"), "02_calls_by_hour")

heat <- dt[, .N, by = .(date, dow, hour)]
n_days <- unique(dt[, .(date, dow)])[, .(days = .N), by = dow]
heat <- merge(heat[, .(total = sum(N)), by = .(dow, hour)], n_days, by = "dow")
heat[, mean_calls := total / days]
save_plot(ggplot(heat, aes(hour, factor(dow, rev(DAYS)), fill = mean_calls)) +
  geom_tile(colour = "white") + scale_fill_gradientn(colours = HEAT_COLS) +
  labs(title = "Average calls per hour and weekday", x = "Hour", y = NULL, fill = "Calls"),
  "03_heatmap_day_hour")

daily <- dt[, .N, by = .(date, borough)]
save_plot(ggplot(daily, aes(date, N)) + geom_line(colour = fill, linewidth = 0.3) +
  facet_wrap(~borough, ncol = 1, scales = "free_y") +
  labs(title = "Daily demand over time", x = NULL, y = "Calls per day"),
  "04_daily_trend", h = 10)

save_plot(ggplot(dt[, .N, by = .(month = format(date, "%Y-%m"))], aes(month, N)) +
  geom_col(fill = fill) + labs(title = "Calls per month", x = NULL, y = "Calls") +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5)), "05_calls_by_month")

sev <- dt[!is.na(severity), .(delay_rate = mean(delayed, na.rm = TRUE), calls = .N),
          by = severity][order(severity)]
save_table(sev, "04_severity_summary")
save_plot(ggplot(sev, aes(factor(severity), delay_rate)) + geom_col(fill = fill) +
  scale_y_continuous(labels = scales::percent) +
  labs(title = "Delayed responses (> 10 min) by initial severity",
       subtitle = "Severity 1 is the most urgent",
       x = "Initial severity level", y = "Share delayed"), "06_delay_by_severity")

save_table(dt[, .N, by = call_type][order(-N)][1:min(.N, 15)], "04_top_call_types")

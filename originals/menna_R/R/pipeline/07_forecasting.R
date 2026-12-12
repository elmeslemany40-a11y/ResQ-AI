# Demand forecasting (Baseline, KNN, MLP, LSTM) and KNN classification
source("R/common/setup.R", encoding = "UTF-8")
source("R/common/features.R", encoding = "UTF-8")
source("R/common/models.R", encoding = "UTF-8")
keras <- load_keras()
set.seed(CFG$seed)
keras$utils$set_random_seed(CFG$seed)

features <- readRDS("data/processed/model_table.rds")
series <- readRDS("data/processed/shift_series.rds")
split <- readRDS("data/processed/split.rds")
scaler <- fit_scaler(features)

# All models are evaluated on the same rows
data <- features[complete.cases(features[, c(LAG_COLS, "sd_21"), with = FALSE])]
setorder_series(data)
X <- tabular_matrix(data, scaler)
i <- match(data$borough, scaler$borough)
y_z <- (data$calls - scaler$mu[i]) / scaler$sigma[i]
unscale <- function(z, rows) pmax(0, z * scaler$sigma[i[rows]] + scaler$mu[i[rows]])
tr <- which(data$split == "train")
va <- which(data$split == "valid")
all_rows <- seq_len(nrow(data))
pred <- data[, .(borough, date, shift, split, actual = calls)]

# ---- Baseline: historical average ----
base_tab <- features[split == "train", .(avg = mean(calls)), by = .(borough, dow, shift)]
pred[, Baseline := base_tab[data, on = .(borough, dow, shift), avg]]

# ---- KNN regression ----
k_grid <- c(3, 5, 7, 11, 15, 21, 31, 45, 61)
k_grid <- k_grid[k_grid < length(tr)]
knn_predict <- function(rows, k)
  FNN::knn.reg(X[tr, ], X[rows, , drop = FALSE], y_z[tr], k = k)$pred
knn_k <- data.table(k = k_grid, valid_MAE = sapply(k_grid, function(k)
  mae(data$calls[va], unscale(knn_predict(va, k), va))))
best_k <- knn_k[which.min(valid_MAE), k]
pred[, KNN := unscale(knn_predict(all_rows, best_k), all_rows)]
save_table(knn_k, "07_knn_regression_k")

# ---- Neural network training ----
train_net <- function(model, x_tr, y_tr, x_va, y_va, name) {
  model$compile(optimizer = keras$optimizers$Adam(learning_rate = 0.001),
                loss = "mse", metrics = list("mae"))
  y_tr <- matrix(y_tr, ncol = 1)   # a plain R vector would reach Python as a list
  y_va <- matrix(y_va, ncol = 1)
  h <- model$fit(x_tr, y_tr, validation_data = reticulate::tuple(x_va, y_va),
                 epochs = CFG$epochs, batch_size = CFG$batch, verbose = 0L,
                 callbacks = list(
                   keras$callbacks$EarlyStopping(monitor = "val_loss", patience = 15L,
                                                 restore_best_weights = TRUE),
                   keras$callbacks$ReduceLROnPlateau(monitor = "val_loss", factor = 0.5,
                                                     patience = 7L)))
  model$save(file.path("outputs/models", paste0(name, ".keras")))
  data.table(model = name, epoch = seq_along(h$history$loss),
             Training = unlist(h$history$loss), Validation = unlist(h$history$val_loss))
}
layers <- keras$layers

# ---- MLP ----
mlp <- keras$Sequential(list(
  keras$Input(shape = reticulate::tuple(ncol(X))),
  layers$Dense(64L, activation = "relu"),
  layers$Dropout(0.2),
  layers$Dense(32L, activation = "relu"),
  layers$Dense(1L)))
loss_mlp <- train_net(mlp, X[tr, ], y_z[tr], X[va, ], y_z[va], "MLP")
pred[, MLP := unscale(as.numeric(mlp$predict(X, verbose = 0L)), all_rows)]

# ---- LSTM: Input, LSTM, Dropout, Dense, Output ----
seqs <- sequence_array(series, scaler, CFG$seq_len)
key <- function(x) paste(x$borough, x$date, x$shift)
ord <- match(key(data), key(seqs$meta))
stopifnot(!anyNA(ord), all(seqs$meta$calls[ord] == data$calls))
S <- seqs$x[ord, , , drop = FALSE]
lstm <- keras$Sequential(list(
  keras$Input(shape = reticulate::tuple(CFG$seq_len, dim(S)[3])),
  layers$LSTM(64L),
  layers$Dropout(0.2),
  layers$Dense(32L, activation = "relu"),
  layers$Dense(1L)))
loss_lstm <- train_net(lstm, S[tr, , , drop = FALSE], y_z[tr],
                       S[va, , , drop = FALSE], y_z[va], "LSTM")
pred[, LSTM := unscale(as.numeric(lstm$predict(S, verbose = 0L)), all_rows)]

# ---- Evaluation ----
MODELS <- c("Baseline", "KNN", "MLP", "LSTM")
long <- melt(pred, measure.vars = MODELS, variable.name = "model",
             value.name = "predicted", variable.factor = FALSE)
score <- function(by_cols)
  long[, .(MAE = mae(actual, predicted), RMSE = rmse(actual, predicted),
           WAPE_pct = 100 * sum(abs(actual - predicted)) / sum(actual)), by = by_cols]
metrics <- score(c("split", "model"))
save_table(metrics, "07_metrics_overall")
save_table(score(c("split", "model", "borough")), "07_metrics_by_borough")
save_table(score(c("split", "model", "shift")), "07_metrics_by_shift")

# Model selection uses validation; the test set only reports performance
best_model <- metrics[split == "valid"][which.min(MAE), model]
save_table(pred, "07_predictions_all")
saveRDS(list(best_model = best_model, best_k = best_k, scaler = scaler,
             base_tab = base_tab), "outputs/models/forecast_bundle.rds")
message("Selected model (lowest validation MAE): ", best_model)
print(metrics[split == "test"])

losses <- rbind(loss_mlp, loss_lstm)
save_table(losses, "07_loss_history")
save_plot(ggplot(melt(losses, id.vars = c("model", "epoch")),
                 aes(epoch, value, colour = variable)) + geom_line() +
  facet_wrap(~model) +
  scale_colour_manual(values = c(Training = COL$blue, Validation = COL$accent)) +
  labs(title = "Training vs validation loss", x = "Epoch", y = "MSE (scaled)",
       colour = NULL), "12_loss_curves")
test_long <- long[split == "test"]
save_plot(ggplot(metrics[split == "test"], aes(reorder(model, MAE), MAE)) +
  geom_col(aes(fill = model), show.legend = FALSE) + scale_fill_manual(values = MODEL_COLS) +
  geom_text(aes(label = round(MAE, 2)), vjust = -0.3) +
  labs(title = "Test MAE by model (lower is better)", x = NULL, y = "MAE (calls)"),
  "13_model_comparison")
shown <- test_long[model == best_model & date > max(date) - 30]
shown[, time := as.POSIXct(date, tz = "UTC") + (match(shift, SHIFTS) - 1) * 8 * 3600]
save_plot(ggplot(shown, aes(time)) +
  geom_line(aes(y = actual, colour = "Actual")) +
  geom_line(aes(y = predicted, colour = "Predicted")) +
  facet_wrap(~borough, ncol = 1, scales = "free_y") +
  scale_colour_manual(values = c(Actual = COL$navy, Predicted = COL$accent)) +
  labs(title = paste("Actual vs Predicted -", best_model, "(last 30 test days)"),
       x = NULL, y = "Calls per shift", colour = NULL), "14_actual_vs_predicted", h = 10)
save_plot(ggplot(test_long[model == best_model], aes(actual, predicted)) +
  geom_point(alpha = 0.3) + geom_abline(linetype = 2) +
  facet_wrap(~borough, scales = "free") +
  labs(title = paste("Test set:", best_model), x = "Actual", y = "Predicted"),
  "15_scatter_actual_predicted")
save_plot(ggplot(test_long[model == best_model], aes(actual - predicted)) +
  geom_histogram(bins = 40, fill = COL$blue) +
  labs(title = "Test residuals", x = "Actual - Predicted", y = "Shifts"), "16_residuals")

# ---- KNN classification: over capacity ----
cap <- compute_capacity(features[split == "train"])
over <- as.integer(data$calls > cap[data, on = .(borough, shift), capacity])
te <- which(data$split == "test")
cls_metrics <- function(truth, p) {
  tp <- sum(truth == 1 & p == 1); fp <- sum(truth == 0 & p == 1)
  fn <- sum(truth == 1 & p == 0); tn <- sum(truth == 0 & p == 0)
  precision <- if (tp + fp) tp / (tp + fp) else 0
  recall <- if (tp + fn) tp / (tp + fn) else 0
  data.table(accuracy = (tp + tn) / length(truth), precision = precision, recall = recall,
             f1 = if (precision + recall) 2 * precision * recall / (precision + recall) else 0,
             TP = tp, FP = fp, FN = fn, TN = tn)
}
knn_vote <- function(rows, k) {            # classic KNN: majority vote
  set.seed(CFG$seed)                        # class::knn breaks ties at random
  as.integer(as.character(class::knn(X[tr, ], X[rows, , drop = FALSE],
                                     factor(over[tr], levels = 0:1), k = k)))
}
# Over-capacity shifts are rare, so the alarm threshold is tuned as well
knn_share <- function(rows, k)
  FNN::knn.reg(X[tr, ], X[rows, , drop = FALSE], over[tr], k = k)$pred
if (length(unique(over[tr])) == 2) {
  thresholds <- seq(0.15, 0.50, 0.05)
  k_cls <- rbindlist(lapply(k_grid, function(k) {
    share <- knn_share(va, k)
    scores <- sapply(thresholds, function(t) cls_metrics(over[va], as.integer(share >= t))$f1)
    data.table(k = k, f1_majority = cls_metrics(over[va], knn_vote(va, k))$f1,
               f1 = max(scores), threshold = thresholds[which.max(scores)])
  }))
  tuned <- k_cls[which.max(f1)]
  k_vote <- k_cls[which.max(f1_majority), k]
  result <- rbind(
    cbind(model = sprintf("KNN tuned (K=%d, threshold=%.2f)", as.integer(tuned$k),
                          tuned$threshold),
          cls_metrics(over[te], as.integer(knn_share(te, tuned$k) >= tuned$threshold))),
    cbind(model = sprintf("KNN majority vote (K=%d)", as.integer(k_vote)),
          cls_metrics(over[te], knn_vote(te, k_vote))),
    cbind(model = "Always 'not over'", cls_metrics(over[te], rep(0L, length(te)))))
  save_table(k_cls, "07_knn_classification_k")
  save_table(result, "07_knn_classification_test")
  cm <- data.table(Actual = c("Over", "Over", "Not over", "Not over"),
                   Predicted = c("Over", "Not over", "Over", "Not over"),
                   n = c(result$TP[1], result$FN[1], result$FP[1], result$TN[1]))
  save_plot(ggplot(cm, aes(Predicted, Actual, fill = n)) + geom_tile(colour = "white") +
    geom_text(aes(label = n), size = 6, fontface = "bold") +
    scale_fill_gradient(low = "#FBF3E8", high = COL$amber) +
    labs(title = "Over-capacity confusion matrix", subtitle = result$model[1]),
    "19_knn_confusion_matrix", w = 6, h = 4.5)
  long_k <- melt(k_cls[, .(k, `Majority vote` = f1_majority, `Tuned threshold` = f1)],
                 id.vars = "k")
  save_plot(ggplot(long_k, aes(k, value, colour = variable)) + geom_line() + geom_point() +
    scale_colour_manual(values = c(COL$grey, COL$amber)) +
    geom_vline(xintercept = tuned$k, linetype = 2) +
    labs(title = "KNN classification: choosing K (validation F1)", x = "K", y = "F1",
         colour = NULL), "17_knn_choose_k")
} else {
  message("Only one class in training: change CFG$cap_factor. KNN classification skipped.")
}

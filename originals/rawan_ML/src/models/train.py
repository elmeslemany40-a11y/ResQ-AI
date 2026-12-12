"""Training script for ResQ AI.

Trains Dummy, LogisticRegression, SGDClassifier, XGBoost, LightGBM on the 2024 H1 train split.
Evaluates on 2024 H2 validation split. Saves fitted pipelines and metrics.
Does NOT touch the 2025 test set.
"""
from __future__ import annotations
import os, json, time
import numpy as np
import joblib
from sklearn.dummy import DummyClassifier
from sklearn.linear_model import LogisticRegression, SGDClassifier
from sklearn.preprocessing import StandardScaler, OneHotEncoder
from sklearn.impute import SimpleImputer
from sklearn.pipeline import Pipeline
from sklearn.compose import ColumnTransformer
from sklearn.metrics import (accuracy_score, precision_score, recall_score, f1_score,
                             roc_auc_score, average_precision_score, confusion_matrix,
                             classification_report)
import xgboost as xgb
import lightgbm as lgb

from src.data.loader import load_train_val, NUMERIC_FEATURES, CATEGORICAL_FEATURES

SEED = 42
CSV = "ems_2024_2025.csv"
MODELS_DIR = "models"
REPORTS_DIR = "reports"


def build_preprocessor():
    num_pipe = Pipeline([("imp", SimpleImputer(strategy="median")),
                         ("sc", StandardScaler(with_mean=False))])
    cat_pipe = Pipeline([("imp", SimpleImputer(strategy="most_frequent")),
                         ("ohe", OneHotEncoder(handle_unknown="ignore", sparse_output=True))])
    return ColumnTransformer([
        ("num", num_pipe, list(range(len(NUMERIC_FEATURES)))),
        ("cat", cat_pipe, list(range(len(NUMERIC_FEATURES), len(NUMERIC_FEATURES)+len(CATEGORICAL_FEATURES))))
    ])


def make_xy(Xn, Xc):
    # combine numeric + categorical into a single 2D array for ColumnTransformer indices
    return np.hstack([Xn, Xc.astype(object)])


def metrics_dict(y_true, y_pred, y_proba):
    return {
        "accuracy": float(accuracy_score(y_true, y_pred)),
        "precision": float(precision_score(y_true, y_pred, zero_division=0)),
        "recall": float(recall_score(y_true, y_pred, zero_division=0)),
        "f1": float(f1_score(y_true, y_pred, zero_division=0)),
        "roc_auc": float(roc_auc_score(y_true, y_proba)),
        "pr_auc": float(average_precision_score(y_true, y_proba)),
        "confusion_matrix": confusion_matrix(y_true, y_pred).tolist(),
    }


def main():
    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(REPORTS_DIR, exist_ok=True)

    print("Loading data...")
    t0 = time.time()
    Xn_tr, Xc_tr, y_tr, Xn_va, Xc_va, y_va = load_train_val(CSV, 600.0)
    print(f"Loaded train {Xn_tr.shape} val {Xn_va.shape} in {time.time()-t0:.1f}s")

    Xtr = make_xy(Xn_tr, Xc_tr)
    Xva = make_xy(Xn_va, Xc_va)

    pre = build_preprocessor()
    print("Fitting preprocessor on train...")
    t0 = time.time()
    pre.fit(Xtr)
    print(f"Preprocessor fitted in {time.time()-t0:.1f}s")
    joblib.dump(pre, os.path.join(MODELS_DIR, "preprocessor.joblib"))

    Xtr_t = pre.transform(Xtr)
    Xva_t = pre.transform(Xva)
    print("Transformed shapes:", Xtr_t.shape, Xva_t.shape)

    # class weights
    n_pos = int(y_tr.sum())
    n_neg = len(y_tr) - n_pos
    spw = n_neg / n_pos
    print(f"scale_pos_weight (neg/pos) = {spw:.4f}")

    results = {}

    # 1. Dummy
    print("\n=== DummyClassifier ===")
    m = DummyClassifier(strategy="most_frequent", random_state=SEED)
    m.fit(Xtr_t, y_tr)
    proba = m.predict_proba(Xva_t)[:, 1]
    pred = (proba >= 0.5).astype(int)
    results["dummy"] = metrics_dict(y_va, pred, proba)
    joblib.dump(m, os.path.join(MODELS_DIR, "dummy.joblib"))
    print(results["dummy"])

    # 2. Logistic Regression
    print("\n=== LogisticRegression ===")
    m = LogisticRegression(max_iter=200, class_weight="balanced", random_state=SEED, n_jobs=-1)
    m.fit(Xtr_t, y_tr)
    proba = m.predict_proba(Xva_t)[:, 1]
    pred = (proba >= 0.5).astype(int)
    results["logistic_regression"] = metrics_dict(y_va, pred, proba)
    joblib.dump(m, os.path.join(MODELS_DIR, "logistic_regression.joblib"))
    print(results["logistic_regression"])

    # 3. SGD
    print("\n=== SGDClassifier ===")
    m = SGDClassifier(loss="log_loss", class_weight="balanced", random_state=SEED, max_iter=200, n_jobs=-1)
    m.fit(Xtr_t, y_tr)
    proba = m.decision_function(Xva_t)
    proba = 1 / (1 + np.exp(-proba))
    pred = (proba >= 0.5).astype(int)
    results["sgd"] = metrics_dict(y_va, pred, proba)
    joblib.dump(m, os.path.join(MODELS_DIR, "sgd.joblib"))
    print(results["sgd"])

    # 4. XGBoost
    print("\n=== XGBoost ===")
    m = xgb.XGBClassifier(n_estimators=200, max_depth=6, learning_rate=0.1,
                          scale_pos_weight=spw, random_state=SEED, n_jobs=-1,
                          tree_method="hist", eval_metric="logloss")
    m.fit(Xtr_t, y_tr)
    proba = m.predict_proba(Xva_t)[:, 1]
    pred = (proba >= 0.5).astype(int)
    results["xgboost"] = metrics_dict(y_va, pred, proba)
    joblib.dump(m, os.path.join(MODELS_DIR, "xgboost.joblib"))
    print(results["xgboost"])

    # 5. LightGBM
    print("\n=== LightGBM ===")
    m = lgb.LGBMClassifier(n_estimators=200, max_depth=6, learning_rate=0.1,
                           class_weight="balanced", random_state=SEED, n_jobs=-1, verbose=-1)
    m.fit(Xtr_t, y_tr)
    proba = m.predict_proba(Xva_t)[:, 1]
    pred = (proba >= 0.5).astype(int)
    results["lightgbm"] = metrics_dict(y_va, pred, proba)
    joblib.dump(m, os.path.join(MODELS_DIR, "lightgbm.joblib"))
    print(results["lightgbm"])

    # save results
    with open(os.path.join(REPORTS_DIR, "metrics_val.json"), "w") as f:
        json.dump(results, f, indent=2)
    print("\nAll models trained. Results saved to reports/metrics_val.json")


if __name__ == "__main__":
    main()

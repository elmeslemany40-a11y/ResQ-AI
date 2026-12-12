"""Hyperparameter & Threshold Optimization for LightGBM on Validation Set.

Optimizes decision threshold and hyperparameters for LightGBM on 2024 H2 Validation.
Tracks Precision, Recall, F1, ROC-AUC, PR-AUC.
"""
from __future__ import annotations
import os, json
import numpy as np
import joblib
import lightgbm as lgb
from sklearn.metrics import (accuracy_score, precision_score, recall_score, f1_score,
                             roc_auc_score, average_precision_score, confusion_matrix)

from src.data.loader import load_train_val
from src.models.train import make_xy

CSV = "ems_2024_2025.csv"
MODELS_DIR = "models"
REPORTS_DIR = "reports"


def evaluate_thresholds(y_true, proba):
    results = []
    for th in np.arange(0.30, 0.75, 0.05):
        pred = (proba >= th).astype(int)
        acc = accuracy_score(y_true, pred)
        prec = precision_score(y_true, pred, zero_division=0)
        rec = recall_score(y_true, pred, zero_division=0)
        f1 = f1_score(y_true, pred, zero_division=0)
        results.append({
            "threshold": float(round(th, 2)),
            "accuracy": float(acc),
            "precision": float(prec),
            "recall": float(rec),
            "f1": float(f1),
            "confusion_matrix": confusion_matrix(y_true, pred).tolist()
        })
    return results


def main():
    Xn_tr, Xc_tr, y_tr, Xn_va, Xc_va, y_va = load_train_val(CSV, 600.0)
    Xtr = make_xy(Xn_tr, Xc_tr)
    Xva = make_xy(Xn_va, Xc_va)

    pre = joblib.load(os.path.join(MODELS_DIR, "preprocessor.joblib"))
    Xtr_t = pre.transform(Xtr)
    Xva_t = pre.transform(Xva)

    spw = (len(y_tr) - y_tr.sum()) / y_tr.sum()

    # Grid of hyperparams for LightGBM
    params_list = [
        {"n_estimators": 200, "max_depth": 6, "learning_rate": 0.1, "num_leaves": 31},
        {"n_estimators": 300, "max_depth": 8, "learning_rate": 0.05, "num_leaves": 63},
        {"n_estimators": 300, "max_depth": 10, "learning_rate": 0.05, "num_leaves": 127},
    ]

    best_f1 = 0.0
    best_model = None
    best_config = None
    best_threshold_results = None

    experiments = []

    for i, p in enumerate(params_list):
        print(f"\n--- Training LightGBM config {i+1}: {p} ---")
        m = lgb.LGBMClassifier(
            n_estimators=p["n_estimators"],
            max_depth=p["max_depth"],
            learning_rate=p["learning_rate"],
            num_leaves=p["num_leaves"],
            scale_pos_weight=spw,
            random_state=42,
            n_jobs=-1,
            verbose=-1,
        )
        m.fit(Xtr_t, y_tr)
        proba = m.predict_proba(Xva_t)[:, 1]
        roc_auc = float(roc_auc_score(y_va, proba))
        pr_auc = float(average_precision_score(y_va, proba))

        th_eval = evaluate_thresholds(y_va, proba)

        exp = {
            "config": p,
            "roc_auc": roc_auc,
            "pr_auc": pr_auc,
            "threshold_eval": th_eval
        }
        experiments.append(exp)

        # check f1 at default 0.50
        th_05 = [t for t in th_eval if abs(t["threshold"] - 0.50) < 1e-3][0]
        if th_05["f1"] > best_f1:
            best_f1 = th_05["f1"]
            best_model = m
            best_config = p
            best_threshold_results = th_eval

    print(f"\nBest Config: {best_config} with F1@0.50 = {best_f1:.4f}")
    joblib.dump(best_model, os.path.join(MODELS_DIR, "best_lightgbm.joblib"))

    with open(os.path.join(REPORTS_DIR, "hyperparameter_tuning.json"), "w") as f:
        json.dump(experiments, f, indent=2)

    print("Hyperparameter tuning report saved to reports/hyperparameter_tuning.json")


if __name__ == "__main__":
    main()

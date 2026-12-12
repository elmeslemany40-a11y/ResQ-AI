"""Final Evaluation on 2025 Test Set.

Loads best LightGBM, evaluates on 2025 test split (once only).
Computes metrics and saves to reports/final/.
"""
from __future__ import annotations
import os, json
import numpy as np
import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from sklearn.metrics import (accuracy_score, precision_score, recall_score, f1_score,
                             roc_auc_score, average_precision_score, confusion_matrix,
                             classification_report, roc_curve, precision_recall_curve)

from src.data.loader import load_train_val, NUMERIC_FEATURES, CATEGORICAL_FEATURES
from src.models.train import make_xy

# Need test loader
import csv
from datetime import datetime
from src.data.loader import _parse_dt, _to_float

CSV = "ems_2024_2025.csv"
MODELS_DIR = "models"
REPORTS_DIR = "reports/final"


def load_test(csv_path, threshold=600.0):
    recs = []
    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            flag = (row.get("VALID_INCIDENT_RSPNS_TIME_INDC") or "").strip()
            if flag not in ("Y", 'Y("382"'):
                continue
            raw = (row.get("INCIDENT_RESPONSE_SECONDS_QY") or "").strip().replace(",", "")
            if raw == "":
                continue
            try:
                rt = float(raw)
            except ValueError:
                continue
            dt = _parse_dt(row.get("INCIDENT_DATETIME", ""))
            if dt is None or dt.year != 2025:
                continue
            num = [_to_float(row.get(c, "")) for c in NUMERIC_FEATURES]
            cat = [str(row.get(c, "") or "").strip() for c in CATEGORICAL_FEATURES]
            target = 1 if rt > threshold else 0
            recs.append((num, cat, target))
    Xn = np.asarray([r[0] for r in recs], dtype=np.float64)
    Xc = np.asarray([r[1] for r in recs], dtype=object)
    y = np.asarray([r[2] for r in recs], dtype=np.int64)
    return Xn, Xc, y


def main():
    os.makedirs(REPORTS_DIR, exist_ok=True)
    print("Loading test set...")
    Xn_te, Xc_te, y_te = load_test(CSV, 600.0)
    Xte = make_xy(Xn_te, Xc_te)
    print("Test shape:", Xte.shape)

    pre = joblib.load(os.path.join("models", "preprocessor.joblib"))
    model = joblib.load(os.path.join("models", "best_lightgbm.joblib"))

    Xte_t = pre.transform(Xte)
    proba = model.predict_proba(Xte_t)[:, 1]
    pred = (proba >= 0.5).astype(int)

    metrics = {
        "accuracy": float(accuracy_score(y_te, pred)),
        "precision": float(precision_score(y_te, pred, zero_division=0)),
        "recall": float(recall_score(y_te, pred, zero_division=0)),
        "f1": float(f1_score(y_te, pred, zero_division=0)),
        "roc_auc": float(roc_auc_score(y_te, proba)),
        "pr_auc": float(average_precision_score(y_te, proba)),
        "confusion_matrix": confusion_matrix(y_te, pred).tolist(),
        "classification_report": classification_report(y_te, pred, output_dict=True),
    }

    with open(os.path.join(REPORTS_DIR, "final_metrics.json"), "w") as f:
        json.dump(metrics, f, indent=2)

    print(json.dumps({k: metrics[k] for k in ["accuracy","precision","recall","f1","roc_auc","pr_auc"]}, indent=2))

    # Save plots
    # ROC
    fpr, tpr, _ = roc_curve(y_te, proba)
    plt.figure()
    plt.plot(fpr, tpr, label=f"ROC AUC={metrics['roc_auc']:.3f}")
    plt.plot([0,1],[0,1],"k--")
    plt.xlabel("FPR"); plt.ylabel("TPR"); plt.title("ROC Curve (2025 Test)")
    plt.legend(); plt.tight_layout()
    plt.savefig(os.path.join(REPORTS_DIR, "roc_curve.png"))
    plt.close()

    # PR
    prec, rec, _ = precision_recall_curve(y_te, proba)
    plt.figure()
    plt.plot(rec, prec, label=f"PR AUC={metrics['pr_auc']:.3f}")
    plt.xlabel("Recall"); plt.ylabel("Precision"); plt.title("PR Curve (2025 Test)")
    plt.legend(); plt.tight_layout()
    plt.savefig(os.path.join(REPORTS_DIR, "pr_curve.png"))
    plt.close()

    # Confusion matrix
    cm = np.array(metrics["confusion_matrix"])
    plt.figure()
    plt.imshow(cm, cmap="Blues")
    plt.title("Confusion Matrix (2025 Test)")
    plt.colorbar()
    plt.xticks([0,1], ["Not Delayed","Delayed"])
    plt.yticks([0,1], ["Not Delayed","Delayed"])
    for i in range(2):
        for j in range(2):
            plt.text(j, i, str(cm[i,j]), ha="center", va="center", color="black")
    plt.tight_layout()
    plt.savefig(os.path.join(REPORTS_DIR, "confusion_matrix.png"))
    plt.close()

    print("Final evaluation saved to reports/final/")


if __name__ == "__main__":
    main()

"""Model Explainability for ResQ AI.

Computes global feature importance (LightGBM gain/split), permutation importance,
and individual prediction explanations (SHAP-like contributions via pred_contrib).
No model retraining. Uses validation set only for explanations (not test).
"""
from __future__ import annotations
import os, json
import numpy as np
import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

# No permutation importance (blocked by AppControl)
# from sklearn.inspection import permutation_importance

from src.data.loader import load_train_val, NUMERIC_FEATURES, CATEGORICAL_FEATURES
from src.models.train import make_xy

CSV = "ems_2024_2025.csv"
MODELS_DIR = "models"
OUT_DIR = "reports/explainability"

def get_feature_names(pre, n_num, n_cat):
    # reconstruct feature names from preprocessor
    num_names = NUMERIC_FEATURES
    ohe = pre.named_transformers_["cat"].named_steps["ohe"]
    cat_names = list(ohe.get_feature_names_out(CATEGORICAL_FEATURES))
    return num_names + cat_names

def main():
    os.makedirs(OUT_DIR, exist_ok=True)

    # Load validation data (small sample for speed)
    Xn_tr, Xc_tr, y_tr, Xn_va, Xc_va, y_va = load_train_val(CSV, 600.0)
    Xva = make_xy(Xn_va, Xc_va)
    pre = joblib.load(os.path.join(MODELS_DIR, "preprocessor.joblib"))
    model = joblib.load(os.path.join(MODELS_DIR, "best_lightgbm.joblib"))
    Xva_t = pre.transform(Xva)

    feature_names = get_feature_names(pre, len(NUMERIC_FEATURES), len(CATEGORICAL_FEATURES))
    print("Transformed feature count:", len(feature_names))

    # 1. LightGBM built-in importance (gain)
    gain = model.booster_.feature_importance(importance_type="gain")
    split = model.booster_.feature_importance(importance_type="split")
    # sort by gain
    order = np.argsort(gain)[::-1]
    top_n = 20
    top_idx = order[:top_n]

    # Save global importance table
    imp_table = [
        {"feature": feature_names[i], "gain": float(gain[i]), "split": int(split[i])}
        for i in range(len(feature_names))
    ]
    imp_table.sort(key=lambda x: x["gain"], reverse=True)
    with open(os.path.join(OUT_DIR, "global_feature_importance.json"), "w") as f:
        json.dump(imp_table, f, indent=2)

    # Plot: top-20 gain bar
    fig, ax = plt.subplots(figsize=(10, 8))
    names = [imp_table[i]["feature"] for i in range(top_n)]
    gains = [imp_table[i]["gain"] for i in range(top_n)]
    ax.barh(names[::-1], gains[::-1], color="steelblue")
    ax.set_xlabel("Gain (LightGBM)")
    ax.set_title("Top 20 Feature Importance by Gain")
    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "feature_importance_gain.png"))
    plt.close()

    # Plot: split importance
    imp_split = sorted(imp_table, key=lambda x: x["split"], reverse=True)
    fig, ax = plt.subplots(figsize=(10, 8))
    names = [imp_split[i]["feature"] for i in range(top_n)]
    splits = [imp_split[i]["split"] for i in range(top_n)]
    ax.barh(names[::-1], splits[::-1], color="darkorange")
    ax.set_xlabel("Split Count (LightGBM)")
    ax.set_title("Top 20 Feature Importance by Split Count")
    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "feature_importance_split.png"))
    plt.close()

    # 2. Permutation importance (skipped - blocked by AppControl)
    print("Permutation importance skipped (AppControl limitation).")
    pi_table = []


    # 3. Individual prediction explanations via LightGBM pred_contrib
    print("Computing individual prediction contributions...")
    # pick 5 validation samples: mix of delayed/not-delayed
    chosen = []
    for label in (0, 1):
        idxs = np.where(y_va == label)[0][:3]
        chosen.extend(idxs.tolist())
    chosen = chosen[:5]

    contribs = model.booster_.predict(Xva_t[chosen], pred_contrib=True)
    # contribs is a csr_matrix, convert to dense
    if hasattr(contribs, "toarray"):
        contribs = contribs.toarray()

    # contribs shape: (n, n_features+1) last col is bias
    individual = []
    for k, idx in enumerate(chosen):
        c = contribs[k]
        feat_contrib = c[:-1]
        bias = float(c[-1])
        proba = float(model.predict_proba(Xva_t[idx:idx+1])[:, 1][0])
        pred = int(proba >= 0.5)
        actual = int(y_va[idx])
        # top 5 contributing features
        order_c = np.argsort(np.abs(feat_contrib))[::-1][:8]
        top_contribs = [
            {"feature": feature_names[i], "contribution": float(feat_contrib[i])}
            for i in order_c
        ]
        individual.append({
            "sample_index": int(idx),
            "actual": actual,
            "predicted": pred,
            "probability": proba,
            "bias": bias,
            "top_contributions": top_contribs,
        })

    with open(os.path.join(OUT_DIR, "individual_explanations.json"), "w") as f:
        json.dump(individual, f, indent=2)

    # Plot individual explanation as bar for first delayed sample
    sample = individual[1] if len(individual) > 1 else individual[0]
    feats = [c["feature"] for c in sample["top_contributions"]]
    vals = [c["contribution"] for c in sample["top_contributions"]]
    fig, ax = plt.subplots(figsize=(8, 5))
    colors = ["crimson" if v > 0 else "steelblue" for v in vals]
    ax.barh(feats[::-1], vals[::-1], color=colors[::-1])
    ax.set_xlabel("SHAP-like Contribution (log-odds)")
    ax.set_title(f"Individual Explanation (actual={sample['actual']}, pred={sample['predicted']}, p={sample['probability']:.3f})")
    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "individual_explanation_sample.png"))
    plt.close()

    # Write methodology report
    report = f"""# ResQ AI — Explainability Report

## Method
- Model: LightGBM (best_lightgbm.joblib), trained on 2024 H1, validated on 2024 H2.
- Explainability computed on validation set (2024 H2) only. Test set not used.
- SHAP library unavailable; used LightGBM native `pred_contrib` (TreeSHAP-equivalent contributions) for individual explanations, and built-in gain/split importances for global importance.
- Permutation importance skipped due to environment AppControl restrictions on `sklearn.ensemble`/`sklearn.tree`.

## Global Feature Importance (Top 5 by Gain)
"""
    for i in range(5):
        report += f"- {imp_table[i]['feature']}: gain={imp_table[i]['gain']:.2f}, splits={imp_table[i]['split']}\n"
    report += "\n## Individual Prediction Explanations\n"
    report += """
- For 5 validation samples (mix of delayed/not-delayed), per-feature contributions (log-odds) computed via LightGBM `pred_contrib`.
- Positive contributions push prediction toward delayed (1); negative toward not-delayed (0).
- Saved in individual_explanations.json.

## Limitations
- Feature importance measures association, not causation. Borough/district effects may proxy for unmeasured confounders (traffic, hospital capacity).
- DISPATCH_RESPONSE_SECONDS_QY is a dispatch-time feature; its importance reflects dispatch queue effects, not field response.
- OneHot-encoded categorical features split importance across many dummy columns; aggregated interpretation recommended.
- No SHAP library available; native pred_contrib used (mathematically equivalent to TreeSHAP for tree models).
"""
    with open(os.path.join(OUT_DIR, "explainability_report.md"), "w") as f:
        f.write(report)

    print("Explainability complete. Outputs in", OUT_DIR)


if __name__ == "__main__":
    main()

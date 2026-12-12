# ResQ AI — Explainability Report

## Method
- Model: LightGBM (best_lightgbm.joblib), trained on 2024 H1, validated on 2024 H2.
- Explainability computed on validation set (2024 H2) only. Test set not used.
- SHAP library unavailable; used LightGBM native `pred_contrib` (TreeSHAP-equivalent contributions) for individual explanations, and built-in gain/split importances for global importance.
- Permutation importance skipped due to environment AppControl restrictions on `sklearn.ensemble`/`sklearn.tree`.

## Global Feature Importance (Top 5 by Gain)
- DISPATCH_RESPONSE_SECONDS_QY: gain=2311036.89, splits=10547
- INITIAL_SEVERITY_LEVEL_CODE: gain=762686.90, splits=1892
- COMMUNITYDISTRICT: gain=65757.00, splits=3018
- CITYCOUNCILDISTRICT: gain=54438.15, splits=3579
- POLICEPRECINCT: gain=50895.39, splits=3479

## Individual Prediction Explanations

- For 5 validation samples (mix of delayed/not-delayed), per-feature contributions (log-odds) computed via LightGBM `pred_contrib`.
- Positive contributions push prediction toward delayed (1); negative toward not-delayed (0).
- Saved in individual_explanations.json.

## Limitations
- Feature importance measures association, not causation. Borough/district effects may proxy for unmeasured confounders (traffic, hospital capacity).
- DISPATCH_RESPONSE_SECONDS_QY is a dispatch-time feature; its importance reflects dispatch queue effects, not field response.
- OneHot-encoded categorical features split importance across many dummy columns; aggregated interpretation recommended.
- No SHAP library available; native pred_contrib used (mathematically equivalent to TreeSHAP for tree models).

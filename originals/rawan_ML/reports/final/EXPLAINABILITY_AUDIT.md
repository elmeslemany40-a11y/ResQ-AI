# ResQ AI — Explainability Verification Audit

## 1. Verification Results
- **Output Files**: All expected files exist in `reports/explainability/`.
  - `global_feature_importance.json` (valid JSON, 163 features)
  - `individual_explanations.json` (valid JSON, 5 samples)
  - `explainability_report.md` (valid Markdown)
  - `feature_importance_gain.png`
  - `feature_importance_split.png`
  - `individual_explanation_sample.png`
- **Feature Mapping**: The 163 transformed features correctly map to the OneHotEncoder output columns. The feature names are preserved correctly.
- **TreeSHAP Contributions**: Native LightGBM `pred_contrib` outputs were verified to sum exactly to the model's raw prediction (including the bias term). The math is sound.
- **Plots**: The PNG files exist and are readable. They contain meaningful information (bar charts of gain, split, and individual contributions).
- **SHAP Summary/Beeswarm Plot**: NOT available. The `shap` library is not installed, and `matplotlib`/`seaborn` beeswarm plots were not generated. Only bar charts and a single-sample contribution bar chart exist.

## 2. Distinguishing Native TreeSHAP vs Built-in Importance
- **Native LightGBM `pred_contrib` (TreeSHAP)**: Used in `individual_explanations.json` and `individual_explanation_sample.png`. This provides exact, local feature attributions for individual predictions by distributing the model's raw prediction (log-odds) across features. It is mathematically equivalent to TreeSHAP.
- **Built-in Gain/Split Importance**: Used in `global_feature_importance.json` and `feature_importance_gain.png` / `feature_importance_split.png`. This provides global, aggregate model behavior based on how much a feature reduces loss (gain) or how often it is used (split). It does not provide per-prediction explanations.

## 3. Methodology Report Review
- The report correctly identifies the use of native `pred_contrib` due to the missing `shap` library.
- It correctly notes the AppControl restriction on `sklearn.ensemble`/`sklearn.tree`.
- It correctly states that permutation importance was skipped.
- Limitations regarding causality, dispatch-time features, and one-hot encoding are accurate and well-stated.

## 4. Missing Outputs
- **SHAP Summary/Beeswarm Plot**: Missing due to missing `shap` library.
- **Permutation Importance Plot/Data**: Missing due to AppControl restrictions blocking `sklearn.inspection.permutation_importance`.

## 5. Remaining Methodological Limitations
- **No Global SHAP Aggregations**: Without the `shap` library, we cannot easily generate beeswarm plots, dependence plots, or global mean absolute SHAP value plots. The current global importance relies solely on LightGBM's gain and split metrics, which are less robust than TreeSHAP aggregations.
- **Top 8 Features Only for Individuals**: The `individual_explanations.json` only saves the top 8 features by absolute contribution for readability, though the full 163 contributions were computed and verified to sum correctly.
- **No Permutation Importance**: Could not cross-validate feature importance using permutation testing due to environment restrictions.

## Conclusion
The explainability module is functioning correctly within the constraints of the environment. All generated artifacts are valid, meaningful, and mathematically sound. No model retraining or artifact modification occurred.

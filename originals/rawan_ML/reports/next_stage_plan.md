# ResQ AI — Next Stage Implementation Plan

## 1. Current Verified Project Status

Completed and verified (outputs exist):
- Phase 1 Dataset Audit: `reports/data_audit.md`, `reports/data_audit.json`
- Phase 2 EDA: `reports/eda_report.md`, 12 charts, `eda_summary.json`, monthly/hourly aggregations, `threshold_comparison.json`, response-time `.npy` arrays
- Methodology/Validation Review: `reports/methodology_review.md`, validity/zero/temporal JSON, `feature_availability_matrix.csv`

Dataset (unchanged): `ems_2024_2025.csv` — 3,242,720 rows × 31 columns, ~890.7 MB, UTF-8.

Environment: Python 3.15.2; numpy 2.5.5, scikit-learn 1.9.1, matplotlib 3.11.2 importable; pandas blocked by Application Control policy (error explicitly states this). No packages installed.

## 2. Proposed Target and Justification

- Target source column: `INCIDENT_RESPONSE_SECONDS_QY` (seconds, total incident-to-on-scene time).
- Validity gate: `VALID_INCIDENT_RSPNS_TIME_INDC == 'Y'` (3,052,780 valid records; 'N' records have empty values).
- Proposed definition: `Delayed = 1 if response_time > threshold else 0`.
- Proposed initial threshold: 600 seconds (10 minutes), configurable. Rationale: intuitive operational cutoff; yields ~44.95% delayed (moderate imbalance). Alternatives 900s (24.75%) and 1200s (16.16%) available for sensitivity comparison.
- Excluded from features: `INCIDENT_RESPONSE_SECONDS_QY` and all direct transformations (no leakage).
- Records with invalid/missing target (189,940) excluded from supervised training; documented.

OPEN DECISION: threshold (600/900/1200) — not approved yet.

## 3. Proposed Prediction Scenario

Two candidates (see `feature_availability_matrix.csv`):
- Scenario A: prediction at initial incident call (pre-dispatch).
- Scenario B: prediction after dispatch assignment (post-dispatch).

Recommendation: Scenario B if dispatch-time features are intended to be used; otherwise Scenario A. This determines which features are available. Requires approval.

## 4. Features to Include / Exclude

Include (Scenario A, available at call):
- `INCIDENT_DATETIME` → derived: hour, day-of-week, month, (season)
- `INITIAL_CALL_TYPE`
- `INITIAL_SEVERITY_LEVEL_CODE`
- `BOROUGH`, `INCIDENT_DISPATCH_AREA`, `ZIPCODE`, `POLICEPRECINCT`, `CITYCOUNCILDISTRICT`, `COMMUNITYDISTRICT`, `COMMUNITYSCHOOLDISTRICT`, `CONGRESSIONALDISTRICT`
- `SPECIAL_EVENT_INDICATOR`

Additional if Scenario B:
- `FIRST_ASSIGNMENT_DATETIME` → derived time-to-assignment
- `VALID_DISPATCH_RSPNS_TIME_INDC`
- `DISPATCH_RESPONSE_SECONDS_QY`
- `FIRST_ACTIVATION_DATETIME` → derived activation delay

Exclude (post-response / leakage / outcome / identifier):
- `INCIDENT_ID` (identifier)
- `FINAL_CALL_TYPE`, `FINAL_SEVERITY_LEVEL_CODE` (may change; post-dispatch)
- `FIRST_ON_SCENE_DATETIME`, `INCIDENT_RESPONSE_SECONDS_QY`, `INCIDENT_TRAVEL_TM_SECONDS_QY`, `FIRST_TO_HOSP_DATETIME`, `FIRST_HOSP_ARRIVAL_DATETIME`, `INCIDENT_CLOSE_DATETIME` (post-response)
- `VALID_INCIDENT_RSPNS_TIME_INDC` (target validity, post-hoc)
- `HELD_INDICATOR`, `INCIDENT_DISPOSITION_CODE`, `REOPEN_INDICATOR` (outcome/uncertain)
- `STANDBY_INDICATOR`, `TRANSFER_INDICATOR` (uncertain availability — flag, do not use until confirmed)

## 5. Proposed Data Split
- Option 1: Chronological — train on 2024, validate/test on 2025 (70/15/15 within 2025 or temporal blocks). Justified by stable monthly volumes.
- Option 2: Random stratified 70/15/15 with fixed seed.
- Recommendation: present both; prefer chronological if simulating future prediction. Requires approval.
- Stratify by target; ensure no duplicate incident groups cross splits (none exist — 3,242,720 unique IDs).

## 6. Proposed Models and Evaluation Metrics

Models (per project requirements):
1. Logistic Regression (baseline, with scaling)
2. Decision Tree
3. Random Forest
4. Gradient Boosting

Class imbalance: use `class_weight='balanced'` where supported; threshold tuning on validation set.

Metrics: Accuracy, Precision, Recall, F1, ROC-AUC, PR-AUC, Confusion Matrix, Classification Report. Primary selection criterion: Recall for delayed incidents (minimize false negatives) subject to acceptable precision. No auto-selection by accuracy.

Explainability: feature importance, permutation importance, SHAP if computationally feasible.

## 7. Required New Files and Purposes

- `src/` modular package: `data/`, `preprocessing/`, `features/`, `models/`, `evaluation/`, `visualization/`
- `config/config.yaml` — thresholds, seeds, split params, paths
- `src/preprocessing/pipeline.py` — sklearn Pipeline (imputation, encoding, scaling)
- `src/features/target.py` — target generation (configurable threshold)
- `src/models/train.py` — training + CV + tuning
- `src/evaluation/metrics.py` — metric computation + plots
- `models/` — saved fitted pipelines (joblib)
- `dashboard/app.py` — Streamlit dashboard
- `tests/` — unit tests for preprocessing, target, prediction
- `requirements.txt`, `README.md`, `.gitignore`
- `reports/model_comparison.md`, `reports/final_evaluation.md`, `reports/metrics.json`

## 8. Decisions Requiring Approval

1. Final delay threshold (600 / 900 / 1200 s).
2. Prediction scenario (A initial call / B after dispatch).
3. Data split strategy (chronological vs random stratified).
4. Treatment of malformed validity flag `Y("382"` (1 record).
5. Treatment of 28,932 zero response times.
6. Handling of stray borough/disposition values.
7. Whether to include held (630,933) and standby (7,810) incidents.
8. Whether to resolve pandas unavailability (install/fix policy) or continue with stdlib + numpy + scikit-learn.

STOP — awaiting approval before implementing any stage.
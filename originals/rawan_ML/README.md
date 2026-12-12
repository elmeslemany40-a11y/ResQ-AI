# ResQ AI — Emergency Response Intelligence

ML project predicting delayed EMS responses (binary classification).

## Status
- Phase 1 (Dataset Audit): complete
- Phase 2 (EDA): complete
- Methodology Review: complete
- Phase 3 (Preprocessing/Modeling): in progress

## Environment
Python 3.15.2. pandas unavailable (Application Control). Using numpy + scikit-learn + stdlib.

## Dataset
`ems_2024_2025.csv` — 3,242,720 rows × 31 cols. Original file untouched.

## Target
Delayed = 1 if INCIDENT_RESPONSE_SECONDS_QY > 600 s (configurable).

## Next
Implement preprocessing pipeline, split, models. See `reports/next_stage_plan.md`.
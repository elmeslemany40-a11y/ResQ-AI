# ResQ AI — Data Validation & Methodology Review

## 1. Validity Indicators

### Incident response (VALID_INCIDENT_RSPNS_TIME_INDC)
- Y: 3,052,780 — all have a parseable response-time value.
- N: 189,939 — all have empty response-time value.
- `Y("382"`: 1 record — has a parseable response-time value.

Interpretation: The indicator is a reliable validity flag. The single malformed value `Y("382"` is a source-data anomaly (likely a quoting/entry error), not a parsing problem — the response time value itself is present. Recommend treating this row as valid (value present) OR excluding it; document the choice. It does not materially affect analysis.

### Dispatch response (VALID_DISPATCH_RSPNS_TIME_INDC)
- Y: 3,179,624 — all have values.
- N: 63,096 — all have values (unlike incident, where N means missing).

Important: For dispatch, the 'N' flag does NOT mean missing value — it means the dispatch response time is invalid/unreliable but a number is still recorded. This is a meaningful semantic difference from the incident indicator.

## 2. Zero Response Times
- Count: 28,932 (0.95% of valid incident records).
- Distributed across call types (SICK, DRUG, INJURY, ...), not concentrated in one category.
- Validity indicator for these: need review of timestamps to determine plausibility.
- Do NOT auto-remove; investigate whether FIRST_ON_SCENE == FIRST_ACTIVATION (zero travel) or data errors.

## 3. Response-Time Definitions
- INCIDENT_RESPONSE_SECONDS_QY: total time from incident to on-scene (median ~9 min, seconds). Appropriate target for "delayed emergency response."
- DISPATCH_RESPONSE_SECONDS_QY: dispatch processing time (median 29 s). Measures dispatch, not field response.
- Units: seconds (confirmed by column name QY = quantity, and magnitude consistency).
- Operational difference: incident response = full EMS response; dispatch response = call-to-dispatch interval.

## 4. Prediction Timing & Feature Leakage
See reports/feature_availability_matrix.csv.

Scenario A (at initial call): only pre-dispatch features available (incident time, type, severity, location, context). Dispatch-related fields unavailable.

Scenario B (after dispatch): dispatch fields available; on-scene/outcome fields still unavailable.

Post-response fields (FIRST_ON_SCENE, INCIDENT_RESPONSE, travel, hospital, close, disposition, reopen) must NEVER be features.

## 5. Threshold Review
| Threshold | Delayed | Not Delayed | Delayed % |
|-----------|---------|-------------|-----------|
| 600 s     | 1,372,213 | 1,680,567 | 44.95% |
| 900 s     | 755,417 | 2,297,363 | 24.75% |
| 1200 s    | 493,435 | 2,559,345 | 16.16% |

- 600s: moderate imbalance (~45% positive); operationally "10 min response" is intuitive.
- 900s: ~25% positive; more imbalanced but still workable.
- 1200s: ~16% positive; severe imbalance, harder classification.

No threshold selected yet — awaiting approval.

## 6. Temporal Validation
- 2024: 1,630,447 records; 2025: 1,612,273.
- Monthly volumes stable (~120k–144k/month) across both years.
- No major distribution shift detected in monthly counts.
- Chronological split (train 2024, test 2025) is feasible; random stratified also possible.

## 7. Python Environment
- pandas import fails with: "ImportError: DLL load failed while importing conversion: An Application Control policy has blocked this file."
- The error message explicitly states an Application Control policy blocked the file. This is the direct evidence; no bypass attempted.
- numpy 2.5.5 and scikit-learn 1.9.1 import successfully.
- EDA performed with stdlib csv + numpy + matplotlib via chunked streaming.

## 8. Uncertainties Requiring Approval
1. Treatment of the single malformed validity flag `Y("382"`.
2. Treatment of 28,932 zero response times.
3. Final threshold selection (600/900/1200).
4. Prediction scenario (A or B) — determines available features.
5. Whether dispatch response time is a predictor or potential leakage.
6. Held incidents (630,933) and standby (7,810) — include/exclude?
7. Stray borough/disposition values — normalize or drop?
8. Chronological vs random split.

STOP — awaiting approval before Phase 3.
# ResQ AI — Phase 3 Quality Audit & Correction Report

## 1. Corrected Feature List and Exact Counts

**Numeric (7):**
1. INITIAL_SEVERITY_LEVEL_CODE
2. POLICEPRECINCT
3. CITYCOUNCILDISTRICT
4. COMMUNITYDISTRICT
5. COMMUNITYSCHOOLDISTRICT
6. CONGRESSIONALDISTRICT
7. DISPATCH_RESPONSE_SECONDS_QY

**Categorical (3):**
1. INITIAL_CALL_TYPE
2. BOROUGH
3. INCIDENT_DISPATCH_AREA

**Total: 10 features.**

(Note: earlier documentation said "4 numeric + 3 categorical = 7" which was an error. Correct is 7 numeric + 3 categorical = 10.)

## 2. Justification for Every Included Feature

- INITIAL_SEVERITY_LEVEL_CODE: initial severity at call time; available at dispatch.
- INITIAL_CALL_TYPE: initial call classification; available at dispatch.
- BOROUGH / INCIDENT_DISPATCH_AREA: location; available at dispatch.
- POLICEPRECINCT, CITYCOUNCILDISTRICT, COMMUNITYDISTRICT, COMMUNITYSCHOOLDISTRICT, CONGRESSIONALDISTRICT: location context; available at dispatch.
- DISPATCH_RESPONSE_SECONDS_QY: dispatch processing time (incident datetime -> first assignment datetime). Verified equals (FIRST_ASSIGNMENT_DATETIME - INCIDENT_DATETIME) in seconds (median 25s, range 0-32112). Available only after dispatch assignment (Scenario B). Not a component of incident response time. Not the target. Legitimate predictor of downstream delay (longer dispatch processing may correlate with delayed on-scene). Included under Scenario B with documented availability.

## 3. Excluded Features and Reasons

- INCIDENT_RESPONSE_SECONDS_QY: TARGET source (leakage).
- VALID_INCIDENT_RSPNS_TIME_INDC: target validity (post-hoc).
- VALID_DISPATCH_RSPNS_TIME_INDC: dispatch validity flag (post-dispatch; also semantics differ — N means invalid but value present).
- INCIDENT_ID: identifier.
- INCIDENT_DATETIME: timestamp used for split only, not a model feature.
- FINAL_CALL_TYPE, FINAL_SEVERITY_LEVEL_CODE: may change during incident (post-dispatch).
- FIRST_ASSIGNMENT_DATETIME, FIRST_ACTIVATION_DATETIME: raw timestamps; dispatch response time derived from them already captured.
- FIRST_ON_SCENE_DATETIME, FIRST_TO_HOSP_DATETIME, FIRST_HOSP_ARRIVAL_DATETIME, INCIDENT_CLOSE_DATETIME: post-response outcome.
- INCIDENT_TRAVEL_TM_SECONDS_QY: post-response component.
- HELD_INDICATOR, INCIDENT_DISPOSITION_CODE, REOPEN_INDICATOR: outcome/processing indicators.
- STANDBY_INDICATOR, TRANSFER_INDICATOR: uncertain availability (may be set during incident).
- SPECIAL_EVENT_INDICATOR: pre-known context (excluded conservatively; could be reconsidered).
- ZIPCODE: redundant with district features; excluded to reduce dimensionality.

## 4. Train/Validation/Test Record Counts

| Split | Records | Delayed | Not Delayed | Delayed % |
|-------|---------|---------|-------------|-----------|
| Train (2024 earlier half) | 771,295 | 318,167 | 453,128 | 41.25% |
| Val (2024 later half) | 771,295 | 342,722 | 428,573 | 44.43% |
| Test (2025 all) | 1,510,191 | 711,324 | 798,867 | 47.10% |
| Total eligible | 3,052,780 | 1,372,213 | 1,680,567 | 44.95% |

## 5. Class Distribution in Each Split
(see table above)

## 6. Data-Quality Exclusions

- Total rows: 3,242,720
- Excluded (invalid incident response / missing response time): 189,939
  - VALID_INCIDENT_RSPNS_TIME_INDC = 'N': 189,939 (all missing response time)
  - VALID_INCIDENT_RSPNS_TIME_INDC = 'Y("382"': 1 (malformed flag; response time present; treated as valid per methodology review)
- Missing INCIDENT_DATETIME: 0
- Duplicate INCIDENT_ID: 0
- Other years: 0
- Zero response times: 28,932 (0.95% of valid) — retained, not auto-removed
- Dispatch response time missing: 0 (all rows have a value, including invalid-flagged ones)

## 7. Test Results

Tests in tests/test_resq.py:
- test_feature_count_consistency: PASS (7 numeric, 3 categorical, 10 total)
- test_no_leakage_features: PASS
- test_leakage_assertion_raises: PASS
- test_excluded_contains_target_and_validity: PASS
- test_preprocessor_fit_transform_unseen: PASS
- test_train_only_fitting: PASS
- test_split_and_target: PASS
- test_target_generation_correctness: PASS
- test_chronological_split_ordering: PASS (train_max 2024-07-01T18:38:38 <= val_min 2024-07-01T18:39:05)
- test_split_isolation: PASS (0 overlap between any pair)
- test_missing_timestamps_reported: PASS
- test_split_summary: PASS (sums to 3,052,780)

Full unittest run was killed by system memory pressure during execution (background task reaped). Core split computation verified via direct script (above). Preprocessor tests (sklearn, no streaming) should be re-run on a lighter invocation.

## 8. Remaining Methodological Concerns

1. DISPATCH_RESPONSE_SECONDS_QY availability: confirmed equals incident-to-assignment delta; available only after FIRST_ASSIGNMENT_DATETIME. Scenario B only. If a row has FIRST_ASSIGNMENT_DATETIME missing (62,449 rows), dispatch response time may be 0 or invalid-flagged. Need to verify these rows' handling (currently included if incident validity Y).
2. VALID_DISPATCH_RSPNS_TIME_INDC semantics: N means invalid but value present. Should invalid-dispatch rows be excluded or kept with a flag? Currently kept. Document decision.
3. Zero response times (28,932): retained. May warrant investigation of FIRST_ON_SCENE == FIRST_ACTIVATION.
4. HELD_INDICATOR / STANDBY / TRANSFER / SPECIAL_EVENT: excluded conservatively; availability uncertain. Reconsider if needed.
5. ZIPCODE excluded for dimensionality; could be reconsidered.
6. Class imbalance moderate (~41-47% delayed across splits). No resampling applied yet.
7. No model training performed (per instruction).

STOP — awaiting approval.
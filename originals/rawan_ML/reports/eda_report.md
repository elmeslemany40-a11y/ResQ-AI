# ResQ AI — Phase 2 EDA Report

## 1. Dataset Overview
- Rows: 3,242,720; Columns: 31.
- Date range: 2024-01-01 00:00:03 to 2025-12-31 23:59:35.
- Years: 2024 = 1,630,447; 2025 = 1,612,273.
- No duplicate full rows; no duplicate INCIDENT_IDs (all 3,242,720 unique).

## 2. Response Time Analysis
### Incident response time (INCIDENT_RESPONSE_SECONDS_QY, gated by VALID_INCIDENT_RSPNS_TIME_INDC)
- Valid indicator values: Y = 3,052,780; N = 189,939; plus 1 malformed value `Y("382"` (data quality issue).
- Valid records: 3,052,780 (94.14%).
- Stats (valid): min 0, max 32,396, mean 904.00, median 554, std 1,367.67.
- Percentiles: P25 372, P50 554, P75 894, P90 1,678, P95 2,711, P99 6,699.
- Zero values: 28,932 (0.95% of valid).
- Negative values: 0.

### Dispatch response time (DISPATCH_RESPONSE_SECONDS_QY, gated by VALID_DISPATCH_RSPNS_TIME_INDC)
- Valid: Y = 3,179,624; Invalid: N = 63,096.
- Stats (valid): min 0, max 32,390, mean 287.65, median 29, std 1,150.67.
- Percentiles: P25 13, P50 29, P75 83, P90 469, P95 1,444, P99 5,089.
- Zero values: 28,933.

### Interpretation
Incident response time is the total time from incident to on-scene (minutes-scale, median ~9 min), appropriate for the "delayed emergency response" objective. Dispatch response time is much shorter (median 29 s) and measures dispatch processing, not field response. For predicting delayed emergency response, INCIDENT_RESPONSE_SECONDS_QY is the appropriate target source. Dispatch response time may be a predictor (available early) but must be checked for leakage.

## 3. Missing Values
Highest missing: FIRST_TO_HOSP (38.72%), FIRST_HOSP_ARRIVAL (38.98%), FIRST_ON_SCENE (5.83%), INCIDENT_RESPONSE_SECONDS_QY (5.86%), INCIDENT_TRAVEL (5.83%), FIRST_ACTIVATION (2.12%), FIRST_ASSIGNMENT (1.93%), ZIPCODE/PRECINCT/CD (1.02%), COMMUNITYSCHOOLDISTRICT (1.09%). Others <0.02%.

## 4. Data Quality Issues
- 1 malformed validity flag: `Y("382"` in VALID_INCIDENT_RSPNS_TIME_INDC.
- Borough has 14 "UNKNOWN" plus stray values Q1, S2, B4 (1 each) — likely data entry errors.
- HELD_INDICATOR has 3 records with value "82" (should be Y/N).
- INCIDENT_DISPOSITION_CODE includes stray text values (CANCEL, NOTSNT, ZZZZZZ, TELC, QUEENS, RICHMOND / STATEN ISLAND, BRONX, 82A) — likely miscoded.
- TRANSFER_INDICATOR has 3 missing.
- Numbers use thousands separators (commas).
- Zero response times (28,932) — possibly invalid/placeholder.

## 5. Threshold Sensitivity (hypothetical, on 3,052,780 valid records)
| Threshold | Delayed | Not Delayed | Delayed % | Excluded (invalid) |
|-----------|---------|-------------|-----------|--------------------|
| 600 s     | 1,372,213 | 1,680,567 | 44.95% | 189,940 |
| 900 s     | 755,417 | 2,297,363 | 24.75% | 189,940 |
| 1200 s    | 493,435 | 2,559,345 | 16.16% | 189,940 |

No threshold approved yet; sensitivity analysis only.

## 6. Temporal Patterns
- Monthly volume stable ~120k–144k per month.
- Hourly: peak 12:00–17:00 (~174k/hr), trough 04:00–05:00 (~69–72k).
- Day of week: fairly uniform, slightly lower on weekends.

## 7. Geographic
- Boroughs: BROOKLYN 894,760; BRONX 762,485; MANHATTAN 780,887; QUEENS 665,371; STATEN ISLAND 139,200; UNKNOWN 14 + stray 3.

## 8. Visuals
12 charts saved in reports/eda/ (01_*.png ... 12_*.png).

## 9. Environment Status
- pandas unavailable (Windows Application Control blocks compiled DLL). Used stdlib csv + numpy + matplotlib. No packages installed.

## 10. Methodological Questions for Review
1. Should the malformed validity flag `Y("382"` be treated as valid or invalid?
2. Should zero response times be treated as invalid?
3. Which threshold (600/900/1200) to adopt? 600s gives ~45% delayed (moderate imbalance); 900s ~25%; 1200s ~16%.
4. Should dispatch response time be a predictor despite being potentially post-dispatch?
5. How to handle stray borough/disposition values?
6. Chronological split: 2024 train, 2025 test? Or random stratified? Dataset spans 2024-2025 with stable monthly volume.
7. Standby incidents (7,810) and held incidents (630,933) — include or exclude?
8. Records with missing FIRST_ON_SCENE (189,128) overlap with invalid response times — confirm.

STOP — awaiting review before Phase 3.

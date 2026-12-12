# ResQ AI — Phase 1 Dataset Audit

## 1. Project / File Context
- Project directory: `C:\Users\TABARAK\Desktop\ResQ_ML`
- Dataset file: `ems_2024_2025.csv`
- File size: 933,976,877 bytes (~890.71 MB)
- File format: CSV with quoted fields
- Encoding: UTF-8 (verified by reading first bytes)
- Rows: 3,242,720
- Columns: 31
- Python version: 3.15.2
- Note: pandas import fails due to Windows Application Control policy blocking compiled DLL (`pandas._libs.tslibs.conversion`). All inspection done with Python stdlib `csv`/`json`.

## 2. Column Names (31)
1. INCIDENT_ID
2. INCIDENT_DATETIME
3. INITIAL_CALL_TYPE
4. INITIAL_SEVERITY_LEVEL_CODE
5. FINAL_CALL_TYPE
6. FINAL_SEVERITY_LEVEL_CODE
7. FIRST_ASSIGNMENT_DATETIME
8. VALID_DISPATCH_RSPNS_TIME_INDC
9. DISPATCH_RESPONSE_SECONDS_QY
10. FIRST_ACTIVATION_DATETIME
11. FIRST_ON_SCENE_DATETIME
12. VALID_INCIDENT_RSPNS_TIME_INDC
13. INCIDENT_RESPONSE_SECONDS_QY
14. INCIDENT_TRAVEL_TM_SECONDS_QY
15. FIRST_TO_HOSP_DATETIME
16. FIRST_HOSP_ARRIVAL_DATETIME
17. INCIDENT_CLOSE_DATETIME
18. HELD_INDICATOR
19. INCIDENT_DISPOSITION_CODE
20. BOROUGH
21. INCIDENT_DISPATCH_AREA
22. ZIPCODE
23. POLICEPRECINCT
24. CITYCOUNCILDISTRICT
25. COMMUNITYDISTRICT
26. COMMUNITYSCHOOLDISTRICT
27. CONGRESSIONALDISTRICT
28. REOPEN_INDICATOR
29. SPECIAL_EVENT_INDICATOR
30. STANDBY_INDICATOR
31. TRANSFER_INDICATOR

## 3. Sample Records
See JSON audit file for full sample. First record example:
- INCIDENT_ID: 78843139
- INCIDENT_DATETIME: 01/01/2024 12:00:03 AM
- INITIAL_CALL_TYPE: INJURY
- INITIAL_SEVERITY_LEVEL_CODE: 5
- FINAL_CALL_TYPE: INJURY
- FINAL_SEVERITY_LEVEL_CODE: 5
- FIRST_ASSIGNMENT_DATETIME: 01/01/2024 12:00:56 AM
- VALID_DISPATCH_RSPNS_TIME_INDC: Y
- DISPATCH_RESPONSE_SECONDS_QY: 53
- FIRST_ACTIVATION_DATETIME: 01/01/2024 12:01:13 AM
- FIRST_ON_SCENE_DATETIME: 01/01/2024 12:06:36 AM
- VALID_INCIDENT_RSPNS_TIME_INDC: Y
- INCIDENT_RESPONSE_SECONDS_QY: 393
- INCIDENT_TRAVEL_TM_SECONDS_QY: 340
- FIRST_TO_HOSP_DATETIME: (empty)
- FIRST_HOSP_ARRIVAL_DATETIME: (empty)
- INCIDENT_CLOSE_DATETIME: 01/01/2024 12:56:41 AM
- HELD_INDICATOR: N
- INCIDENT_DISPOSITION_CODE: 93
- BOROUGH: QUEENS
- INCIDENT_DISPATCH_AREA: Q5
- ZIPCODE: 11365
- POLICEPRECINCT: 107
- CITYCOUNCILDISTRICT: 23
- COMMUNITYDISTRICT: 408
- COMMUNITYSCHOOLDISTRICT: 26
- CONGRESSIONALDISTRICT: 6
- REOPEN_INDICATOR: N
- SPECIAL_EVENT_INDICATOR: N
- STANDBY_INDICATOR: N
- TRANSFER_INDICATOR: N

## 4. Initial Observations
- INCIDENT_RESPONSE_SECONDS_QY is the likely response-time column (seconds, validated by VALID_INCIDENT_RSPNS_TIME_INDC = Y/N).
- DISPATCH_RESPONSE_SECONDS_QY is dispatch-level response time (also seconds).
- INCIDENT_TRAVEL_TM_SECONDS_QY is travel time component.
- Several columns contain commas as thousands separators (e.g., "1,485") — must be cleaned.
- Missing values appear as empty strings.
- Some records have VALID_*_INDC = 'N' with empty/invalid response times — these must be excluded from target generation.
- Date format: MM/DD/YYYY HH:MM:SS AM/PM.
- STANDBY_INDICATOR sometimes Y, indicating standby incidents.

## 5. Critical Issues
- pandas/numpy (compiled) blocked by Windows Application Control policy. Need alternative: pure-Python processing or fix DLL policy. NumPy itself loads (2.5.5) but pandas fails. scikit-learn imports OK (1.9.1) but depends on pandas indirectly? Need to verify sklearn import without pandas.
- Dataset is large (3.24M rows, ~891 MB). Memory/time budget must be assessed before full processing.

## 6. Next Steps
- Verify sklearn import and check available packages.
- Build a pure-Python or chunked audit for missing values, duplicates, distinct categories.
- Inspect VALID_* indicators and response-time validity.
- Then proceed to EDA.

## 7. Assumptions & Decisions (documented)
- Target column candidate: INCIDENT_RESPONSE_SECONDS_QY (seconds), gated by VALID_INCIDENT_RSPNS_TIME_INDC == 'Y'.
- Threshold 600 seconds initial; configurable.
- No modifications to original file.

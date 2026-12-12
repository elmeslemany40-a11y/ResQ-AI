"""Chronological train/validation/test splitting for ResQ AI.

Split policy (approved):
- 2024 records sorted by INCIDENT_DATETIME:
    earlier half -> Training
    later half   -> Validation
- 2025 records (all eligible) -> Final untouched Test

Records missing INCIDENT_DATETIME are excluded and counted.
No record appears in more than one split.
"""
from __future__ import annotations
import csv
from datetime import datetime
from typing import List, Tuple, Dict, Any


TRAIN_YEAR = 2024
TEST_YEAR = 2025


def _parse_dt(s: str):
    s = (s or "").strip()
    if not s:
        return None
    for fmt in ("%m/%d/%Y %I:%M:%S %p", "%m/%d/%Y %H:%M:%S"):
        try:
            return datetime.strptime(s, fmt)
        except ValueError:
            continue
    return None


def chronological_split(
    csv_path: str,
    threshold: float = 600.0,
    val_fraction: float = 0.5,
) -> Tuple[List[Dict[str, Any]], List[Dict[str, Any]], List[Dict[str, Any]], Dict[str, int]]:
    """Stream CSV, generate target, split chronologically.

    Returns (train_rows, val_rows, test_rows, exclusion_counts).
    exclusion_counts keys: total, missing_timestamp, invalid_response, malformed_validity, other_year, excluded_total.
    """
    rows_2024: List[Dict[str, Any]] = []
    test_rows: List[Dict[str, Any]] = []
    excluded = {"total": 0, "missing_timestamp": 0, "invalid_response": 0,
                "malformed_validity": 0, "other_year": 0}

    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            excluded["total"] += 1
            flag_raw = (row.get("VALID_INCIDENT_RSPNS_TIME_INDC") or "").strip()
            flag = flag_raw.upper()
            raw = (row.get("INCIDENT_RESPONSE_SECONDS_QY") or "").strip().replace(",", "")

            # validity gate
            if flag == "Y":
                pass
            elif flag_raw == 'Y("382"':
                # documented source anomaly; response time present -> treat as valid
                pass
            else:
                excluded["invalid_response"] += 1
                continue

            if raw == "":
                excluded["invalid_response"] += 1
                continue
            try:
                rt = float(raw)
            except ValueError:
                excluded["invalid_response"] += 1
                continue

            dt = _parse_dt(row.get("INCIDENT_DATETIME", ""))
            if dt is None:
                excluded["missing_timestamp"] += 1
                continue

            row = dict(row)
            row["target"] = 1 if rt > threshold else 0
            row["_response_time"] = rt
            row["_incident_dt"] = dt.isoformat()

            if dt.year == TRAIN_YEAR:
                rows_2024.append((dt, row))
            elif dt.year == TEST_YEAR:
                test_rows.append(row)
            else:
                excluded["other_year"] += 1

    # chronological sort of 2024
    rows_2024.sort(key=lambda x: x[0])
    n = len(rows_2024)
    split_idx = int(n * (1 - val_fraction))
    train_rows = [r for _, r in rows_2024[:split_idx]]
    val_rows = [r for _, r in rows_2024[split_idx:]]

    excluded["excluded_total"] = (excluded["invalid_response"]
                                 + excluded["missing_timestamp"]
                                 + excluded["other_year"])
    return train_rows, val_rows, test_rows, excluded


def split_summary(train, val, test) -> dict:
    def counts(rows):
        n = len(rows)
        d = sum(r["target"] for r in rows)
        return {"n": n, "delayed": d, "not_delayed": n - d,
                "delayed_pct": round(d / n * 100, 4) if n else 0.0}
    return {"train": counts(train), "val": counts(val), "test": counts(test)}

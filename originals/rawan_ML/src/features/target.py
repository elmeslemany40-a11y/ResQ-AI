"""Target generation for ResQ AI.

Delayed = 1 if incident response time (seconds) > threshold else 0.
Only records with VALID_INCIDENT_RSPNS_TIME_INDC == 'Y' are eligible.
"""
from __future__ import annotations
import csv
from typing import Iterable


def generate_target_rows(
    csv_path: str,
    threshold: float = 600.0,
    validity_col: str = "VALID_INCIDENT_RSPNS_TIME_INDC",
    response_col: str = "INCIDENT_RESPONSE_SECONDS_QY",
) -> Iterable[dict]:
    """Stream the CSV and yield rows eligible for supervised training.

    Each yielded dict contains the original row plus a 'target' key (0/1).
    Rows with invalid/missing response time are skipped (documented count).
    """
    skipped = 0
    kept = 0
    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            flag = (row.get(validity_col) or "").strip().upper()
            raw = (row.get(response_col) or "").strip().replace(",", "")
            if flag != "Y" or raw == "":
                skipped += 1
                continue
            try:
                rt = float(raw)
            except ValueError:
                skipped += 1
                continue
            row = dict(row)
            row["target"] = 1 if rt > threshold else 0
            row["_response_time"] = rt
            kept += 1
            yield row
    # summary printed to caller via counters not returned; caller can track
    return


def count_eligible(csv_path: str, threshold: float = 600.0) -> dict:
    eligible = 0
    delayed = 0
    skipped = 0
    for row in generate_target_rows(csv_path, threshold):
        eligible += 1
        delayed += row["target"]
    # recompute skipped
    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        total = sum(1 for _ in f) - 1
    skipped = total - eligible
    return {"total": total, "eligible": eligible, "skipped": skipped,
            "delayed": delayed, "not_delayed": eligible - delayed,
            "delayed_pct": round(delayed / eligible * 100, 4) if eligible else 0.0}

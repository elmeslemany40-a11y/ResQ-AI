"""Data loading utilities for ResQ AI.

Streams the CSV into in-memory NumPy arrays using the approved chronological split:
- 2024 records sorted by INCIDENT_DATETIME: earlier half -> train, later half -> val.
- 2025 records -> test (not loaded here; reserved for final evaluation).

Uses stdlib csv (pandas unavailable due to Application Control policy).
"""
from __future__ import annotations
import csv
import numpy as np
from datetime import datetime
from typing import Tuple

TRAIN_YEAR = 2024
NUMERIC_FEATURES = [
    "INITIAL_SEVERITY_LEVEL_CODE",
    "POLICEPRECINCT",
    "CITYCOUNCILDISTRICT",
    "COMMUNITYDISTRICT",
    "COMMUNITYSCHOOLDISTRICT",
    "CONGRESSIONALDISTRICT",
    "DISPATCH_RESPONSE_SECONDS_QY",
]
CATEGORICAL_FEATURES = [
    "INITIAL_CALL_TYPE",
    "BOROUGH",
    "INCIDENT_DISPATCH_AREA",
]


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


def _to_float(v):
    v = (v or "").strip().replace(",", "")
    if v == "":
        return np.nan
    try:
        return float(v)
    except ValueError:
        return np.nan


def load_train_val(csv_path: str, threshold: float = 600.0):
    """Return (Xn_tr, Xc_tr, y_tr, Xn_va, Xc_va, y_va) as numpy arrays."""
    recs = []  # list of (dt, num_list, cat_list, target)
    with open(csv_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            flag = (row.get("VALID_INCIDENT_RSPNS_TIME_INDC") or "").strip()
            if flag not in ("Y", 'Y("382"'):
                continue
            raw = (row.get("INCIDENT_RESPONSE_SECONDS_QY") or "").strip().replace(",", "")
            if raw == "":
                continue
            try:
                rt = float(raw)
            except ValueError:
                continue
            dt = _parse_dt(row.get("INCIDENT_DATETIME", ""))
            if dt is None or dt.year != TRAIN_YEAR:
                continue
            num = [_to_float(row.get(c, "")) for c in NUMERIC_FEATURES]
            cat = [str(row.get(c, "") or "").strip() for c in CATEGORICAL_FEATURES]
            target = 1 if rt > threshold else 0
            recs.append((dt, num, cat, target))

    recs.sort(key=lambda r: r[0])
    n = len(recs)
    split_idx = n // 2
    train = recs[:split_idx]
    val = recs[split_idx:]

    def unpack(part):
        Xn = np.asarray([r[1] for r in part], dtype=np.float64)
        Xc = np.asarray([r[2] for r in part], dtype=object)
        y = np.asarray([r[3] for r in part], dtype=np.int64)
        return Xn, Xc, y

    Xn_tr, Xc_tr, y_tr = unpack(train)
    Xn_va, Xc_va, y_va = unpack(val)
    return Xn_tr, Xc_tr, y_tr, Xn_va, Xc_va, y_va

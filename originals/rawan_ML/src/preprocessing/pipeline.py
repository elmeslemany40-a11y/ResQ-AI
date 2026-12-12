"""Preprocessing pipeline for ResQ AI (Scenario B: after dispatch).

Leakage-safe: fits imputation/encoding/scaling on training data only.
"""
from __future__ import annotations
from typing import List, Tuple
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import Pipeline
from sklearn.impute import SimpleImputer
from sklearn.preprocessing import OneHotEncoder, StandardScaler

# Scenario B feature sets
NUMERIC_FEATURES: List[str] = [
    "INITIAL_SEVERITY_LEVEL_CODE",
    "POLICEPRECINCT",
    "CITYCOUNCILDISTRICT",
    "COMMUNITYDISTRICT",
    "COMMUNITYSCHOOLDISTRICT",
    "CONGRESSIONALDISTRICT",
    "DISPATCH_RESPONSE_SECONDS_QY",
]

CATEGORICAL_FEATURES: List[str] = [
    "INITIAL_CALL_TYPE",
    "BOROUGH",
    "INCIDENT_DISPATCH_AREA",
]

# Columns explicitly excluded (leakage / post-response / identifiers / target)
EXCLUDED_COLUMNS: List[str] = [
    "INCIDENT_ID", "INCIDENT_DATETIME",
    "FINAL_CALL_TYPE", "FINAL_SEVERITY_LEVEL_CODE",
    "FIRST_ASSIGNMENT_DATETIME", "FIRST_ACTIVATION_DATETIME",
    "FIRST_ON_SCENE_DATETIME", "FIRST_TO_HOSP_DATETIME",
    "FIRST_HOSP_ARRIVAL_DATETIME", "INCIDENT_CLOSE_DATETIME",
    "VALID_DISPATCH_RSPNS_TIME_INDC", "VALID_INCIDENT_RSPNS_TIME_INDC",
    "INCIDENT_RESPONSE_SECONDS_QY", "INCIDENT_TRAVEL_TM_SECONDS_QY",
    "HELD_INDICATOR", "INCIDENT_DISPOSITION_CODE", "REOPEN_INDICATOR",
    "STANDBY_INDICATOR", "TRANSFER_INDICATOR", "SPECIAL_EVENT_INDICATOR",
    "ZIPCODE",
]

TARGET = "target"
ID_COL = "INCIDENT_ID"
TIME_COL = "INCIDENT_DATETIME"


def assert_no_leakage(feature_cols: List[str]) -> None:
    forbidden = set(EXCLUDED_COLUMNS) | {TARGET, ID_COL, TIME_COL, "_response_time"}
    bad = [c for c in feature_cols if c in forbidden]
    if bad:
        raise ValueError(f"Leakage/forbidden features detected: {bad}")


def build_preprocessor() -> ColumnTransformer:
    num_pipe = Pipeline([
        ("imputer", SimpleImputer(strategy="median")),
        ("scaler", StandardScaler()),
    ])
    cat_pipe = Pipeline([
        ("imputer", SimpleImputer(strategy="most_frequent")),
        ("encoder", OneHotEncoder(handle_unknown="ignore", sparse_output=False)),
    ])
    return ColumnTransformer(
        transformers=[
            ("num", num_pipe, NUMERIC_FEATURES),
            ("cat", cat_pipe, CATEGORICAL_FEATURES),
        ],
        remainder="drop",
        verbose_feature_names_out=False,
    )


def get_feature_columns() -> List[str]:
    cols = NUMERIC_FEATURES + CATEGORICAL_FEATURES
    assert_no_leakage(cols)
    return cols


def build_full_pipeline(model) -> Pipeline:
    """Wrap preprocessor + model into a single sklearn Pipeline."""
    return Pipeline([
        ("preprocessor", build_preprocessor()),
        ("model", model),
    ])

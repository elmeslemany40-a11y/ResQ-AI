import sys, os
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from src.preprocessing.pipeline import (
    NUMERIC_FEATURES, CATEGORICAL_FEATURES, EXCLUDED_COLUMNS,
    get_feature_columns, assert_no_leakage, build_preprocessor,
)
from src.features.target import count_eligible


def test_no_leakage_features():
    cols = get_feature_columns()
    forbidden = set(EXCLUDED_COLUMNS) | {"target", "INCIDENT_ID", "INCIDENT_DATETIME", "_response_time"}
    assert not (set(cols) & forbidden), f"Leakage: {set(cols) & forbidden}"


def test_leakage_assertion_raises():
    try:
        assert_no_leakage(["INCIDENT_ID"])
        assert False, "Should have raised"
    except ValueError:
        pass


def test_feature_counts():
    cols = get_feature_columns()
    assert len(cols) == len(NUMERIC_FEATURES) + len(CATEGORICAL_FEATURES)
    assert "INCIDENT_RESPONSE_SECONDS_QY" not in cols
    assert "VALID_INCIDENT_RSPNS_TIME_INDC" not in cols


def test_preprocessor_fit_transform_unseen():
    import numpy as np
    import pandas as pd
    # pandas may be unavailable; use a tiny manual test via numpy arrays
    # Build preprocessor and fit on small data, transform with unseen category
    from sklearn.compose import ColumnTransformer
    pp = build_preprocessor()
    X_train = {
        "INITIAL_SEVERITY_LEVEL_CODE": [1, 2, 3],
        "POLICEPRECINCT": [10, 20, 30],
        "CITYCOUNCILDISTRICT": [1, 2, 3],
        "COMMUNITYDISTRICT": [100, 200, 300],
        "COMMUNITYSCHOOLDISTRICT": [1, 2, 3],
        "CONGRESSIONALDISTRICT": [1, 2, 3],
        "DISPATCH_RESPONSE_SECONDS_QY": [10.0, 20.0, 30.0],
        "INITIAL_CALL_TYPE": ["A", "B", "C"],
        "BOROUGH": ["X", "Y", "Z"],
        "INCIDENT_DISPATCH_AREA": ["D1", "D2", "D3"],
    }
    import pandas as pd
    df_train = pd.DataFrame(X_train)
    pp.fit(df_train)
    # unseen category
    X_test = dict(X_train)
    X_test["INITIAL_CALL_TYPE"] = ["NEWCAT", "A", "B"]
    X_test["DISPATCH_RESPONSE_SECONDS_QY"] = [15.0, 25.0, 5.0]
    df_test = pd.DataFrame(X_test)
    out = pp.transform(df_test)
    assert out.shape[0] == 3


def test_target_count_eligible():
    res = count_eligible("ems_2024_2025.csv", 600.0)
    assert res["eligible"] == 3052780
    assert res["skipped"] == 189940
    assert res["delayed"] == 1372213

import unittest
import sys, os
import numpy as np
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from src.preprocessing.pipeline import (
    NUMERIC_FEATURES, CATEGORICAL_FEATURES, EXCLUDED_COLUMNS,
    get_feature_columns, assert_no_leakage, build_preprocessor,
)
from src.features.target import count_eligible, generate_target_rows
from src.data.split import chronological_split, split_summary


class TestResQPipeline(unittest.TestCase):

    def test_feature_count_consistency(self):
        cols = get_feature_columns()
        self.assertEqual(len(NUMERIC_FEATURES), 7)
        self.assertEqual(len(CATEGORICAL_FEATURES), 3)
        self.assertEqual(len(cols), 10)
        self.assertEqual(len(cols), len(NUMERIC_FEATURES) + len(CATEGORICAL_FEATURES))

    def test_no_leakage_features(self):
        cols = get_feature_columns()
        forbidden = set(EXCLUDED_COLUMNS) | {"target", "INCIDENT_ID", "INCIDENT_DATETIME", "_response_time", "_incident_dt"}
        for c in cols:
            self.assertNotIn(c, forbidden)

    def test_leakage_assertion_raises(self):
        with self.assertRaises(ValueError):
            assert_no_leakage(["INCIDENT_ID"])
        with self.assertRaises(ValueError):
            assert_no_leakage(["INCIDENT_RESPONSE_SECONDS_QY"])

    def test_excluded_contains_target_and_validity(self):
        self.assertIn("INCIDENT_RESPONSE_SECONDS_QY", EXCLUDED_COLUMNS)
        self.assertIn("VALID_INCIDENT_RSPNS_TIME_INDC", EXCLUDED_COLUMNS)

    def test_preprocessor_fit_transform_unseen(self):
        pp = build_preprocessor()
        X_train = [
            [1, 10, 1, 100, 1, 1, 10.0, "A", "X", "D1"],
            [2, 20, 2, 200, 2, 2, 20.0, "B", "Y", "D2"],
            [3, 30, 3, 300, 3, 3, 30.0, "C", "Z", "D3"],
        ]
        pp.fit(X_train)
        # unseen categories should not raise
        X_test = [[4, 40, 4, 400, 4, 4, 40.0, "NEWCAT", "NEWBORO", "NEWAREA"]]
        out = pp.transform(X_test)
        self.assertEqual(out.shape[0], 1)

    def test_train_only_fitting(self):
        pp = build_preprocessor()
        X_train = [[1, 10, 1, 100, 1, 1, 10.0, "A", "X", "D1"]]
        pp.fit(X_train)
        # transform on different data should work (imputer/scaler fitted on train)
        X_val = [[2, 20, 2, 200, 2, 2, 20.0, "B", "Y", "D2"]]
        out = pp.transform(X_val)
        self.assertEqual(out.shape[0], 1)

    def test_split_and_target(self):
        res = count_eligible("ems_2024_2025.csv", 600.0)
        self.assertEqual(res["eligible"], 3052780)
        self.assertEqual(res["skipped"], 189940)
        self.assertEqual(res["delayed"], 1372213)

    def test_target_generation_correctness(self):
        # threshold boundary: > 600 delayed
        rows = list(generate_target_rows("ems_2024_2025.csv", 600.0))
        # spot check first eligible row response time 393 -> not delayed
        self.assertEqual(rows[0]["target"], 0)
        # all targets binary
        self.assertTrue(all(r["target"] in (0, 1) for r in rows[:1000]))

    def test_chronological_split_ordering(self):
        train, val, test, excl = chronological_split("ems_2024_2025.csv", 600.0, 0.5)
        # train max dt <= val min dt
        train_dts = [r["_incident_dt"] for r in train]
        val_dts = [r["_incident_dt"] for r in val]
        self.assertTrue(max(train_dts) <= min(val_dts))
        # all test are 2025
        for r in test:
            self.assertTrue(r["_incident_dt"].startswith("2025"))

    def test_split_isolation(self):
        train, val, test, excl = chronological_split("ems_2024_2025.csv", 600.0, 0.5)
        train_ids = {r["INCIDENT_ID"] for r in train}
        val_ids = {r["INCIDENT_ID"] for r in val}
        test_ids = {r["INCIDENT_ID"] for r in test}
        self.assertTrue(train_ids.isdisjoint(val_ids))
        self.assertTrue(train_ids.isdisjoint(test_ids))
        self.assertTrue(val_ids.isdisjoint(test_ids))

    def test_missing_timestamps_reported(self):
        train, val, test, excl = chronological_split("ems_2024_2025.csv", 600.0, 0.5)
        # no missing timestamps in eligible set (dataset has none), but counter exists
        self.assertIn("missing_timestamp", excl)
        self.assertEqual(excl["missing_timestamp"], 0)

    def test_split_summary(self):
        train, val, test, excl = chronological_split("ems_2024_2025.csv", 600.0, 0.5)
        s = split_summary(train, val, test)
        self.assertEqual(s["train"]["n"] + s["val"]["n"] + s["test"]["n"], 3052780)


if __name__ == "__main__":
    unittest.main()

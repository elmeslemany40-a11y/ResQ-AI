"""Unit tests for ResQ AI inference pipeline."""
import os
import sys
import json
import tempfile
import unittest
import numpy as np

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from src.inference.predict import ResQInference, InferenceError
from src.data.loader import NUMERIC_FEATURES, CATEGORICAL_FEATURES

ALL_FEATURES = NUMERIC_FEATURES + CATEGORICAL_FEATURES

def make_record(**overrides):
    rec = {
        "INITIAL_SEVERITY_LEVEL_CODE": 3,
        "POLICEPRECINCT": 10,
        "CITYCOUNCILDISTRICT": 5,
        "COMMUNITYDISTRICT": 101,
        "COMMUNITYSCHOOLDISTRICT": 2,
        "CONGRESSIONALDISTRICT": 8,
        "DISPATCH_RESPONSE_SECONDS_QY": 120.0,
        "INITIAL_CALL_TYPE": "CARD",
        "BOROUGH": "MANHATTAN",
        "INCIDENT_DISPATCH_AREA": "M1",
    }
    rec.update(overrides)
    return rec

class TestInference(unittest.TestCase):
    def test_single_record(self):
        inf = ResQInference()
        rec = make_record()
        res = inf.predict_single(rec)
        self.assertIn("predicted_class", res)
        self.assertIn("delay_probability", res)
        self.assertIn(res["predicted_label"], ("delayed", "not_delayed"))
        self.assertTrue(0.0 <= res["delay_probability"] <= 1.0)

    def test_batch_prediction(self):
        inf = ResQInference()
        recs = [make_record(), make_record(DISPATCH_RESPONSE_SECONDS_QY=600.0)]
        res = inf.predict(recs)
        self.assertEqual(len(res), 2)
        self.assertTrue(all("predicted_class" in r for r in res))

    def test_dict_input_wrapped(self):
        inf = ResQInference()
        rec = make_record()
        res = inf.predict(rec)
        self.assertIsInstance(res, list)
        self.assertEqual(len(res), 1)

    def test_threshold_configurable(self):
        inf = ResQInference(threshold=0.30)
        rec = make_record()
        res = inf.predict_single(rec)
        self.assertEqual(res["threshold"], 0.30)

    def test_threshold_override(self):
        inf = ResQInference(threshold=0.50)
        rec = make_record()
        res = inf.predict_single(rec, threshold=0.80)
        self.assertEqual(res["threshold"], 0.80)

    def test_invalid_threshold(self):
        with self.assertRaises(InferenceError):
            ResQInference(threshold=1.5)

    def test_missing_feature(self):
        inf = ResQInference()
        rec = make_record()
        del rec["BOROUGH"]
        with self.assertRaises(InferenceError):
            inf.predict_single(rec)

    def test_empty_input(self):
        inf = ResQInference()
        with self.assertRaises(InferenceError):
            inf.predict([])

    def test_non_dict_record(self):
        inf = ResQInference()
        with self.assertRaises(InferenceError):
            inf.predict(["not a dict"])

    def test_missing_values_handled(self):
        inf = ResQInference()
        rec = make_record(INITIAL_SEVERITY_LEVEL_CODE=None, BOROUGH="")
        res = inf.predict_single(rec)
        self.assertIn("predicted_class", res)

    def test_numeric_string_parsing(self):
        inf = ResQInference()
        rec = make_record(DISPATCH_RESPONSE_SECONDS_QY="1,200.5")
        res = inf.predict_single(rec)
        self.assertIn("predicted_class", res)

    def test_invalid_numeric(self):
        inf = ResQInference()
        rec = make_record(DISPATCH_RESPONSE_SECONDS_QY="abc")
        with self.assertRaises(InferenceError):
            inf.predict_single(rec)

    def test_consistency_deterministic(self):
        inf = ResQInference()
        rec = make_record(DISPATCH_RESPONSE_SECONDS_QY=300.0)
        r1 = inf.predict_single(rec)
        r2 = inf.predict_single(rec)
        self.assertEqual(r1["delay_probability"], r2["delay_probability"])

    def test_cli(self):
        inf = ResQInference()
        rec = make_record()
        with tempfile.NamedTemporaryFile(mode="w", suffix=".json", delete=False) as f:
            json.dump(rec, f)
            path = f.name
        try:
            import subprocess
            env = os.environ.copy()
            env["PYTHONPATH"] = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
            result = subprocess.run(
                [sys.executable, "src/inference/predict.py", "--input", path, "--threshold", "0.40"],
                capture_output=True, text=True, cwd=os.path.abspath(os.path.join(os.path.dirname(__file__), "..")),
                env=env
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            out = json.loads(result.stdout)
            self.assertIsInstance(out, list)
            self.assertEqual(len(out), 1)
        finally:
            os.remove(path)

if __name__ == "__main__":
    unittest.main()

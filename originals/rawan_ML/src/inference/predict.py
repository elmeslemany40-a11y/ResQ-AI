"""Inference pipeline for ResQ AI.

Loads the saved preprocessor and LightGBM model, accepts raw incident records,
applies identical preprocessing, and returns class predictions + probabilities.
"""
from __future__ import annotations
import os
import json
import numpy as np
import joblib
from typing import Any, Dict, List, Union

from src.data.loader import NUMERIC_FEATURES, CATEGORICAL_FEATURES
from src.models.train import make_xy

MODELS_DIR = "models"
PREPROCESSOR_PATH = os.path.join(MODELS_DIR, "preprocessor.joblib")
MODEL_PATH = os.path.join(MODELS_DIR, "best_lightgbm.joblib")

ALL_FEATURES = NUMERIC_FEATURES + CATEGORICAL_FEATURES

class InferenceError(Exception):
    """Raised when inference input is invalid."""
    pass

class ResQInference:
    def __init__(self, preprocessor_path: str = PREPROCESSOR_PATH,
                 model_path: str = MODEL_PATH, threshold: float = 0.50):
        if not (0.0 <= threshold <= 1.0):
            raise InferenceError("Threshold must be between 0.0 and 1.0.")
        self.threshold = threshold
        if not os.path.exists(preprocessor_path):
            raise InferenceError(f"Preprocessor not found: {preprocessor_path}")
        if not os.path.exists(model_path):
            raise InferenceError(f"Model not found: {model_path}")
        self.preprocessor = joblib.load(preprocessor_path)
        self.model = joblib.load(model_path)

    def _validate_records(self, records: List[Dict[str, Any]]):
        if not isinstance(records, list) or len(records) == 0:
            raise InferenceError("Input must be a non-empty list of records.")
        for i, rec in enumerate(records):
            if not isinstance(rec, dict):
                raise InferenceError(f"Record {i} is not a dict.")
            missing = [f for f in ALL_FEATURES if f not in rec]
            if missing:
                raise InferenceError(f"Record {i} missing features: {missing}")

    def _records_to_arrays(self, records: List[Dict[str, Any]]):
        Xn = []
        Xc = []
        for rec in records:
            num_row = []
            for feat in NUMERIC_FEATURES:
                val = rec[feat]
                # Convert empty/None to nan
                if val is None or (isinstance(val, str) and val.strip() == ""):
                    num_row.append(np.nan)
                else:
                    try:
                        num_row.append(float(str(val).replace(",", "")))
                    except (ValueError, TypeError):
                        raise InferenceError(f"Invalid numeric value for {feat}: {val}")
            cat_row = []
            for feat in CATEGORICAL_FEATURES:
                val = rec[feat]
                if val is None:
                    cat_row.append("")
                else:
                    cat_row.append(str(val).strip())
            Xn.append(num_row)
            Xc.append(cat_row)
        Xn = np.asarray(Xn, dtype=np.float64)
        Xc = np.asarray(Xc, dtype=object)
        return Xn, Xc

    def predict(self, records: Union[Dict[str, Any], List[Dict[str, Any]]],
                threshold: float = None) -> List[Dict[str, Any]]:
        """Predict for one or more records. Returns list of result dicts."""
        if isinstance(records, dict):
            records = [records]
        self._validate_records(records)
        thr = self.threshold if threshold is None else threshold
        if not (0.0 <= thr <= 1.0):
            raise InferenceError("Threshold must be between 0.0 and 1.0.")

        Xn, Xc = self._records_to_arrays(records)
        X = make_xy(Xn, Xc)
        Xt = self.preprocessor.transform(X)
        proba = self.model.predict_proba(Xt)[:, 1]
        pred = (proba >= thr).astype(int)

        results = []
        for i, r in enumerate(records):
            results.append({
                "predicted_class": int(pred[i]),
                "predicted_label": "delayed" if pred[i] == 1 else "not_delayed",
                "delay_probability": float(proba[i]),
                "threshold": float(thr),
            })
        return results

    def predict_single(self, record: Dict[str, Any], threshold: float = None) -> Dict[str, Any]:
        return self.predict(record, threshold=threshold)[0]


def main():
    import argparse
    parser = argparse.ArgumentParser(description="ResQ AI Inference CLI")
    parser.add_argument("--input", required=True, help="Path to JSON file with records (list of dicts or single dict)")
    parser.add_argument("--threshold", type=float, default=0.50, help="Classification threshold (default 0.50)")
    parser.add_argument("--output", default=None, help="Optional output JSON file path")
    args = parser.parse_args()

    with open(args.input, "r", encoding="utf-8") as f:
        data = json.load(f)

    inf = ResQInference(threshold=args.threshold)
    results = inf.predict(data)
    out = json.dumps(results, indent=2)
    if args.output:
        with open(args.output, "w", encoding="utf-8") as f:
            f.write(out)
        print(f"Predictions written to {args.output}")
    else:
        print(out)

if __name__ == "__main__":
    main()

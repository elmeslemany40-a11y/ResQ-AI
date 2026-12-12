# ResQ AI — Inference Pipeline Documentation

## Overview
The inference pipeline provides a standardized interface for obtaining delay predictions from the trained ResQ AI model (LightGBM). It encapsulates the exact preprocessing used during training to ensure consistency.

## Components
- **`src/inference/predict.py`**: Core inference engine and command-line interface.
- **Artifacts**: Uses `models/preprocessor.joblib` and `models/best_lightgbm.joblib`.

## Usage (CLI)
You can run predictions from the command line using a JSON input file:

```bash
# Predict with default 0.5 threshold
python src/inference/predict.py --input data/sample_incident.json

# Predict with custom 0.4 sensitivity threshold
python src/inference/predict.py --input data/sample_incident.json --threshold 0.4 --output results.json
```

## Usage (Python)
```python
from src.inference import ResQInference

inf = ResQInference(threshold=0.40)
record = {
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

result = inf.predict_single(record)
print(result["predicted_label"], result["delay_probability"])
```

## Assumptions & Limitations
- **Input Schema**: Inputs must contain all features required by the pipeline (same as training schema).
- **Categorical Handling**: Unknown categorical values are handled as during training (OneHotEncoder `handle_unknown='ignore'`).
- **Numeric Handling**: Numeric values are median-imputed if missing or invalid.
- **Consistency**: The preprocessor state is locked to the training data distribution (2024 H1). If the feature distribution shifts significantly in the future, the preprocessor and model may require re-calibration.
- **Environment**: Requires `numpy`, `scikit-learn`, `lightgbm`, and `joblib` in the Python environment.

# ResQ AI × YRM — Competition Edition V5
**Yasmin · Rawan · Menna** | Academic research prototype | NYC EMS 2024–2025

## Start here (no installation for dashboard)
Open `ResQ_AI_Competition.html` in Chrome/Edge or `frontend/index.html` from this extracted folder. The first file is self-contained for core dashboard functionality. The Network Control page's external kit links need the full folder (`frontend/index.html`). Skip the cinematic intro or replay it from the footer. No internet or model retraining is needed to view the results or run the exported initial-call LightGBM prediction. Forecasts and MILP historical replay are precomputed; the OR what-if tool is a labeled marginal-gain heuristic, not a browser MILP solver.

## Reproduce the new experiments (Python)
Use Python 3.11–3.13 and a virtual environment. Install `requirements.txt`. Extract `data/raw/ems_2024_2025.csv` from the originally uploaded `ResQ_AI_OR_Yasmin(1).zip`. This is the canonical source (the Rawan archive has minor differences). Do not confuse it with the original response-only parquet. The two raw copies are deliberately not bundled again because each is ~934 MB uncompressed.

```bash
python -m pip install -r requirements.txt
python scripts/01_audit.py PATH_TO_CANONICAL_CSV [OPTIONAL_RAWAN_CSV]
python scripts/02_models.py ml
python scripts/02_models.py
python scripts/03_optimize.py
python scripts/04_export.py
python scripts/05_package.py
python scripts/06_figures.py
```
`04_export.py` needs `audit_comparison.json` (already included; rerun audit with both CSVs if comparing new copies). The ML stage trains on an ID-hash 1/8 sample to reduce compute; demand aggregation uses every eligible record. Forecasting is CPU PyTorch with 45 max epochs, approx 256 batch size, early stopping; the original R implementation is preserved in `originals/menna_R`. R and Packet Tracer were not available for actual execution in the build environment. `notebooks/` provides a simple OR walkthrough, and `docs/` includes methodological notes and actual figures.

## Folder guide
- `frontend/`: branded 10-page dashboard, original cinematic intro, network implementation kit.
- `outputs/`: audit, sample, full shift-level series, forecast predictions, histories, ML metrics, OR comparisons, sensitivity and day-ahead allocations.
- `models/`: fitted sklearn/LightGBM/XGBoost artifacts, PyTorch weights, KNN. The frontend embeds actual LightGBM trees and preprocessing.
- `scripts/`: reproducible implementations of all new computations.
- `originals/`: original notebooks, R project, ML core sources, saved models and reports, selected OR inputs/outputs. Large raw files and OR parquet are not duplicated; original uploads remain unchanged. These copies are historical source material, not the integrated experiment.
- `docs/`: evidence, limitations, preview images and technical notes.

**Not a clinically validated system; not real-time dispatch.** Fleet, capacity and costs are assumed. Network simulation remains pending a real .pkt and connectivity test evidence.

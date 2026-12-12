# ResQ AI × YRM | V8 integrated research prototype

## Run (Windows)
1. Extract the complete ZIP. Open the ResQ_V8 directory in VS Code.
2. Run START_WINDOWS.bat, or use the commands below in PowerShell. A new isolated environment is recommended, not the Anaconda base or R environment.

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m uvicorn backend.main:app --host 127.0.0.1 --port 8000
```
Open http://127.0.0.1:8000 and use Integrated Scenario. Swagger: http://127.0.0.1:8000/docs.
If reusing V6.1's .venv, install h5py there and run from the new folder. The new live integration requires the API; old standalone HTML is archived and does not include V8.

## What really runs
* The initial-call LightGBM classifier computes a new uncalibrated delay score and its exact tree raw-margin contributions. The score is not a clinical triage decision.
* The LSTM and MLP originally trained in R through Keras are shipped as their original .keras files. `backend/r_engine.py` reads their HDF5 weights and applies the same input ordering, train-only per-borough scaling, lag features, sequence and gate equations. No TensorFlow or R installation is required for portable inference; this is not a retraining. Both models are evaluated against 1,650 saved R test outputs each.
* The optional R engine calls `originals/menna_R/bridge_forecast.R`, which uses the original R feature helpers and the original Keras model. On Windows it needs the user's existing R installation and r-resq virtual environment. Set `$env:RESQ_RSCRIPT='C:\Program Files\R\R-4.6.0\bin\Rscript.exe'` if autodetection fails (adapt version/path). R execution is unverified in this Linux environment. Failure is reported instead of switching engines silently.
* Original R risk uses validation-fitted Negative Binomial (Poisson if no extra variance) and reference capacity learned from training. Risk on the UI uses the unsurcharged demand; the user-selected demand surge applies only to the OR demand.
* Single-shift OR receives the five borough forecasts. It compares Equal, Proportional, Greedy, Standard MILP, weighted MILP and Balanced MILP with identical budget, unit capacity and cell bounds. Balanced MILP maximizes minimum proportional coverage first, then minimizes weighted shortage. The daily benchmark retains the original five methods. Historical weights are 1 + training delay rate. The individual ML score is a separate decision-support signal, not an unjustified multiplier of borough demand.
* The earlier V6 daily optimization and strict day-ahead forecasting experiments remain separate. R rolling next-shift forecasts use only earlier observed shifts, not all-day-ahead forecasts. Do not compare rolling and day-ahead results as if identical.
* Forecast dates are constrained to held-out historical dates 2025-09-13 to 2025-12-31 plus the next shift (2026-01-01 Night). This is not a live 2026 forecast. No live feed or deployment at an emergency service.
* Network connectivity/security tests are documented from team screenshots. The app is not running inside Packet Tracer.

## Validation
`python tests/test_v8.py` reproduces parity, scenario, error-handling and diagnostics checks. See `outputs/v8_verification.json` and `outputs/v8_example_scenario.json`. Local browser navigation was blocked by the execution environment; JavaScript syntax was checked, but the complete new UI still needs a real browser acceptance test. Rscript and Windows installation also require user verification. The original R training console was successful; full cleaned incident files are excluded from the app because the inference engine only needs the compact history. For rerunning the full original R pipeline copy your existing raw CSV to `originals/menna_R/data/raw/ems_raw.csv`.

## Team
Yasmin Hossam Eldin Abdelsalam | 8241147
Rawan Mohsen Elsawy | 8241429
Mennatalla Mohamed Saeed | 8241206
Horus University – Egypt | Faculty of Artificial Intelligence | Intelligent Data Science
YRM | Your Response Matters. Intelligence That Makes a Difference.


Network acceptance: see `frontend/network/STATUS.md` and `deliverables/Network_Validation_Report.pdf` (team screenshots; final PKT not independently replayed).

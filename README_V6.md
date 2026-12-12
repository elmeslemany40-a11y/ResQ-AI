# ResQ AI × YRM — V6 Studio Edition
Yasmin · Rawan · Menna. Collaborative project, Horus University.

## Immediate offline demonstration
Open `ResQ_AI_V6.html` in Chrome or Edge. No installation needed. Eleven views, bilingual navigation/primary labels, RTL layout, light and dark palettes, SVG/CSS/JS intro, animated ambulance, Vue 3 benchmark studio, all archived results, and embedded network file and correction guide. Offline classifier: LightGBM only. The offline optimization slider uses a heuristic; exact MILP benchmarks remain saved historical results.

## Full backend
Windows: install Python 3.12, extract all files, double-click START_WINDOWS.bat; first dependency install needs internet. Open http://127.0.0.1:8000; Swagger at /docs. Or in a compatible virtual environment:
```
python -m pip install -r requirements.txt
python -m uvicorn backend.main:app --host 127.0.0.1 --port 8000
```
The server binds to localhost only. No deployment, user authentication, or clinical validation is claimed. API badge will indicate connected mode. All five trained classifiers run on the Python backend; the five fleet methods solve on demand from current slider values. Forecast endpoint serves stored historical day-ahead predictions, not new future forecasts. `/api/models`, `/api/audit`, `/api/network` expose existing research outputs. `/api/predict`, `/api/optimize` accept validated JSON. No database is necessary for this retrospective demonstration; model and result files are versioned assets.

## Architecture and limits
The existing tested analytic views remain plain JavaScript/SVG, while the new Model Comparison workspace uses locally bundled Vue 3.5.13 (MIT). This is a hybrid frontend, not a complete Vue/Vite migration. The Arabic toggle translates navigation, core page headings, many controls, and key comparison captions; original research documents and some technical prose, data identifiers and charts retain English. RTL does not mirror scientific SVGs. The intro intentionally uses a dark cinematic scene even when the dashboard is light. The network page uses the actual submitted Packet Tracer file; the original six-VLAN design under `frontend/network_kit/` is archived and not current. See `frontend/network/FIXES.md`. Static review only; no live Packet Tracer tests. The submitted `.pkt` is preserved unchanged; suggested corrections require Packet Tracer. No synthetic claims about successful network tests.

V5 science remains unchanged: trained models, actual metrics, results, scripts, original team source, and methodological audit. No retraining in V6. Raw CSV is not duplicated; use original OR archive and prior README for reproduction. R/Shiny original source was not executed here. The new Vue comparison workspace uses measured values and separate tasks, and ranks test outcomes without changing validation-based selection. OR coverage is modeled, not actual field coverage.

## Verification
API tested with FastAPI TestClient: all five classifiers, five optimization methods, forecast, audit/health/network routes. On the default 360 shifts / capacity 10 / 0% surge, the solver objectives match stored values. Chromium tested from standalone HTML content (local network navigation blocked by environment); all eleven views, language switch, comparison tabs, and offline LightGBM prediction. Browser-to-server connection has not been exercised in this restricted environment; run locally to verify. See screenshots in docs. The packet tracer file is not itself edited or certified.

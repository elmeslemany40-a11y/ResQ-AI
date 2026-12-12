# ResQ AI × YRM | rehearsal guide

## Live demonstration (historical replay)
1. Start FastAPI from the new project folder. Open http://127.0.0.1:8000.
2. Show the YRM intro and Mission Control, then click Integrated Scenario.
3. Choose 2025-12-31 10:00 (NYC local clock), Bronx, severity 3, an existing initial call type, shift budget 120, capacity 10, surge 0, portable engine.
4. Run the scenario. Explain the individual LightGBM score and raw-margin contributions. Explain that the score does not directly change the historical OR weights.
5. Show the five new LSTM forecasts, reference capacity risk and the six allocation methods. Change the budget or surge and rerun. Compare weighted and balanced minimum coverage, not just aggregate coverage.
6. Open R Intelligence to show original R/Keras results, then run MLP and LSTM for the same historical shift. If the native R bridge has been validated on the presentation laptop, show it as well.
7. Open System Diagnostics and Research Center. Show the actual documents and downloadable artifacts.
8. Open Network Control Center, then open the final PKT separately and demonstrate the portal and ICMP PDU.

## Questions and accurate answers
- Why an integrated product? The API takes an incident, computes the delay score and shift forecasts, evaluates reference capacity risk, then passes the forecast demand to the optimizer. It does not just read presentation metrics.
- Why LightGBM? Highest validation ROC-AUC in the initial-call experiment; held-out AUC 0.7586. It does not have the highest F1 at the fixed threshold.
- Why exclude dispatch time? It is unavailable when an initial call arrives. The original after-dispatch experiment answers a different question.
- Why LSTM? It has the lowest validation MAE among the original R models. Held-out MAE 19.513, WAPE 6.6864%.
- What is the R contribution? Original R data pipeline, EDA, statistics, probability, clustering, KNN and Keras models. The portable backend reads original model weights; native Rscript bridge is available but must be tested locally.
- How did you validate integration? Compare 1,650 test predictions per neural model; max difference below 0.00004 calls. Five API scenarios and three rejected invalid requests, with feasibility checks. Browser and native R on Windows are pending.
- Why MILP? Integer units plus linear shortage and budget constraints. Standard MILP and risk-weighted MILP optimize different objectives. Greedy ties the weighted MILP in the current separable case; it is a useful alternative, not a failure.
- What does 45.79% mean? Weighted shortage reduction versus equal allocation under normal assumed capacity, not real response time, mortality or observed service improvement.
- Is 360 the real fleet? No. It is an assumed daily ambulance-shift budget. Each unit serves an assumed 10 calls; the shift limit is 160.
- Is the system fair? The original weighted objective can concentrate shortages. Balanced MILP maximizes the lowest feasible area coverage, then minimizes weighted shortage. Real service equity still requires staffing, travel data and human review.
- Are the forecasts live? No. This is a historical rolling replay using prior observed shifts. The separate day-ahead Python study uses earlier information appropriate for daily planning.
- Is Packet Tracer hosting the app? No. It models a tested segmented communications infrastructure; FastAPI runs locally outside the simulator. Test evidence was supplied by the team.


Network acceptance: see `frontend/network/STATUS.md` and `deliverables/Network_Validation_Report.pdf` (team screenshots; final PKT not independently replayed).

## Final defense notes
- ML course alignment: Logistic Regression and SGD are verified in supplied labs. KNN, SVM, Random Forest, Linear Regression, GridSearchCV, preprocessing and evaluation are taught in supplied exports. KNN is used in Data Science; SVM and Random Forest are not trained in the final ML benchmark. Dummy, XGBoost and LightGBM are not evidenced in the six supplied exports.
- Why LightGBM? Highest validation ROC-AUC, not highest test metric by hindsight. Explain false positives and false negatives from the confusion matrix.
- Why two forecast winners? Python GRU wins its validation comparison, original R LSTM wins its distinct R/Keras comparison. The latter feeds the integrated scenario. Native R is optional for portable inference.
- Why MILP rather than LP? Whole ambulance-shift units are required. OR-Tools GLOP is taught; the actual solver is SciPy HiGHS MILP. The worked two-group graphical illustration is not the full 15-group model.
- Why balanced? First maximize the least-covered group, then minimize weighted shortage at that coverage floor. Greedy ties weighted MILP in the two saved daily scenarios; don't claim strict superiority.
- Why is the network separate? Packet Tracer simulates communication infrastructure; FastAPI runs the real research application on the host. The portal inside the simulated network is static.

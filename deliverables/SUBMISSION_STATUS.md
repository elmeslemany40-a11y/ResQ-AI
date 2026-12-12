# Final release verification

- Five rebuilt course/competition slide decks, 54 slides total; editable PPTX and matching PDF. Team dashboard screenshots are from the supplied pre-cleanup capture set; no fresh browser capture is claimed.
- Updated course reports, integrated proposal/report, OR proposal and OR technical report; original OR dataset, implementation, formulation, experiments and visualization files retained.
- ML curriculum mapping checked against six supplied Colab PDF exports. A distinct seventh lab was not supplied; no claims about unseen course content.
- Backend verification rerun: 3,300 saved-weight parity comparisons; five valid scenarios; three invalid requests rejected; diagnostics pass.
- 91 HTTP route/asset checks returned 200; JavaScript syntax checks pass. Final PKT byte-identical to team upload. Detailed evidence: Final_Release_Verification.json.
- Chromium navigation to localhost blocked by environment policy, so complete visual and interactive browser acceptance is not independently verified. Native Packet Tracer execution, Windows dependency installation and optional native R are not tested here.

## Local acceptance
1. Run START_WINDOWS.bat and test the integrated scenario, prediction and Research Center links on the presentation laptop.
2. Reopen the saved PKT and repeat portal and ping. Use private submission; the original PKT contains lab credentials and is ignored by Git by default.
3. Retain the original raw CSV for exact full training reproduction; it is not bundled. The two original CSV copies differ (see audit_comparison.json).
4. Confirm instructor acceptance of SciPy HiGHS MILP as alternative to OR-Tools GLOP; confirm the network supervisor name (not supplied). Confirm competition-specific upload and data-sharing rules.

This is a historical academic prototype; it is not real dispatch or clinical validation.

# TeachVision pilot improvements — implementation evidence

24 November 2026, Malaysia time. Local working tree based on `418e187`; existing uncommitted implementation retained. This report records software checks, not teacher usability findings or measured AI accuracy.

## Implemented changes

| Issue | Approved change implemented | Main files/components | Verification evidence | Teacher recheck |
|---|---|---|---|---|
| PF01 | Explicit multi-topic choice, consistent TP actions, no-record versus saved-undetermined display, cross-assessment TP scope label. Existing descriptors, evidence, confirmation and history retained. | `features/mastery/tp_pages.dart`; `AnalysisOverviewPage` | New TP scope/display test; existing TP validation/history/persistence and phone tests pass. | Pending: Teachers 1–2 identify scope and retrieve supporting evidence/history. |
| PF02 | Shared pupil review from Assessments/Analysis; direct manual/import choices; assessment and Analysis next actions; review-to-needs navigation. | `assessment_pages.dart` | Both-route test; original setup, import, boundary, scan-gate, group and partial-follow-up tests pass. | Pending: observe marks → work review → confirmed needs, recording backtracking and help. |
| PF03 | Six-step, skippable/reopenable English/Malay guide with task destinations, guide version and persistent local first-use offer; contextual work-review help. | `tutorial_page.dart`, `teaching_workspace.dart`, `workflow_help.dart`, `TeachingStore` | Guide progression, skip/reopen and persisted offer version tested at phone widths and 1.5× text. | Pending: Teachers 3–4 independently locate features; bilingual subject review. |
| PF04 | Workspace-level single-flight review attempts, real phase messages, metadata timings, checked durable result publication, save-only retry, stale-response guards and explicit uncertain-request retry. Draft summaries are explicitly labelled and optional scans retain teacher-review status. | `review_coordinator.dart`, `assessment_api.dart`, `TeachingStore.persistAiResult`, `backend/assessment_review.py` | Duplicate requests, timeout, failed initial save, failed final save, stale success/failure and evidence changes during final saving tested with mocked responses. Backend timing test checks metadata-only logs and unchanged JSON contract. Eight live synthetic requests completed; see the linked baseline below. | Pending: Teacher 5 explains state/retry; teacher-labelled quality and phone/network evaluation. |
| PF05 | Scope/coverage/action before summary; first three recorded skills plus expandable remainder; source-evidence drill-down; expandable charts, heatmaps and reports; TP scope remains accessible. Teacher-pending labels distinguish confirmation from provider waiting. | `analysis_overview.dart`, `assessment_pages.dart`, `analysis_visuals.dart` | Group/empty/missing-data tests; summary drill-down excludes unreviewed AI needs; retained heatmap and follow-up evidence checks. | Pending: Teacher 5 identifies next action and explains evidence/uncertainty. |

## Checks completed

- `flutter analyze --no-pub`: **passed**, no issues.
- `flutter test --no-pub --reporter expanded`: **83 passed** after the live-smoke-test wording/status fix. Output: `frontend/build/pilot-tests.log`.
- `backend/venv/Scripts/python.exe -m pytest -q` from `backend`: **11 passed**, using mocked provider responses.
- `git diff --check`: **passed** for tracked changes; Git emitted line-ending notices. Most current feature files already existed as untracked files, so this command alone does not validate them; Flutter formatting, analysis and tests cover the edited Dart files.
- Representative rendered phone screenshots inspected: `frontend/build/pilot-preview/analysis-en.png`, `analysis-ms.png`, and `analysis-ms-large-text.png`. Tests additionally cover English at 1.5× text. These are simulated layouts, not physical-device validation.
- Existing PDF tests still emit Helvetica Unicode warnings. No PDF/font change was made in this improvement release.

- `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run`: **passed**. Final follow-up build compiled in 83.4 seconds and includes the draft-summary/status clarification. Output: `frontend/build/web`.
- Final build identifier: local PF01–PF05 release, 24 November 2026, base `418e187` plus the current working tree. `main.dart.js`: 4,365,366 bytes; SHA-256 `37A59DBCA2B349E5C23103ABEEAA8C97B35BE897E59D248E013F837CA0A50C31`. Downloading the served bundle from localhost produced the same hash.

No packages were installed, no migrations were run, and no questionnaire/interview content was edited. After the initial mocked checks, eight live requests using newly rendered synthetic work were completed. No public deployment or cloud synchronization was added. The model, review prompt, curriculum validation and evidence checks remain unchanged.

## Follow-up live and service evidence

[Live synthetic baseline](teachvision-pilot-live-baseline.md): eight HTTP 200 responses; the repeated one-page English case had n=3, median 8.681 s and range 8.262–11.091 s. The four-page and eight-page examples took 18.254 s and 17.661 s respectively. Provider time dominates this small loopback sample; phone/browser/network generalisation is not justified. Correct-only and blurred-only examples returned no error findings, with blurred work flagged unreadable. These are smoke observations, not teacher-validated accuracy.

Web entry point, bootstrap, compiled JavaScript and asset manifest returned HTTP 200. API root and localhost:8080 POST CORS preflight returned HTTP 200. Local web/API services are running on loopback ports 8080/8001. No Windows Firewall or network-sharing configuration was changed.

Automatic approval review denied native Chrome access with “Computer Use was not approved to use Google Chrome”; the browser automation host was also unavailable. No workaround was used. Actual browser interaction remains unverified despite successful HTTP and widget/layout checks.

## Limits and live evaluation still required

Single-flight protection is for the same active workspace, not different browser tabs, devices or server restarts. Closing the workspace loses an in-memory response awaiting save, but saved attachments remain available. A timeout does not establish that the provider stopped. Retrying is explicit and may create a new provider request. No durable background-job system or live latency reduction is claimed.

Use fictional evaluation work only. Before a broader evaluation, freeze provider-call budget, device/browser/network conditions, cases and teacher-labelled reference findings. The small smoke run covered 1/4/8 pupil pages, typed/PDF references, clear/correct/blurred work and English/Malay requests. More distinct pages, ambiguous/insufficient-working cases, real phone/network conditions and teacher reference judgements remain required. Existing question-bank materials and prewritten demo findings are not live AI evaluation results.

Client logs use elapsed stage boundaries, not percentages. `selection_and_image_preparation_ms` includes time spent selecting images; it does not isolate image resizing. Attachment-read/authentication boundaries and response-header/body boundaries are metadata only. Subtract boundaries carefully; client round trip is not isolated upload, network or provider duration. Backend logs distinguish validation/input preparation, provider duration, response validation/failure and total request processing. `Server-Timing` exposes backend total processing duration without changing the findings JSON.

| Case / repetitions | Device, browser, network | Pages / bytes / reference type | Preparation / local reads / token | Client round trip | Backend input / provider / parsing | Final save/display | Errors / retries | Teacher-labelled quality findings |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | | |

Assess visible-evidence support, unsupported findings, uncertainty, skill mapping and unreadable handling separately from successful navigation and response time. Report counts, medians/ranges, and tail percentiles only when sample size supports them. Set a latency target only after this baseline. Any subsequent model/prompt/compression change requires a quality comparison.

For the main study, use the same app build and guide version 1. Offer each teacher the same skippable guide in their supported interface language and the same facilitator introduction. Record delivered language/version and additional help in study notes without changing the approved instruments. School type does not establish translation or curriculum coverage.

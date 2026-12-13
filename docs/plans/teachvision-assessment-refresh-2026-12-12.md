# Assessment and visual refresh — implementation record

Requested 12 December 2026. Starting commit `52cd4e0`. This follow-up extends the earlier PF01–PF05 work; it does not replace or retroactively validate those pilot findings.

## Requested changes

- AR01: choose a whole class or study group when creating an assessment; preserve a snapshot of its pupils.
- AR02: replace the cryptic school/language label. SK here means Sekolah Kebangsaan; EN means English. Curriculum Content Standard (SK) is a separate label and should also be explained.
- AR03: combine question-paper and answer-scheme uploads/photos/text on one materials page. Keep final review and confirmation. Preserve existing drafts and locked assessments.
- AR04: add genuine AI question drafts from a teacher's typed request, with a default of ten questions and objective/subjective/mixed choices. Personalise from current selected pupils' teacher-confirmed needs; no pending AI diagnoses, names, marks-to-TP conversion or automatic assignment.
- AR05: add a consistent logo symbol, purposeful illustrations, icons and compact summaries; reduce long, unstructured text.
- AR06: user clarified that the green circle appears inside the TeachVision page beside upload controls. Remove circular press/focus effects around these controls and keep native file inputs out of the visible page. Actual iPhone verification remains necessary; do not claim its exact cause without reproduction.

## Implementation defaults

Three stages: Audience → Questions & answers → Review. Existing four-stage drafts map paper/answer stages to the combined page and the old review stage to review. Old confirmed assessment data remains locked and unchanged. Class/group membership is snapshotted at selection, and group identity/name is retained separately from parent class.

AI generation is a new feature, separate from Discover's existing question-bank compilation and from marked-work diagnosis. Generated questions and their answer scheme are editable drafts requiring explicit teacher review before applying. Requests use the selected audience's aggregated, teacher-confirmed skill needs and omit pupil identity fields, marks and TP. Free text uses best-effort redaction of known full names and contact patterns; partial or unrecorded names may survive, so teachers must check the prompt and notes before sending. If no confirmed needs exist, say so and generate from the teacher request/curriculum scope without pretending to personalise. The disconnected legacy cloud mistake book is not queried.

Preserve manual mark entry/import, scan thresholds, teacher confirmation, original marks, TP evidence/descriptors/history and unchecked-pupil safeguards. Do not alter the approved questionnaire or interview questions. Use fictional data for verification. Do not claim translation quality, curriculum endorsement, usability or AI accuracy from successful software tests.

## Change and verification log

| Item | Files / change | Build / verification | Teacher/manual recheck |
|---|---|---|---|
| AR01 | `assessment_models.dart`, `assessment_setup.dart`, `teaching_store.dart`: class or study-group audience, saved pupil snapshot and group identity. `assessment_home.dart`, `assessment_pages.dart`, `analysis_overview.dart`: show the saved group. | Model/store/widget tests cover snapshot persistence after later group edits, confirmation and legacy drafts. | Teachers should check their real group naming and selection workflow using fictional pupils first. |
| AR02 | `assessment_setup.dart`, `tp_widgets.dart`: spell out school type and language; explain Content Standard separately. | EN and MS narrow-layout widget tests; static analysis clean. | Teacher review of terminology and Malay wording remains pending. |
| AR03 | `assessment_setup.dart`, `assessment_models.dart`, `teaching_store.dart`: three stages; question and answer photo/file/text cards share stage 2. Legacy drafts map to the new stages. | Setup/workspace tests cover required answers, confirmation, persistence and legacy answer-stage migration. | Physical iPhone camera, file picker, keyboard, cancellation and resume still need testing. |
| AR04 | New `question_generation.dart`, `backend/assessment_generation.py`, registration in `backend/main.py`, setup generation controls. Default 10 questions; objective/subjective/mixed; recorded confirmed needs for the selected audience; explicit teacher review and Apply. | Mocked contract/security/validation tests, review/apply UI test and one live synthetic generation described below. | Teachers must review every question, answer, mark, curriculum fit and difficulty. General AI accuracy and personalised learning benefit are unmeasured. |
| AR05 | New `workflow_visuals.dart`; workspace logo, home hero, stage trail, visual material cards, `app_theme.dart`; tutorial version 2. | EN 390px and MS 320px at 1.3 text scale rendered in widget tests; screenshots inspected for clipping/wrapping. | These are simulated Flutter layouts, not physical device or teacher usability tests. |
| AR06 | `assessment_setup.dart`: remove circular upload splash/overlay while retaining focus border. `web/index.html`: move native picker host offscreen. | Widget assertion verifies NoSplash on upload; combined-materials screenshots inspected. | The exact green-circle cause was not reproduced on the user's iPhone. Confirm it is gone near the upload controls on that device. |

## Build and actual verification results

- Source base: `52cd4e06c7bd4cd428547fdaf56429f6717e2411` plus local, uncommitted changes. No new commit or deployment was made.
- Release command: `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run` exited 0; final verification compile reported 5.9 seconds. The generated `main.dart.js` timestamp is 12 December 2026, 22:58:24 +08:00.
- Build identifier: SHA-256 of `frontend/build/web/main.dart.js` is `2A31B9EF84B507AA93E1195302524D06840743AFCB5BD74E1E0EDC5B865D8109`. A copy fetched from `http://192.168.0.2:8080/main.dart.js` matched exactly.
- Full Flutter suite: **90 passed**, including 7 new assessment-refresh tests. Log: `frontend/build/assessment-refresh-tests.log`.
- `flutter analyze --no-pub`: **No issues found**. Log: `frontend/build/assessment-refresh-analysis.log`.
- Backend virtual-environment command `backend/venv/Scripts/python.exe -m pytest -q` (run from `backend`): **22 passed in 2.18 seconds**. Log: `tmp/assessment-refresh-backend-tests.log`. An initial final-check attempt using system Python failed because that interpreter has no pytest; rerunning with the project's existing virtual environment passed.
- `git diff --check`: exited 0; only Windows line-ending notices.
- Both `http://127.0.0.1:8080/` and `http://192.168.0.2:8080/` returned HTTP 200 from this laptop. Both API listeners on port 8001 expose the generation and existing review routes in OpenAPI. This does not prove iPhone connectivity.
- Screenshot artifacts: `frontend/build/assessment-refresh/{audience,materials,scheme,home}-{en,ms}.png`. They are rendered widget-test screenshots, not browser screenshots.

One real Gemini call used fictional fraction-learning context only: HTTP **200**, **10** questions containing both objective and subjective types, **4.301 seconds** for that request. An independent arithmetic spot-check matched all ten answers and found one numerically correct option per objective question. This small synthetic result is not a general accuracy measure, teacher validation, curriculum endorsement or evidence of learning improvement. The call exposed duplicated option letters, which were then normalised in backend/client code and covered by a regression test; the raw response is preserved.

Evidence: `output/assessment-refresh-2026-12-12/live-question-draft.json`, `live-generation-result.json`, and `arithmetic-spot-check.json`. The local generated evidence and build files are not committed.

## Changed source, tests and documentation

Frontend source paths below are relative to `frontend/lib/`:

- `features/assessment/assessment_models.dart`, `assessment_setup.dart`, `assessment_home.dart`, `assessment_pages.dart`, `analysis_overview.dart`, and new `question_generation.dart`.
- `features/teaching/teaching_store.dart`, `teaching_workspace.dart`, `tutorial_page.dart`, and new `workflow_visuals.dart`.
- `features/mastery/tp_widgets.dart`, `theme/app_theme.dart`, plus `frontend/web/index.html`.
- Backend: `backend/main.py`, new `backend/assessment_generation.py` and `backend/test_assessment_generation.py`.
- Tests: new `frontend/test/assessment_refresh_test.dart`; updated `assessment_setup_test.dart`, `assessment_workspace_test.dart`, `pilot_improvements_test.dart`, `teaching_workspace_test.dart`, `tp_workflow_test.dart` for the intentional three-stage/visual changes.
- Documentation: this record, `README.md`, `frontend/README.md`, `frontend/TEACHING_PREVIEW.md`, `frontend/SAFARI_TESTING.md`.

## Remaining limits and manual checks

- Check physical iPhone Safari upload/photo controls and the reported green artifact, camera permissions, picker cancellation, keyboard scrolling, and refresh/resume. iPhone end-to-end connectivity has not been verified by this work.
- Conduct teacher walkthroughs of class/group selection, combined materials, the tutorial and AI review/apply. Check English/Malay text, accessible text sizes and screen-reader interaction. Automated success does not establish usability.
- Check generated fraction questions, worked answers, distractors, marks and curriculum references with a teacher. Exercise subjective-only, objective-only and Malay drafts with fictional data. One live mixed request is the only new provider evidence.
- The app uses the current workspace's recorded learning needs, not the disconnected legacy cloud misconception book. Pending scan diagnoses are excluded; marks and TP remain separate. No automatic TP or pupil result changes occur on generation/apply.
- Free-text name/contact removal is best effort. Teachers must check the displayed context before sending it to AI.
- Local storage remains device/browser specific. The laptop and local services must stay running for this LAN preview; no cloud hosting, cross-device synchronisation or public deployment was added.
- No real participants, new questionnaire/interview questions, satisfaction scores or learning-effect claims were introduced. Historical PF01–PF05 evidence is unchanged.

This is the durable implementation record for the later improvement report. Preserve these actual results and limitations when writing that report.

Follow-up on 13 December: the [HCI implementation record](teachvision-hci-results-2026-12-13.md) records the subsequent layout changes and newer build. At the user's request, the separate book/vision logo was removed, leaving the TeachVision wordmark; coloured side strips were replaced with internal labelled status dots, headings made smaller, and local-save feedback moved to the bottom centre. The AR05 row above describes the historical 12 December build, not the latest visual state.

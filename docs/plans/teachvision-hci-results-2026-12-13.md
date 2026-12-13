# HCI refresh implementation record — 13 December 2026

Implements the [HCI plan](teachvision-hci-plan-2026-12-13.md), with the user's subsequent changes: the TeachVision wordmark is the only logo; no coloured side strips; use labelled status dots within cards; smaller, consistent headings; local-save status at the bottom centre. This extends the 12 December assessment refresh and does not replace its historical verification record.

## Delivered changes

| Area | Implemented behaviour | Main source files, relative to `frontend/lib/` |
|---|---|---|
| Shared layout | 16px mobile page padding, smaller 22px page headings, 18px section headings, shared spacing/radius tokens, 48px default buttons, less trailing whitespace; theme heading styles retain the font family. | `theme/app_theme.dart`, `features/teaching/teaching_widgets.dart` |
| Branding and navigation | Wordmark only; 48px workspace toolbar; five labelled destinations with Classes containing study groups. Wide layouts use a rail; narrow/large-text navigation reflows rather than clipping labels. The branding wordmark keeps its own fixed design size; content text remains scalable. | `features/teaching/teaching_workspace.dart`, `workflow_visuals.dart`, `class_pages.dart` |
| Save feedback | Bottom-centred dot and text: Saved locally, Saving locally… or Unable to save. This reports automatic local saving, including draft edits, not only closing an assessment. Tapping opens storage details; failures also keep an explicit warning and Retry. No cloud-synchronisation claim. | `features/teaching/teaching_workspace.dart` |
| Status styling | Neutral card edges; removed the global coloured left border and home section stripes. Actual assessment/review/save states use an internal dot plus readable text. Selected navigation/chips also use icons/checks/semantics, not colour alone. | `features/teaching/teaching_widgets.dart`, `features/assessment/assessment_home.dart`, `analysis_overview.dart` |
| Record source | Shared My records / Demo examples view filter. Mixed workspaces default to teacher classes; demo-only workspaces default to labelled examples. Filtering does not delete, migrate or modify records. Analysis selections, assessment tasks and interventions follow the view. New assessments prefer its class audience. Storage details distinguish mixed demo records from a demo-only workspace. | `features/teaching/record_view.dart` (new), `teaching_store.dart`; assessment home, overview, setup and pages |
| Assessment list | New beside title, search, status chips, expandable class/group/sort controls, Clear filters and no-match feedback. Cards show class plus saved group, derived status, marked/absent counts, progress, pending reviews, short due date and chevron. Exact dates and due editing remain in details. Queries/filters/scroll state survive opening details and tab changes. | `features/assessment/assessment_home.dart`, `assessment_progress.dart` (new) |
| Honest completion | Setup confirmation time is not grading completion. Completed requires a nonempty roster, marks or explicit absence for every pupil, and no required/unreviewed AI work waiting. Absence remains separate: a completed assessment may have less than 100% marked. Empty rosters cannot divide by zero. | `features/assessment/assessment_progress.dart` |
| Analysis hierarchy | Equal-width responsive metrics first: average, marks coverage, unique pupils needing review and priority score-band support. A concise review alert/action follows. Required and already-generated optional AI drafts are in the queue; resolved work disappears as the store changes. Optional unscanned work above the threshold is not made mandatory. | `features/assessment/analysis_overview.dart`, `scoped_analysis.dart` |
| Evidence and interpretation | Three recorded needs ranked by distinct pupils, evidence drill-down and more details; retained heatmaps, score charts, trends and TP access. About these results explains missing/absent marks, scope, incomplete review, historical needs and limits. Score context states latest available marks follow assessment creation ordering and different assessment difficulty may differ. No recorded need is not mastery. | `features/assessment/analysis_overview.dart` |
| Interaction/accessibility | Reusable interactive surfaces have a contrasting focus border and keyboard activation. Text/focus colour pairs tested. Class/group choices wrap; Discover language selector expands to avoid large-text overflow. Short guide remains dismissible and accessible from Profile. | Shared widgets, theme, class pages, `features/assessment/year6_discover.dart` |

Existing assessment locking, exact marks, absent/unmarked states, below-40 scan requirements, teacher confirmation, AI question review/apply, TP history and unchecked follow-up safeguards are retained. No backend model/prompt changes, live AI calls, real pupil data or new questionnaire/interview questions were introduced by this HCI change.

## Actual checks and evidence

- Full Flutter suite: **102 passed** (90 existing + 12 new HCI tests), including retained assessment, TP, import, review, follow-up and demo flows. Log: `frontend/build/hci-full-tests.log`.
- Static analysis: **No issues found**, 2.9 seconds in the final analysis run. Log: `frontend/build/hci-analysis.log`.
- Backend regression: **22 passed in 11.92 seconds**, using `backend/venv/Scripts/python.exe -m pytest -q` from `backend`. Log: `tmp/hci-backend-tests.log`. Backend behaviour was unchanged by the HCI work.
- New HCI tests cover completion versus setup time, absence, optional AI drafts, unique pupils versus multiple work items, demo separation, forty-assessment search/status/sort and return state, live queue updates, colour-pair contrast, keyboard focus/Enter activation, and EN/MS navigation at 320px with 200% text plus tablet/desktop widths.
- Existing demo flows pass at 390px EN, 320px MS and 1280px EN. Large-text top-level checks are widget rendering, not browser zoom, VoiceOver or complete screen-reader validation.
- `git diff --check` exited 0, with Windows line-ending notices only.
- Release build: `flutter --no-version-check build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run` exited 0; compile reported **52.9 seconds**. Log: `frontend/build/hci-build.log`.
- Both localhost and Wi-Fi web addresses returned **HTTP 200** from the laptop; both API listeners expose existing review and question-draft routes. The JavaScript downloaded from the Wi-Fi address matched the release artifact hash. This is not verification from an iPhone.

The first checks caught and corrected a new scroll-storage key collision with expandable sections, an invalid progress semantics value, and a pre-existing Discover language selector overflow exposed at 200% text. Tests with obsolete copy/navigation expectations were updated to the intentional new UI while retaining their underlying workflow assertions.

### Matched fictional viewport comparison

Fixture: the same four fictional pupils/assessment from `analysisFixture`, 390×844, default text, guide dismissed. These positions are widget-render coordinates from the initial page, before the measurement probe scrolls.

| Measurement | Before | After | Observed difference |
|---|---:|---:|---:|
| Workspace app bar | 56px | 48px | 8px shorter; save status moved to the footer |
| First assessment top | 554px | 330px | 224px higher, now with grading progress |
| Pupils-with-marks label top | 575px | 272px | 303px higher |

The new first assessment ends at 495px and the review-status card at 559px, above the bottom status/navigation area in this fixture. Automated assertions verify these fit without initial scrolling. The JSON's `scroll_to_*` values come from an `ensureVisible` alignment probe, **not** minimum user scrolling; do not report them as a measured teacher efficiency gain.

Artifacts: `output/hci-2026-12-13/before/` and `after/`, each containing Assessments/Analysis screenshots and `measurements.json`. These are Flutter widget screenshots; they are not browser screenshots. The baseline predates the user's request to remove the extra logo and move save feedback. No new HCI scores or satisfaction results were measured.

## Manual/device checks still required

- Physical iPhone Safari: network access, upload/photo picker and the earlier green artifact, portrait/landscape, keyboard-open scrolling, safe area and browser zoom. Neither the earlier green-artifact fix nor iPhone connectivity is proved by these tests.
- VoiceOver and a desktop screen reader: navigation order, labels, announcements, charts/heatmap alternatives, and status/error interpretation. Test actual browser keyboard focus/obstruction and 200% text/zoom. Selected token tests and a keyboard widget test are not a WCAG conformance audit.
- Teacher walkthroughs with fictional tasks: find/filter assessments, interpret marked versus absent/completed/review states, distinguish demo data, identify support needs, interpret incomplete analytics, and resume a draft. Measure task success, errors, time and scrolling; do not infer usability from test success.
- Teacher review remains required for generated questions, worked answers, curriculum fit and learning-need interpretation. The HCI work supplies no new AI accuracy evidence or proof of learning benefit.
- Existing PDF tests print Helvetica Unicode-support warnings. Check exported mathematical/non-ASCII text manually; PDF font behaviour was not changed here.
- Storage remains local to this browser/device. The demo view choice is session state, not cloud sync. LAN preview still requires the laptop and servers to remain running; no public hosting or cross-device sync was added.

## Build identity

Source starts from `52cd4e06c7bd4cd428547fdaf56429f6717e2411` plus the existing assessment refresh and these local changes. No new commit/push was made.

- `frontend/build/web/main.dart.js` SHA-256: `5D11A25E081A380851D9B3ABBB7CA68AB928CD42045A13BAFF54C76B95F4F8AD`.
- Artifact modified: **13 December 2026, 14:59:53 +08:00**.
- Served Wi-Fi JavaScript hash: identical to the above.
- Running preview: `http://127.0.0.1:8080/` on this laptop; `http://192.168.0.2:8080/` is the current same-Wi-Fi address. API listeners use port 8001. Device reachability remains a manual check.

## Changed files for this HCI follow-up

Source: `frontend/lib/theme/app_theme.dart`; teaching `teaching_workspace.dart`, `teaching_widgets.dart`, `workflow_visuals.dart`, `teaching_store.dart`, `class_pages.dart`, new `record_view.dart`; assessment `assessment_home.dart`, `analysis_overview.dart`, `scoped_analysis.dart`, `assessment_setup.dart`, `assessment_pages.dart`, `year6_discover.dart`, new `assessment_progress.dart` (all feature paths are under `frontend/lib/features/`).

Tests: new `frontend/test/hci_dashboard_test.dart`, `hci_layout_test.dart`; updated `analysis_overview_test.dart`, `assessment_setup_test.dart`, `assessment_refresh_test.dart`, `demo_data_test.dart`, `pilot_improvements_test.dart`, `teaching_workspace_test.dart` for the intentional layout, branding and navigation changes.

Documentation: this record and the HCI plan, a follow-up note in the 12 December assessment record, `README.md`, `frontend/TEACHING_PREVIEW.md`, `frontend/SAFARI_TESTING.md`. Local reproducible editing helpers/logs live under `tmp/`; generated screenshots/builds are not committed. Earlier assessment-refresh changes in the working tree are retained, not attributed to this HCI follow-up.

Subsequent accepted changes on 13 December are recorded in [Unified marking and Firebase](teachvision-unified-marking-2026-12-13.md). That follow-up supersedes this build’s local-only persistence, example-view controls and home teaching/follow-up sections. This record retains the actual historical HCI build/tests.

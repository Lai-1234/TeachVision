# TeachVision readiness report

**Assessment date:** 11 November 2026 (Malaysia time)

**Scope:** Current local TeachVision workspace: Flutter application, FastAPI backend, teaching content, tests and configuration.
**Baseline:** Git commit `418e187` plus the substantial modified and untracked work present during review. This assessment applies to that working tree, not to the initial commit alone.

## Readiness decision

**Conditionally ready for a supervised prototype/FYP demonstration. Not ready for a public production release or routine school deployment.**

The assessment-to-support workflow has substantial implementation and passing automated checks. A release web build also succeeds. A demonstration can reasonably show class and roster setup, assessment drafts, mark entry/import, review queues, analysis, teaching materials, worksheet compilation, groups and follow-up records.

Production readiness is blocked by exposed legacy API authentication/ownership gaps, incomplete production configuration, and the absence of cross-device persistence and a demonstrated recovery process. Actual AI diagnostic quality, live account flows and real-device operation remain unverified in this review. Academic submission approval also depends on the university rubric and supervisor review, which were not available.

## Verification performed

| Check | Result | What the result establishes |
| --- | --- | --- |
| Backend: `backend/venv/Scripts/python.exe -m pytest backend -q` | **10 passed** | JSON/schema helpers and mocked assessment-review endpoint behavior pass. |
| Frontend: `flutter analyze --no-pub` | **Passed; no issues found** | Current Dart code passes configured static analysis. |
| Frontend: `flutter test --no-pub --reporter compact` | **56 passed** | Current default-platform unit and widget suite passes. The browser-only persistence test is separate. |
| Web: `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run` | **Passed** | A release web artifact was generated at `frontend/build/web`. This does not establish hosted runtime behavior. |
| Browser persistence: `flutter test --no-pub --platform chrome test/evidence_browser_test.dart --reporter expanded` | **Inconclusive; stopped after stalling at test loading** | No pass/fail result was obtained. IndexedDB persistence and account scoping still require a completed browser run. |

Frontend coverage includes assessment setup/resume/locking, score-band rules, mark-import validation, interrupted review recovery, scoped analysis, unknown heatmap states, group membership and assignment snapshots, bookmarks, worksheet selection, PDF byte generation, and English/Malay phone/desktop widget layouts.

The test run emitted repeated **Helvetica Unicode-support warnings** during PDF generation. The tests passing does not establish that every mathematical symbol or pupil name renders correctly in exported PDFs. No fresh PDF visual inspection was performed.

Backend tests use mocks; they do not measure live Gemini accuracy, live Firebase authorization, provider availability or actual handwriting recognition.

## Readiness by area

| Area | Status | Assessment |
| --- | --- | --- |
| Assessment and marks workflow | Ready for controlled demonstration | Drafts, confirmation, mark entry/import and review workflows have automated coverage. |
| Analysis and evidence handling | Ready for controlled demonstration | Tests preserve missing/unknown states, normalize score maxima, scope class/group views and distinguish learning needs from follow-up evidence. |
| Groups, teaching plans and follow-up | Ready for controlled demonstration | Tested teacher decisions and assignment snapshots preserve recipients and skill links. |
| Discover and worksheet builder | Ready for prototype review | English/Malay materials and selection from a curriculum-linked question bank are implemented. The current builder compiles existing questions; it is not live AI worksheet generation. |
| AI review | Partially ready | Current endpoint validates schema, page references and curriculum IDs, suppresses findings for unreadable work, and requires authentication outside development. Live quality and recovery under provider failures need evaluation. |
| Persistence | Local prototype only | Structured records use account/guest-scoped local preferences; web evidence uses IndexedDB. Signing in does not migrate guest work or enable cross-device synchronization. |
| Authentication and API security | Release blocker | The current review route has a production token check, but legacy routes remain registered without equivalent enforcement. |
| Production infrastructure | Release blocker | Production backend URL defaults to a placeholder, and separate production Firebase configuration is unfinished. |
| PDF output | Partial | Generation is tested; font warnings and missing visual verification prevent print-quality sign-off. |
| Native Android/iOS and Safari | Unverified in this review | Widget layouts and web compilation do not establish camera access, upload handling, Safari storage behavior, signing or native installation. |
| Classroom effectiveness | Unverified | No fresh teacher study or measured evidence of workload reduction, diagnostic accuracy or learning gains was produced. |

## Findings and required actions

### 1. High: secure or remove legacy backend routes before deployment

`backend/main.py` still registers `/analyze-homework/`, `/extract-scheme/` and `/generate-worksheet/`. Unlike `/review-assessment/`, their handlers do not verify a Firebase ID token. The analysis and worksheet routes accept caller-supplied `owner_uid` values and write using the Firebase Admin SDK. Worksheet generation queries mistakes by `studentId` without an owner filter.

This creates an authentication and cross-teacher data-isolation risk if these routes are reachable. Removing their frontend screens does not disable the server routes. This is a source-code finding; no live exploit or cloud write was attempted.

**Exit condition:** Remove unused routes, or authenticate every route, derive ownership from the verified identity, check referenced records belong to that identity, and scope all queries accordingly. Add tests for unauthenticated access and cross-account attempts. Confirm the actual deployment exposes only the intended routes.

### 2. High: complete and verify production configuration

`frontend/lib/app_environment.dart` defaults production traffic to `https://your-prod-backend.com` unless overridden. `frontend/FIREBASE_ENVIRONMENTS.md` states that the production flag does not yet select a separate Firebase database. Both frontend and backend default to development mode.

**Exit condition:** Configure a real HTTPS backend, explicit production environment flags, approved origins, separate production Firebase resources and managed credentials. Verify the deployed configuration and an authenticated request using a dedicated test account.

### 3. High for operational use: define durable storage and recovery

The active teaching workspace persists records locally, separately for guest and each account. Account scoping is not cloud synchronization or an operating-system access boundary. Browser/address changes, clearing browser data or losing the device can make records unavailable. Evidence files are stored separately from structured records; the evidence repository exposes only write/read operations, with no deletion method.

**Exit condition:** Choose and implement the intended persistence model. Demonstrate backup and restore of both structured records and attachments, define guest-to-account behavior, and implement evidence retention/deletion. Test storage exhaustion, interrupted writes and recovery on supported devices. A supervised demo can continue with synthetic data and an explicit local-storage limitation.

### 4. High before a classroom pilot: validate real AI review

The new endpoint has useful constraints and keeps findings tentative, but schema validity cannot establish educational correctness. Existing endpoint tests substitute model responses.

**Exit condition:** Evaluate a teacher-reviewed set of real marked pages, including unclear writing, corrections, diagrams, multiple pages, correct answers and insufficient working. Record unsupported findings, missed needs, incorrect curriculum mappings, teacher corrections, request latency and failure recovery. Agree acceptance thresholds before judging results.

### 5. Medium: preserve ownership in Firestore updates

Client rules check the existing document owner on updates, but do not require the new `ownerUid` to remain unchanged. An authorized owner could therefore reassign a document to another UID. This does not by itself demonstrate an outsider can read another teacher's records, but the intended ownership invariant is unenforced.

**Exit condition:** Require unchanged ownership on updates unless an explicit transfer feature is intended, validate relevant fields, and exercise rules with the Firebase emulator. Rules do not replace authorization in Admin SDK routes.

### 6. Medium: verify exported documents and content quality

PDF generation uses standard fonts and produced Unicode warnings. English/Malay material availability and structural tests do not certify every answer, translation, diagram or curriculum mapping. Chinese/Tamil teaching packs are not implemented according to the current preview documentation.

**Exit condition:** Visually review representative worksheets, answer keys and reports with mathematical notation and varied pupil names; embed suitable fonts where needed. Obtain subject/language review for the intended classroom content. State supported languages accurately.

### 7. Medium: reconcile documentation and preserve a reproducible baseline

`TEACHVISION_CONTEXT.md` describes an older cloud-centered app and lists PDF export as future work. The 22 October continuity document retains legacy screens, while the current code and 23 October preview describe their removal. These sources cannot all describe the current product. Many current implementation files are untracked, so checking out the initial commit will not reproduce this assessment. Backend dependencies are also unpinned.

**Exit condition:** Update the main project overview and setup instructions to match the active app, identify superseded specifications, record supported features and limits, pin backend dependencies, and preserve all required source/content files in a reviewed version-control baseline. Add repeatable automated checks for that baseline. Do not include credentials.

## Recommended next gates

1. **Before a demonstration:** Use synthetic pupil data; rehearse the assessment-to-follow-up path on the exact device/browser; confirm local records survive closing and reopening; verify representative printed outputs. If showing AI review, test that exact live flow and prepare a clearly identified saved example for provider outages.
2. **Before a supervised teacher pilot:** Close API security and configuration blockers; establish backup/recovery and data handling; validate real AI outputs and materials; test live signup, sign-in, sign-out, reset and account separation.
3. **Before public release:** Prove deployed authorization and isolation, supported-device behavior, persistence/recovery, monitoring, capacity/cost controls and dependency reproducibility. Define measurable pilot acceptance criteria and obtain the relevant review before claiming operational readiness.

## Evidence and limits

Primary evidence: [active app](../frontend/lib/main.dart), [teaching store](../frontend/lib/features/teaching/teaching_store.dart), [assessment API client](../frontend/lib/features/assessment/assessment_api.dart), [backend routes](../backend/main.py), [review endpoint](../backend/assessment_review.py), [Firestore rules](../frontend/firestore.rules), [environment configuration](../frontend/lib/app_environment.dart), [current preview](../frontend/TEACHING_PREVIEW.md), [Firebase environment notes](../frontend/FIREBASE_ENVIRONMENTS.md), [frontend tests](../frontend/test) and [backend review tests](../backend/test_assessment_review.py).

This is a local engineering readiness assessment, not a penetration test, regulatory audit, full accessibility review, curriculum certification or classroom efficacy study. No deployment, live provider request, live account operation or cloud record mutation was performed. Existing source changes were left intact; the web build and tests generated local artifacts.

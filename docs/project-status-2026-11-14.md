# TeachVision project status and GitHub checklist

Reviewed on 14 November 2026, Malaysia time. This review covers the current local working tree and the fetched `origin/main` reference. It does not certify a deployed service or real classroom results.

## Decision

The current project has a substantial implemented prototype, with passing local automated checks. It still needs repository preparation before the current version is reproducible from GitHub, and additional security, configuration, storage and device work before public deployment.

Uploading source to GitHub and deploying a working application are separate steps. Cloud deployment and full cloud synchronization are not prerequisites for publishing an accurately documented prototype repository. Credentials and private pupil information must be excluded from that repository.

## What is already implemented locally

| Area | Implemented behavior | Remaining limit |
| --- | --- | --- |
| Navigation and interface | Assessments, Analysis, Class & Group, Discover and Profile; English/Malay layouts | Physical-device behavior was not verified in this review. |
| Classes and groups | Class/roster management, temporary study groups and assignment recipient snapshots | Active records are stored locally. |
| Assessment setup | Four-stage setup, save/resume drafts, paper/scheme attachments or text, confirmation and locked setup | End-to-end live uploads and native camera handling need device testing. |
| Results | Manual marks, paste/import validation, absent/unmarked handling and percentage score bands | Local passing tests do not validate a school's real data import process. |
| Review workflow | Below-40% review requirement, scan states, teacher confirmation, learning-need records and interrupted-review recovery | Live AI reliability and diagnostic quality remain unverified. |
| AI review integration | Active frontend calls `/review-assessment/`; backend validates response schema, page references and curriculum IDs, suppresses unreadable findings and requires a token outside development | Backend tests substitute model responses. Legacy endpoints remain a separate security problem. |
| Analysis | Assessment/class/group views, score summaries, topic/standard heatmaps, missing states and evidence drill-down | These displays are not evidence of measured learning improvement. |
| Discover | English/Malay materials mapped to 38 Year 6 standards, material/question bookmarks | Subject and language review still needed; Chinese/Tamil materials are not implemented. |
| Worksheets | Compiles questions from the existing question bank; teacher review/edit and assignment workflows | The active builder does not generate new questions using AI. |
| Teaching and follow-up | Teaching plans, taught status, due dates and pupil-specific follow-up observations | No cross-device synchronization or complete backup/restore workflow found in the active app. |
| PDF export | Worksheet, teacher answer sheet, follow-up and report generation | Tests emit Helvetica Unicode warnings; representative PDFs need visual verification. |
| Accounts | Firebase signup, sign-in, sign-out and password-reset code | Live account operations were not exercised; signing in does not migrate guest records or synchronize records. |
| Demo workspace | Fictional classes, pupils, marks, scan examples and follow-up records | Scan examples are prewritten, not live AI results. Demo installation is enabled by default in the workspace. |

Primary implementation references: [active entry point](../frontend/lib/main.dart), [workspace](../frontend/lib/features/teaching/teaching_workspace.dart), [store](../frontend/lib/features/teaching/teaching_store.dart), [assessment API client](../frontend/lib/features/assessment/assessment_api.dart), [AI endpoint](../backend/assessment_review.py), [worksheet builder](../frontend/lib/features/assessment/worksheet_page.dart), and [current workflow description](../frontend/TEACHING_PREVIEW.md).

## What is not yet preserved on GitHub

After `git fetch origin`, local `main` is at `418e187`; `origin/main` is at `ec93c3a`. Local main is one commit behind. The remote-only commit adds a README, MIT license and expanded ignore rules.

Before adding this report, the workspace had **51 tracked paths with changes and 102 untracked files**. The untracked files include essential application code, tests, curriculum data, demo assets and documentation. They also include generated output and temporary files. An untracked file exists only locally until it is deliberately added and committed.

Examples of essential files missing from the committed baseline:

- `backend/assessment_review.py`, `backend/test_assessment_review.py`, `backend/year6_skills.json`.
- `frontend/lib/features/`, `frontend/lib/theme/`, `frontend/lib/widgets/`.
- New frontend tests, demo assets, web bootstrap and supporting documentation/scripts.

The modified entry points import some of these files. Committing only already-tracked changes would omit required dependencies of the new implementation.

`backend/.env` and `backend/firebase-admin-key.json` are ignored and are not tracked. A named-path history check found neither path in the fetched history. This is not a complete historical secret scan. Firebase client configuration is already tracked; distinguish public application configuration from private admin credentials when reviewing files.

## Steps before publishing the current source on GitHub

1. **Preserve the working tree on a feature branch.** Keep the existing local changes and review their intended scope. Avoid overwriting them while bringing in the remote commit.
2. **Review ignore rules and files.** Incorporate the remote ignore improvements; exclude temporary runtime logs, caches and generated preview/build output. Decide which research PDFs and presentation assets belong in the source repository and verify redistribution rights. Do not stage credentials or private pupil data.
3. **Track the complete implementation.** Add all required source, tests, content and assets deliberately. Review the staged diff before committing; avoid a blanket add of the current workspace.
4. **Reconcile the documentation.** Update the root README from the remote and replace the generic frontend README with instructions for the active app. State local storage, the question-bank worksheet builder, implemented PDF export, required environment settings and current limits. Mark historical specifications as superseded where appropriate. Link supporting benchmark evidence before retaining accuracy claims in the remote README.
5. **Make setup and tests reproducible.** Pin backend dependencies and document the tested Python/Flutter versions. Mock credential construction in backend tests so CI needs no Firebase private key. Document secure runtime credential provisioning separately.
6. **Incorporate `origin/main` on the feature branch**, resolve any conflicts and rerun checks on the combined version. A reviewed local commit can preserve the implementation before this integration.
7. **Add GitHub Actions.** No `.github` workflow was found locally or in the fetched remote main. Run backend tests, Flutter analysis/tests and a web build on pushes/PRs. Include a completed browser persistence check where practical.
8. **Verify a fresh checkout**, push the reviewed branch and open a pull request. Confirm a clone can install, run tests and build with documented configuration and no developer private key. A prototype can be published with explicit limitations; public API deployment requires the following gates.

## Work before deployment or school use, in priority order

### 1. Secure the backend and uploaded evidence

`backend/main.py` still registers `/analyze-homework/`, `/extract-scheme/` and `/generate-worksheet/` without the token verification used by the current review endpoint. Some accept a caller-provided `owner_uid`; worksheet mistake queries filter by student ID without an owner filter. Firebase Admin writes bypass client Firestore rules.

Remove unused legacy endpoints or authenticate them, derive ownership from verified identity, validate referenced records and scope all queries. Add unauthenticated and cross-account tests. Also replace the legacy upload helper's `blob.make_public()` behavior before using storage for real pupil pages; storage uploads are currently disabled by default.

### 2. Complete production configuration

The frontend production backend default is `https://your-prod-backend.com`. Production Firebase separation is documented as unfinished, and both layers default to development. The backend initializes its credentials from a fixed local JSON path.

Provide the real HTTPS backend, explicit production flags, correct allowed origins, environment-specific Firebase configuration and secure runtime credentials. Verify an authenticated deployed request. A deployment workflow, operating procedure, monitoring and usage/cost controls also need to be established for routine operation.

### 3. Implement durable records and recovery

The active `TeachingStore` uses scoped local preferences. Evidence uses local files on native platforms and IndexedDB on web. Legacy Firestore service classes do not make the active workspace cloud-synchronized. Signing in changes the local scope and does not transfer guest work.

Choose the intended storage model, implement guest/account behavior, backup and restore both records and evidence, and define retention/deletion. `EvidenceRepository` currently exposes only `put` and `get`. Verify interrupted writes, lost attachments and storage exhaustion.

### 4. Finish native release setup

Android release builds currently use debug signing. `INTERNET` permission appears in debug/profile manifests but is absent from the main manifest. The native iOS `Info.plist` has no camera/photo-library usage descriptions, while the app calls the image picker for camera/gallery operations.

Complete release signing and platform configuration, then test installed release builds, network access, camera/gallery, PDFs and persistence on actual target devices. Native iOS build/signing needs a suitable macOS/Xcode environment. This review did not build Android or iOS.

### 5. Enforce Firestore ownership invariants

Current update rules check the existing owner but do not require the incoming `ownerUid` to remain unchanged. Enforce immutable ownership where intended and test rules with the emulator. This does not secure Admin SDK routes; those need their own authorization.

### 6. Validate real behavior and teaching quality

Complete the separate browser evidence persistence test, Safari/device checks and live account flow checks. Evaluate AI review against teacher-labelled work, including ambiguous/unreadable pages, and record accuracy, unsupported findings, curriculum mapping, latency and failures. Visually check PDFs with mathematical symbols and varied names, and address font coverage. Review material answers/translations before classroom use.

These are unverified areas, not claims that every flow is broken. Do not treat fictional demo results or mocked tests as measured AI/classroom performance.

## Checks rerun in this review

| Check | Result |
| --- | --- |
| `backend/venv/Scripts/python.exe -m pytest backend -q` | **10 passed** in the existing environment. |
| `flutter analyze --no-pub` | **Passed**, no issues found. |
| `flutter test --no-pub --reporter expanded` | **56 passed**; Helvetica Unicode warnings emitted. |
| `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run` | **Passed**, generated `frontend/build/web`. |
| Backend tests copied with required code/data but without private credentials into a temporary directory | **Failed during collection**: `test_main.py` imports `main.py`, which constructs `credentials.Certificate(...)` against the absent `firebase-admin-key.json`. Mocking `initialize_app` alone is insufficient. |
| `git diff --check` | **Passed**; Git emitted line-ending conversion notices. |

The browser-only evidence test was not rerun. The 11 November report recorded an inconclusive browser attempt. No live AI request, cloud write, deployment, push, merge, account operation or application-code change was performed during this review. The new artifact is this status report; tests/builds generated local outputs.

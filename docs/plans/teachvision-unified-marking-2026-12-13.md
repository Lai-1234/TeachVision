# Unified marking, assessment TP and Firebase — implementation record

Requested and clarified on 13 December 2026. Extends the [assessment refresh](teachvision-assessment-refresh-2026-12-12.md) and [HCI refresh](teachvision-hci-results-2026-12-13.md). Earlier records describe their own historical builds.

## Accepted choices

1. AI proposes TP and learning needs; the teacher confirms, edits or rejects them.
2. Keep marks/partial credit alongside the correct-answer count. Do not derive TP from a percentage or count alone.
3. Save one TP judgement for the assessment's combined saved skill group, even when it spans topics. No new Overall mathematics judgement.
4. Use `techvision-c815c`, require teacher sign-in, and keep records/evidence private to the account.
5. Archive fictional examples separately; migrate teacher-created records without relabelling examples as real pupils.
6. Put the class assessment list at the bottom of Classes → class details; open the chosen assessment's Analysis page.

## Implemented behaviour

| ID | Change | Implementation |
|---|---|---|
| UM01 | One pupil-marking form | Assessment details' primary action opens the combined form. Enter teacher observations, marks (including decimals/partial credit), select the correct-answer count, check the question count, answer the brief teacher checks and attach work. Bulk marks/import remains a secondary option. |
| UM02 | Short assessment guidance | AI reads the saved questions/answers and selected curriculum skills, returns a short summary, estimated question count (0 if uncertain) and one or two checks. Guidance is cached on the assessment and reused for pupils. The teacher can correct the count. A service failure preserves input and allows explicit retry. |
| UM03 | Assessment scope reused | No repeated topic picker on marking. New drafts require topic/skills in stage 1. An older assessment with no saved scope has a one-time repair page; populated/confirmed scopes remain locked. Class or study-group audiences and saved pupil snapshots remain supported. |
| UM04 | Conditional work photos | Below 40%, a pupil-work photo is required by both client and server. At/above 40%, photos are optional. Uploaded photos can be inspected from the form and the review card. Absent/unmarked states remain separate and do not become zero. |
| UM05 | AI processing → Analysis | Save judgement durably stores teacher input before starting AI and opening that assessment's Analysis. AI suggestions stay provisional. The teacher checks/changes TP, edits the reason, explicitly selects supported misconception-book entries and confirms. No entries are preselected. Failure, unreadable work or insufficient evidence cannot silently become confirmed TP. |
| UM06 | Combined skill-group TP | A confirmed judgement binds assessment ID, exact saved skills, teacher, date, source notes/photos, rationale, reference version and history. Reference/edition and separate evidence-selection forms were removed from the working marking flow; sources are attached automatically. New overall TP writes are rejected; historical overall records are retained in migration archives. Old topic histories remain readable. |
| UM07 | Active misconception book | Analysis exposes a book of teacher-confirmed needs, with original teacher notes and AI draft retained alongside them. Only selected, confirmed entries join learning-needs analysis. Original marks are not changed by AI or TP confirmation. |
| UM08 | Firebase accounts/data | The working app requires a non-anonymous teacher account. Authenticated API routes derive ownership from verified Firebase ID tokens (including revocation checks), never a supplied owner ID. Workspace snapshots, reference files, pupil photos, notes, generated drafts, TP/history and archive snapshots are stored in Firestore. |
| UM09 | Migration/recovery | On sign-in, this browser's matching account cache and an unclaimed guest workspace are archived before migration. Fictional rows and retired overall judgements are excluded from the working copy; originals remain archived. Available attachments are copied. Missing originals generate a notice. Another account's cache is not imported. Profile → Saved archives offers a read-only recent archive view. |
| UM10 | Honest cloud saving | Footer says Saving to Firebase / Saved to Firebase / Unable to save. A local recovery copy is retained before cloud writes. Hash/revision checks reject stale-device overwrites with HTTP 409; identical retries are idempotent. Reopening reloads cloud updates and preserves conflicting local snapshots in the private archive. This is reload-based synchronisation, not a real-time collaboration system. |
| UM11 | Assessment dashboard | Horizontal title/class/status/progress/due metadata at sufficient width; compact wrapping on phones. My assessments shows Due soon N for incomplete assessments due within the next seven days. What to do next replaces Needs attention. Separate Teaching plans and Due work sections are hidden; existing teaching/follow-up records are preserved for later research. Internal labelled dots remain; no coloured left status strips. |
| UM12 | Class navigation and plain language | Class details lists completed-setup assessments, including saved study-group assignments, linking to the matching assessment Analysis. Analysis supports assessments before marks exist. Review messages are shorter; fuller interpretation cautions remain in details. Removed example-view controls and fictional default teacher profiles from the working UI. |

## Firebase storage design and limits

Firestore was reachable. The configured Cloud Storage bucket did not exist. No bucket, billing upgrade, public hosting or billing configuration was created. The prototype stores compressed workspace snapshots and immutable binary evidence in bounded Firestore chunks (500,000 bytes per chunk). Attachment writes stage content-addressed parts in bounded batches and publish the manifest only when complete. Reads check size and SHA-256. Files with an existing ID cannot be replaced with different contents.

Limits: 8,000,000 UTF-8 bytes per uncompressed workspace snapshot; 10 MiB per file; up to eight pupil images and 25 MiB total reference/pupil files per AI marking request. Firestore chunk storage is a prototype choice; retention, capacity and cost at school scale still need evaluation. It is not a claim of free or unlimited storage. The server-side design follows [Firebase ID-token verification](https://firebase.google.com/docs/auth/admin/verify-id-tokens) and keeps chunks below the [Firestore document/request limits](https://firebase.google.com/docs/firestore/quotas).

Migration is implemented at runtime: the agent did **not** read or migrate the user's actual browser records from the shell. Sign-in on the original browser/origin is needed to execute and verify that migration. Device/browser copies under other origins are not automatically accessible. Missing files that were already absent cannot be recovered from their metadata. Old reference materials may need an original copy or a replacement assessment; pupil-work photos can be attached in the marking form.

## Actual verification

- Full Flutter suite: **112 passed**, log `frontend/build/unified-final-tests.log` (26 seconds reported in the test output). Earlier obsolete UI expectations were rewritten for the accepted workflow while retaining marks, import, TP/history, scan-threshold, group, follow-up and evidence safeguards.
- Final correct-count caption/semantics cleanup: **10 focused marking tests passed**, log `frontend/build/unified-marking-final-check.log`. This shortened a visibly truncated label while preserving its full screen-reader label.
- Backend suite: **35 passed in 2.50 seconds**, log `tmp/unified-backend-tests.log`.
- Static analysis: **No issues found**; final log `frontend/build/unified-analysis.log`.
- `git diff --check`: exited 0; Windows line-ending notices only. Service-account credentials and `.env` remain ignored; no tokens/passwords are recorded in the evidence output.
- Release build passed: `flutter --no-version-check build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run` exited 0; final compile reported **44.8 seconds**. Log: `frontend/build/unified-build.log`.
- Localhost and Wi-Fi web addresses both returned **HTTP 200** from the laptop. Both API listeners expose the new workspace, guidance and combined-marking routes. The JavaScript fetched from the Wi-Fi server matched the release artifact exactly. This does not establish iPhone reachability.

New tests exercise: notes/marks saved before AI; no unconfirmed TP/needs publication; teacher override; empty/missing/readability constraints; below-40 photo enforcement; stale response rejection; provider result retained through save failure and retry without another model call; atomic TP/needs failure; new overall-scope rejection; immutable original inputs/history; scoped class-analysis navigation; archive filtering; cloud revision conflict; idempotent retry; owner-isolated evidence/archive access; binary integrity; and no authentication bypass in development for the new endpoints.

Rendered widget screenshots are in `output/unified-marking-2026-12-13/marking-en.png` (390px/default text) and `marking-ms.png` (320px/200% text), plus updated existing test artifacts. These are not physical browser/device screenshots. Shortening/layout fixes followed inspection of the actual rendered controls.

### Real service checks, fictional data only

Evidence: `output/unified-marking-2026-12-13/live-verification.json`, `live-guidance.json`, `live-marking-draft.json`. An earlier failed attempt is preserved as `live-verification-initial.json`.

- Read-only Firebase configuration check: email sign-in **enabled** (HTTP 200). This does not substitute for a real teacher/browser sign-in walkthrough.
- Two temporary synthetic Firebase accounts: authenticated workspace write/read-back passed; second-account isolation passed; stale revision rejected **409**; unauthenticated access rejected **401**.
- Synthetic image upload/read-back matched byte-for-byte. Other-account evidence and archive reads returned **404**. Private archive creation/listing passed.
- Final live AI guidance: **HTTP 200**, **1.487 s**, two questions identified and two teacher checks returned.
- Final live notes-based marking: **HTTP 200**, **1.655 s**, provisional **TP3** and one potential learning need. No pupil images were supplied in that call, no TP was automatically confirmed, and no real pupil data was used.
- Temporary synthetic accounts and their Firestore data were cleaned up successfully.
- An earlier marking diagnostic received a provider **503 high-demand** error, surfaced as a safe gateway failure; a later explicit verification attempt succeeded. The product does not automatically retry paid generation or fabricate a result during an outage.

These results establish specific software/service behaviours only. They do not establish TP correctness, general AI accuracy, mathematical/curriculum validity, usability, teacher satisfaction or improved pupil learning. The notes-only live call is not evidence of photo/OCR performance.

## Files changed in this follow-up

Backend: new `cloud_workspace.py`, `combined_marking.py`, `tp_descriptors.json`, `test_cloud_workspace.py`, `test_combined_marking.py`; registration in `backend/main.py`. The descriptor export is reproducible with `scripts/export_tp_descriptors.dart` from the existing app paraphrases; no official descriptors were rewritten.

Frontend new files under `frontend/lib/features/`:

- Assessment: `assessment_marking_page.dart`, `combined_marking_api.dart`, `combined_marking_coordinator.dart`, `combined_review_card.dart`, `cloud_evidence.dart`.
- Teaching: `cloud_transport.dart`, `cloud_workspace.dart`, `workspace_archives_page.dart`.

Updated: `frontend/lib/main.dart`; assessment models, home, pages, setup, overview, progress and evidence repository; mastery TP models/pages/widgets; teaching store, workspace, profile, class pages and tutorial. Earlier HCI spacing, wordmark-only branding and dot-based status design are retained.

Tests: new `frontend/test/unified_marking_test.dart`; updated assessment workspace/setup/refresh, TP workflow, pilot tests/helpers, analysis visuals, class/profile, demonstration-fixture, HCI dashboard and workspace tests for intentional navigation/copy changes. Fictional fixtures remain test evidence, not production seed data. Documentation updated separately; no questionnaire/interview instruments changed.

## Remaining checks and practical limits

- Sign in using the original browser/origin and verify real local-record migration, reference/photo availability and the archive. Actual user data migration has not been claimed as completed by the agent.
- Check a real teacher account on two browsers/devices: reopen for cloud updates; resolve an intentional stale-device save and inspect the retained local archive. Offline editing is not a completed feature: cloud failures preserve recovery copies and require reconnection/retry.
- Physical iPhone Safari: connectivity, camera/upload selection, preview, permissions, keyboard, safe area, zoom and the earlier green upload artifact. Those device checks remain pending.
- Teacher review of summary/check wording, combined-topic TP appropriateness, partial-credit/count interpretation, every suggested misconception and any high TP. Test real photo readability with fictional scripts; exercise unreadable and partially visible work. No score/count alone establishes TP6.
- Browser keyboard/screen-reader and accessibility audit. Widget reflow/semantics checks do not prove WCAG conformance or VoiceOver usability. Free-text name/contact redaction remains best effort; images can contain identifiers.
- The app/API preview is still served from the laptop. Firebase data persistence does not host the API or make the LAN app reachable outside that network. Remote deployment needs a reachable HTTPS API; no public deployment was made here.
- Archives are read-only in the app; restoration is not automatic. Existing PDF tests still emit Helvetica Unicode warnings; inspect exported mathematical/non-ASCII text manually.
- Existing lesson/follow-up data is preserved despite hiding its home sections. Further teaching-plan redesign awaits the user's research.

## Build identity

Base commit: `52cd4e06c7bd4cd428547fdaf56429f6717e2411`, plus the existing assessment/HCI work and these local changes. No new commit/push was made.

- `frontend/build/web/main.dart.js` SHA-256: `3ABC091FD76111D6E3C632CEBDD65D93715E5A1F95D35388B96A63E6906DD24A`.
- Artifact modified: **13 December 2026, 18:05:11 +08:00**.
- Served Wi-Fi JavaScript hash: identical.
- Current preview: `http://127.0.0.1:8080/` and `http://192.168.0.2:8080/`; local API port 8001. The laptop/services must remain running for this preview.

### Follow-up: older page still visible

The user supplied screenshots from `http://localhost:8080/` showing the previous overall-TP editor, example-data badge and coloured side strips. Both servers returned the new JavaScript hash above, which no longer contains the retired form labels. This established a mismatch between the served build and the displayed runtime, not successful verification of the user's browser update.

The plain preview server lacked cache-control headers. Replaced it with `scripts/serve_preview.py` on the same hosts/port. It sends non-cacheable entrypoints and versions both bootstrap and main-script URLs using the actual JavaScript hash. Existing browser storage, cookies and Firebase data are preserved. The correction prevents stale entrypoint reuse on a fresh navigation; it does not remotely replace an already-running old page or prove which cache mechanism retained that page.

Fresh same-origin URL: `http://localhost:8080/?build=3abc091fd761`. Verified HTTP 200, `Cache-Control: no-store, max-age=0`, correct versioned bootstrap/main chain and matching main-script bytes. The served bootstrap also passed `node --check`. Backend suite including the new delivery test: **36 passed in 3.26 seconds**, log `tmp/preview-delivery-20261213/checks.log`. Browser automation could not initialise because of its runtime dependency, so the user's reopened page remains a manual check. Restarting VS Code is safe for the saved files; no browser-data clearing is needed.


## Later cloud deployment work ? 13 December 2026

The Firebase storage architecture and build hash above describe the earlier verified release. The subsequent [Cloudflare/Supabase deployment record](teachvision-cloud-deployment-2026-12-13.md) records the prepared new provider, preserved Firebase identities, safe migration, latest local build and 114 Flutter / 55 backend / 5 SQL checks. Public deployment and real migration remain pending account creation; the local preview still uses Firestore until cutover.

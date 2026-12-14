# Account examples and storage footer — 14 December 2026

The owner requested fictional records in their current teacher account only,
without visible “demo” labels, and removal of the normal “Saved online” footer.

## Implemented

- Removed the persistent save-status button and its details sheet. Navigation
  retains its responsive layout and safe-area handling. Save failures still
  show a live-region alert and Retry action.
- Installed two classes (6 Cemerlang and 6 Bestari), 16 invented pupil names,
  two study groups and four assessments in the existing owner's Supabase
  workspace. Includes 14 marked results, partial credit, an incomplete class
  assessment, a completed assessment, an unmarked group assessment and a draft.
- Questions and answer schemes are typed text. No photo evidence, live AI
  output, accepted misconceptions or confirmed TP decisions were invented.
  A below-40% result remains awaiting evidence/review.
- The fixture uses stable internal `example-account-v1-` IDs and an internal
  fictional provenance marker. Displayed titles contain no demo labels.
  No startup seeding, new-account seeding or public access was enabled.
- Preserved the original one class and two assessments, profile, settings and
  all other fields. Archived the exact original snapshot before a revision-
  checked save. Read-back with added records removed matched the original
  structure exactly. Account now has three classes, two groups, six assessments.
- The opt-in script defaults to dry-run, requires one explicit owner UID,
  refuses an absent workspace, preserves existing IDs and rejects concurrent
  edits. Repeating the dry-run after installation reports zero additions.

## Changed files

`frontend/lib/features/teaching/teaching_workspace.dart`, the HCI dashboard and
layout tests, `frontend/test/teacher_examples_test.dart`,
`fixtures/teacher_examples_v1.json`, `scripts/seed_teacher_examples.py`,
`backend/test_teacher_examples.py`, and these deployment reports.

## Verification

| Check | Actual result |
| --- | --- |
| Full Flutter suite | 115 passed, 55 seconds. Includes actual fixture parsing/round-trip, visible labels, navigation and retained error/Retry alert. |
| Flutter analysis | No issues found, 2.9 seconds. |
| Full Python suite | 63 passed, 8.27 seconds. Includes four fixture/merge/archive/revision tests. |
| Account read-back | Original fields and records unchanged after removing additions; original archive readable; no demo labels in record titles. |
| Repeat installation dry-run | Zero additions; does not replace teacher edits or restore deleted children of installed classes. |
| Release assets | Flutter reported a successful build, compile 126.8 seconds. Emitted a deprecated `--pwa-strategy` warning. |
| Asset credential scan | 69 files scanned, no configured private credential or private-key pattern found. |
| Wrangler | Dry-run and actual deployment succeeded; five changed static assets uploaded. |
| Hosted verification | HTTPS 200; served JS SHA-256 equals built asset; normal online-save text absent; API uses Supabase; CORS 200 for the exact frontend origin; version response no-store. |
| Source hygiene | `git diff --check` passed. Private config, exports and generated builds excluded from source. |

Live app: <https://teachvision.teachvision-deployment.workers.dev>.
API: <https://teachvision-api.onrender.com>.
Cloudflare version: `ffa69824-baf1-489d-ba7a-96a48e6b82f1`.
Release JavaScript SHA-256:
`d6888a332be39deab5506d318d95e2a60efbc9255b5b1a77c2c658cb0b21c81c`.

Local verification logs are under ignored `tmp/`: `flutter-examples-20261214-final.log`,
`flutter-analyze-examples-20261214.log`, `backend-examples-20261214.log`,
`account-examples-readback-20261214.json`, `cloud-build-examples-20261214.log`,
and `cloudflare-examples-live-20261214.json`. Account identifiers and original
pupil records are deliberately omitted from this report and the repository.

Automated results establish the behaviours checked, not usability or AI accuracy.
No AI calls were made for this update.

Manual checks remain: reopen the signed-in app on iPhone, confirm account data
and navigation, camera/upload, large text, network-loss recovery, another-device
reload and concurrent editing. Teacher evaluation of AI suggestions and topic/
skill-group TP remains necessary. The installed records are fictional, even
though the working screens omit the demo label as requested.

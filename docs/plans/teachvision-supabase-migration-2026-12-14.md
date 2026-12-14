# TeachVision Supabase migration — 14 December 2026

## Observed outcome

Supabase project `qgorxmydggockvojwhwr` is connected through the authenticated MCP
server. Its API URL is `https://qgorxmydggockvojwhwr.supabase.co`. Three schema
migrations were applied successfully. The current workspace schema and private
file bucket are ready. All **123 existing Firestore documents** were copied into
a restricted, versioned historical archive and their exported-content hashes
verified. No Firestore data was deleted or overwritten.

**The running local app now uses Supabase.** The owner saved the server secret
in ignored `backend/.env`. The secret was accepted by the real Data/Storage APIs;
20 synthetic authenticated API checks passed before setting
`WORKSPACE_PROVIDER=supabase` and starting the regular app. Existing Firebase
teacher sign-in is retained. Cloudflare/Render public hosting subsequently went
live at [TeachVision](https://teachvision.teachvision-deployment.workers.dev),
using `https://teachvision-api.onrender.com`. The same 20 synthetic checks passed
against the hosted API. The hosted app does not depend on this laptop being on.
See the [account examples update](teachvision-account-examples-2026-12-14.md).

## Applied migrations

| Supabase version (UTC) | Local file | Result |
| --- | --- | --- |
| `20261213162225` | `supabase/migrations/20261213162225_teacher_workspace.sql` | Workspace snapshots, archives, immutable evidence manifests, atomic revision checks, private 10 MiB evidence bucket. |
| `20261213162554` | `supabase/migrations/20261213162554_legacy_firestore_archive.sql` | Restricted immutable historical Firestore archive; original payload, source identity/hash, reported owner and unverified-ownership flag. |
| `20261213163020` | `supabase/migrations/20261213163020_legacy_archive_collections.sql` | Includes all collection paths, including nested records, within the historical archive. |

The applied versions use UTC and therefore start with 13 December; the work was
performed on **14 December in Malaysia**. Local filenames match the actual
remote migration history. The earlier prepared filename
`202612130001_teacher_workspace.sql` was renamed to the applied version.

## Existing data copied

| Source collection | Documents |
| --- | ---: |
| `classes` | 1 |
| `students` | 4 |
| `question_results` | 12 |
| `diagnostic_results` | 7 |
| `mistake_book` | 90 |
| `worksheets` | 9 |
| **Total** | **123** |

The scan included nested collections and missing parent documents. There were
no saved `teacher_workspaces` snapshots, workspace archives or evidence files in
the current authenticated Firestore workspace path. Legacy scan records had no
nonempty photo URLs. No missing photos were fabricated or claimed as migrated.

All 123 documents are in `public.legacy_firestore_records`. This is a restricted
historical archive, not a new set of teacher-confirmed learning needs. Ten
misconception entries have no owner; they remain unassigned. Other owner IDs are
preserved as originally reported, with `ownership_verified=false`. Old prototype
requests accepted caller-provided owner IDs, so historical ownership must be
verified before exposing or restoring these records through a teacher account.
Unreviewed legacy AI entries are not automatically published into Analysis.

The exporter preserves timestamps (including Firestore nanoseconds), binary
values, references and geopoints with explicit JSON type tags. Unknown value
types stop the export. Every raw export has a SHA-256 checked by a database
constraint; archive keys include source project, collection path, document ID
and payload hash, so changed source versions can be retained without replacing
older versions.

Complete source and destination manifest SHA-256:

`35cdb5272ffa403f910d4b78374c7fbc38d8dbfb2ea7fe18f72fefcaa77be363`

The target reported `all_hashes_valid=true`. An idempotent retry inserted **0**
duplicate rows. The earlier three-collection pass copied 106 documents; the full
inventory then added the remaining 17. The final total is 123, not 106.

## Actual verification

- **Remote schema:** four application tables have RLS enabled. Neither `anon`
  nor `authenticated` has direct read access. Only the trusted backend service
  role accesses workspace tables after the backend verifies Firebase identity.
- **Remote SQL smoke test:** synthetic workspace save/read hashing, idempotent
  retry, stale-revision rejection, archive retry, immutable evidence manifest,
  denied anonymous RPC/table access and denied direct signed-in access all
  passed. Test writes were rolled back; no synthetic workspace records remain.
- **Private bucket:** `teacher-evidence`, `public=false`, max file size
  `10485760` bytes. No permissive Storage policies were created. Actual binary
  upload/download subsequently passed the live API checks below.
- **Historical archive:** direct client reads denied; backend service can read
  and append, but cannot update or delete archive rows. All 123 payload hashes
  and the complete source/destination manifest match.
- **Project checks:** security/performance/health completed, with **0 warning or
  critical findings**. Four informational
  [RLS enabled without policies](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy)
  notices are expected for this server-mediated access model: clients have no
  grants and no allow policy; the backend is the only data-access boundary.
- **Python suite before runtime cutover:** **58 passed**, 3.53 seconds; includes historical export type
  preservation, unassigned ownership and recursive missing-parent traversal.
- **Disposable PostgreSQL suite:** **6 passed**, 1.83 seconds; executes all three
  migrations, verifies direct-client denial, CAS/idempotency, owner-bound file
  manifests, immutable archives, payload hashes and nested collection paths.
- No Flutter code changed in this phase, so its previous **114 passing tests**
  and local build `F6D6EFBB8B563B5AB1225D17584F9CE8998DD5ABE70A3A7649C1A26D3D43DD08`
  remain historical checks; they were not rerun or claimed as new live tests.
- No paid AI calls, actual pupil AI evaluation or physical iPhone testing took
  place. Database tests do not prove usability or AI accuracy.

## Runtime connection and cutover verification

After the server secret was saved, a temporary production-mode API on
`127.0.0.1:8002` passed **20 live checks** against the real Supabase project and
real Firebase token verification, using two randomly named synthetic accounts:

- Required sign-in; exact workspace save/read; no-store responses.
- Account isolation; owner-spoofing rejected by token-derived ownership.
- Idempotent save retry; stale revision rejected; correct revision update.
- Archive save/read and cross-account archive denial.
- Private photo upload/download with exact original bytes; cross-account denial.
- Existing photo replacement rejected; public Storage URL download denied.
- Retry recovered an existing immutable object after its synthetic manifest was
  removed, without overwriting bytes.
- Retired Firestore-writing routes disabled in production mode.

Both synthetic Firebase accounts, their workspace/archive/evidence rows and the
temporary Storage object were deleted through narrowly scoped cleanup. A
database query confirmed zero temporary workspaces/archives/manifests/objects
and all **123 historical records preserved**. No AI requests were made. The
first synthetic workspace save took **3.759 seconds**. Results are in ignored
`tmp/supabase-migration-20261214/live-api-checks.json`.

The regular API then started on `0.0.0.0:8001` with Supabase configured, and the
web preview on `0.0.0.0:8080`. Local checks on both `127.0.0.1` and the current
Wi-Fi address `172.20.10.5` observed health 200 / provider supabase, unsigned
workspace access 401, retired write route 410, web/version 200, matching frontend
bundle bytes and no-store headers. Private-network CORS passed. The server
secret is absent from the served frontend bundle. The temporary port-8002 API
was stopped after verification.

A cutover safeguard now disables the retired Firestore-writing routes whenever
Supabase is selected, including the development preview, to prevent writes
splitting between databases. The final backend suite passed **59 tests in
3.60s** after all code/test changes; the strengthened deployment-only tests also
passed **5 in 0.80s**. See
`tmp/supabase-migration-20261214/cutover-backend-tests.log` and
`cutover-local-checks.json`. Frontend code/build did not change in this phase.

Current links:

- Laptop: <http://localhost:8080/?build=f6d6efbb8b56>
- Same-network phone: <http://172.20.10.5:8080/?build=f6d6efbb8b56>

The network IP changed from `192.168.0.2`; physical iPhone access is not claimed
as tested. Public hosting is still pending.

Local logs/manifests are under ignored `tmp/supabase-migration-20261214/`.
Raw exports there contain private source data and must not be committed or
copied into frontend deployment assets. Only aggregate counts and hashes are
recorded here. Base Git HEAD remains
`52cd4e06c7bd4cd428547fdaf56429f6717e2411`; source changes are saved locally,
uncommitted and unpushed.

## Changes in this phase

- Added `backend/legacy_archive.py` and `backend/test_legacy_archive.py` for
  checksum-verified archival export, special Firestore values and recursive
  collection traversal.
- Applied/recorded the three migrations above and aligned their filenames with
  Supabase history.
- Extended `scripts/test_supabase_schema.mjs` to test legacy privacy,
  immutability, checksum constraints and nested paths.
- Updated the ignored `backend/.env` with the confirmed project URL, private
  bucket, owner-supplied secret and verified Supabase provider selection.
- Added `backend/verify_supabase.py` for repeatable synthetic live API checks
  with scoped cleanup. Hardened `backend/deployment.py` and its regression tests
  so a local Supabase cutover also blocks retired Firestore write routes.
- Updated setup/report documents. Installed Supabase's official `supabase` and
  `supabase-postgres-best-practices` skills under the user's Codex skills folder;
  these are available for subsequent turns. Existing user skills were preserved.

## Required next step and remaining tests

1. **Completed:** server secret saved privately, accepted, and kept out of
   frontend assets. A publishable key cannot replace this server-only secret.
2. **Completed:** synthetic live account, snapshot, archive, file, privacy and
   conflict checks passed; the local app switched to Supabase afterward.
3. Open the existing localhost app in the original browser and sign in so any
   browser-only teaching records and attachments can be imported before moving
   to a new website origin. Preserve browser storage until verified.
4. Verify ownership and teacher intent before recovering historical records
   into working data, especially the ten unassigned entries. Historical
   examples and unconfirmed AI findings remain outside active Analysis.
5. Configure and deploy the hosted API and Cloudflare website, then test Safari
   camera/upload, layout, sign-in, network loss, cold starts and teacher review
   on a real iPhone. The laptop can be switched off only after both services are
   actually hosted and the public app points to the hosted API.

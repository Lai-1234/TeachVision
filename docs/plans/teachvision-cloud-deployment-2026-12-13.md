# TeachVision cloud deployment — 13 December 2026

## Current outcome

Cloudflare static hosting, Supabase PostgreSQL/private file storage, and a Render
FastAPI deployment are implemented and **public hosting is live as of 14 December**:
[TeachVision](https://teachvision.teachvision-deployment.workers.dev), using
`https://teachvision-api.onrender.com`. The laptop is no longer needed for the
hosted app. Render Free can sleep between uses. HTTPS, production build identity,
backend CORS and the Firebase authorised domain were verified. Physical iPhone
and teacher usability testing remain outstanding.
Supabase MCP is now connected for project `qgorxmydggockvojwhwr`. On 14 December,
the schema/private bucket were applied and all 123 existing Firestore documents
were copied and checksum-verified into a restricted historical archive. See the
[actual migration report](teachvision-supabase-migration-2026-12-14.md).
The backend Supabase secret is now saved privately and verified. The local app
uses Supabase after 20 successful live synthetic API checks. Those checks also
passed against the hosted Render API. No billing plan was enabled. The sections
below preserve the initial 13 December preparation results; see the
[account examples update](teachvision-account-examples-2026-12-14.md) for the latest release.

Firebase **Authentication stays in place** to preserve existing teacher UIDs and
passwords. The Firebase Storage billing screen concerns file storage; moving
records and photos to Supabase does not require changing teacher identities.
This phase does not migrate accounts/passwords to Supabase Auth.

## Deployment structure

```text
iPhone / computer → HTTPS Cloudflare website
                       ↓ Firebase teacher sign-in token
                   HTTPS Render FastAPI
                       ├─ verifies teacher identity and derives owner UID
                       ├─ Supabase PostgreSQL workspace + private archives
                       ├─ Supabase private teacher-evidence bucket
                       └─ Gemini suggestions → teacher confirmation
```

The laptop can be off only after **both** website and API are deployed and the
cloud build points to the hosted API. Cloudflare Tunnel to a laptop would still
depend on that laptop. Publishing a static frontend alone does not host Python.

## Implemented changes

| Area | Files | Result |
| --- | --- | --- |
| Supabase adapter | `backend/supabase_workspace.py` | Existing authenticated API, owner-derived filters, exact snapshot hashes, safe errors, server-only secret, private immutable objects and manifests. |
| Database and bucket | `supabase/migrations/20261213162225_teacher_workspace.sql` | Atomic compare-and-save RPC, idempotent archives, owner/hash-bound immutable file manifest, 10 MiB limit, private bucket, RLS enabled, direct anon/authenticated access revoked. |
| Production server | `backend/deployment.py`, `backend/main.py` | Explicit provider, no silent production Firestore fallback, secret-based Firebase credentials, teacher-only routes, retired Firestore-write APIs return 410, public liveness `/healthz`, no workspace caching. |
| Existing data | `backend/migrate_workspace.py`, frontend `cloud_workspace.dart` | Default dry run; verified copies of archives/files before current workspace publication; no source deletion or destination overwrite. Browser recovery is reconsidered once per provider. |
| Hosting | `backend/Dockerfile`, `.dockerignore`, `render.yaml`, `wrangler.jsonc` | Non-root Python image without credentials; explicit free Render service; Cloudflare static SPA deployment. |
| Cloud build | `scripts/build_cloud.py`, frontend `app_environment.dart` | Explicit HTTPS API origin, no private/local address in cloud command, separate output from local preview, versioned entrypoints and cache headers. |
| UI wording | `main.dart`, teaching workspace/store/transport | Provider-neutral Saved online / Saving online, truthful sign-in description, local recovery copy retained. |
| Tooling/checks | `package.json`, lockfile, new Python/Dart/SQL tests | Pinned Cloudflare and PostgreSQL test tools; pinned tested Python direct dependencies. |

The same unified marking flow remains: saved combined topic/skills, partial
marks and correct counts, below-40% photo requirement, provisional AI suggestions,
teacher-confirmed TP and needs. Cloud storage tests do not establish usability,
curriculum validity or AI accuracy.

## Account setup and deployment order

### 1. Create Supabase Free project

1. Create an account at <https://supabase.com/dashboard> and a dedicated Free
   project named TeachVision. Choose an appropriate nearby region, for example
   Singapore if available. Keep its database password in your password manager.
2. **Completed on 14 December:** the Codex Supabase MCP connection is
   authenticated and the migrations are applied. Do not rerun the original
   creation SQL against these existing tables. See the migration report above.
3. Copy the project URL and a **server secret key** (`sb_secret_…`) from project
   settings into the ignored `backend/.env`. Never paste the secret in chat,
   commit it, or put it in Flutter/Cloudflare static files.

```dotenv
SUPABASE_URL=https://YOUR-PROJECT.supabase.co
SUPABASE_SECRET_KEY=YOUR-SERVER-SECRET
SUPABASE_EVIDENCE_BUCKET=teacher-evidence
```

Do not switch `WORKSPACE_PROVIDER` yet if existing Firestore data needs copying.
The adapter also supports a legacy `service_role` JWT, but new secret keys are
preferred. The SQL deliberately grants no direct access to browser clients;
only the API holds this secret and verifies Firebase identity first.

### 2. Preserve existing teacher work

On the laptop that has the Firebase admin configuration, run for each existing
teacher UID (Firebase Console → Authentication → Users):

```powershell
backend\venv\Scripts\python.exe backend\migrate_workspace.py --uid TEACHER_UID
backend\venv\Scripts\python.exe backend\migrate_workspace.py --uid TEACHER_UID --apply
```

The first command is read-only. The second copies and verifies all available
workspace archives and evidence, then copies the current snapshot if the
destination is empty or already identical. A different destination is preserved
and the source snapshot is archived for reconciliation. Reruns are safe. No
Firestore documents are deleted. Stop edits during final cutover; a changed
source revision stops migration instead of publishing a stale snapshot.

Browser-only work belongs to that browser origin. Visit the existing localhost
app, sign in and let it save **before** moving to a new Cloudflare origin. A new
website cannot read another origin's local storage or IndexedDB. Keep the old
browser data until records and attachments have been verified online. A local
recovery snapshot is reconsidered once on a new provider; missing older files
are reported rather than invented.

### 3. Create the hosted Python backend

The Git remote is `https://github.com/Lai-1234/TeachVision.git`. Render must use
the updated `main` commit containing this guide, `render.yaml` and the Supabase
backend. Create a Render account, connect that repository, and create a
Blueprint from `render.yaml`. Keep the service plan
**Free**. Do not add Render Postgres; Supabase stores the persistent data.

Set these backend secrets/environment values:

| Name | Value |
| --- | --- |
| `APP_ENV` | `prod` |
| `WORKSPACE_PROVIDER` | `supabase` |
| `SUPABASE_URL` | Supabase project origin |
| `SUPABASE_SECRET_KEY` | Server secret; never frontend |
| `FIREBASE_ADMIN_JSON` | Contents of the existing admin JSON, as a Render secret |
| `GEMINI_API_KEY` | Existing AI Studio key, as a Render secret |
| `ALLOWED_ORIGINS` | Exact Cloudflare website origin, no trailing slash |
| `ENABLE_STORAGE` | `false` (legacy Firebase Storage off) |

The Docker image excludes `.env`, admin-key JSON files, venvs and tests. A
mounted credential file through `GOOGLE_APPLICATION_CREDENTIALS` is also
supported. `/healthz` is liveness only; HTTP 200 does not prove Supabase or AI
works. Verify those separately after configuration.

### 4. Create Cloudflare account and publish

Create a Cloudflare account at <https://dash.cloudflare.com/>. The free
`workers.dev` address is sufficient; buying a domain and enabling R2 are not
required. Obtain the new Render HTTPS API origin, then from the repo root:

```powershell
backend\venv\Scripts\python.exe scripts\build_cloud.py --backend-url https://YOUR-API.onrender.com --flutter C:\src\flutter\bin\flutter.bat
npm ci
npx wrangler login
npm run cloud:check
npm run cloud:deploy
```

Use Node **22.22 or newer** for the deployment tools. The laptop's current Node
22.14 is too old for current Wrangler; a temporary Node 22 executable can run
the local Wrangler without replacing the installed Node version. Do not use
`npx wrangler pages deploy` with this configuration: it targets Workers static
assets with SPA handling.

For the current laptop, this uses a temporary Node 22 binary instead of a global
upgrade (run from the repository root):

```powershell
npm.cmd exec --yes --package=node@22 -- node node_modules/wrangler/bin/wrangler.js login
npm.cmd exec --yes --package=node@22 -- node node_modules/wrangler/bin/wrangler.js deploy --dry-run
npm.cmd exec --yes --package=node@22 -- node node_modules/wrangler/bin/wrangler.js deploy
```

The cloud build produces only `frontend/build/cloudflare`; it leaves the local
`frontend/build/web` preview intact. Rebuild with the real API URL before
publishing. Each build records `/version.json` and versions the Flutter bootstrap
and main JS URLs to reduce stale releases. Cache headers are applied by
Cloudflare `_headers`. Deployment itself is never performed by the build script.

In Firebase Authentication settings, add the exact Cloudflare hostname to
authorised domains. In Render set the exact matching `ALLOWED_ORIGINS`. Keep
Firebase's existing sign-in providers enabled. If the public app opens but saves
fail, check the API URL/CORS/account token before clearing browser data.

## Costs and practical limits checked 13 December 2026

- [Cloudflare static assets](https://developers.cloudflare.com/workers/static-assets/billing-and-limitations/): asset requests are free and unlimited; dynamic Worker code has different limits. No R2 subscription is used here.
- [Supabase Free](https://supabase.com/pricing): 500 MB database, 1 GB files, 5 GB egress, 2 active projects; can pause after one week of inactivity. Workspace snapshots are text/JSON in PostgreSQL; photos live in Storage, not database chunks.
- [Render Free](https://render.com/docs/free): sleeps after 15 minutes idle; waking can take about one minute. Free hours, bandwidth and build limits apply. Cloud requests allow a longer wait, but teachers may need to retry after a cold start. Free instances are for prototype/testing use; Render explicitly advises against production use.
- [Gemini pricing](https://ai.google.dev/gemini-api/docs/pricing): separate provider quotas/billing still apply. Changing storage does not make AI unlimited or free.

## Verification and limitations

| Check | Actual result |
| --- | --- |
| Full Flutter tests | **114 passed**, 29 seconds; `frontend/build/cloud-migration-tests.log`. Includes two new provider-cutover/recovery tests. |
| Flutter analysis | **No issues found**, 3.3 seconds; `frontend/build/cloud-migration-analysis.log`. |
| Full Python suite | **55 passed**, 3.45 seconds; `tmp/cloud-deployment-backend-tests.log`. Includes Supabase HTTP contract, owner filters, failed-photo migration safety, production boundary and cloud asset tests. Tests explicitly prevent reading the local admin-key file. |
| Actual SQL execution | **5 passed**, 1.69 seconds; `tmp/cloud-deployment-sql-tests.log`. Real migration/functions executed in disposable PGlite PostgreSQL, with Supabase role/bucket schema fixtures. Checks denied direct client access, RLS, CAS, idempotency, Unicode hashes, immutable owner-bound manifests, size constraints and archives. |
| Flutter release | **Built successfully**, compile 70.3 seconds; `frontend/build/cloud-migration-build.log`. This is a dev/local build, not a public production release with an invented backend URL. |
| Cloudflare packaging | **Wrangler 4.173.1 dry-run passed**, read 90 asset files, exited without upload; `tmp/cloud-deployment-wrangler-check.log`. Used local dev assets via explicit `--assets` override to validate configuration/size; the real production cloud folder still needs the real hosted API URL. |
| Deployment tool runtime | Installed Node 22.14 is too old for current Wrangler. Dry-run used a temporary **Node 22.24.0**, without replacing the laptop's Node installation. |
| Local delivery | Both `127.0.0.1` and `192.168.0.2`: API `/healthz` 200, unauthenticated `/workspace/` 401, web `/version.json` 200. Served JS exactly matches disk, no-store headers; includes Saved online, excludes retired Overall mathematics editor. `tmp/cloud-deployment-local-checks.json`. |
| Source hygiene | `git diff --check` passed; no credentials committed or copied into deployment assets. |

Local build SHA-256:
`F6D6EFBB8B563B5AB1225D17584F9CE8998DD5ABE70A3A7649C1A26D3D43DD08`.
Base Git HEAD remains `52cd4e06c7bd4cd428547fdaf56429f6717e2411`;
changes are saved locally, uncommitted and unpushed. Current local app:
<http://localhost:8080/?build=f6d6efbb8b56> (same Wi-Fi phone address:
<http://192.168.0.2:8080/?build=f6d6efbb8b56>).

At the initial 13 December verification, no live Supabase database/Storage
service, Cloudflare publication, Render container build, account migration, real
pupil migration or physical iPhone test had been performed. The subsequent
[14 December migration/cutover report](teachvision-supabase-migration-2026-12-14.md)
records the now-completed Supabase schema, archival copy and live runtime/file
checks. Public hosting subsequently completed on 14 December; physical iPhone testing remains pending.
PGlite tests validate SQL execution and database permissions;
HTTP fakes validate the adapter contract, not Supabase's hosted service. Docker
is not installed on this laptop; Render subsequently built the Docker image successfully. No AI calls were
made in this storage/deployment phase. Automated checks do not prove usability,
security of an unconfigured live project, or AI accuracy.

After accounts are configured, test with synthetic records first: two teacher
accounts, cross-account denial, create/edit and second-device reload, stale-save
conflict, photo upload/download/immutability, archives, actual AI draft plus
teacher confirmation, and cold starts. On iPhone check camera/upload, Safari
layout, large text, returning from background, cache updates and recovery after
network loss. A teacher must check AI suggestions against real curriculum and
learning evidence before use with pupils.

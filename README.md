# TeachVision

**AI-assisted assessment review and teaching support for Malaysian Year 6 Mathematics teachers.**

TeachVision helps teachers organise assessments, review marked pupil work, record learning needs and plan targeted follow-up teaching. It combines a Flutter teacher workspace with a Python FastAPI backend and Google Gemini for draft, evidence-based review suggestions mapped to KSSR Year 6 Mathematics skills.

Teachers enter marks, check AI suggestions and make the final decisions. The app has no pupil accounts. This is a final-year-project prototype at the University of Technology Sarawak (UTS).

## What you can do

| Workspace | Features |
| --- | --- |
| **Assessments** | Mark each pupil in one form with teacher notes, marks/partial credit, correct counts, conditional photos and teacher-confirmed AI/TP suggestions. Choose a class or study group; resume a three-stage draft; add questions and answers together as text, images or PDFs, or create a teacher-reviewed AI question draft; confirm and lock setup; enter/import marks and review marked pupil work. |
| **Analysis** | Explore assessment, class and study-group results, score bands, learning-needs heatmaps, evidence and follow-up records. Absent and unmarked results remain distinct from zero. |
| **Classes** | Manage classes and pupil rosters, create temporary study groups, assign teaching materials and record follow-up observations. |
| **Discover** | Browse original English and Bahasa Melayu teaching materials and questions across eight topics and 38 learning standards; bookmark resources; compile editable worksheets from the question bank. |
| **Profile** | Manage teacher details and language settings, access teaching records, reopen the guided tutorial, and sign up or sign in through Firebase Authentication. |

The workspace also supports PDF exports and teacher-recorded **Tahap Penguasaan (TP1-TP6)** judgements with evidence, reasons and history. Marks and AI findings never automatically determine TP.

AI review accepts marked-work images with the assessment paper and scheme, returns tentative findings with visible evidence and checking tasks, and requires teacher confirmation. In assessment setup, a separate AI draft feature can create new objective, subjective or mixed questions from a teacher request and the selected audience's recorded needs. Questions, answers and marks require teacher review before application. Discover's worksheet builder still compiles the existing question bank; it does not call the new generator.

## How it works

```text
Flutter teacher workspace (Cloudflare static hosting)
  |-- Firebase Authentication: existing teacher accounts, required sign-in
  |-- Browser/device recovery copy
  `-- Authenticated FastAPI backend (Render deployment prepared)
        |-- Supabase PostgreSQL: private account workspace and archives
        |-- Supabase private Storage: immutable assessment/pupil files
        `-- Gemini: draft suggestions; teacher confirms TP and learning needs
```

The local app now uses Supabase for private records/files after 20 live synthetic API checks. All 123 existing Firestore documents are checksum-verified in a restricted historical archive. **Public frontend/API hosting is still pending; the local app needs the laptop running.** Firebase Storage billing is not required by the Supabase path. Firebase Authentication remains in place to preserve teacher identities; this is not a Supabase Auth migration. See the [14 December migration report](docs/plans/teachvision-supabase-migration-2026-12-14.md). Reopen a workspace to load another device's updates; revision checks prevent stale saves from silently replacing newer work.

See [cloud setup and migration](docs/plans/teachvision-cloud-deployment-2026-12-13.md) for account setup, safe migration, deployment commands, actual checks and remaining live verification.

## Technology

- **Frontend:** Flutter, Dart, Material Design, charts, local evidence storage and PDF generation.
- **Backend:** Python, FastAPI, Uvicorn and Pydantic.
- **AI:** Google Gemini through `google-genai`; the default configured model is `gemini-2.5-flash`.
- **Cloud target:** Cloudflare static assets, Render FastAPI, Supabase PostgreSQL/private Storage, existing Firebase Authentication.
- **Checks:** Flutter analysis and tests; Python pytest tests.

## Run locally

The frontend requires Dart `^3.12.0`; tested direct backend dependencies are pinned in `backend/requirements.txt`. Cloudflare deployment tooling requires Node 22.22 or newer. Docker targets Python 3.12; the image still needs a real Docker build check.

### 1. Open the teacher workspace

From `frontend`:

```powershell
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=APP_ENV=dev
```

Open `http://localhost:8080/` and sign in with your teacher account. The working app does not install fictional records. Existing example records are archived separately when older browser work is imported.

The working workspace requires its authenticated backend. AI features also require Gemini access. The checked-in Firebase configuration identifies the existing development account project; it does not contain an admin secret.

### 2. Start the AI backend

From `backend`, on Windows PowerShell:

```powershell
python -m venv venv
.\venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Set `GEMINI_API_KEY`, allowed origins and the Supabase URL/server secret in `.env`, and place your Firebase service-account key at `backend/firebase-admin-key.json`. The current workspace uses `WORKSPACE_PROVIDER=supabase`; the older Firestore adapter remains available for development/migration. Follow the cloud guide when configuring a new project. Private configuration is ignored by Git. The active workspace does not require a Firebase Storage bucket.

```powershell
.\venv\Scripts\python.exe -m uvicorn main:app --reload --host 127.0.0.1 --port 8001
```

The development web app uses its current hostname with backend port **8001**. Android emulator development defaults to `http://10.0.2.2:8000`; run the backend on port 8000 for that default or supply an explicit URL:

```powershell
flutter run --dart-define=APP_ENV=dev --dart-define=BACKEND_URL=http://YOUR_HOST:8001
```

`BACKEND_URL` must point to a running backend. Production configuration still needs an explicit backend URL and deployment work. See [Firebase environment notes](frontend/FIREBASE_ENVIRONMENTS.md) and [Safari testing](frontend/SAFARI_TESTING.md).

### 3. Run checks

From `frontend`:

```powershell
flutter analyze
flutter test
```

From `backend`, using the configured local environment:

```powershell
.\venv\Scripts\python.exe -m pytest -q
```

Automated backend tests mock credentials, Firebase calls, hosted Storage and AI responses; no admin-key file or paid AI request is needed. SQL checks execute the real Supabase migration in disposable PostgreSQL via `npm run test:database`. These checks do not establish teacher usability or AI accuracy.

## Prototype status

The implemented workflow includes assessment setup, results import, AI-review confirmation, scoped analysis, teaching assignments, follow-up records, TP recording and PDF export. English and Bahasa Melayu materials are implemented; Chinese and Tamil packs are not.

Automated checks and bounded synthetic live smoke runs do not establish diagnostic accuracy, teacher time savings or improved pupil learning. Teacher evaluation, physical-device checks and production deployment remain separate work. The cloud API requires teacher authentication, and the retired Firestore-writing endpoints are disabled whenever Supabase is selected. TP records are teacher judgements saved with the account's workspace, not an official KPM submission system.

## Project guide

- [Current workflow and storage limits](frontend/TEACHING_PREVIEW.md)
- [Pilot implementation and verification](docs/plans/teachvision-pilot-improvements-verification.md)
- [Synthetic live AI-review baseline](docs/plans/teachvision-pilot-live-baseline.md)
- [Assessment and visual refresh record](docs/plans/teachvision-assessment-refresh-2026-12-12.md)
- [HCI refresh implementation and verification](docs/plans/teachvision-hci-results-2026-12-13.md)
- [Unified marking and Firebase implementation record](docs/plans/teachvision-unified-marking-2026-12-13.md)
- [Cloudflare/Supabase deployment and migration](docs/plans/teachvision-cloud-deployment-2026-12-13.md)
- [Teacher-recorded TP design](docs/specs/2026-11-15-teacher-tp-recording.md)
- [Curriculum research and provenance](docs/research/year6-2026-10-21/README.md)
- [Earlier readiness review](docs/project-status-2026-11-14.md) - historical findings and remaining deployment work.

Source code is in `frontend/` and `backend/`; research, specifications and implementation notes are in `docs/`. The original report-writing context and presentation files describe an earlier prototype and may differ from the current app. Third-party curriculum PDFs used locally are excluded from this upload; their provenance is recorded in [the curriculum reference notes](frontend/assets/curriculum/README.md).

## Author and license

**Lai Si Xiang** - Computer Science, University of Technology Sarawak (UTS), Final Year Project.

[GitHub](https://github.com/Lai-1234) | [LinkedIn](https://linkedin.com/in/laisixiang)

Project code is licensed under the [MIT License](LICENSE). Referenced third-party curriculum documents retain their respective owners' rights.

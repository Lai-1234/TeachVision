# TeachVision

**AI-assisted assessment review and teaching support for Malaysian Year 6 Mathematics teachers.**

TeachVision helps teachers organise assessments, review marked pupil work, record learning needs and plan targeted follow-up teaching. It combines a Flutter teacher workspace with a Python FastAPI backend and Google Gemini for draft, evidence-based review suggestions mapped to KSSR Year 6 Mathematics skills.

Teachers enter marks, check AI suggestions and make the final decisions. The app has no pupil accounts. This is a final-year-project prototype at the University of Technology Sarawak (UTS).

## What you can do

| Workspace | Features |
| --- | --- |
| **Assessments** | Create and resume assessment drafts; attach a question paper and answer scheme as text, images or PDFs; confirm and lock setup; enter marks manually or import results; attach marked pupil work and review AI suggestions. |
| **Analysis** | Explore assessment, class and study-group results, score bands, learning-needs heatmaps, evidence and follow-up records. Absent and unmarked results remain distinct from zero. |
| **Class & Group** | Manage classes and pupil rosters, create temporary study groups, assign teaching materials and record follow-up observations. |
| **Discover** | Browse original English and Bahasa Melayu teaching materials and questions across eight topics and 38 learning standards; bookmark resources; compile editable worksheets from the question bank. |
| **Profile** | Manage teacher details and language settings, access teaching records, reopen the guided tutorial, and sign up or sign in through Firebase Authentication. |

The workspace also supports PDF exports and teacher-recorded **Tahap Penguasaan (TP1-TP6)** judgements with evidence, reasons and history. Marks and AI findings never automatically determine TP.

AI review accepts marked-work images with the assessment paper and scheme, returns tentative findings with visible evidence and checking tasks, and requires teacher confirmation. The current worksheet builder uses the question bank; it does not generate questions through AI.

## How it works

```text
Flutter teacher workspace
  |-- Local workspace records and evidence files on the current device/browser
  |-- Firebase Authentication for optional teacher accounts
  |-- FastAPI /review-assessment/
        |-- Validates attachments, response schema and curriculum references
        |-- Calls Google Gemini for draft review suggestions
        `-- Returns findings for teacher review and local saving
```

The active teaching workspace stores records locally, separately for guest mode and each account. Signing in does not migrate guest records or synchronise work across devices. Existing Firestore/Storage services and earlier API routes remain in the repository, but they are not a description of how the current workspace stores its teaching records.

## Technology

- **Frontend:** Flutter, Dart, Material Design, charts, local evidence storage and PDF generation.
- **Backend:** Python, FastAPI, Uvicorn and Pydantic.
- **AI:** Google Gemini through `google-genai`; the default configured model is `gemini-2.5-flash`.
- **Accounts and existing integrations:** Firebase Authentication, Firestore and Cloud Storage.
- **Checks:** Flutter analysis and tests; Python pytest tests.

## Run locally

The project was checked locally with Flutter 3.47.8, Dart 3.13.7 and Python 3.13.14. The frontend requires Dart `^3.12.0`; backend dependencies are listed in `backend/requirements.txt` and are not version-pinned.

### 1. Open the teacher workspace

From `frontend`:

```powershell
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=APP_ENV=dev
```

Open `http://localhost:8080/?preview=teaching` for the guest preview. A fictional demo workspace is installed once per local workspace; it contains synthetic pupil work and prewritten example findings. Installing the demo does not call the AI provider. See [Demo data](frontend/DEMO_DATA.md).

Local records, teaching materials and the question-bank worksheet builder can be explored without the AI backend. AI review requires the backend and provider access. Account features require a configured Firebase project; configure your own project with FlutterFire rather than relying on the checked-in development configuration.

### 2. Start the AI backend

From `backend`, on Windows PowerShell:

```powershell
python -m venv venv
.\venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Set `GEMINI_API_KEY` in `.env`, configure your Firebase storage bucket and allowed origins, and place your Firebase service-account key at `backend/firebase-admin-key.json`. These private files are ignored by Git. The current backend startup requires both Gemini configuration and the Firebase admin key, including for the active review route.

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

The review tests mock provider responses. The existing `test_main.py` also constructs a Firebase credential object during import, so its current test setup needs the local admin-key file even though Firebase service calls are mocked.

## Prototype status

The implemented workflow includes assessment setup, results import, AI-review confirmation, scoped analysis, teaching assignments, follow-up records, TP recording and PDF export. English and Bahasa Melayu materials are implemented; Chinese and Tamil packs are not.

Automated checks and a bounded synthetic live smoke run do not establish diagnostic accuracy, teacher time savings or improved pupil learning. Teacher evaluation, physical-device checks and production hardening remain separate work. The current backend retains earlier endpoints that need authentication and ownership hardening before public deployment or real pupil use. TP records are local teacher judgements, not an official KPM submission system.

## Project guide

- [Current workflow and storage limits](frontend/TEACHING_PREVIEW.md)
- [Pilot implementation and verification](docs/plans/teachvision-pilot-improvements-verification.md)
- [Synthetic live AI-review baseline](docs/plans/teachvision-pilot-live-baseline.md)
- [Teacher-recorded TP design](docs/specs/2026-11-15-teacher-tp-recording.md)
- [Curriculum research and provenance](docs/research/year6-2026-10-21/README.md)
- [Earlier readiness review](docs/project-status-2026-11-14.md) - historical findings and remaining deployment work.

Source code is in `frontend/` and `backend/`; research, specifications and implementation notes are in `docs/`. The original report-writing context and presentation files describe an earlier prototype and may differ from the current app. Third-party curriculum PDFs used locally are excluded from this upload; their provenance is recorded in [the curriculum reference notes](frontend/assets/curriculum/README.md).

## Author and license

**Lai Si Xiang** - Computer Science, University of Technology Sarawak (UTS), Final Year Project.

[GitHub](https://github.com/Lai-1234) | [LinkedIn](https://linkedin.com/in/laisixiang)

Project code is licensed under the [MIT License](LICENSE). Referenced third-party curriculum documents retain their respective owners' rights.

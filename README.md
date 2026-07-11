# TeachVision

**AI-powered homework diagnostic and remediation tool for Malaysian primary school (Year 6, KSSR) Mathematics teachers.**

TeachVision helps teachers instantly diagnose *why* a student got a math question wrong — not just whether the answer is right or wrong — by scanning handwritten homework with Google Gemini 2.5 Flash and classifying the underlying cognitive misconception. It then tracks each student's mistake history in a "Mistake Book" and can generate personalised, theme-based remedial worksheets targeting those specific misconceptions.

This is a **teacher-only** application — there are no student accounts. Students interact with it only on paper.

## Why

Malaysian primary school teachers often manage 30–40 students per class and mark handwritten homework by hand, which is slow and only tells them *whether* an answer is correct — not the specific misconception behind a wrong answer (e.g. adding denominators instead of finding a common denominator). Slow, shallow feedback delays intervention and lets misconceptions calcify. TeachVision automates the diagnostic step so teachers get instant, per-question, per-student cognitive-error analysis and can act on it the same day.

## Core Features

- **AI Homework Scanning** — Teacher photographs a student's handwritten answer paper (plus an optional answer scheme). Gemini 2.5 Flash reads the handwriting, compares each answer against the scheme, and returns a structured per-question diagnosis: correct/incorrect, the specific misconception type, a plain-language explanation of the error, a confidence score, and a flag when a result needs manual teacher review.
- **Answer Scheme Extraction** — Upload a question paper and its marking scheme as photos/PDFs; Gemini extracts each question, correct answer, marks, and working steps into a structured format the diagnostic step can use.
- **Mistake Book** — Every incorrect answer is automatically logged per student, tagged with topic and misconception type, building a longitudinal record of each student's error patterns across assessments.
- **AI-Generated Remedial Worksheets** — Generate a 10-question multiple-choice worksheet for one or more students, targeted at their recorded misconceptions on a chosen topic, at a chosen difficulty tier, and wrapped in a theme the student finds engaging (e.g. cars, food, sports) to increase motivation.
- **Class & Student Management** — CRUD for classes and student rosters.
- **Analytics / Heatmap Dashboard** — Class-wide and per-assessment view of performance and misconception frequency.
- **Knowledge Base** — A searchable set of KSSR-aligned teaching strategies and real-world-context practice problems for teacher reference.
- **Authentication** — Firebase email/password sign-in, teacher-only.

## Architecture

```
Teacher (Flutter mobile app)
        │
        │  HTTP multipart form-data (photos / PDFs)
        ▼
FastAPI backend (Python)
        │
        ├──▶ Google Gemini 2.5 Flash — multimodal vision + reasoning
        │      returns structured JSON: diagnosis / extracted scheme / worksheet
        │
        ├──▶ Firebase Firestore — diagnostic_results, mistake_book, worksheets,
        │      classes, students, knowledge_base collections
        │
        └──▶ Firebase Cloud Storage — stores uploaded student-work photos

Teacher app also talks directly to Firebase (Auth + Firestore) for
real-time reads of classes, students, and results.
```

- **Frontend (Flutter):** Captures/uploads images and PDFs, renders the diagnosis (including LaTeX equations), manages classes/students, and displays analytics. Talks to Firebase directly for auth and data reads, and to the FastAPI backend for anything that needs Gemini.
- **Backend (FastAPI):** Stateless API gateway. Validates and sizes-checks uploads, builds prompts for Gemini, parses Gemini's JSON responses into typed Pydantic models, persists results to Firestore, and optionally uploads photos to Firebase Storage.
- **Gemini 2.5 Flash:** Does all the actual vision/reasoning work — handwriting recognition, answer comparison, misconception classification, scheme extraction, and worksheet generation. No OpenCV or custom vision model is used.
- **Firebase:** Auth (teacher accounts), Firestore (all structured data, with security rules restricting every document to its `ownerUid`), and Storage (uploaded photos).

## Tech Stack

| Layer | Technology |
|---|---|
| Frontend | Flutter (Dart), Material Design 3 |
| Backend | Python, FastAPI, Uvicorn |
| AI | Google Gemini 2.5 Flash (`google-genai` SDK) |
| Database | Firebase Firestore |
| Storage | Firebase Cloud Storage |
| Auth | Firebase Authentication |
| Validation | Pydantic |
| Testing | pytest |

Key Flutter packages: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `image_picker`, `file_picker`, `flutter_math_fork` (LaTeX rendering), `fl_chart`, `pdf`/`printing`, `path_provider`.

## Results

- **90–100% handwriting recognition accuracy** on scanned Year 6 KSSR handwritten answer papers.
- **100% error classification rate** — every incorrect answer detected was assigned a misconception type.

*(These figures reflect internal testing during FYP1 development, not an independently audited benchmark.)*

## Getting Started

### Prerequisites

- Python 3.10+
- Flutter SDK (3.x, Dart ^3.12.0)
- A Firebase project (Firestore, Storage, and Authentication enabled)
- A Google AI Studio API key for Gemini

### Backend setup

```bash
cd backend
python -m venv venv
source venv/bin/activate      # Windows: venv\Scripts\activate
pip install -r requirements.txt

cp .env.example .env
# Edit .env and set GEMINI_API_KEY to your own Google AI Studio key

# Place your Firebase service account key at backend/firebase-admin-key.json
# (Firebase Console → Project Settings → Service Accounts → Generate new private key)
# This file is gitignored and must never be committed.

uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Run tests with:

```bash
pytest
```

### Frontend setup

```bash
cd frontend
flutter pub get

# Configure Firebase for your own project (generates lib/firebase_options.dart):
flutterfire configure

flutter run --dart-define=APP_ENV=dev
# Android emulator talks to the backend via 10.0.2.2:8000 by default;
# override with --dart-define=BACKEND_URL=http://<your-host>:8000
```

See `frontend/FIREBASE_ENVIRONMENTS.md` for dev/prod Firebase project separation notes.

## Project Status

- **FYP1 (Final Year Project, Part 1): Complete — May 2026.** Core AI diagnostic loop, class/student management, Mistake Book, worksheet generation, analytics dashboard, and knowledge base are implemented and working end-to-end.
- **FYP2: In progress.** Planned work includes full PDF export of worksheets/reports and production deployment of the backend.

## Author

**Lai Si Xiang**
Computer Science, University of Technology Sarawak (UTS)
Final Year Project

- GitHub: [github.com/Lai-1234](https://github.com/Lai-1234)
- LinkedIn: [linkedin.com/in/laisixiang](https://linkedin.com/in/laisixiang)

## License

Licensed under the MIT License — see [LICENSE](LICENSE).

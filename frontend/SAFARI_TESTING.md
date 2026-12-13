# Run TeachVision in Safari from Windows

These instructions are for the local preview. Supabase records/private files are
connected and verified; Cloudflare frontend and Render API public hosting are
still pending. See [cloud setup](../docs/plans/teachvision-cloud-deployment-2026-12-13.md).
After both website and API are hosted, Safari will use the public HTTPS address
and will no longer depend on this laptop or the same Wi-Fi.

Keep the Windows computer and iPhone on the same Wi-Fi. The current computer
address checked on 14 December 2026 is **172.20.10.5**. Check it again with ipconfig if the network changes.

## Backend

```powershell
cd C:\Users\laisi\tech_vision\backend
.\venv\Scripts\python.exe -m uvicorn main:app --host 0.0.0.0 --port 8001
```

The existing backend environment and provider/Firebase credentials are required
for AI scan review. Local development permits private-network Safari origins on
port 8080; production uses configured origins and authentication.

## Web app

```powershell
cd C:\Users\laisi\tech_vision\frontend
C:\src\flutter\bin\flutter.bat pub get
C:\src\flutter\bin\flutter.bat --no-version-check build web --release --pwa-strategy=none --no-web-resources-cdn --no-wasm-dry-run
..\backend\venv\Scripts\python.exe ..\scripts\serve_preview.py --host 0.0.0.0 --port 8080
```

The web app uses the browser hostname with API port 8001 in development. A
BACKEND_URL build define overrides it for deployed environments. CanvasKit is
served locally with the build.

## Open on iPhone

Open **http://172.20.10.5:8080/?build=f6d6efbb8b56** and sign in with the existing
TeachVision teacher account. Sign-in is required; there is no working guest mode.
The current laptop address is **http://localhost:8080/?build=f6d6efbb8b56**.

Begin with **Classes → Add a class**, then **Assessments → New**.
The three stages (audience, combined questions/answers, review) save drafts,
and confirmation locks the setup. Choose a whole class or study group. The
materials stage can also generate a teacher-reviewed AI question draft from a
description and recorded needs; this is separate from Discover's question bank. Open a
completed assessment to record marks and review pupil work. **Analysis** has
Assessment/Class/Study group views. **Discover** expands topics into standards.
Its top action builds worksheets from the question bank; the adjacent bookmark
icon opens bookmarked materials and questions. **Profile → How to use TeachVision**
explains the working flow.

Keep the computer awake and both servers running. Refresh Safari after a rebuild.
Browser-only recovery files stay with their original browser/address. Open that
original address and sign in to import them before moving to a new origin.
Supabase stores records privately per teacher; reopen the workspace on another
device to load saved updates. A local recovery copy is retained, but offline
editing is not a completed feature. AI review needs the backend and internet;
saved materials and the question bank do not make AI requests.

This is testing the web app on iPhone. Native iOS packaging/signing is separate.
See [TEACHING_PREVIEW.md](TEACHING_PREVIEW.md) for behaviour and current limits.

## Unified marking and cloud data (14 December 2026)

Sign in with a teacher account. The first successful workspace load archives this browser’s old examples and migrates its teacher-created records. Check **Profile → Saved archives** and any missing-file notice. Open an assessment and **Mark pupil work**: notes, marks/partial credit, correct count and conditional work photos share one page. **Save judgement** opens Analysis with pending AI processing; the teacher confirms TP and selected book entries there. Reopen on another device with the same account to load cloud updates. Supabase persistence does not remove the need for the local API server in this preview.

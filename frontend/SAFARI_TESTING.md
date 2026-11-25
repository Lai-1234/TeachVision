# Run TeachVision in Safari from Windows

Keep the Windows computer and iPhone on the same Wi-Fi. The current computer
address is **192.168.0.19**. Check it again with ipconfig if the network changes.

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
C:\src\flutter\bin\flutter.bat build web --release --no-web-resources-cdn --no-wasm-dry-run
..\backend\venv\Scripts\python.exe -m http.server 8080 --bind 0.0.0.0 --directory build/web
```

The web app uses the browser hostname with API port 8001 in development. A
BACKEND_URL build define overrides it for deployed environments. CanvasKit is
served locally with the build.

## Open on iPhone

Open **http://192.168.0.19:8080/?preview=teaching** to start directly in the guest
workspace. The regular address restores an existing Firebase account when
available and otherwise opens guest mode. Sign up/sign in is in **Profile**.

Begin with **Class & Group → Add a class**, then **Assessments → Create assessment**.
The four setup pages save drafts, and confirmation locks the setup. Open a
completed assessment to record marks and review pupil work. **Analysis** has
Assessment/Class/Study group views. **Discover** expands topics into standards.
Its top action builds worksheets from the question bank; the adjacent bookmark
icon opens bookmarked materials and questions. **Profile → How to use TeachVision**
explains the working flow.

Keep the computer awake and both servers running. Refresh Safari after a rebuild.
Local data stays with the same browser/address and account; changing the IP or
signing in does not migrate guest work. The app does not sync teaching records
between devices. AI review needs the backend and internet, while saved records,
materials, bookmarks and the question-bank worksheet builder do not require AI.

This is testing the web app on iPhone. Native iOS packaging/signing is separate.
See [TEACHING_PREVIEW.md](TEACHING_PREVIEW.md) for behaviour and current limits.

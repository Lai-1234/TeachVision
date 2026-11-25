# TeachVision frontend

Flutter teacher workspace for Year 6 Mathematics assessments, AI-assisted marked-work review, analysis, class and study-group management, teaching materials and teacher-recorded TP.

From this directory:

```powershell
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=APP_ENV=dev
```

Open `http://localhost:8080/?preview=teaching` for the guest preview with fictional demo data. AI review requires the separately running FastAPI backend on port 8001. Workspace records and evidence are stored locally; signing in does not provide cross-device synchronisation.

```powershell
flutter analyze
flutter test
```

See the [project README](../README.md) for backend setup, configuration and prototype limitations, [workflow guide](TEACHING_PREVIEW.md), [demo data](DEMO_DATA.md), and [Safari testing instructions](SAFARI_TESTING.md).

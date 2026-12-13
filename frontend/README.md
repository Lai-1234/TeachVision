# TeachVision frontend

Flutter teacher workspace for Year 6 Mathematics assessments, AI-assisted marked-work review, analysis, class and study-group management, teaching materials and teacher-recorded TP.

From this directory:

```powershell
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=APP_ENV=dev
```

Open `http://localhost:8080/` and sign in. The authenticated FastAPI backend runs separately on port 8001 for the local preview. Online records retain a local recovery copy; no fictional records are installed in the working app.

```powershell
flutter analyze
flutter test
```

See the [project README](../README.md) for backend setup, configuration and prototype limitations, [workflow guide](TEACHING_PREVIEW.md), [demo data](DEMO_DATA.md), and [Safari testing instructions](SAFARI_TESTING.md).

The local app now stores records/private files in Supabase through its authenticated Python backend; existing Firebase teacher sign-in is retained. Cloudflare frontend and Render API hosting are still pending, so the laptop must stay on for this preview. See the [verified migration and cutover](../docs/plans/teachvision-supabase-migration-2026-12-14.md) and [cloud deployment](../docs/plans/teachvision-cloud-deployment-2026-12-13.md).

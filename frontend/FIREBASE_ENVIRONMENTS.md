# Firebase Environments

Teachvision now has a code-level environment flag:

```bash
flutter run --dart-define=APP_ENV=dev
flutter run --dart-define=APP_ENV=prod
```

The current Firebase project is configured as the development project:

```text
techvision-c815c
```

To complete a true production separation, create or provide a second Firebase project ID for production. After that, run:

```bash
flutterfire configure --project=<production-project-id> --platforms=android,ios,macos,web,windows --android-package-name=com.teachvision.app --ios-bundle-id=com.teachvision.app --macos-bundle-id=com.teachvision.app --out=lib/firebase_options_prod.dart --yes
firebase use --add
```

Until that production Firebase project exists, `APP_ENV=prod` only changes the app label in code. It does not point to a separate database yet.

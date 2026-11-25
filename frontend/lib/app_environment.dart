import 'package:flutter/foundation.dart' show kIsWeb;

enum AppEnvironment {
  dev,
  prod;

  static AppEnvironment get current {
    const value = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    return value == 'prod' ? AppEnvironment.prod : AppEnvironment.dev;
  }

  String get label =>
      this == AppEnvironment.prod ? 'Production' : 'Development';

  // Android emulator → host via 10.0.2.2; override with BACKEND_URL for real device
  String get backendUrl {
    const override = String.fromEnvironment('BACKEND_URL', defaultValue: '');
    if (override.isNotEmpty) return override;
    if (kIsWeb && this == AppEnvironment.dev) {
      return Uri(
        scheme: Uri.base.scheme,
        host: Uri.base.host,
        port: 8001,
      ).toString();
    }
    return this == AppEnvironment.prod
        ? 'https://your-prod-backend.com'
        : 'http://10.0.2.2:8000';
  }
}

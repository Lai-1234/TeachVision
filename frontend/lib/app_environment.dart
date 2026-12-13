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
    if (override.isNotEmpty) {
      if (this == AppEnvironment.prod) {
        final uri = Uri.tryParse(override);
        if (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            uri.hasQuery ||
            uri.hasFragment) {
          throw StateError('The hosted API address must use HTTPS.');
        }
      }
      return override.replaceFirst(RegExp(r'/+$'), '');
    }
    if (kIsWeb && this == AppEnvironment.dev) {
      return Uri(
        scheme: Uri.base.scheme,
        host: Uri.base.host,
        port: 8001,
      ).toString();
    }
    if (this == AppEnvironment.prod) {
      throw StateError('The hosted API address is missing from this build.');
    }
    return 'http://10.0.2.2:8000';
  }
}

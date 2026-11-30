import 'package:flutter/foundation.dart';

class AppConfig {
  static const appName = 'Helio';
  // Web served by the Helio server -> same origin (empty base). Non-web (Android)
  // defaults to a build-time define:  --dart-define=HELIO_SERVER=http://<host>:8081
  static String get defaultServer => kIsWeb
      ? ''
      : const String.fromEnvironment(
          'HELIO_SERVER',
          defaultValue: 'http://helio.local:8081',
        );
  static const kToken = 'helio.token';
  static const kServer = 'helio.server';
  static const kTheme = 'helio.theme';
  static const pollMs = 20000;
}

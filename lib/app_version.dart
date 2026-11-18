import 'package:package_info_plus/package_info_plus.dart';

/// Versionsanzeige der App.
///
/// Wird beim Start automatisch aus der pubspec.yaml gelesen
/// (Zeile `version: 4.2.0+44` -> "v 4.2.0 (Build 44)").
/// Bei einem Update muss also NUR noch die pubspec.yaml geändert werden.
String appVersion = 'v ?';

Future<void> loadAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    appVersion = 'v ${info.version} (Build ${info.buildNumber})';
  } catch (_) {
    // Version konnte nicht gelesen werden – App läuft trotzdem weiter.
  }
}

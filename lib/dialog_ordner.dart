import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lokaler Pfad des gemeinsamen Datenordners (null bei SVGCloud oder ohne
/// Ordner). Wird von der App nachgeführt; die Startordner der Dateidialoge
/// leiten daraus ihre Unterordner ab.
String? dialogDatenordner;

bool get _dialogMitStartordner =>
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

Future<bool> _ordnerDa(String pfad) async {
  try {
    return await Directory(pfad)
        .exists()
        .timeout(const Duration(seconds: 3), onTimeout: () => false);
  } catch (_) {
    return false;
  }
}

/// Vorgeschlagene Startordner im Datenordner, wenn für den Zweck noch nichts
/// gemerkt ist (Dateien, die die App selbst erzeugt oder exportiert).
List<String> _vorschlaege(String zweck) {
  final d = dialogDatenordner;
  if (d == null || d.isEmpty) return const [];
  final t = Platform.pathSeparator;
  switch (zweck) {
    case 'backup':
      return ['$d${t}backups${t}gartenbegehung', '$d${t}backups'];
    case 'pdf':
    case 'garten_zip':
      return ['$d${t}dokumente${t}Begehung'];
    default:
      return const [];
  }
}

/// Startordner für einen Öffnen- oder Speichern-Dialog: zuletzt benutzter
/// Ordner je [zweck] (Einstellung `letzterOrdner.<zweck>`), sonst ein
/// Unterordner im Datenordner (selbst erzeugte Dateien), sonst Downloads.
/// Ist ein Ordner nicht erreichbar (VPN aus, Stick fehlt), geht es still
/// zum nächsten; der gemerkte Ordner wird nie gelöscht. Auf iPad, iPhone und
/// Android kennt der Systemdialog keinen Startordner: dann null.
Future<String?> dialogStartOrdner(String zweck) async {
  if (!_dialogMitStartordner) return null;
  try {
    final prefs = await SharedPreferences.getInstance();
    final gemerkt = prefs.getString('letzterOrdner.$zweck');
    if (gemerkt != null && gemerkt.isNotEmpty && await _ordnerDa(gemerkt)) {
      return gemerkt;
    }
    for (final v in _vorschlaege(zweck)) {
      if (await _ordnerDa(v)) return v;
    }
    final downloads = await getDownloadsDirectory();
    if (downloads != null && await _ordnerDa(downloads.path)) {
      return downloads.path;
    }
  } catch (_) {}
  return null;
}

/// Merkt den Ordner der gewählten oder gespeicherten Datei ([pfad]) für
/// [zweck]. [istOrdner]: [pfad] ist selbst der Ordner.
Future<void> dialogOrdnerMerken(
  String zweck,
  String? pfad, {
  bool istOrdner = false,
}) async {
  if (!_dialogMitStartordner || pfad == null || pfad.isEmpty) return;
  try {
    final ordner = istOrdner ? pfad : File(pfad).parent.path;
    if (ordner.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('letzterOrdner.$zweck', ordner);
  } catch (_) {}
}

/// Wie [dialogOrdnerMerken] für das Ergebnis von `FilePicker.saveFile`.
Future<void> dialogOrdnerMerkenUri(String zweck, Uri? ziel) async {
  if (ziel == null || ziel.scheme != 'file') return;
  try {
    await dialogOrdnerMerken(zweck, ziel.toFilePath());
  } catch (_) {}
}

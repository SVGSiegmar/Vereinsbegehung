import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';
import 'ordner_liste.dart';
import 'sicherung_dateien.dart';

/// Logos der App: das Vereinslogo (in den Einstellungen gewählt oder aus dem
/// Ordner „logos“ im Datenordner) und das Logo des Stadtverbands als
/// Platzhalter. Aus main.dart ausgelagert; ohne Oberfläche, die Seite zeigt
/// und meldet Änderungen selbst (`setState`).
class Vereinslogo {
  static const String pdfLogoVereinSchluessel = 'pdfLogoVerein';
  static const String datenordnerAusSchluessel = 'logoDatenordnerAus';
  static const List<String> endungen = ['.png', '.jpg', '.jpeg'];

  /// Das Vereinslogo (null, wenn keins vorhanden ist).
  Uint8List? bytes;

  /// Logo des Stadtverbands (für die Seitenleiste und als Platzhalter).
  Uint8List? verband;

  /// Woher das Vereinslogo stammt: 'eigene' (in den Einstellungen gewählt),
  /// 'datenordner' (Ordner „logos“) oder null (keins vorhanden).
  String? quelle;

  /// true: PDFs tragen das Vereinslogo; false: Logo des Stadtverbands
  /// (Platzhalter). Nur auf diesem Gerät gespeichert.
  bool pdfVerein = !AppConfig.current.verbandsAusgabe;

  /// true = das Logo aus dem Ordner „logos“ im Datenordner wird bewusst nicht
  /// verwendet (die Datei dort gehört der Verwaltung und wird nie gelöscht).
  bool datenordnerAus = false;

  /// Logo für die Anzeige: mit „Vereinslogo“ das des Vereins (falls
  /// vorhanden), sonst das des Stadtverbands.
  Uint8List? get anzeige => pdfVerein ? (bytes ?? verband) : verband;

  /// Datei des in den Einstellungen gewählten Logos (liegt in den Dokumenten
  /// der App, Ordner „Vereinslogo“).
  Future<File> eigeneDatei(String endung) async {
    final docs = await getApplicationDocumentsDirectory();
    final ordner = Directory('${docs.path}${Platform.pathSeparator}Vereinslogo');
    if (!await ordner.exists()) await ordner.create(recursive: true);
    return File('${ordner.path}${Platform.pathSeparator}vereinslogo$endung');
  }

  /// Lädt das Logo des Stadtverbands und die beiden Einstellungen.
  Future<void> einstellungenLaden() async {
    try {
      final b = await rootBundle.load(AppConfig.current.logoAsset);
      verband = b.buffer.asUint8List();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      pdfVerein = !AppConfig.current.verbandsAusgabe &&
          (prefs.getBool(pdfLogoVereinSchluessel) ?? true);
      datenordnerAus = prefs.getBool(datenordnerAusSchluessel) ?? false;
    } catch (_) {}
  }

  /// Ein beschädigtes Bild darf weder die Seitenleiste noch ein PDF stören.
  static Future<bool> bildGueltig(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Ermittelt das Vereinslogo: zuerst die in den Einstellungen gewählte
  /// Datei, sonst ein Bild aus `<Datenordner>/logos/` (bevorzugt
  /// „vereinslogo.*“) bzw. aus der SVGCloud. PDF unterstützt nur png und jpg.
  /// Setzt [quelle]; das Ergebnis trägt die Seite in [bytes] ein.
  /// [cloudLogo] holt das Logo aus der SVGCloud (nur dort angeben),
  /// [ordnerWurzel] ist der verbundene Datenordner.
  Future<Uint8List?> laden({
    Future<Uint8List?> Function()? cloudLogo,
    String? ordnerWurzel,
  }) async {
    quelle = null;
    try {
      for (final e in endungen) {
        final f = await eigeneDatei(e);
        if (await f.exists()) {
          final b = await f.readAsBytes();
          if (await bildGueltig(b)) {
            quelle = 'eigene';
            return b;
          }
        }
      }
      if (datenordnerAus) return null;
      if (cloudLogo != null) {
        final b = await cloudLogo();
        if (b != null && await bildGueltig(b)) {
          quelle = 'datenordner';
          return b;
        }
        return null;
      }
      if (ordnerWurzel == null) return null;
      final logos = Directory('$ordnerWurzel${Platform.pathSeparator}logos');
      if (!await logos.exists()) return null;
      final bilder = <File>[];
      for (final e in await dateienImOrdner(logos, rekursiv: false)) {
        final n = e.path.toLowerCase();
        if (endungen.any(n.endsWith)) bilder.add(e);
      }
      if (bilder.isEmpty) return null;
      bilder.sort((a, b) {
        final ka = dateiNameVon(a).toLowerCase().startsWith('vereinslogo') ? 0 : 1;
        final kb = dateiNameVon(b).toLowerCase().startsWith('vereinslogo') ? 0 : 1;
        return ka != kb ? ka.compareTo(kb) : a.path.compareTo(b.path);
      });
      for (final bild in bilder) {
        final b = await bild.readAsBytes();
        if (await bildGueltig(b)) {
          quelle = 'datenordner';
          return b;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> datenordnerAusSpeichern(bool aus) async {
    datenordnerAus = aus;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(datenordnerAusSchluessel, aus);
    } catch (_) {}
  }

  Future<void> pdfVereinSpeichern(bool verein) async {
    pdfVerein = verein;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(pdfLogoVereinSchluessel, verein);
    } catch (_) {}
  }

  /// Übernimmt ein gewähltes Logo: prüft das Bild, ersetzt ein früheres und
  /// speichert es. Wirft, wenn das Bild nicht lesbar ist.
  Future<void> eigenesSpeichern(Uint8List bild, String endung) async {
    final codec = await ui.instantiateImageCodec(bild);
    codec.dispose();
    for (final e in endungen) {
      final alt = await eigeneDatei(e);
      if (await alt.exists()) await alt.delete();
    }
    final ziel = await eigeneDatei(endung);
    await ziel.writeAsBytes(bild, flush: true);
  }

  /// Entfernt das in den Einstellungen gewählte Logo (nie die Datei im
  /// Datenordner).
  Future<void> eigenesEntfernen() async {
    try {
      for (final e in endungen) {
        final f = await eigeneDatei(e);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {}
  }
}

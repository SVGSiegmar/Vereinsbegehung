import 'dart:io';
import 'dart:typed_data';

import 'package:svg_datenordner/svg_datenordner.dart';

import 'svgcloud_anbindung.dart';

/// Bereich der Gartenbegehung im gemeinsamen Datenordner bzw. in der
/// SVGCloud (gleiche Pfade in beiden):
///
/// ```
/// daten/gartenbegehung/begehungen/<Kennung>.json   eine Datei je Begehung
/// daten/gartenbegehung/fotos/<Kennung>/<Datei>.jpg Fotos der Begehung
/// daten/gartenbegehung/geraete/<Geräte-Kennung>.json  letzter Abgleich je Gerät
/// daten/gartenbegehung/einstellungen.json          Standardfelder des Vereins
/// logos/vereinslogo.png|jpg                         Vereinslogo (nur anlegen)
/// ```
///
/// Jede Begehung hat eine eigene Kennung, die die Kennung des erzeugenden
/// Geräts enthält; eine Begehungsdatei schreibt nur dieses Gerät. Zwei Tablets
/// überschreiben sich deshalb nie.
class BegehungAblage {
  BegehungAblage.ordner(Datenordner ordner) : _ordner = ordner, _cloud = null;
  BegehungAblage.cloud(SvgCloudAnbindung cloud) : _cloud = cloud, _ordner = null;

  final Datenordner? _ordner;
  final SvgCloudAnbindung? _cloud;

  static const int schema = 1;
  static const String basis = 'daten/gartenbegehung';
  static const String begehungen = '$basis/begehungen';
  static const String fotos = '$basis/fotos';
  static const String geraete = '$basis/geraete';
  static const String einstellungen = '$basis/einstellungen.json';
  static const String logoOrdner = 'logos';

  File _datei(String pfad) => File(_ordner!.pfad(pfad.split('/')));

  /// Schreibt [bytes] nach [pfad] (ersetzt eine vorhandene Datei). Im Ordner
  /// erst in eine Zwischendatei, dann umbenennen, damit nie eine halbe Datei
  /// liegt.
  Future<void> schreiben(String pfad, List<int> bytes) async {
    final ordner = _ordner;
    if (ordner != null) {
      final ziel = _datei(pfad);
      await ziel.parent.create(recursive: true);
      final zwischen = File('${ziel.path}.tmp');
      await zwischen.writeAsBytes(bytes, flush: true);
      await zwischen.rename(ziel.path);
      return;
    }
    final v = _cloud!.verbindung;
    for (var versuch = 0; ; versuch++) {
      final alt = await v.datei(pfad);
      try {
        await v.speichern(pfad, bytes, erwarteteFassung: alt?.fassung ?? '');
        return;
      } on SvgCloudVersionKonflikt {
        if (versuch >= 1) rethrow;
      }
    }
  }

  Future<bool> gibtEs(String pfad) async {
    if (_ordner != null) return _datei(pfad).exists();
    return await _cloud!.verbindung.datei(pfad) != null;
  }

  /// Inhalt einer Datei, null wenn es sie nicht gibt.
  Future<Uint8List?> lesen(String pfad) async {
    if (_ordner != null) {
      final d = _datei(pfad);
      return await d.exists() ? d.readAsBytes() : null;
    }
    final v = _cloud!.verbindung;
    final d = await v.datei(pfad);
    if (d == null) return null;
    return Uint8List.fromList(await v.herunterladen(d));
  }

  /// Alle Dateien unter [vorsatz] (rekursiv) als Pfade mit „/“ wie im
  /// Datenordner, ohne Zwischendateien.
  Future<List<String>> liste(String vorsatz) async {
    final ergebnis = <String>[];
    if (_ordner != null) {
      final wurzel = _ordner.pfad(const []);
      final ordner = Directory(_ordner.pfad(vorsatz.split('/')));
      if (!await ordner.exists()) return ergebnis;
      await for (final e in ordner.list(recursive: true, followLinks: false)) {
        if (e is! File || e.path.endsWith('.tmp')) continue;
        var rel = e.path.substring(wurzel.length).replaceAll('\\', '/');
        while (rel.startsWith('/')) {
          rel = rel.substring(1);
        }
        ergebnis.add(rel);
      }
      return ergebnis;
    }
    final p = '${vorsatz.replaceAll(RegExp(r'/+$'), '')}/'.toLowerCase();
    for (final d in await _cloud!.verbindung.dateiliste()) {
      if (d.pfad.toLowerCase().startsWith(p)) ergebnis.add(d.pfad);
    }
    return ergebnis;
  }

  /// true, wenn ein Vereinslogo in `logos/` liegt (`vereinslogo.png|jpg|jpeg`).
  Future<bool> vereinslogoVorhanden() async {
    final r = RegExp(r'^logos/vereinslogo\.(png|jpe?g)$', caseSensitive: false);
    return (await liste(logoOrdner)).any(r.hasMatch);
  }
}

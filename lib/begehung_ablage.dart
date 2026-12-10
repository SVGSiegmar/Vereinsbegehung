import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:svg_datenordner/svg_datenordner.dart';

import 'app_config.dart';
import 'modelle.dart';
import 'photo_support.dart';
import 'svgcloud_anbindung.dart';

/// Bereich der Gartenbegehung im gemeinsamen Datenordner bzw. in der
/// SVGCloud (gleiche Pfade in beiden). Ablageorte laut Chat „Datensync“
/// (svg_datenordner 0.11.0):
///
/// ```
/// begehungen/<Jahr>/<Kennung>/begehung_<Geräte-Kennung>.json   Fassung je Gerät
/// begehungen/<Jahr>/<Kennung>/fotos/<Foto>.jpg                  Fotos
/// geraete/gartenbegehung/<Gerätename>.json                      letzter Abgleich
/// daten/gartenbegehung/einstellungen.json                       Standardfelder
/// logos/vereinslogo.png|jpg                                     Vereinslogo
/// ```
///
/// Jede Begehung hat einen eigenen Ordner mit ihrer Kennung (das Jahr steht in
/// der Kennung). Jedes Gerät schreibt nur seine **eigene** Fassungsdatei
/// `begehung_<Geräte-Kennung>.json`; die Datei eines anderen Geräts wird nie
/// überschrieben. Ändert ein Gerät eine Begehung eines anderen Geräts, entsteht
/// daneben seine eigene Fassung – nichts geht verloren.
class BegehungAblage {
  BegehungAblage.ordner(Datenordner ordner) : _ordner = ordner, _cloud = null;
  BegehungAblage.cloud(SvgCloudAnbindung cloud) : _cloud = cloud, _ordner = null;

  final Datenordner? _ordner;
  final SvgCloudAnbindung? _cloud;

  static const int schema = 1;
  static const String begehungen = 'begehungen';
  static const String einstellungen = 'daten/gartenbegehung/einstellungen.json';
  static const String logoOrdner = 'logos';
  static String get geraeteApp => AppConfig.current.appTitle;

  /// Ablageorte der ersten Fassung (4.3.2, vor der Abstimmung mit Datensync).
  /// Nur noch zum Verschieben.
  static const String altBegehungen = 'daten/gartenbegehung/begehungen';
  static const String altFotos = 'daten/gartenbegehung/fotos';
  static const String altGeraete = 'daten/gartenbegehung/geraete';

  /// Jahr aus der Begehungs-Kennung `<Gerät>-<JJJJMMTTHHMMSS>-<Zufall>`.
  static String jahrAusKennung(String id) {
    final t = id.split('-');
    if (t.length >= 2 && t[1].length >= 4 && RegExp(r'^\d{4}').hasMatch(t[1])) {
      return t[1].substring(0, 4);
    }
    return 'ohne_jahr';
  }

  static String begehungOrdner(String id) =>
      '$begehungen/${jahrAusKennung(id)}/$id';

  static String fassungPfad(String id, String geraeteId) =>
      '${begehungOrdner(id)}/begehung_$geraeteId.json';

  static String fotoPfad(String id, String name) =>
      '${begehungOrdner(id)}/fotos/$name';

  static final RegExp _fassungMuster =
      RegExp(r'^begehungen/[^/]+/([^/]+)/begehung_([^/]+)\.json$');

  /// Zerlegt einen Fassungs-Pfad in (Begehungs-Kennung, Geräte-Kennung);
  /// null, wenn es keine Fassungsdatei ist.
  static ({String id, String geraet})? fassungAusPfad(String pfad) {
    final m = _fassungMuster.firstMatch(pfad);
    return m == null ? null : (id: m.group(1)!, geraet: m.group(2)!);
  }

  static String geraeteDatei(String geraet) =>
      'geraete/${Datenordner.dateinameSicher(geraeteApp).toLowerCase()}/'
      '${Datenordner.dateinameSicher(geraet)}.json';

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

  /// Löscht eine Datei (nur im Ordner; die SVGCloud-Verbindung bietet kein
  /// Löschen). true, wenn gelöscht.
  Future<bool> loeschen(String pfad) async {
    if (_ordner == null) return false;
    try {
      final d = _datei(pfad);
      if (await d.exists()) await d.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Verschiebt [von] nach [nach], ohne etwas zu überschreiben.
  ///
  /// Gibt es [nach] schon, bleibt es unverändert; ist [von] genau gleich
  /// groß, gilt es als dieselbe Datei und wird (nur im Ordner) entfernt,
  /// sonst bleibt [von] liegen. In der SVGCloud wird kopiert, das alte
  /// bleibt (kein Löschen möglich). Rückgabe: true, wenn [nach] neu angelegt
  /// wurde.
  Future<bool> verschieben(String von, String nach) async {
    final ordner = _ordner;
    if (ordner != null) {
      final quelle = _datei(von);
      if (!await quelle.exists()) return false;
      final ziel = _datei(nach);
      if (await ziel.exists()) {
        if (await ziel.length() == await quelle.length()) {
          try {
            await quelle.delete();
          } catch (_) {}
        }
        return false;
      }
      await ziel.parent.create(recursive: true);
      try {
        await quelle.rename(ziel.path);
      } on FileSystemException {
        await quelle.copy(ziel.path);
        try {
          await quelle.delete();
        } catch (_) {}
      }
      return true;
    }
    if (await gibtEs(nach)) return false;
    final bytes = await lesen(von);
    if (bytes == null) return false;
    await schreiben(nach, bytes);
    return true;
  }

  /// Schreibt den Abgleich dieses Geräts (`geraete/gartenbegehung/<Name>.json`)
  /// im Format des Bausteins ([GeraeteAbgleich]); im Ordner über den
  /// Baustein selbst, in der SVGCloud mit demselben Inhalt.
  Future<void> geraeteAbgleichSchreiben({
    required String geraet,
    required int anzahl,
    required int nochNichtImOrdner,
    required DateTime zeitpunkt,
  }) async {
    final ordner = _ordner;
    if (ordner != null) {
      await GeraeteAbgleich.schreiben(
        ordner,
        app: geraeteApp,
        geraet: geraet,
        anzahl: anzahl,
        nochNichtImOrdner: nochNichtImOrdner,
        zeitpunkt: zeitpunkt,
      );
      return;
    }
    final eintrag = GeraeteAbgleich(
      app: geraeteApp,
      geraet: geraet,
      zeitpunkt: zeitpunkt,
      anzahl: anzahl,
      nochNichtImOrdner: nochNichtImOrdner,
    );
    await schreiben(
      geraeteDatei(geraet),
      utf8.encode(const JsonEncoder.withIndent('  ').convert(eintrag.toJson())),
    );
  }

  /// true, wenn ein Vereinslogo in `logos/` liegt (`vereinslogo.png|jpg|jpeg`).
  Future<bool> vereinslogoVorhanden() async {
    final r = RegExp(r'^logos/vereinslogo\.(png|jpe?g)$', caseSensitive: false);
    return (await liste(logoOrdner)).any(r.hasMatch);
  }
}

/// Was im Datenordner steht: die Begehung mit Fotos als Dateinamen (nicht
/// als Pfade des Geräts). [geraeteId] gilt, wenn die Kennung der Begehung
/// keine Geräte-Kennung enthält.
Map<String, dynamic> begehungDokument(GardenReview r, String geraeteId) {
  final json = r.toJson();
  json['photos'] = r.photos
      .map((p) => isDataImage(p) ? p : p.split(RegExp(r'[\\/]')).last)
      .toList();
  return {
    'schema': BegehungAblage.schema,
    'id': r.id,
    'geraetId': r.id.contains('-') ? r.id.split('-').first : geraeteId,
    'begehung': json,
  };
}

/// Prüfsumme eines Textes (zwei FNV-Läufe plus Länge); dient als
/// Fingerabdruck und als `pruefsumme` einer Fassung.
String pruefsummeVon(String text) =>
    '${_fnv(text, 0x811c9dc5)}${_fnv(text, 0x01234567)}${text.length}';

String _fnv(String text, int start) {
  var h = start;
  for (final b in utf8.encode(text)) {
    h ^= b;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h.toRadixString(16).padLeft(8, '0');
}

/// Fingerabdruck der Begehung, wie sie im Datenordner steht: ändert sich
/// etwas daran, muss die Begehung neu abgelegt werden.
String begehungFingerabdruck(GardenReview r, String geraeteId) =>
    pruefsummeVon(jsonEncode(begehungDokument(r, geraeteId)));

/// Fingerabdruck dessen, was im Protokoll eines Gartens steht (ohne die
/// Angaben, die aus Begehungsdatum, Verein und Teilnehmern kommen): ändert
/// sich etwas, gilt das abgelegte Protokoll als veraltet.
String protokollFingerabdruck(
  GardenReview review, {
  required DateTime datum,
  required String verein,
  required String teilnehmer,
}) {
  final text = jsonEncode({
    'g': review.toJson()
      ..remove('datum')
      ..remove('teilnehmer')
      ..remove('verein')
      ..remove('erfasstVon'),
    'd': DateFormat('yyyy-MM-dd').format(datum),
    'v': verein,
    't': teilnehmer,
  });
  return pruefsummeVon(text);
}

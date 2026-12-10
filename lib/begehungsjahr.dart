import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'begehung_ablage.dart';
import 'gartennummern.dart';
import 'modelle.dart';

/// Zustand des Begehungsjahres: welche Gärten in früheren Jahren begangen
/// wurden („im Vorjahr nicht begangen“) und seit wann das aktuelle
/// Begehungsjahr läuft („Neues Begehungsjahr beginnen“). Aus main.dart
/// ausgelagert; ohne Oberfläche, Änderungen meldet die Seite selbst
/// (`setState`).
class Begehungsjahr {
  static const String seitSchluessel = 'begehungsjahr_seit_v1';
  static const String begangenSchluessel = 'begangen_je_jahr_v1';
  static const String ordnerSchluessel = 'vorjahr_ordner_v1';

  /// Jahr → Gartennummern (ohne Leerzeichen, groß), die in diesem Jahr
  /// begangen (gespeichert) wurden. Wird beim Knopf „Neues Begehungsjahr
  /// beginnen“ auf diesem Gerät gemerkt.
  final Map<int, Set<String>> begangenJeJahr = {};

  /// Begonnen am (UTC, `yyyyMMddHHmmss`): Begehungen aus der Zeit davor werden
  /// nicht mehr aus dem Datenordner übernommen.
  String seit = '';

  /// Aus dem Datenordner gelesen: die im Vorjahr gespeicherten Gärten.
  Set<String>? ordnerBegangen;
  int ordnerJahr = 0;
  int ordnerAm = 0;
  bool laeuft = false;

  /// Das Jahr vor [heute].
  static int vorjahrVon(DateTime heute) => heute.year - 1;

  /// Vergleichsschreibweise einer Gartennummer: „42 b“ und „42B“ sind gleich.
  static String vergleichsNummer(String nummer) =>
      gartennummerVergleich(nummer);

  Future<void> laden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      seit = prefs.getString(seitSchluessel) ?? '';
      begangenJeJahr.clear();
      final roh = prefs.getString(begangenSchluessel);
      if (roh != null && roh.isNotEmpty) {
        final m = jsonDecode(roh);
        if (m is Map) {
          for (final e in m.entries) {
            final jahr = int.tryParse(e.key.toString());
            if (jahr == null || e.value is! List) continue;
            begangenJeJahr[jahr] = {
              for (final n in e.value as List) n.toString(),
            };
          }
        }
      }
      final ordner = prefs.getString(ordnerSchluessel);
      if (ordner != null && ordner.isNotEmpty) {
        final m = jsonDecode(ordner);
        if (m is Map) {
          ordnerJahr = (m['jahr'] as num?)?.toInt() ?? 0;
          ordnerAm = (m['am'] as num?)?.toInt() ?? 0;
          ordnerBegangen = {
            for (final n in (m['nummern'] as List? ?? const [])) n.toString(),
          };
        }
      }
    } catch (_) {}
  }

  Future<void> begangenSpeichern() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        begangenSchluessel,
        jsonEncode({
          for (final e in begangenJeJahr.entries)
            '${e.key}': (e.value.toList()..sort()),
        }),
      );
    } catch (_) {}
  }

  static DateTime? _zeitAus(String z) {
    if (!RegExp(r'^\d{14}$').hasMatch(z)) return null;
    return DateTime.utc(
      int.parse(z.substring(0, 4)),
      int.parse(z.substring(4, 6)),
      int.parse(z.substring(6, 8)),
      int.parse(z.substring(8, 10)),
      int.parse(z.substring(10, 12)),
      int.parse(z.substring(12, 14)),
    );
  }

  /// Zeitpunkt von „Neues Begehungsjahr beginnen“ (null, wenn noch nie).
  DateTime? seitZeit() => _zeitAus(seit);

  /// Gehört die Begehung mit dieser Kennung zum laufenden Begehungsjahr? Nur
  /// diese werden aus dem Datenordner übernommen; frühere Jahre bleiben dort
  /// als Nachweis liegen. Die Kennung enthält die Anlegezeit
  /// (`<Gerät>-<JJJJMMTTHHMMSS>-<Zufall>`); ohne lesbare Zeit gilt sie als
  /// zugehörig. Grenze: 1. Januar des laufenden Jahres oder der Zeitpunkt von
  /// „Neues Begehungsjahr beginnen“, je nachdem, was später ist.
  bool imLaufendenJahr(String id, {DateTime? heute}) {
    final t = id.split('-');
    if (t.length < 2) return true;
    final zeit = _zeitAus(t[1]);
    if (zeit == null) return true;
    var grenze = DateTime.utc((heute ?? DateTime.now()).year, 1, 1);
    final s = seitZeit();
    if (s != null && s.isAfter(grenze)) grenze = s;
    return !zeit.isBefore(grenze);
  }

  /// Gartennummern, die im [jahr] (Jahr der Anlegezeit der Begehung) in der
  /// [ablage] als gespeichert liegen; leer, wenn es für das Jahr nichts gibt.
  static Future<Set<String>> begangeneAusAblage(
    BegehungAblage ablage,
    int jahr,
  ) async {
    final dateien = await ablage.liste('${BegehungAblage.begehungen}/$jahr');
    final nummern = <String>{};
    for (final pfad in dateien) {
      if (BegehungAblage.fassungAusPfad(pfad) == null) continue;
      try {
        final bytes = await ablage.lesen(pfad);
        if (bytes == null) continue;
        final m = jsonDecode(utf8.decode(bytes));
        if (m is! Map || m['begehung'] is! Map) continue;
        final b = m['begehung'] as Map;
        final fertig =
            b['status'] == GardenStatus.finished.name ||
            (b['gespeichertAm'] ?? '').toString().isNotEmpty;
        if (!fertig) continue;
        final nr = vergleichsNummer((b['number'] ?? '').toString());
        if (nr.isNotEmpty) nummern.add(nr);
      } catch (_) {}
    }
    return nummern;
  }

  /// Liest, welche Gärten im Vorjahr begangen wurden (höchstens alle 20
  /// Stunden, ohne Verbindung gilt der gemerkte Stand). [lesen] liefert die
  /// Gartennummern des Jahres oder null, wenn der Datenordner nicht erreichbar
  /// ist. Gibt true zurück, wenn sich der gemerkte Stand geändert hat.
  Future<bool> aktualisieren({
    required Future<Set<String>?> Function(int jahr) lesen,
    bool erzwingen = false,
    DateTime? heute,
  }) async {
    if (laeuft) return false;
    final jetzt = heute ?? DateTime.now();
    final jahr = vorjahrVon(jetzt);
    final ms = jetzt.millisecondsSinceEpoch;
    if (!erzwingen && ordnerJahr == jahr && ms - ordnerAm < 20 * 3600 * 1000) {
      return false;
    }
    laeuft = true;
    try {
      final nummern = await lesen(jahr);
      if (nummern == null) return false;
      ordnerBegangen = nummern;
      ordnerJahr = jahr;
      ordnerAm = ms;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          ordnerSchluessel,
          jsonEncode({
            'jahr': jahr,
            'am': ms,
            'nummern': nummern.toList()..sort(),
          }),
        );
      } catch (_) {}
      return true;
    } catch (_) {
      return false;
    } finally {
      laeuft = false;
    }
  }

  /// Im Vorjahr begangene Gärten: gemerkt beim Jahreswechsel, im Datenordner
  /// gefunden oder hier gespeichert.
  Set<String> begangenVorjahr(
    Iterable<GardenReview> reviews,
    DateTime Function(GardenReview) datumVon, {
    DateTime? heute,
  }) {
    final vorjahr = vorjahrVon(heute ?? DateTime.now());
    final s = <String>{};
    s.addAll(begangenJeJahr[vorjahr] ?? const <String>{});
    if (ordnerJahr == vorjahr) {
      s.addAll(ordnerBegangen ?? const <String>{});
    }
    for (final r in reviews) {
      if (r.gesperrt && datumVon(r).year == vorjahr) {
        s.add(vergleichsNummer(r.number));
      }
    }
    return s;
  }

  /// Schließt das Begehungsjahr [jahr] ab: merkt die begangenen Gärten und den
  /// Zeitpunkt (ab dann gilt ein neues Begehungsjahr).
  Future<void> abschliessen({
    required int jahr,
    required Set<String> begangen,
    DateTime? jetzt,
  }) async {
    begangenJeJahr[jahr] = {...?begangenJeJahr[jahr], ...begangen};
    await begangenSpeichern();
    seit = DateFormat(
      'yyyyMMddHHmmss',
    ).format((jetzt ?? DateTime.now()).toUtc());
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(seitSchluessel, seit);
    } catch (_) {}
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:svg_datenordner/svg_datenordner.dart';

import 'svgcloud_anbindung.dart';

const MethodChannel _macOrdnerKanal = MethodChannel('svg/ordner');

/// Auf dem Mac: Freigabe für einen gewählten Ordner dauerhaft merken,
/// damit die App nach einem Neustart weiter darauf zugreifen darf.
Future<void> ordnerFreigabeMerken(String pfad) async {
  if (!(Platform.isMacOS || Platform.isIOS) || pfad.trim().isEmpty) return;
  try {
    await _macOrdnerKanal.invokeMethod<bool>('merke', {'pfad': pfad});
  } catch (_) {
    // ohne Freigabe funktioniert der Ordner bis zum nächsten Neustart
  }
}

/// „Gerät leeren“: vergisst alle gemerkten Ordnerfreigaben (nur Mac).
Future<void> ordnerFreigabenVergessen() async {
  if (!(Platform.isMacOS || Platform.isIOS)) return;
  try {
    await _macOrdnerKanal.invokeMethod<bool>('vergiss');
  } catch (_) {
    // nichts gemerkt oder nicht erreichbar: nichts zu vergessen
  }
}

/// Ergebnis von [macOrdnerZugriffHerstellen].
class MacZugriff {
  const MacZugriff(this.status, {this.pfad = '', this.fehler = ''});

  /// 'ok' (Freigabe aufgelöst), 'keinLesezeichen' (für diesen Pfad wurde nie
  /// eine Freigabe gemerkt) oder 'nichtAufloesbar' (z. B. NAS nicht verbunden;
  /// das Lesezeichen bleibt gespeichert).
  final String status;

  /// Aufgelöster Pfad des Ordners; kann vom gespeicherten Pfad abweichen
  /// (zum Beispiel „Cloud 113-1“, wenn der Einhängepunkt gewechselt hat).
  final String pfad;

  /// Fehlertext von macOS, wenn die Freigabe nicht aufgelöst werden konnte.
  final String fehler;

  bool get ok => status == 'ok';
}

/// Löst auf dem Mac die gespeicherte Ordnerfreigabe (Bookmark) für [pfad] neu
/// auf und startet den Zugriff erneut, ohne dass der Ordner neu gewählt werden
/// muss und ohne Meldung von macOS („withoutUI“). [einhaengen] = false: ein
/// nicht verbundenes Netzlaufwerk wird nicht eingehängt („withoutMounting“);
/// true: es wird still eingehängt (wie in der Kleingartenverwaltung). Auf
/// anderen Systemen immer 'ok'.
Future<MacZugriff> macOrdnerZugriffHerstellen(
  String pfad, {
  bool einhaengen = false,
  Duration zeit = const Duration(seconds: 10),
}) async {
  if (!(Platform.isMacOS || Platform.isIOS) || pfad.trim().isEmpty) return const MacZugriff('ok');
  try {
    final r = await _macOrdnerKanal
        .invokeMapMethod<String, dynamic>('verbinden', {
          'pfad': pfad,
          'einhaengen': einhaengen,
        })
        .timeout(zeit);
    if (r == null) return const MacZugriff('ok');
    return MacZugriff(
      (r['status'] ?? 'ok').toString(),
      pfad: (r['pfad'] ?? '').toString(),
      fehler: (r['fehler'] ?? '').toString(),
    );
  } on TimeoutException {
    return const MacZugriff('nichtAufloesbar', fehler: 'Zeitüberschreitung');
  } catch (_) {
    // ältere native Seite ohne diese Funktion: wie bisher weitermachen
    return const MacZugriff('ok');
  }
}

/// Verbindung zum gemeinsamen Datenordner der Kleingartenverwaltung.
///
/// Die Einstellung gilt nur für dieses Gerät (SharedPreferences) und steht
/// bewusst nicht in den Vereinsdaten: Jeder Rechner erreicht denselben Ordner
/// unter einem anderen Pfad, und eine Programmsicherung soll ihn nicht auf
/// andere Geräte übertragen.
class KgvAnbindung {
  KgvAnbindung({required this.app});

  static const _schluessel = 'svg_datenordner_einstellung_v1';

  /// Name der App, steht während des Speicherns in der Sperrdatei.
  final String app;

  DatenordnerEinstellung einstellung = DatenordnerEinstellung.nurLokal;

  /// „Mein Name auf diesem Gerät“. Geht beim Speichern als Benutzer an
  /// svg_datenordner (Schreibsperre: „belegt von <Name> (<App>)“). Ohne Namen
  /// steht der Rechnername darin. Später kann hier der Anmeldename aus
  /// `daten/benutzer.json` eingesetzt werden.
  String benutzerName = '';

  /// Zugriff auf die SVGCloud (Gerätezugang im sicheren Speicher des Systems).
  late final SvgCloudAnbindung cloud = SvgCloudAnbindung(app: app);

  /// true = Speicherort ist die SVGCloud.
  bool get istCloud => einstellung.speicherart == Speicherart.svgCloud;

  /// true = ein gemeinsamer Speicherort ist eingestellt (Ordner oder SVGCloud).
  bool get aktiv => einstellung.istGemeinsam || istCloud;

  /// Pfad des Datenordners; bei der SVGCloud leer.
  String get pfad => einstellung.istGemeinsam ? einstellung.pfad : '';

  /// Kennzeichnung des Speicherorts, z. B. um zu merken, wohin Protokolle
  /// abgelegt wurden: der Ordnerpfad oder „svgcloud“.
  String get ablageKennung =>
      istCloud ? 'svgcloud:${cloud.ordnerName}' : pfad;

  /// Ohne Netz: Der gelesene Stand stammt aus dem Zwischenspeicher.
  bool get offline => istCloud && cloud.offline;

  /// Zeitpunkt des angezeigten SVGCloud-Standes.
  DateTime? get cloudStand => cloud.stand;

  Datenordner? get ordner =>
      einstellung.istGemeinsam ? Datenordner(einstellung.pfad) : null;

  GemeinsameDaten? get daten {
    final o = ordner;
    if (o == null) return null;
    return GemeinsameDaten(o, app: app, benutzer: _benutzer());
  }

  Future<void> laden() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_schluessel);
    if (text == null || text.isEmpty) return;
    try {
      final roh = jsonDecode(text);
      if (roh is Map) {
        einstellung = DatenordnerEinstellung.fromJson(
          Map<String, dynamic>.from(roh),
        );
      }
    } catch (_) {
      einstellung = DatenordnerEinstellung.nurLokal;
    }
  }

  Future<void> setzen(String? neuerPfad) async {
    final p = neuerPfad?.trim() ?? '';
    einstellung = p.isEmpty
        ? DatenordnerEinstellung.nurLokal
        : DatenordnerEinstellung(speicherart: Speicherart.ordner, pfad: p);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schluessel, jsonEncode(einstellung.toJson()));
    if (p.isNotEmpty) await ordnerFreigabeMerken(p);
  }

  /// Speicherort SVGCloud einstellen (nach erfolgreicher Kopplung).
  Future<void> setzenCloud() async {
    einstellung = const DatenordnerEinstellung(speicherart: Speicherart.svgCloud);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schluessel, jsonEncode(einstellung.toJson()));
  }

  /// Trennt die SVGCloud: löscht nur den Zugang auf diesem Gerät (und den
  /// Zwischenspeicher), in der Cloud bleibt alles.
  Future<void> trennenCloud() async {
    await cloud.entkoppeln();
    await setzen(null);
  }

  /// Liest den aktuellen Stand. null = kein Ordner eingestellt oder noch
  /// keine app_daten.json darin. Fehler (Ordner nicht erreichbar, Datei
  /// beschädigt) werden als Exception weitergereicht.
  Future<KgvDaten?> lesen() async {
    if (istCloud) {
      if (!await cloud.gekoppelt()) throw SvgCloudNichtGekoppelt();
      return cloud.kgvLesen();
    }
    final gd = daten;
    if (gd == null) return null;
    if (!await gd.ordner.erreichbar()) {
      throw StateError('Der Datenordner ist nicht erreichbar: ${gd.ordner.wurzel}');
    }
    final stand = await gd.lesen();
    return stand == null ? null : KgvDaten(stand.daten);
  }

  /// Kurzer Text für die Einstellungen, z. B.
  /// „KGV Musteranlage e.V. · 61 Parzellen · 98 Mitglieder“.
  Future<String> status() async {
    if (!aktiv) return 'Kein Datenordner eingestellt.';
    try {
      final k = await lesen();
      if (k == null) {
        return 'Ordner erreichbar, aber daten/app_daten.json fehlt. '
            'Bitte den Datenordner der Kleingartenverwaltung wählen.';
      }
      final name = k.vereinsname.isEmpty ? 'Verein ohne Namen' : k.vereinsname;
      return '$name · ${k.gaerten.length} Parzellen · '
          '${k.mitglieder.length} Mitglieder';
    } catch (fehler) {
      return 'Nicht lesbar: ${fehler.toString().replaceFirst('Bad state: ', '')}';
    }
  }

  String _benutzer() => benutzerName.trim().isNotEmpty
      ? benutzerName.trim()
      : (Platform.environment['USER'] ??
            Platform.environment['USERNAME'] ??
            '');
}

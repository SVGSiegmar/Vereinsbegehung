import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:svg_datenordner/svg_datenordner.dart';

const MethodChannel _macOrdnerKanal = MethodChannel('svg/ordner');

/// Auf dem Mac: Freigabe für einen gewählten Ordner dauerhaft merken,
/// damit die App nach einem Neustart weiter darauf zugreifen darf.
Future<void> ordnerFreigabeMerken(String pfad) async {
  if (!Platform.isMacOS || pfad.trim().isEmpty) return;
  try {
    await _macOrdnerKanal.invokeMethod<bool>('merke', {'pfad': pfad});
  } catch (_) {
    // ohne Freigabe funktioniert der Ordner bis zum nächsten Neustart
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

  bool get aktiv => einstellung.istGemeinsam;
  String get pfad => einstellung.pfad;

  Datenordner? get ordner => aktiv ? Datenordner(einstellung.pfad) : null;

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

  /// Liest den aktuellen Stand. null = kein Ordner eingestellt oder noch
  /// keine app_daten.json darin. Fehler (Ordner nicht erreichbar, Datei
  /// beschädigt) werden als Exception weitergereicht.
  Future<KgvDaten?> lesen() async {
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

  static String _benutzer() =>
      Platform.environment['USER'] ?? Platform.environment['USERNAME'] ?? '';
}

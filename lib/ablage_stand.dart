import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'modelle.dart';

/// Gemerkter Stand der Ablage: was zuletzt im Datenordner bzw. in der
/// SVGCloud abgelegt wurde (Fingerabdrücke der Begehungen und Protokolle,
/// abgelegte Fotos). Aus main.dart ausgelagert; nur Daten und Speichern auf
/// diesem Gerät, ohne Oberfläche und ohne Verbindung.
///
/// Der Stand gilt immer nur für den Ordner, für den er gemerkt wurde
/// ([begehungOrdner], [protokollOrdner]); wechselt der Speicherort, wird er
/// verworfen.
class AblageStand {
  static const String begehungSchluessel = 'begehung_abgelegt_v2';
  static const String protokollSchluessel = 'protokoll_abgelegt_v1';

  /// Begehungs-Kennung → Fingerabdruck der zuletzt abgelegten Fassung (gilt
  /// nur für den Ordner [begehungOrdner]).
  final Map<String, String> begehungen = {};

  /// Abgelegte Fotos (`<Kennung>/<Foto>`), gilt wie [begehungen].
  final Set<String> fotos = {};
  String begehungOrdner = '';

  /// Garten → Fingerabdruck des zuletzt abgelegten Protokolls (gilt nur für
  /// den Ordner [protokollOrdner]).
  final Map<String, String> protokolle = {};
  String protokollOrdner = '';

  Future<void> begehungLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(begehungSchluessel);
      if (text == null || text.isEmpty) return;
      final m = jsonDecode(text) as Map<String, dynamic>;
      begehungOrdner = (m['ordner'] ?? '').toString();
      begehungen.clear();
      for (final e in (m['begehungen'] as Map? ?? {}).entries) {
        begehungen[e.key.toString()] = e.value.toString();
      }
      fotos
        ..clear()
        ..addAll((m['fotos'] as List? ?? []).map((e) => e.toString()));
    } catch (_) {}
  }

  Future<void> begehungSpeichern() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        begehungSchluessel,
        jsonEncode({
          'ordner': begehungOrdner,
          'begehungen': begehungen,
          'fotos': fotos.toList(),
        }),
      );
    } catch (_) {}
  }

  Future<void> protokollLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(protokollSchluessel);
      if (text == null || text.isEmpty) return;
      final m = jsonDecode(text);
      if (m is Map) {
        protokollOrdner = (m['ordner'] ?? '').toString();
        final gaerten = m['gaerten'];
        protokolle.clear();
        if (gaerten is Map) {
          for (final e in gaerten.entries) {
            protokolle[e.key.toString()] = e.value.toString();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> protokollSpeichern() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        protokollSchluessel,
        jsonEncode({'ordner': protokollOrdner, 'gaerten': protokolle}),
      );
    } catch (_) {}
  }

  /// Vergisst alle Fingerabdrücke und Fotos und löscht die gemerkten Stände
  /// auf diesem Gerät („Alles zurücksetzen“, „Neues Begehungsjahr“). Der
  /// zuletzt gemerkte Ordner bleibt stehen.
  Future<void> alleVergessen(SharedPreferences prefs) async {
    protokolle.clear();
    await prefs.remove(protokollSchluessel);
    begehungen.clear();
    fotos.clear();
    await prefs.remove(begehungSchluessel);
  }

  /// true, wenn diese Begehung mit genau diesem Inhalt im verbundenen Ordner
  /// liegt. [fingerabdruck] wird nur berechnet, wenn der Rest stimmt.
  bool begehungImOrdner(
    GardenReview r, {
    required bool ortDa,
    required String ortKennung,
    required String Function() fingerabdruck,
  }) =>
      ortDa &&
      begehungOrdner == ortKennung &&
      begehungen[r.id] == fingerabdruck();

  /// true, wenn das aktuelle Protokoll dieses Gartens im verbundenen Ordner
  /// liegt. [fingerabdruck] wird nur berechnet, wenn der Rest stimmt.
  bool protokollImOrdner(
    GardenReview review, {
    required bool verbunden,
    required String ablageKennung,
    required String Function() fingerabdruck,
  }) =>
      verbunden &&
      protokollOrdner == ablageKennung &&
      protokolle[review.number] == fingerabdruck();
}

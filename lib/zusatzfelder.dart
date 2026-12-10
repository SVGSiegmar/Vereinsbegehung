import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'modelle.dart';

/// Die frei beschreibbaren Zusatzfelder (Mängel, die der Verein selbst
/// anlegt). Aus main.dart ausgelagert.
///
/// Es gibt zwei Ablagen: die Felder in den Begehungsdaten (Sicherung) und die
/// „Vorgaben“ des Vereins, die getrennt in den Einstellungen liegen und
/// deshalb „Alles zurücksetzen“ überstehen. Nur Felder mit `isDefault` sind
/// Vorgaben.
class Zusatzfelder {
  Zusatzfelder({required this.vorgabenSchluessel});

  /// Schlüssel in SharedPreferences für die Vorgaben.
  final String vorgabenSchluessel;

  /// Die Felder selbst. Die Liste bleibt dasselbe Objekt, die Seite darf sie
  /// direkt lesen und ändern.
  final List<CustomField> felder = [];

  /// Ersetzt die Felder durch die gespeicherten Vorgaben (ohne Vorgaben:
  /// leer).
  Future<void> vorgabenLaden(SharedPreferences prefs) async {
    felder.clear();
    final raw = prefs.getString(vorgabenSchluessel);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final entry in list) {
        final map = entry as Map<String, dynamic>;
        final label = (map['label'] ?? '').toString().trim();
        if (label.isEmpty) continue;
        felder.add(
          CustomField(
            id: (map['id'] ?? label).toString(),
            label: label,
            isDefault: true,
          ),
        );
      }
    } catch (_) {}
  }

  /// Die Vorgaben als Liste für die Ablage (nur Felder mit `isDefault`).
  List<Map<String, String>> vorgabenListe() => felder
      .where((f) => f.isDefault && f.label.isNotEmpty)
      .map((f) => {'id': f.id, 'label': f.label})
      .toList();

  Future<void> vorgabenSpeichern(SharedPreferences prefs) async {
    await prefs.setString(vorgabenSchluessel, jsonEncode(vorgabenListe()));
  }

  /// Vorgaben und Felder löschen (beim Trennen vom Datenordner).
  Future<void> vorgabenVergessen(SharedPreferences prefs) async {
    await prefs.remove(vorgabenSchluessel);
    felder.clear();
  }

  /// Übernimmt die Felder aus den Sicherungsdaten; schon vorhandene
  /// (gleiche Bezeichnung) bleiben unverändert.
  void ausSicherung(List<dynamic> eintraege) {
    for (final entry in eintraege) {
      final field = CustomField.fromJson(entry as Map<String, dynamic>);
      if (field.label.isEmpty) continue;
      if (felder.any((f) => f.label == field.label)) continue;
      felder.add(field);
    }
  }

  /// Übernimmt Vorgaben aus dem Datenordner („standardfelder“); fehlende
  /// kommen als Vorgabe dazu. Gibt zurück, wie viele neu sind.
  int ausOrdner(List<dynamic> eintraege) {
    var neu = 0;
    for (final e in eintraege) {
      if (e is! Map) continue;
      final label = (e['label'] ?? '').toString().trim();
      if (label.isEmpty || felder.any((f) => f.label == label)) continue;
      felder.add(
        CustomField(
          id: (e['id'] ?? label).toString(),
          label: label,
          isDefault: true,
        ),
      );
      neu++;
    }
    return neu;
  }

  /// Zusätzliche Felder, die in Gärten angehakt sind, aber in der Feldliste
  /// fehlen, werden ergänzt (so geht beim Einlesen oder Zusammenführen von
  /// Sicherungen nichts verloren). [standardMaengel] sind die festen Mängel.
  void ausGaertenErgaenzen(
    Iterable<GardenReview> gaerten,
    Iterable<String> standardMaengel,
  ) {
    for (final review in gaerten) {
      for (final key in review.defects.keys) {
        if (standardMaengel.contains(key)) continue;
        if (felder.any((f) => f.label == key)) continue;
        felder.add(
          CustomField(
            id: '${DateTime.now().microsecondsSinceEpoch}_${felder.length}',
            label: key,
          ),
        );
      }
    }
  }
}

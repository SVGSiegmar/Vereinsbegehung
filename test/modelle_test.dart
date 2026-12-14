import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/modelle.dart';

/// Schreiben und wieder Lesen wie in der Sicherung und im Datenordner.
Map<String, dynamic> _ueberJson(Map<String, dynamic> daten) =>
    jsonDecode(jsonEncode(daten)) as Map<String, dynamic>;

void main() {
  test('ein neuer Garten ist leer und offen', () {
    final garten = GardenReview(number: '42');

    expect(garten.defects, isNotEmpty);
    expect(garten.defects.values.every((angehakt) => !angehakt), isTrue);
    expect(garten.hasContent, isFalse);
    expect(garten.status, GardenStatus.open);
    expect(garten.statusLabel, 'offen');
    expect(garten.gesperrt, isFalse);
    garten.remarkController.dispose();
  });

  test('Garten mit Mangel, Bemerkung und Fotos übersteht Sichern und Einlesen', () {
    final garten = GardenReview(number: '42 B')
      ..id = 'geraet-20261210101500-abc';
    garten.defects['Garten verwildert'] = true;
    garten.remarkController.text = 'Bauschutt hinter der Laube';
    garten.photos.add('foto1.jpg');
    garten.datum = DateTime(2026, 12, 10);
    garten.status = GardenStatus.finished;
    garten.gespeichertAm = DateTime(2026, 12, 10, 10, 30);

    final gelesen = GardenReview.fromJson(_ueberJson(garten.toJson()));

    expect(gelesen.number, '42 B');
    expect(gelesen.id, 'geraet-20261210101500-abc');
    expect(gelesen.defects['Garten verwildert'], isTrue);
    expect(gelesen.hasDefects, isTrue);
    expect(gelesen.remarkController.text, 'Bauschutt hinter der Laube');
    expect(gelesen.photos, ['foto1.jpg']);
    expect(gelesen.datum, DateTime(2026, 12, 10));
    expect(gelesen.status, GardenStatus.finished);
    expect(gelesen.gesperrt, isTrue);
    expect(gelesen.gespeichertAm, DateTime(2026, 12, 10, 10, 30));
    garten.remarkController.dispose();
    gelesen.remarkController.dispose();
  });

  test('Nachkontrolle mit Unterschrift übersteht Sichern und Einlesen', () {
    final garten = GardenReview(number: '7');
    garten.defects['Vermüllung der Parzelle'] = true;
    final nach = Nachkontrolle(datum: DateTime(2027, 5, 3), pruefer: 'A. Muster')
      ..behoben.add('Vermüllung der Parzelle')
      ..gespeichertAm = DateTime(2027, 5, 3, 9, 0);
    nach.unterschriften
      ..vereinPng = Uint8List.fromList([1, 2, 3])
      ..vereinName = 'Vorstand'
      ..prueferPng = Uint8List.fromList([4, 5]);
    garten.nachkontrollen.add(nach);

    final gelesen = GardenReview.fromJson(_ueberJson(garten.toJson()));

    expect(gelesen.nachkontrollen, hasLength(1));
    final n = gelesen.nachkontrollen.single;
    expect(n.datum, DateTime(2027, 5, 3));
    expect(n.pruefer, 'A. Muster');
    expect(n.behoben, {'Vermüllung der Parzelle'});
    expect(n.gespeichert, isTrue);
    expect(n.unterschriften.vereinPng, [1, 2, 3]);
    expect(n.unterschriften.vereinName, 'Vorstand');
    expect(n.unterschriften.prueferPng, [4, 5]);
    expect(gelesen.offeneNachkontrolle, isNull);
    garten.remarkController.dispose();
    gelesen.remarkController.dispose();
  });

  test('ältere Daten ohne neue Felder lassen sich lesen', () {
    final gelesen = GardenReview.fromJson({
      'number': ' 12a ',
      'defects': {'Beete fehlen': true},
    });

    expect(gelesen.number, '12A');
    expect(gelesen.defects['Beete fehlen'], isTrue);
    expect(gelesen.status, GardenStatus.open);
    expect(gelesen.id, '');
    expect(gelesen.nachkontrollen, isEmpty);
    expect(gelesen.unterschriften.leer, isTrue);
    gelesen.remarkController.dispose();
  });

  test('zusätzliches Feld übersteht Sichern und Einlesen', () {
    final feld = CustomField(id: '1', label: 'Wasseruhr', isDefault: true);

    final gelesen = CustomField.fromJson(_ueberJson(feld.toJson()));

    expect(gelesen.id, '1');
    expect(gelesen.label, 'Wasseruhr');
    expect(gelesen.isDefault, isTrue);
  });

  test('Nachkontrolle: unlesbares Datum nimmt den Zeitpunkt des Speicherns', () {
    final n = Nachkontrolle.fromJson({
      'datum': 'kaputt',
      'pruefer': 'A',
      'gespeichertAm': '2026-06-02T10:00:00.000',
    });

    expect(n.datum, DateTime(2026, 6, 2, 10));
    expect(n.gespeichert, isTrue);
  });

  test('Nachkontrolle: gültiges Datum bleibt, auch mit anderem Speicherzeitpunkt', () {
    final n = Nachkontrolle.fromJson({
      'datum': '2026-05-03T00:00:00.000',
      'gespeichertAm': '2026-06-02T10:00:00.000',
    });

    expect(n.datum, DateTime(2026, 5, 3));
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/kopf_unterschriften.dart';

void main() {
  final png = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);

  test('Leer: Schlüssel bleiben da, Werte sind leer', () {
    final u = KopfUnterschriften();

    expect(u.zuSicherung(), {
      'vereinSignatureName': '',
      'vereinSignatureDate': null,
      'vereinSignaturePngBase64': null,
      'prueferSignatureName': '',
      'prueferSignatureDate': null,
      'prueferSignaturePngBase64': null,
    });
  });

  test('Schreiben und wieder Lesen ergibt dasselbe', () {
    final u = KopfUnterschriften()
      ..vereinPng = png
      ..vereinName = 'Erika Muster'
      ..vereinZeit = DateTime.utc(2026, 6, 13, 9, 30)
      ..prueferPng = Uint8List.fromList([9, 8, 7])
      ..prueferName = 'Max Prüfer'
      ..prueferZeit = DateTime.utc(2026, 6, 13, 10);

    final gelesen = KopfUnterschriften()
      ..ausSicherung(jsonDecode(jsonEncode(u.zuSicherung())));

    expect(gelesen.vereinPng, png);
    expect(gelesen.vereinName, 'Erika Muster');
    expect(gelesen.vereinZeit, DateTime.utc(2026, 6, 13, 9, 30));
    expect(gelesen.prueferPng, [9, 8, 7]);
    expect(gelesen.prueferName, 'Max Prüfer');
    expect(gelesen.prueferZeit, DateTime.utc(2026, 6, 13, 10));
    expect(
      jsonEncode(gelesen.zuSicherung()),
      jsonEncode(u.zuSicherung()),
    );
  });

  test('Lesen ersetzt, was vorher gemerkt war', () {
    final u = KopfUnterschriften()
      ..vereinPng = png
      ..vereinName = 'Alt';

    u.ausSicherung({});

    expect(u.vereinPng, isNull);
    expect(u.vereinName, '');
    expect(u.prueferPng, isNull);
  });

  test('Kaputte Bilddaten und Zeiten werden zu „leer“, nichts bricht', () {
    final u = KopfUnterschriften()
      ..ausSicherung({
        'vereinSignaturePngBase64': '%%%kein-base64%%%',
        'vereinSignatureDate': 'gestern',
        'prueferSignaturePngBase64': '',
        'prueferSignatureDate': '',
      });

    expect(u.vereinPng, isNull);
    expect(u.vereinZeit, isNull);
    expect(u.prueferPng, isNull);
    expect(u.prueferZeit, isNull);
  });

  test('Alte Sicherung mit einer Unterschrift: sie zählt als Prüfer', () {
    final u = KopfUnterschriften()
      ..ausSicherung({
        'signaturePngBase64': base64Encode(png),
        'signatureName': 'Altname',
        'signatureDate': '2024-05-01T08:00:00.000Z',
      });

    expect(u.prueferPng, png);
    expect(u.prueferName, 'Altname');
    expect(u.prueferZeit, DateTime.utc(2024, 5, 1, 8));
    expect(u.vereinPng, isNull);
  });

  test('Alte Einzel-Unterschrift gilt nicht, wenn es eine Prüfer-Unterschrift gibt', () {
    final u = KopfUnterschriften()
      ..ausSicherung({
        'prueferSignaturePngBase64': base64Encode([1, 2]),
        'prueferSignatureName': 'Neu',
        'signaturePngBase64': base64Encode(png),
        'signatureName': 'Alt',
      });

    expect(u.prueferPng, [1, 2]);
    expect(u.prueferName, 'Neu');
  });

  test('Leeren setzt alles zurück', () {
    final u = KopfUnterschriften()
      ..vereinPng = png
      ..vereinName = 'A'
      ..vereinZeit = DateTime.utc(2026)
      ..prueferPng = png
      ..prueferName = 'B'
      ..prueferZeit = DateTime.utc(2026);

    u.leeren();

    expect(u.vereinPng, isNull);
    expect(u.vereinName, '');
    expect(u.vereinZeit, isNull);
    expect(u.prueferPng, isNull);
    expect(u.prueferName, '');
    expect(u.prueferZeit, isNull);
  });
}

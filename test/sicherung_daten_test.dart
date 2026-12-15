import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/kopf_unterschriften.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:gartenbegehung_app/sicherung_daten.dart';

List<ProtocolSection> _protokoll() => [
  ProtocolSection(
    title: 'Abschnitt 1',
    maxPoints: 10,
    items: [
      ProtocolItem(label: 'A', maxPoints: 5),
      ProtocolItem(label: 'B', maxPoints: 5),
    ],
  ),
  ProtocolSection(
    title: 'Abschnitt 2',
    maxPoints: 5,
    items: [ProtocolItem(label: 'C', maxPoints: 5)],
  ),
];

Map<String, dynamic> _ueberJson(Map<String, dynamic> daten) =>
    jsonDecode(jsonEncode(daten)) as Map<String, dynamic>;

Map<String, dynamic> _bauen({
  List<GardenReview>? gaerten,
  List<ProtocolSection>? protokoll,
  KopfUnterschriften? unterschriften,
  Map<String, List<String>>? fotoNamen,
}) => sicherungDatenBauen(
  app: 'gartenbegehung',
  datum: DateTime.utc(2026, 6, 13, 9),
  verein: 'Sonnenblume e. V.',
  teilnehmer: 'E. Muster, M. Prüfer',
  gesamtGaerten: 42,
  zusatzfelder: [CustomField(id: 'z1', label: 'Wespennest', isDefault: true)],
  ausgewaehlterGarten: '10A',
  kopfTag: '2026-06-13',
  kopfUnterschriften: unterschriften ?? KopfUnterschriften(),
  protokoll: protokoll ?? _protokoll(),
  gaerten: gaerten ?? [],
  fotoNamen: fotoNamen,
);

void main() {
  test('Die Schlüssel der Sicherung sind festgelegt', () {
    final daten = _bauen();

    expect(daten.keys.toList(), [
      'app',
      'datum',
      'verein',
      'teilnehmer',
      'gesamtGaerten',
      'customFields',
      'selectedGarden',
      'kopfTag',
      'vereinSignatureName',
      'vereinSignatureDate',
      'vereinSignaturePngBase64',
      'prueferSignatureName',
      'prueferSignatureDate',
      'prueferSignaturePngBase64',
      'protocolSections',
      'reviews',
    ]);
    expect(daten['app'], 'gartenbegehung');
    expect(daten['datum'], '2026-06-13T09:00:00.000Z');
  });

  test('Schreiben und wieder Lesen: Kopfdaten', () {
    final k = SicherungKopfdaten.lesen(_ueberJson(_bauen()));

    expect(k.verein, 'Sonnenblume e. V.');
    expect(k.teilnehmer, 'E. Muster, M. Prüfer');
    expect(k.gesamtGaerten, 42);
    expect(k.datum, DateTime.utc(2026, 6, 13, 9));
    expect(k.kopfTag, '2026-06-13');
    expect(k.ausgewaehlterGarten, '10A');
  });

  test('Kopfdaten: fehlende Angaben werden leer, Gartenzahl 0 bis 700', () {
    final leer = SicherungKopfdaten.lesen({});
    expect(leer.verein, '');
    expect(leer.teilnehmer, '');
    expect(leer.gesamtGaerten, 0);
    expect(leer.datum, isNull);
    expect(leer.kopfTag, '');
    expect(leer.ausgewaehlterGarten, '');

    expect(SicherungKopfdaten.lesen({'gesamtGaerten': 9999}).gesamtGaerten, 700);
    expect(SicherungKopfdaten.lesen({'gesamtGaerten': -5}).gesamtGaerten, 0);
    expect(SicherungKopfdaten.lesen({'gesamtGaerten': '120'}).gesamtGaerten, 120);
    expect(SicherungKopfdaten.lesen({'gesamtGaerten': 'viele'}).gesamtGaerten, 0);
  });

  test('Kopfdaten: unlesbares Datum und gewählter Garten in Einheitsschreibweise', () {
    final k = SicherungKopfdaten.lesen({
      'datum': 'gestern',
      'selectedGarden': ' 7  b ',
    });

    expect(k.datum, isNull);
    expect(k.ausgewaehlterGarten, '7 B');
  });

  test('Punkte gehen nach Stelle zurück ins Protokoll', () {
    final geschrieben = _protokoll();
    geschrieben[0].items[1].currentPoints = 4;
    geschrieben[1].items[0].currentPoints = 3;

    final neu = _protokoll();
    protokollPunkteLesen(_ueberJson(_bauen(protokoll: geschrieben)), neu);

    expect(neu[0].items[0].currentPoints, 0);
    expect(neu[0].items[1].currentPoints, 4);
    expect(neu[1].items[0].currentPoints, 3);
  });

  test('Punkte: fehlende Stellen bleiben, fehlende Zahlen werden 0', () {
    final neu = _protokoll();
    neu[0].items[0].currentPoints = 2;
    neu[1].items[0].currentPoints = 5;

    protokollPunkteLesen({
      'protocolSections': [
        {
          'items': [
            {'label': 'A'},
          ],
        },
      ],
    }, neu);

    expect(neu[0].items[0].currentPoints, 0);
    expect(neu[0].items[1].currentPoints, 0);
    expect(neu[1].items[0].currentPoints, 5);

    protokollPunkteLesen({}, neu);
    expect(neu[1].items[0].currentPoints, 5);
  });

  test('Punkte: zu große oder negative Werte werden begrenzt', () {
    final neu = _protokoll();

    protokollPunkteLesen({
      'protocolSections': [
        {
          'items': [
            {'currentPoints': 99},
            {'currentPoints': -3},
          ],
        },
        {
          'items': [
            {'currentPoints': 5.0},
          ],
        },
      ],
    }, neu);

    expect(neu[0].items[0].currentPoints, 5);
    expect(neu[0].items[1].currentPoints, 0);
    expect(neu[1].items[0].currentPoints, 5);
  });

  test('Gärten kommen mit allen Angaben zurück', () {
    final g = GardenReview(number: '10A')
      ..defects['Garten verwildert'] = true
      ..status = GardenStatus.finished
      ..photos.add('/x/foto1.jpg');
    g.remarkController.text = 'Hecke schneiden';

    final gelesen = gaertenAusSicherung(_ueberJson(_bauen(gaerten: [g])));

    expect(gelesen, hasLength(1));
    expect(gelesen.single.number, '10A');
    expect(gelesen.single.defects['Garten verwildert'], isTrue);
    expect(gelesen.single.status, GardenStatus.finished);
    expect(gelesen.single.remarkController.text, 'Hecke schneiden');
    expect(gelesen.single.photos, ['/x/foto1.jpg']);
    g.remarkController.dispose();
    gelesen.single.remarkController.dispose();
  });

  test('Mit Foto-Namen stehen nur die Namen drin, ohne Eintrag eine leere Liste', () {
    final a = GardenReview(number: '1')..photos.add('/pfad/a.jpg');
    final b = GardenReview(number: '2')..photos.add('/pfad/b.jpg');

    final daten = _ueberJson(
      _bauen(
        gaerten: [a, b],
        fotoNamen: {
          '1': ['a.jpg'],
        },
      ),
    );
    final gelesen = gaertenAusSicherung(daten);

    expect(gelesen[0].photos, ['a.jpg']);
    expect(gelesen[1].photos, isEmpty);
    for (final g in [a, b, ...gelesen]) {
      g.remarkController.dispose();
    }
  });

  test('Ohne Foto-Namen bleiben die vollen Pfade stehen', () {
    final a = GardenReview(number: '1')..photos.add('/pfad/a.jpg');

    final daten = _bauen(gaerten: [a]);

    expect((daten['reviews'] as List).single['photos'], ['/pfad/a.jpg']);
    a.remarkController.dispose();
  });

  test('Die Unterschriften des Kopfbereichs stehen unter den alten Schlüsseln', () {
    final u = KopfUnterschriften()
      ..vereinName = 'Erika'
      ..vereinPng = Uint8List.fromList([1, 2, 3]);

    final daten = _ueberJson(_bauen(unterschriften: u));
    final gelesen = KopfUnterschriften()..ausSicherung(daten);

    expect(daten['vereinSignatureName'], 'Erika');
    expect(daten['vereinSignaturePngBase64'], base64Encode([1, 2, 3]));
    expect(gelesen.vereinPng, [1, 2, 3]);
  });

  test('Zusatzfelder und Protokoll stehen in der Sicherung', () {
    final daten = _ueberJson(_bauen());

    expect(daten['customFields'], [
      {'id': 'z1', 'label': 'Wespennest', 'isDefault': true},
    ]);
    final abschnitte = daten['protocolSections'] as List;
    expect(abschnitte, hasLength(2));
    expect(abschnitte[0]['title'], 'Abschnitt 1');
    expect(abschnitte[0]['items'][1], {
      'label': 'B',
      'maxPoints': 5,
      'currentPoints': 0,
    });
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/begehungsakten.dart';

Map<String, dynamic> _daten(String verein, {int punkte = 0}) => {
      'app': 'vereinsbegehung',
      'verein': verein,
      'gesamtGaerten': 98,
      'protocolSections': [
        {
          'title': '1.',
          'maxPoints': 5,
          'items': [
            {'label': 'a', 'maxPoints': 5, 'currentPoints': punkte},
          ],
        },
      ],
      'reviews': [
        {'number': '12', 'checkedWithoutDefects': true},
        {'number': '14'},
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Kennung: SV-Nummer vor Name, Name ohne Sonderzeichen', () {
    expect(BegehungsAkten.kennungFuer(sv: '1', verein: 'egal'), 'sv1');
    expect(
      BegehungsAkten.kennungFuer(verein: 'KGV „Sonnenblume“ e. V.'),
      'name-kgv-sonnenblume-e-v',
    );
    expect(BegehungsAkten.kennungFuer(verein: 'Grüne Aue'), 'name-gruene-aue');
    expect(BegehungsAkten.kennungFuer(), '');
  });

  test('Parken, laden, Liste und entfernen', () async {
    final tmp = await Directory.systemTemp.createTemp('akten');
    final akten = BegehungsAkten(basisOrdner: tmp);

    await akten.parken('sv1', _daten('Abendfrieden', punkte: 4));
    await akten.parken('sv2', _daten('Am Kleinen Galgenberg'));
    // Überschreiben derselben Akte
    await akten.parken('sv1', _daten('Abendfrieden', punkte: 5));

    final geladen = await akten.laden('sv1');
    expect(geladen?['verein'], 'Abendfrieden');
    expect(await akten.laden('gibtsnicht'), isNull);

    final liste = await akten.liste();
    expect(liste.map((a) => a.kennung).toSet(), {'sv1', 'sv2'});
    final a1 = liste.firstWhere((a) => a.kennung == 'sv1');
    expect(a1.punkte, 5);
    expect(a1.gesamt, 98);
    expect(a1.begangen, 1); // nur Garten 12 hat Inhalt

    await akten.entfernen('sv2');
    expect((await akten.liste()).single.kennung, 'sv1');
    await tmp.delete(recursive: true);
  });
}

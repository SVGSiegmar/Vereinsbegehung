import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/auswertung.dart';
import 'package:gartenbegehung_app/modelle.dart';

GardenReview _garten(String nr, {List<String> maengel = const [], bool ohne = false}) {
  final g = GardenReview(number: nr);
  for (final m in maengel) {
    g.defects[m] = true;
  }
  g.checkedWithoutDefects = ohne;
  return g;
}

void main() {
  test('Gärten mit und ohne Mängel werden gezählt', () {
    final gaerten = [
      _garten('1', maengel: ['Garten verwildert']),
      _garten('2', ohne: true),
      _garten('3'),
      _garten('4', maengel: ['Beete fehlen', 'Garten verwildert']),
    ];

    expect(Auswertung.gaertenMitMaengeln(gaerten), 2);
    expect(Auswertung.gaertenOhneMaengel(gaerten), 1);
    for (final g in gaerten) {
      g.remarkController.dispose();
    }
  });

  test('Ein Garten mit Mangel zählt nie als „ohne Mängel“', () {
    final g = _garten('1', maengel: ['Garten verwildert'], ohne: true);

    expect(Auswertung.gaertenOhneMaengel([g]), 0);
    expect(Auswertung.gaertenMitMaengeln([g]), 1);
    g.remarkController.dispose();
  });

  test('Prozent: ohne Gesamtzahl 0', () {
    expect(Auswertung.prozent(3, 0), 0);
    expect(Auswertung.prozent(1, 4), 25);
  });

  test('Rundung auf eine Stelle mit deutschem Komma', () {
    expect(Auswertung.prozentDe(33.333333), '33,3');
    expect(Auswertung.prozentDe(66.666667), '66,7');
    expect(Auswertung.prozentDe(0), '0,0');
    expect(Auswertung.prozentDe(100), '100,0');
    // Gerade eben auf der Kippe: 12,25 soll 12,3 werden, nicht 12,2.
    expect(Auswertung.prozentDe(12.25), '12,3');
  });

  test('„Ohne Mängel“ ergänzt „mit Mängeln“ genau auf 100 Prozent', () {
    // 1 von 3 mit, 2 von 3 ohne: 33,3 + 66,7 = 100,0
    final mit = Auswertung.prozent(1, 3);
    final ohne = Auswertung.ohneMaengelAnzeige(gesamt: 3, mit: 1, ohne: 2);

    expect(Auswertung.prozentDe(mit), '33,3');
    expect(Auswertung.prozentDe(ohne), '66,7');
    expect(Auswertung.rund1(mit) + Auswertung.rund1(ohne), closeTo(100, 1e-9));
  });

  test('Sind nicht alle Gärten eingeteilt, gilt die einfache Prozentzahl', () {
    // 10 Gärten, 2 mit, 3 ohne, 5 noch nicht beurteilt.
    final ohne = Auswertung.ohneMaengelAnzeige(gesamt: 10, mit: 2, ohne: 3);

    expect(ohne, 30);
  });

  test('Ohne Gesamtzahl gibt es keine Prozente', () {
    expect(Auswertung.ohneMaengelAnzeige(gesamt: 0, mit: 0, ohne: 0), 0);
  });

  test('Mängelstatistik zählt je Mangel, alle Mängel kommen vor', () {
    final gaerten = [
      _garten('1', maengel: ['Garten verwildert']),
      _garten('2', maengel: ['Garten verwildert', 'Beete fehlen']),
      _garten('3'),
    ];

    final stat = Auswertung.maengelStatistik(
      gaerten,
      ['Garten verwildert', 'Beete fehlen', 'Solaranlage vorhanden'],
    );

    expect(stat, {
      'Garten verwildert': 2,
      'Beete fehlen': 1,
      'Solaranlage vorhanden': 0,
    });
    for (final g in gaerten) {
      g.remarkController.dispose();
    }
  });

  test('Mängel, die nicht in der Liste stehen, werden nicht gezählt', () {
    final g = _garten('1', maengel: ['Eigener Mangel']);

    final stat = Auswertung.maengelStatistik([g], ['Garten verwildert']);

    expect(stat, {'Garten verwildert': 0});
    g.remarkController.dispose();
  });
}

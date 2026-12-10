import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/jahresabschluss.dart';
import 'package:gartenbegehung_app/modelle.dart';

void main() {
  final datum = <String, DateTime>{};
  DateTime datumVon(GardenReview r) => datum[r.number]!;

  GardenReview garten(String nr, DateTime d, {GardenStatus status = GardenStatus.finished}) {
    datum[nr] = d;
    return GardenReview(number: nr)..status = status;
  }

  setUp(datum.clear);

  test('Ohne gespeicherte Gärten gibt es kein Abschlussjahr', () {
    expect(abschlussJahr([], datumVon), isNull);
  });

  test('Abschlussjahr ist das jüngste Jahr, egal in welcher Reihenfolge', () {
    final a = garten('1', DateTime(2025, 6, 1));
    final b = garten('2', DateTime(2026, 6, 13));
    final c = garten('3', DateTime(2024, 12, 31));

    expect(abschlussJahr([a, b, c], datumVon), 2026);
    expect(abschlussJahr([c, a, b], datumVon), 2026);
    expect(abschlussJahr([c], datumVon), 2024);
  });

  test('In Arbeit: Eintragungen, aber nicht gespeichert', () {
    final leer = GardenReview(number: '1');
    final inArbeit = GardenReview(number: '2')..defects['Garten verwildert'] = true;
    final fertig = GardenReview(number: '3')
      ..defects['Garten verwildert'] = true
      ..status = GardenStatus.finished;

    expect(gaertenInArbeit([leer, inArbeit, fertig]), 1);
    expect(gaertenInArbeit([]), 0);
    for (final g in [leer, inArbeit, fertig]) {
      g.remarkController.dispose();
    }
  });

  test('Begangen im Jahr: nur dieses Jahr, in Vergleichsschreibweise', () {
    final a = garten('42 b', DateTime(2026, 5, 2));
    final b = garten('7', DateTime(2025, 5, 2));
    final c = garten('10A', DateTime(2026, 6, 1));

    final begangen = begangeneImJahr([a, b, c], 2026, datumVon);

    expect(begangen, {'42B', '10A'});
  });

  test('Begangen im Jahr: Gärten aus dem Datenordner kommen dazu', () {
    final a = garten('1', DateTime(2026, 5, 2));

    final begangen = begangeneImJahr(
      [a],
      2026,
      datumVon,
      ausOrdner: ['1', '5', '9A'],
    );

    expect(begangen, {'1', '5', '9A'});
  });

  test('Ohne Angabe aus dem Datenordner zählen nur die eigenen', () {
    final a = garten('3', DateTime(2026, 5, 2));

    expect(begangeneImJahr([a], 2026, datumVon, ausOrdner: null), {'3'});
    expect(begangeneImJahr([a], 2027, datumVon), isEmpty);
  });
}

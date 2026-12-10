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

  group('Vorschau vor dem Jahreswechsel', () {
    String vorschau({
      int jahr = 2026,
      int gespeichert = 58,
      int imJahrBegangen = 56,
      List<String> inArbeit = const [],
      int gesamt = 60,
      bool datenordner = true,
      bool ordnerGelesen = true,
      int offen = 0,
    }) => jahresabschlussVorschau(
      jahr: jahr,
      gespeichert: gespeichert,
      imJahrBegangen: imJahrBegangen,
      inArbeit: inArbeit,
      gesamtGaerten: gesamt,
      datenordner: datenordner,
      ordnerGelesen: ordnerGelesen,
      nochNichtImOrdner: offen,
      ablageWort: 'im Datenordner',
      geraetWort: 'Gerät',
    );

    test('Alles in Ordnung: Zahlen, nichts verloren, nicht umkehrbar', () {
      final t = vorschau();

      expect(t, contains('Das Begehungsjahr 2026 wird abgeschlossen.'));
      expect(t, contains('58 gespeicherte Gärten, davon im Jahr 2026 begangen: 56.'));
      expect(t, contains('Von 60 Gärten des Vereins wurden voraussichtlich 4 Gärten nicht begangen; sie werden im neuen Jahr gekennzeichnet.'));
      expect(t, contains('Alle Begehungen liegen schon im Datenordner.'));
      expect(t, isNot(contains('Noch in Bearbeitung')));
      expect(t, contains('Im Datenordner wird nichts gelöscht'));
      expect(t, contains('lässt sich danach nicht zurücknehmen'));
    });

    test('Singular bei einem Garten', () {
      final t = vorschau(gespeichert: 1, imJahrBegangen: 1, gesamt: 2, offen: 1);

      expect(t, contains('1 gespeicherter Garten, davon im Jahr 2026 begangen: 1.'));
      expect(t, contains('1 Garten nicht begangen; er wird im neuen Jahr gekennzeichnet.'));
      expect(t, contains('1 Begehung liegt noch nicht im Datenordner und wird vorher abgelegt.'));
    });

    test('Noch nicht abgelegte Begehungen werden genannt', () {
      expect(
        vorschau(offen: 3),
        contains('3 Begehungen liegen noch nicht im Datenordner und werden vorher abgelegt.'),
      );
    });

    test('Gärten in Arbeit: Nummern und Warnung vor Verlust', () {
      final t = vorschau(inArbeit: ['4', '12A']);

      expect(
        t,
        contains('Noch in Bearbeitung (nicht gespeichert) und beim Leeren verloren: 2 Gärten (4, 12A).'),
      );
    });

    test('Viele Gärten in Arbeit werden gekürzt', () {
      final t = vorschau(inArbeit: [for (var i = 1; i <= 15; i++) '$i']);

      expect(t, contains('15 Gärten (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 … und 3 weitere)'));
    });

    test('Ohne Datenordner: Sicherung empfohlen, nichts über den Ordner', () {
      final t = vorschau(datenordner: false);

      expect(t, contains('Es ist kein Datenordner verbunden. Bitte vorher eine Sicherung erstellen.'));
      expect(t, isNot(contains('Im Datenordner wird nichts gelöscht')));
      expect(t, isNot(contains('liegen schon')));
    });

    test('Datenordner nicht lesbar: Hinweis, dass nur das Gerät gezählt ist', () {
      expect(
        vorschau(ordnerGelesen: false),
        contains('Der Datenordner war gerade nicht lesbar; gezählt sind nur die Gärten dieses Geräts.'),
      );
    });

    test('Ohne Gesamtzahl der Gärten: allgemeiner Satz statt Zahl', () {
      final t = vorschau(gesamt: 0);

      expect(t, contains('Gärten, die 2026 nicht begangen wurden, werden im neuen Jahr gekennzeichnet.'));
      expect(t, isNot(contains('voraussichtlich')));
    });

    test('Mehr begangen als Gesamtzahl: nie eine negative Zahl', () {
      final t = vorschau(gesamt: 50, imJahrBegangen: 56);

      expect(t, contains('0 Gärten nicht begangen'));
    });
  });

  test('Nummern der Gärten in Arbeit stehen in Listenreihenfolge', () {
    final a = GardenReview(number: '10')..defects['Garten verwildert'] = true;
    final b = GardenReview(number: '2')..defects['Garten verwildert'] = true;
    final c = GardenReview(number: '3')
      ..defects['Garten verwildert'] = true
      ..status = GardenStatus.finished;
    final d = GardenReview(number: '1');

    expect(gaertenInArbeitNummern([a, b, c, d]), ['2', '10']);
    for (final g in [a, b, c, d]) {
      g.remarkController.dispose();
    }
  });
}

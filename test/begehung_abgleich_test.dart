import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/begehung_abgleich.dart';
import 'package:gartenbegehung_app/modelle.dart';

void main() {
  group('geraetAbgleichFaellig', () {
    final jetzt = DateTime(2026, 12, 10, 12);

    test('Beim ersten Mal ist der Abgleich fällig', () {
      expect(geraetAbgleichFaellig(null, jetzt), isTrue);
    });

    test('Nach genau 10 Minuten noch nicht, danach ja', () {
      expect(
        geraetAbgleichFaellig(jetzt.subtract(const Duration(minutes: 10)), jetzt),
        isFalse,
      );
      expect(
        geraetAbgleichFaellig(
          jetzt.subtract(const Duration(minutes: 10, seconds: 1)),
          jetzt,
        ),
        isTrue,
      );
      expect(
        geraetAbgleichFaellig(jetzt.subtract(const Duration(minutes: 1)), jetzt),
        isFalse,
      );
    });
  });

  group('Gerätedatei nach Umbenennung', () {
    test('Merker setzt sich aus Speicherort und Gerätename zusammen', () {
      expect(geraeteMerke('ordner:/nas', 'iPad Vorstand'), 'ordner:/nas|iPad Vorstand');
    });

    test('Gleicher Speicherort, anderer Name: alte Datei löschen', () {
      final neu = geraeteMerke('ordner:/nas', 'iPad Neu');

      expect(
        alteGeraeteDatei('ordner:/nas|iPad Alt', 'ordner:/nas', neu),
        'iPad Alt',
      );
    });

    test('Gleicher Name: nichts löschen', () {
      final merke = geraeteMerke('ordner:/nas', 'iPad');

      expect(alteGeraeteDatei(merke, 'ordner:/nas', merke), isNull);
    });

    test('Anderer Speicherort oder kein Merker: nichts löschen', () {
      final neu = geraeteMerke('ordner:/nas', 'iPad');

      expect(alteGeraeteDatei('cloud:abc|iPad Alt', 'ordner:/nas', neu), isNull);
      expect(alteGeraeteDatei('', 'ordner:/nas', neu), isNull);
    });

    test('Ein Name mit senkrechtem Strich bleibt ganz erhalten', () {
      final neu = geraeteMerke('ordner:/nas', 'Neu');

      expect(
        alteGeraeteDatei('ordner:/nas|iPad | Büro', 'ordner:/nas', neu),
        'iPad | Büro',
      );
    });
  });

  group('neuesteFassung', () {
    Map<String, dynamic> fassung(String zeit, String von) => {
      'abgelegtAm': zeit,
      'fassungVon': von,
      'begehung': <String, dynamic>{},
    };

    test('Ohne Fassung gibt es keine', () {
      expect(neuesteFassung([]), isNull);
    });

    test('Die zuletzt abgelegte gewinnt, egal in welcher Reihenfolge', () {
      final a = fassung('2026-06-13T09:00:00.000', 'A');
      final b = fassung('2026-06-14T09:00:00.000', 'B');
      final c = fassung('2026-06-12T09:00:00.000', 'C');

      expect(neuesteFassung([a, b, c])!['fassungVon'], 'B');
      expect(neuesteFassung([b, a, c])!['fassungVon'], 'B');
      expect(neuesteFassung([c, a, b])!['fassungVon'], 'B');
    });

    test('Bei gleicher Zeit gilt die erste', () {
      final a = fassung('2026-06-13T09:00:00.000', 'A');
      final b = fassung('2026-06-13T09:00:00.000', 'B');

      expect(neuesteFassung([a, b])!['fassungVon'], 'A');
    });

    test('Eine Fassung ohne Zeitangabe wird nur genommen, wenn es keine andere gibt', () {
      final ohne = <String, dynamic>{'fassungVon': 'X', 'begehung': {}};
      final mit = fassung('2026-06-13T09:00:00.000', 'A');

      expect(neuesteFassung([ohne])!['fassungVon'], 'X');
      expect(neuesteFassung([ohne, mit])!['fassungVon'], 'A');
      expect(neuesteFassung([mit, ohne])!['fassungVon'], 'A');
    });
  });

  group('uebernahmeText', () {
    test('Nur Neue', () {
      expect(
        uebernahmeText(neu: 3, schonDa: 0, belegt: 0, fehlerhaft: 0, fruehere: 0),
        '3 Begehungen übernommen.',
      );
    });

    test('Eine Begehung steht im Singular, null im Plural', () {
      expect(
        uebernahmeText(neu: 1, schonDa: 0, belegt: 0, fehlerhaft: 0, fruehere: 0),
        '1 Begehung übernommen.',
      );
      expect(
        uebernahmeText(neu: 0, schonDa: 0, belegt: 0, fehlerhaft: 0, fruehere: 0),
        '0 Begehungen übernommen.',
      );
    });

    test('Alle Zusätze in fester Reihenfolge', () {
      expect(
        uebernahmeText(neu: 2, schonDa: 4, belegt: 1, fehlerhaft: 3, fruehere: 5),
        '2 Begehungen übernommen, 4 schon vorhanden, '
        '1 übersprungen (Garten hier schon erfasst), 3 nicht lesbar, '
        '5 aus früheren Jahren nicht übernommen.',
      );
    });
  });

  group('zurueckspielenGeraetHinweis', () {
    test('Ohne Begehungen auf dem Gerät gibt es keinen Hinweis', () {
      expect(
        zurueckspielenGeraetHinweis(begehungen: 0, geraetWort: 'Gerät', ablageWort: 'im Datenordner'),
        '',
      );
    });

    test('Mehrere Begehungen: bleiben, werden wieder abgelegt, Weg zurück', () {
      final t = zurueckspielenGeraetHinweis(
        begehungen: 3,
        geraetWort: 'Gerät',
        ablageWort: 'im Datenordner',
      );

      expect(t, contains('Auf diesem Gerät liegen 3 Begehungen. Sie gehören nicht zur Gesamtsicherung'));
      expect(t, contains('werden danach wieder im Datenordner abgelegt'));
      expect(t, contains('Beginn des Begehungsjahres'));
      expect(t, contains('„Gerät leeren …“'));
    });

    test('Eine Begehung steht im Singular, Tablet und SVGCloud werden eingesetzt', () {
      final t = zurueckspielenGeraetHinweis(
        begehungen: 1,
        geraetWort: 'Tablet',
        ablageWort: 'in der SVGCloud',
      );

      expect(t, contains('Auf diesem Tablet liegt 1 Begehung. Sie gehört nicht zur Gesamtsicherung'));
      expect(t, contains('Sie bleibt beim Zurückspielen unverändert und wird danach wieder in der SVGCloud abgelegt'));
      expect(t, contains('Soll auch das Tablet den Stand der Sicherung bekommen'));
    });
  });

  group('gartenErsetzbar', () {
    GardenReview garten({
      required String id,
      bool fertig = false,
      int nachkontrollen = 0,
    }) {
      final r = GardenReview(number: '7')
        ..id = id
        ..status = fertig ? GardenStatus.finished : GardenStatus.inProgress;
      for (var i = 0; i < nachkontrollen; i++) {
        r.nachkontrollen.add(
          Nachkontrolle(datum: DateTime(2026, 6, 1 + i))
            ..gespeichertAm = DateTime(2026, 6, 1 + i, 12),
        );
      }
      return r;
    }

    test('Ein nicht abgeschlossener Garten darf ersetzt werden', () {
      expect(gartenErsetzbar(garten(id: 'a'), garten(id: 'b')), isTrue);
      expect(
        gartenErsetzbar(garten(id: 'a'), garten(id: 'a', fertig: true)),
        isTrue,
      );
    });

    test('Ein abgeschlossener Garten wird nicht durch offenen ersetzt', () {
      expect(
        gartenErsetzbar(garten(id: 'a', fertig: true), garten(id: 'a')),
        isFalse,
      );
    });

    test('Eine Kopie oder ältere Fassung ersetzt ihn nie', () {
      final lokal = garten(id: 'a', fertig: true, nachkontrollen: 1);
      expect(
        gartenErsetzbar(lokal, garten(id: 'a', fertig: true, nachkontrollen: 1)),
        isFalse,
      );
      expect(
        gartenErsetzbar(lokal, garten(id: 'a', fertig: true)),
        isFalse,
      );
    });

    test('Eine andere Begehung desselben Gartens ersetzt ihn nie', () {
      expect(
        gartenErsetzbar(
          garten(id: 'a', fertig: true),
          garten(id: 'b', fertig: true, nachkontrollen: 2),
        ),
        isFalse,
      );
      expect(
        gartenErsetzbar(
          garten(id: '', fertig: true),
          garten(id: '', fertig: true, nachkontrollen: 2),
        ),
        isFalse,
      );
    });

    test('Dieselbe Begehung mit mehr Nachkontrollen ersetzt ihn', () {
      expect(
        gartenErsetzbar(
          garten(id: 'a', fertig: true),
          garten(id: 'a', fertig: true, nachkontrollen: 1),
        ),
        isTrue,
      );
    });
  });
}

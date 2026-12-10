import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/begehungsjahr.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Gartennummern werden ohne Leerzeichen und groß verglichen', () {
    expect(Begehungsjahr.vergleichsNummer('42 b'), '42B');
    expect(Begehungsjahr.vergleichsNummer(' 7 '), '7');
    expect(Begehungsjahr.vorjahrVon(DateTime(2027, 1, 3)), 2026);
  });

  test('Begehung gehört zum laufenden Jahr ab 1. Januar', () {
    final bj = Begehungsjahr();
    final heute = DateTime(2027, 3, 1);

    expect(bj.imLaufendenJahr('g1-20270105080000-abc', heute: heute), isTrue);
    expect(bj.imLaufendenJahr('g1-20261231235959-abc', heute: heute), isFalse);
    // Kennung ohne lesbare Zeit gilt als zugehörig.
    expect(bj.imLaufendenJahr('altekennung', heute: heute), isTrue);
    expect(bj.imLaufendenJahr('g1-xyz-abc', heute: heute), isTrue);
  });

  test('Nach „Neues Begehungsjahr“ zählt der spätere Zeitpunkt', () async {
    final bj = Begehungsjahr();
    await bj.abschliessen(
      jahr: 2026,
      begangen: {'1', '2'},
      jetzt: DateTime.utc(2026, 12, 10, 8, 0, 0),
    );
    final heute = DateTime(2026, 12, 11);

    expect(bj.seit, '20261210080000');
    expect(bj.imLaufendenJahr('g1-20261210070000-abc', heute: heute), isFalse);
    expect(bj.imLaufendenJahr('g1-20261210090000-abc', heute: heute), isTrue);
  });

  test('Gemerkte Jahre und Ordnerstand überstehen Neustart', () async {
    final bj = Begehungsjahr();
    await bj.abschliessen(jahr: 2026, begangen: {'1', '2B'});
    await bj.aktualisieren(
      lesen: (jahr) async => {'3'},
      heute: DateTime(2027, 2, 1),
    );

    final neu = Begehungsjahr();
    await neu.laden();

    expect(neu.begangenJeJahr[2026], {'1', '2B'});
    expect(neu.seit, bj.seit);
    expect(neu.ordnerJahr, 2026);
    expect(neu.ordnerBegangen, {'3'});
  });

  test('Vorjahr wird höchstens alle 20 Stunden neu gelesen', () async {
    final bj = Begehungsjahr();
    var gelesen = 0;
    Future<Set<String>?> lesen(int jahr) async {
      gelesen++;
      return {'1'};
    }

    final t0 = DateTime(2027, 2, 1, 8);
    expect(await bj.aktualisieren(lesen: lesen, heute: t0), isTrue);
    expect(await bj.aktualisieren(lesen: lesen, heute: t0.add(const Duration(hours: 5))), isFalse);
    expect(gelesen, 1);
    expect(await bj.aktualisieren(lesen: lesen, heute: t0.add(const Duration(hours: 21))), isTrue);
    expect(gelesen, 2);
    expect(await bj.aktualisieren(lesen: lesen, erzwingen: true, heute: t0.add(const Duration(hours: 22))), isTrue);
    expect(gelesen, 3);
  });

  test('Ohne erreichbaren Datenordner bleibt der gemerkte Stand', () async {
    final bj = Begehungsjahr();
    await bj.aktualisieren(lesen: (j) async => {'1'}, heute: DateTime(2027, 2, 1));

    final geaendert = await bj.aktualisieren(
      lesen: (j) async => null,
      erzwingen: true,
      heute: DateTime(2027, 2, 2),
    );

    expect(geaendert, isFalse);
    expect(bj.ordnerBegangen, {'1'});
    expect(bj.laeuft, isFalse);
  });

  test('Im Vorjahr begangen: gemerkt, im Ordner gefunden oder hier gespeichert', () {
    final bj = Begehungsjahr()
      ..begangenJeJahr[2026] = {'1'}
      ..ordnerBegangen = {'2'}
      ..ordnerJahr = 2026;
    final fertig = GardenReview(number: '3 a')..status = GardenStatus.finished;
    final offen = GardenReview(number: '4');

    final s = bj.begangenVorjahr(
      [fertig, offen],
      (r) => DateTime(2026, 6, 13),
      heute: DateTime(2027, 2, 1),
    );

    expect(fertig.gesperrt, isTrue);
    expect(s, {'1', '2', '3A'});
    // Ordnerstand eines anderen Jahres zählt nicht.
    bj.ordnerJahr = 2025;
    expect(
      bj.begangenVorjahr([], (r) => DateTime(2026), heute: DateTime(2027, 2, 1)),
      {'1'},
    );
    fertig.remarkController.dispose();
    offen.remarkController.dispose();
  });
}

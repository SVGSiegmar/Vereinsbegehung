import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:gartenbegehung_app/zusatzfelder.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _schluessel = 'test_vereinsfelder';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  test('Ohne gespeicherte Vorgaben sind die Felder leer', () async {
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel)
      ..felder.add(CustomField(id: 'x', label: 'Alt'));

    await z.vorgabenLaden(await prefs());

    expect(z.felder, isEmpty);
  });

  test('Nur Vorgaben werden gespeichert und wieder geladen', () async {
    final p = await prefs();
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel)
      ..felder.addAll([
        CustomField(id: '1', label: 'Wespennest', isDefault: true),
        CustomField(id: '2', label: 'Nur dieses Jahr'),
        CustomField(id: '3', label: '', isDefault: true),
      ]);

    await z.vorgabenSpeichern(p);
    final neu = Zusatzfelder(vorgabenSchluessel: _schluessel);
    await neu.vorgabenLaden(p);

    expect(neu.felder.map((f) => f.label), ['Wespennest']);
    expect(neu.felder.single.id, '1');
    expect(neu.felder.single.isDefault, isTrue);
  });

  test('Kaputt gespeicherte Vorgaben brechen nichts', () async {
    SharedPreferences.setMockInitialValues({_schluessel: 'kein json'});
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel);

    await z.vorgabenLaden(await prefs());

    expect(z.felder, isEmpty);
  });

  test('Vergessen löscht Vorgaben und Felder', () async {
    final p = await prefs();
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel)
      ..felder.add(CustomField(id: '1', label: 'A', isDefault: true));
    await z.vorgabenSpeichern(p);

    await z.vorgabenVergessen(p);

    expect(z.felder, isEmpty);
    expect(p.getString(_schluessel), isNull);
  });

  test('Aus der Sicherung: Doppelte und leere Bezeichnungen fallen weg', () {
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel)
      ..felder.add(CustomField(id: '1', label: 'A'));

    z.ausSicherung([
      {'id': '9', 'label': 'A', 'isDefault': true},
      {'id': '2', 'label': ' B ', 'isDefault': true},
      {'id': '3', 'label': ''},
    ]);

    expect(z.felder.map((f) => f.label), ['A', 'B']);
    expect(z.felder.first.isDefault, isFalse);
    expect(z.felder.last.isDefault, isTrue);
  });

  test('Aus dem Datenordner: Neue kommen als Vorgabe dazu, Anzahl stimmt', () {
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel)
      ..felder.add(CustomField(id: '1', label: 'A'));

    final neu = z.ausOrdner([
      {'id': 'x', 'label': 'A'},
      {'id': 'y', 'label': 'B'},
      {'label': 'C'},
      'kein Eintrag',
      {'label': ' '},
    ]);

    expect(neu, 2);
    expect(z.felder.map((f) => f.label), ['A', 'B', 'C']);
    expect(z.felder[1].isDefault, isTrue);
    expect(z.felder[2].id, 'C');
  });

  test('Aus den Gärten: unbekannte angehakte Mängel werden Felder', () {
    final garten = GardenReview(number: '1');
    // Die festen Mängel bringt jeder neue Garten schon mit.
    final standard = garten.defects.keys.toList();
    garten.defects['Garten verwildert'] = true;
    garten.defects['Wespennest'] = true;
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel);

    z.ausGaertenErgaenzen([garten], standard);
    z.ausGaertenErgaenzen([garten], standard);

    expect(z.felder.map((f) => f.label), ['Wespennest']);
    expect(z.felder.single.isDefault, isFalse);
    garten.remarkController.dispose();
  });

  test('Vorgabenliste nimmt nur Vorgaben mit Bezeichnung', () {
    final z = Zusatzfelder(vorgabenSchluessel: _schluessel)
      ..felder.addAll([
        CustomField(id: '1', label: 'A', isDefault: true),
        CustomField(id: '2', label: 'B'),
      ]);

    expect(z.vorgabenListe(), [
      {'id': '1', 'label': 'A'},
    ]);
  });
}

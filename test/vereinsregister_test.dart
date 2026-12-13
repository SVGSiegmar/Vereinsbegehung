import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/vereinsregister.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kleine .xlsx wie aus Excel: geteilte Texte, Zahlen, eine leere Zelle.
List<int> _xlsx() {
  const ss = '<?xml version="1.0" encoding="UTF-8"?><sst><si><t>Vereinsname</t></si>'
      '<si><t>Vereinsname-Registergericht</t></si><si><t>SV-Nummer</t></si>'
      '<si><t>VR-Nummer</t></si><si><t>Gruendungsjahr</t></si><si><t>Parzellenanzahl</t></si>'
      '<si><t>Abendfrieden e.V.</t></si>'
      '<si><r><t>Kleingärtnerverein &quot;Abendfrieden&quot;</t></r><r><t xml:space="preserve"> e. V.</t></r></si>'
      '<si><t>Am Kleinen Galgenberg e.V.</t></si></sst>';
  const sheet = '<?xml version="1.0" encoding="UTF-8"?><worksheet><sheetData>'
      '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c><c r="C1" t="s"><v>2</v></c>'
      '<c r="D1" t="s"><v>3</v></c><c r="E1" t="s"><v>4</v></c><c r="F1" t="s"><v>5</v></c></row>'
      '<row r="2"><c r="A2" t="s"><v>6</v></c><c r="B2" t="s"><v>7</v></c><c r="C2"><v>1</v></c>'
      '<c r="D2"><v>20078</v></c><c r="E2"><v>1947</v></c><c r="F2"><v>98</v></c></row>'
      '<row r="3"><c r="A3" t="s"><v>8</v></c><c r="C3"><v>2</v></c><c r="F3"><v>30.0</v></c></row>'
      '</sheetData></worksheet>';
  final a = Archive();
  for (final (name, text) in [
    ('xl/sharedStrings.xml', ss),
    ('xl/worksheets/sheet1.xml', sheet),
  ]) {
    final b = utf8.encode(text);
    a.addFile(ArchiveFile(name, b.length, b));
  }
  return ZipEncoder().encode(a);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Excel-Datei wird gelesen, Registername kommt ins Protokoll', () {
    final v = Vereinsregister.ausDatei(_xlsx(), 'Register.xlsx');
    expect(v.length, 2);
    expect(v[0].kurzname, 'Abendfrieden e.V.');
    expect(v[0].protokollName, 'Kleingärtnerverein "Abendfrieden" e. V.');
    expect(v[0].svNummer, '1');
    expect(v[0].vrNummer, '20078');
    expect(v[0].parzellen, 98);
    expect(v[0].kennzahlen, 'SV-Nr. 1 · VR 20078 · gegründet 1947');
    // Ohne Registername gilt der Kurzname; „30.0“ wird 30.
    expect(v[1].protokollName, 'Am Kleinen Galgenberg e.V.');
    expect(v[1].parzellen, 30);
    expect(v[1].registername, '');
  });

  test('CSV mit Semikolon und Anführungszeichen', () {
    const csv = 'Vereinsname;Vereinsname-Registergericht;SV-Nummer;Parzellenanzahl\n'
        'Silberhöhe e.V.;"Kleingartenverein ""Silberhöhe"" e. V.";8;58\n'
        ';;;\n';
    final v = Vereinsregister.ausDatei(utf8.encode(csv), 'liste.csv');
    expect(v.single.protokollName, 'Kleingartenverein "Silberhöhe" e. V.');
    expect(v.single.parzellen, 58);
  });

  test('Ohne Spalte Vereinsname gibt es eine verständliche Meldung', () {
    expect(
      () => Vereinsregister.ausZeilen([
        ['Irgendwas', 'Anzahl'],
        ['x', '1'],
      ]),
      throwsFormatException,
    );
  });

  test('Sortierung nach SV-Nummer, Suche, Zuordnung über den Namen', () async {
    final r = Vereinsregister('test_register');
    r.vereine = Vereinsregister.ausZeilen([
      ['Vereinsname', 'SV-Nummer'],
      ['Zehn e.V.', '10'],
      ['Zwei e.V.', '2'],
    ]);
    expect(r.vereine.map((v) => v.svNummer), ['2', '10']);
    expect(r.suchen('zehn').single.svNummer, '10');
    expect(r.suchen('2').single.kurzname, 'Zwei e.V.');
    expect(r.zuName('Zwei e.V.')?.svNummer, '2');
    expect(r.zuName('Unbekannt'), isNull);

    await r.speichern();
    final neu = Vereinsregister('test_register');
    await neu.laden();
    expect(neu.vereine.length, 2);
  });

  test('Personenkreis: Auswahl wird zum Teilnehmer-Text und zurück', () async {
    final k = Personenkreis('test_personen')
      ..personen = [
        const Person('Andreas Klemmstein', 'Vorsitzender'),
        const Person('Siegmar Ebert'),
        const Person('Stephanie Schelenz'),
      ];
    final text = k.teilnehmerText({'Siegmar Ebert', 'Andreas Klemmstein'});
    expect(text, 'Andreas Klemmstein (Vorsitzender), Siegmar Ebert');
    expect(k.imText(text), {'Andreas Klemmstein', 'Siegmar Ebert'});

    await k.speichern();
    final neu = Personenkreis('test_personen');
    await neu.laden();
    expect(neu.personen[0].funktion, 'Vorsitzender');
  });
}

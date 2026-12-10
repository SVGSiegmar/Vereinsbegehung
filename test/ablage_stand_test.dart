import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/ablage_stand.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Begehungsstand übersteht Neustart', () async {
    final a = AblageStand()
      ..begehungOrdner = 'ordner:/daten'
      ..begehungen['g1-20261210080000-x'] = 'fp1'
      ..fotos.add('g1-20261210080000-x/foto.jpg');
    await a.begehungSpeichern();

    final b = AblageStand();
    await b.begehungLaden();

    expect(b.begehungOrdner, 'ordner:/daten');
    expect(b.begehungen, {'g1-20261210080000-x': 'fp1'});
    expect(b.fotos, {'g1-20261210080000-x/foto.jpg'});
  });

  test('Protokollstand übersteht Neustart', () async {
    final a = AblageStand()
      ..protokollOrdner = 'ordner:/daten'
      ..protokolle['42B'] = 'fp2';
    await a.protokollSpeichern();

    final b = AblageStand();
    await b.protokollLaden();

    expect(b.protokollOrdner, 'ordner:/daten');
    expect(b.protokolle, {'42B': 'fp2'});
  });

  test('Ohne gespeicherten Stand bleibt alles leer', () async {
    final a = AblageStand();
    await a.begehungLaden();
    await a.protokollLaden();

    expect(a.begehungen, isEmpty);
    expect(a.fotos, isEmpty);
    expect(a.protokolle, isEmpty);
    expect(a.begehungOrdner, '');
  });

  test('Alles vergessen leert Stände und löscht sie auf dem Gerät', () async {
    final a = AblageStand()
      ..begehungOrdner = 'o'
      ..begehungen['x'] = '1'
      ..fotos.add('x/f.jpg')
      ..protokolle['1'] = '2';
    await a.begehungSpeichern();
    await a.protokollSpeichern();

    await a.alleVergessen(await SharedPreferences.getInstance());
    final neu = AblageStand();
    await neu.begehungLaden();
    await neu.protokollLaden();

    expect(a.begehungen, isEmpty);
    expect(a.fotos, isEmpty);
    expect(a.protokolle, isEmpty);
    expect(neu.begehungen, isEmpty);
    expect(neu.protokolle, isEmpty);
  });

  test('Begehung liegt im Ordner nur bei gleichem Ort und gleichem Fingerabdruck', () {
    final r = GardenReview(number: '1')..id = 'g1-20261210080000-x';
    final a = AblageStand()
      ..begehungOrdner = 'ort1'
      ..begehungen[r.id] = 'fp';
    bool drin({bool ortDa = true, String ort = 'ort1', String fp = 'fp'}) =>
        a.begehungImOrdner(r, ortDa: ortDa, ortKennung: ort, fingerabdruck: () => fp);

    expect(drin(), isTrue);
    expect(drin(ortDa: false), isFalse);
    expect(drin(ort: 'ort2'), isFalse);
    expect(drin(fp: 'anders'), isFalse);
    r.remarkController.dispose();
  });

  test('Protokoll liegt im Ordner nur bei Verbindung, gleichem Ort und gleichem Fingerabdruck', () {
    final r = GardenReview(number: '42B');
    final a = AblageStand()
      ..protokollOrdner = 'ort1'
      ..protokolle['42B'] = 'fp';
    bool drin({bool verbunden = true, String ort = 'ort1', String fp = 'fp'}) =>
        a.protokollImOrdner(r, verbunden: verbunden, ablageKennung: ort, fingerabdruck: () => fp);

    expect(drin(), isTrue);
    expect(drin(verbunden: false), isFalse);
    expect(drin(ort: 'ort2'), isFalse);
    expect(drin(fp: 'anders'), isFalse);
    r.remarkController.dispose();
  });

  test('Der Fingerabdruck wird nur berechnet, wenn der Rest stimmt', () {
    final r = GardenReview(number: '1')..id = 'x';
    final a = AblageStand()..begehungOrdner = 'ort1';
    var berechnet = 0;

    a.begehungImOrdner(
      r,
      ortDa: false,
      ortKennung: 'ort1',
      fingerabdruck: () {
        berechnet++;
        return '';
      },
    );

    expect(berechnet, 0);
    r.remarkController.dispose();
  });
}

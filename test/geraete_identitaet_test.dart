import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/geraete_identitaet.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Zufallskennungen sind verschieden und nur Ziffern und Kleinbuchstaben', () {
    final a = GeraeteIdentitaet.zufallsKennung();
    final b = GeraeteIdentitaet.zufallsKennung();

    expect(a, matches(RegExp(r'^[0-9a-z]{9,}$')));
    expect(a, isNot(b));
  });

  test('Erster Start vergibt Kennung und Namen, zweiter Start behält sie', () async {
    final erster = GeraeteIdentitaet();
    await erster.laden('Tablet');

    expect(erster.id, isNotEmpty);
    expect(erster.name, isNotEmpty);

    final zweiter = GeraeteIdentitaet();
    await zweiter.laden('Tablet');

    expect(zweiter.id, erster.id);
    expect(zweiter.name, erster.name);
  });

  test('Gerätename ändern, leer lässt die Vorgabe zurückkehren', () async {
    final g = GeraeteIdentitaet();
    await g.laden('Tablet');

    expect(await g.nameSetzen('  Heikes iPad ', 'Tablet'), isTrue);
    expect(g.name, 'Heikes iPad');
    expect(await g.nameSetzen('Heikes iPad', 'Tablet'), isFalse);

    expect(await g.nameSetzen('', 'Tablet'), isTrue);
    expect(g.name, isNot('Heikes iPad'));
    expect(g.name, isNotEmpty);

    final neu = GeraeteIdentitaet();
    await neu.laden('Tablet');
    expect(neu.name, g.name);
  });

  test('Begehungskennung enthält Geräte-Kennung, UTC-Zeit und Zufall', () {
    final g = GeraeteIdentitaet()..id = 'abc123xyz';

    final kennung = g.neueBegehungsId(
      jetzt: DateTime.utc(2026, 12, 10, 8, 5, 3),
      zufall: Random(1),
    );

    expect(kennung, matches(RegExp(r'^abc123xyz-20261210080503-[0-9a-z]+$')));
  });

  test('Eine Begehung gehört dem Gerät, das ihre Kennung vergeben hat', () {
    final g = GeraeteIdentitaet()..id = 'abc';
    final meine = GardenReview(number: '1')..id = 'abc-20261210080503-x';
    final fremde = GardenReview(number: '2')..id = 'abcd-20261210080503-x';
    final ohne = GardenReview(number: '3');

    expect(g.istMeine(meine), isTrue);
    expect(g.istMeine(fremde), isFalse);
    expect(g.istMeine(ohne), isFalse);
    for (final r in [meine, fremde, ohne]) {
      r.remarkController.dispose();
    }
  });

  test('Mein Name wird gespeichert, getrimmt gelesen und nur einmal erfragt', () async {
    final g = GeraeteIdentitaet();

    expect(await g.nameErstmalsErfragen(), isTrue);
    expect(await g.nameErstmalsErfragen(), isFalse);

    await g.meinNameSpeichern('Heike Sommer');
    final neu = GeraeteIdentitaet();
    await neu.meinNameLaden();

    expect(neu.meinName, 'Heike Sommer');
  });

  test('Ohne lesbare Merker gilt eine Kennung nur für diese Sitzung', () {
    final g = GeraeteIdentitaet()..notfall('Tablet');

    expect(g.id, isNotEmpty);
    expect(g.name, 'Tablet');
  });
}

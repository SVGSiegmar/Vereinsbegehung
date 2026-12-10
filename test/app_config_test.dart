import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/app_config.dart';

void main() {
  test('Vereinsbegehung ist die Ausgabe des Stadtverbands mit Punkten', () {
    final brand = AppConfig.current;

    expect(brand.profile, 'vereinsbegehung');
    expect(brand.appTitle, 'Vereinsbegehung');
    expect(brand.organizationName,
        'Stadtverband der Gartenfreunde Halle/Saale e. V.');
    expect(brand.logoAsset, 'assets/branding/halle_saale.png');
    expect(brand.includeClubRating, isTrue);
    expect(brand.verbandsAusgabe, isTrue);
    expect(brand.nutzer, 'Stadtverband');
    expect(brand.sicherungsKennung, 'vereinsbegehung');
    expect(brand.storageKey, isNot('gartenbegehung_halle_vereine_data'));
    expect(brand.updateAppNummer, isEmpty);
  });

  test('die Gartenbegehung bleibt unverändert beschreibbar', () {
    final garten = AppConfig.forProfile('halle_vereine');
    expect(garten.appTitle, 'Gartenbegehung');
    expect(garten.includeClubRating, isFalse);
    expect(garten.verbandsAusgabe, isFalse);
    expect(garten.nutzer, 'Verein');
    expect(garten.sicherungsKennung, 'gartenbegehung');
    expect(garten.updateAppNummer, '6381');
  });

  test('unbekannte Profilnamen ergeben die Vereinsbegehung', () {
    expect(AppConfig.forProfile('irgendwas').profile, 'vereinsbegehung');
  });
}

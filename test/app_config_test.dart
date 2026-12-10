import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/app_config.dart';

void main() {
  test('Halle-Vereinsfassung verwendet nur das Halle-Branding', () {
    final brand = AppConfig.current;

    expect(brand.profile, 'halle_vereine');
    expect(brand.appTitle, 'Gartenbegehung');
    expect(brand.organizationName,
        'Stadtverband der Gartenfreunde Halle/Saale e. V.');
    expect(brand.logoAsset, 'assets/branding/halle_saale.png');
    expect(brand.includeClubRating, isFalse);
    expect(brand.sicherungsKennung, 'gartenbegehung');
  });

  test('das Paket bleibt unabhängig von externen Profilnamen', () {
    expect(AppConfig.forProfile('halle_vereine').profile, 'halle_vereine');
  });
}

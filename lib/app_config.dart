class AppBrand {
  const AppBrand({
    required this.profile,
    required this.appTitle,
    required this.organizationName,
    required this.logoAsset,
    required this.storageKey,
    required this.backupFilePrefix,
    required this.includeClubRating,
  });

  final String profile;
  final String appTitle;
  final String organizationName;
  final String logoAsset;
  final String storageKey;
  final String backupFilePrefix;
  final bool includeClubRating;
}

class AppConfig {
  AppConfig._();

  static const String profile = String.fromEnvironment(
    'APP_PROFILE',
    defaultValue: 'halle_vereine',
  );

  static const AppBrand _halleVereine = AppBrand(
    profile: 'halle_vereine',
    appTitle: 'Gartenbegehung für Vereine',
    organizationName: 'Stadtverband der Gartenfreunde Halle/Saale e. V.',
    logoAsset: 'assets/branding/halle_saale.png',
    storageKey: 'gartenbegehung_halle_vereine_data',
    backupFilePrefix: 'gartenbegehung_halle_vereine',
    includeClubRating: false,
  );

  static AppBrand get current => _halleVereine;

  // This source package intentionally contains only the Halle club edition.
  static AppBrand forProfile(String profile) => _halleVereine;
}

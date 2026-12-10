class AppBrand {
  const AppBrand({
    required this.profile,
    required this.appTitle,
    required this.organizationName,
    required this.logoAsset,
    required this.storageKey,
    required this.backupFilePrefix,
    required this.sicherungsKennung,
    required this.includeClubRating,
    this.verbandsAusgabe = false,
    this.updateAppNummer = '',
  });

  final String profile;
  final String appTitle;
  final String organizationName;
  final String logoAsset;
  final String storageKey;
  final String backupFilePrefix;

  /// Steht in jeder Sicherung (`backup.json`, Schlüssel `app`). Verhindert, dass
  /// die Sicherung der anderen Ausgabe (Gartenbegehung bzw. Vereinsbegehung)
  /// eingespielt wird. Sicherungen ohne diesen Eintrag gelten als eigene.
  final String sicherungsKennung;
  final bool includeClubRating;

  /// true: Ausgabe für den Stadtverband (Vereinsbegehung). Der Nutzer ist der
  /// Verband, der einen Verein nach dem anderen begeht. Dann entfallen alle
  /// Teile, die einen Verein als Nutzer ansprechen: gemeinsamer Datenordner
  /// bzw. SVGCloud des Vereins (es gilt immer „Nur auf diesem Gerät“),
  /// Vereinslogo auf den PDFs (immer das Logo des Stadtverbands),
  /// „Neues Begehungsjahr“ und die Markierung „im Vorjahr nicht begangen“
  /// (die Gartennummern verschiedener Vereine sind nicht vergleichbar).
  final bool verbandsAusgabe;

  /// Nummer der App auf der Website des Stadtverbands für die Update-Prüfung
  /// (Android und Windows). Leer: keine Update-Prüfung.
  final String updateAppNummer;

  /// Wer die App nutzt, für Texte: „Verein“ bzw. „Stadtverband“.
  String get nutzer => verbandsAusgabe ? 'Stadtverband' : 'Verein';
}

class AppConfig {
  AppConfig._();

  static const String profile = String.fromEnvironment(
    'APP_PROFILE',
    defaultValue: 'vereinsbegehung',
  );

  /// Gartenbegehung für die Vereine (Repo SVGSiegmar/Gartenbegehung). Steht
  /// hier nur, damit beide Ausgaben dieselbe Datei nutzen können.
  static const AppBrand _halleVereine = AppBrand(
    profile: 'halle_vereine',
    appTitle: 'Gartenbegehung',
    organizationName: 'Stadtverband der Gartenfreunde Halle/Saale e. V.',
    logoAsset: 'assets/branding/halle_saale.png',
    storageKey: 'gartenbegehung_halle_vereine_data',
    backupFilePrefix: 'gartenbegehung',
    sicherungsKennung: 'gartenbegehung',
    includeClubRating: false,
    updateAppNummer: '6381',
  );

  /// Vereinsbegehung des Stadtverbands: der Verband begeht die Vereine und
  /// bewertet sie mit dem Punkteprotokoll (100 Punkte).
  static const AppBrand _vereinsbegehung = AppBrand(
    profile: 'vereinsbegehung',
    appTitle: 'Vereinsbegehung',
    organizationName: 'Stadtverband der Gartenfreunde Halle/Saale e. V.',
    logoAsset: 'assets/branding/halle_saale.png',
    storageKey: 'vereinsbegehung_data',
    backupFilePrefix: 'vereinsbegehung',
    sicherungsKennung: 'vereinsbegehung',
    includeClubRating: true,
    verbandsAusgabe: true,
    // Noch kein Eintrag auf der Website: Update-Prüfung aus.
    updateAppNummer: '',
  );

  static AppBrand get current => forProfile(profile);

  static AppBrand forProfile(String profile) =>
      profile == 'halle_vereine' ? _halleVereine : _vereinsbegehung;
}

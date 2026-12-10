# Vereinsbegehung – Stadtverband der Gartenfreunde Halle/Saale e. V.

Die Vereinsbegehung ist die Ausgabe der **Gartenbegehung** für den Stadtverband:
Der Verband begeht einen Verein nach dem anderen und bewertet ihn mit dem
Punkteprotokoll (100 Punkte). Rechteinhaber ist der Stadtverband der
Gartenfreunde Halle/Saale e. V.

Der Quellcode ist ein Abzweig von
[SVGSiegmar/Gartenbegehung](https://github.com/SVGSiegmar/Gartenbegehung)
(mit dessen ganzer Geschichte). Unterschiede zur Gartenbegehung stehen fast
nur in `lib/app_config.dart` (Ausgabe `vereinsbegehung`, Schalter
`verbandsAusgabe`) und in den Kennungen der Plattformen. Siehe
`MERKZETTEL_Vereinsbegehung.md`.

## Kennungen

| Plattform | Kennung |
|---|---|
| iOS und macOS | `de.sv-gartenfreunde-halle.vereinsbegehung` |
| Android | `de.sv_gartenfreunde_halle.vereinsbegehung` (Flavor `halleVereine`) |
| Windows | `vereinsbegehung.exe`, eigene Installer-AppId |
| Speicher/Sicherung | `vereinsbegehung_data`, Sicherungskennung `vereinsbegehung` |

## Bauen

```text
flutter pub get
flutter analyze
flutter test
flutter run -d macos
```

- **macOS / iOS:** `flutter build macos --release` bzw. `flutter build ios --release`, dann in Xcode (Team 89PUGNH747) Archive und Upload. Vor jedem Archive `flutter clean` und `flutter pub get`.
- **Android und Windows:** GitHub Actions › „Windows und Android bauen“ › „Run workflow“. Ein Tag `v1.0.0` legt zusätzlich ein GitHub-Release an.
- **Android von Hand:** `flutter build apk --release --flavor halleVereine`

Die Android-Signierung (`android/key.properties`, `android/*.jks`) liegt nie im
Repo. Für GitHub Actions müssen im Repo die Secrets `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` und `ANDROID_KEY_ALIAS`
eingetragen sein.

## Änderungen der Gartenbegehung übernehmen

```text
git fetch upstream
git merge upstream/main
```

Konflikte entstehen erwartbar nur bei `pubspec.yaml` (Version),
`lib/app_config.dart`, den Plattform-Kennungen, den App-Symbolen und dem
Anfang des Handbuchs: dort jeweils die Fassung der Vereinsbegehung behalten.

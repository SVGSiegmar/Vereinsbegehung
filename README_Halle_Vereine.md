# Gartenbegehung für Vereine – Halle/Saale

Dieser Ordner enthält den Flutter-Quellcode ausschließlich für **Halle Vereine ohne Bewertung**.

Enthalten sind:

- Flutter/Dart-Quellcode und Abhängigkeiten (`pubspec.yaml` und `pubspec.lock`)
- Android-Projekt einschließlich Release-Signierung
- iOS-Projekt für Xcode
- Halle-Logo für App, Android und iOS
- Tests und Prüfwerkzeuge
- AGB, Datenschutz-, Haftungs- und Nutzungshinweise direkt in der App

## Android (Windows oder macOS/Linux)

Flutter installieren und anschließend im Ordner dieses Projekts ausführen:

```text
flutter pub get
flutter build apk --release --flavor halleVereine --dart-define=APP_PROFILE=halle_vereine
```

Die fertige APK liegt anschließend unter:

```text
build\app\outputs\apk\halleVereine\release\app-halleVereine-release.apk
```

Die Datei `android/gartenbegehung-release.jks` und `android/key.properties` gehören zusammen und müssen für spätere Updates sicher aufbewahrt werden. Den Keystore niemals löschen oder öffentlich weitergeben.

## iPhone/iPad (macOS erforderlich)

```text
flutter pub get
cd ios
pod install
open Runner.xcworkspace
```

In Xcode anschließend unter **Signing & Capabilities** das eigene Apple-Developer-Team auswählen. Apple-Zertifikate und Provisioning-Profile können nicht im Quellcode-Ordner mitgeliefert werden.

Für einen Flutter-Release-Build:

```text
flutter build ios --release --dart-define=APP_PROFILE=halle_vereine
```

Die iOS-Bundle-ID ist bereits auf `de.andre.klemmstein.gartenbegehung.hallevereine` gesetzt. Die App zeigt keine Bewertung/Punkteprotokoll-Ansicht.

## Rechtliche Angaben

In der App sind allgemeine AGB-, Datenschutz-, Haftungs- und Nutzungshinweise hinterlegt. Verantwortliche/Rechteinhaber sind **Andreas Klemmstein und Stephanie Schelenz**.

Vor einer öffentlichen oder geschäftlichen Veröffentlichung müssen die konkrete Anschrift und E-Mail-Adresse des Anbieters ergänzt und die Texte rechtlich geprüft werden.

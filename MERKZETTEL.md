# Gartenbegehung – Phase 2: Stand 18.11.2026 (Ergänzung zu „ipad-portierung-analyse.md")

Dieses Dokument ergänzt die Analyse um alles, was nach dem 16.11.2026 abend dazukam. Aktiver Arbeitsordner (Mac): `/Users/siegmarebert/X-Code-Projekte/Gartenbegehung/Flutter_Halle_Vereine_ohne_Bewertung/` (Repo: github.com/SVGSiegmar/Gartenbegehung, Branch `main`). Die alten Ordner `~/Gartenbegehung-App` und `~/Downloads/Gartenbegehung_Halle_Vereine_ohne_Bewertung_Quellcode` gibt es nicht mehr.

## Merkzettel (18.11.2026) – bitte zuerst lesen

- **Fehler bei den neuen Vereinsfeldern (gemeldet von Siegmar mit Screenshot):** Ein neu angelegtes Feld („Feld hinzufügen", Bezeichnung z. B. „zweiten überdachten Sitzbereich", Haken „Als Standard für diesen Verein merken" gesetzt) lässt sich nicht speichern. Beobachtung laut Siegmar: Die neuen Felder werden deshalb „darüber eingereiht", d. h. sie erscheinen oberhalb statt dauerhaft an ihrer Stelle. Das genaue Fehlerbild (Inhalt weg nach Neustart? Standard kommt nach „Alles zurücksetzen" nicht zurück? Reihenfolge der Felder?) ist noch nicht geklärt – beim nächsten Mal mit Siegmar nachstellen: Feld anlegen, Bezeichnung und Inhalt eintragen, App schließen und neu öffnen, dann „Alles zurücksetzen" und prüfen. Zu prüfen im Code: `CustomField`, `_saveData`, `_saveCustomFieldDefaults`, `_applyDefaultCustomFields`, `_applyBackupData` (alles in `lib/main.dart`). Der Code wurde nie kompiliert oder auf einem Gerät getestet. Im Screenshot zeigt das Inhaltsfeld die Bezeichnung als Beschriftung, solange es leer ist (Absicht, kein Fehler).
- **Kein paralleles Bauen jetzt:** Es wird gerade parallel an den gemeinsamen Datenordnern gearbeitet (gemeinsamer Speicherort der vier Apps, Projekt „Datensynchronisierung von 4 Apps"). Deshalb darf zeitgleich nicht gebaut werden (kein `flutter clean`/`flutter build`, kein Archive, kein neuer Workflow-Lauf, keine Änderungen am Projektordner), bis das geklärt ist. Der Fehler oben wird danach behoben.
- Bis dahin gilt: Build 43 liegt bei Apple (iOS und macOS), APK und Windows-Installer sind gebaut. Die Vereinsfelder in diesem Stand also nicht als verlässlich weitergeben.

## Ergänzung 18.11.2026 (Projekt „Datensynchronisierung von 4 Apps“)

- **Commit f1aa958:** Garten-Auswahl hebt geprüfte Gärten hervor (fertig = hellgrün mit Häkchen, in Bearbeitung = hellorange, ausgewählt = dunkelgrün; kein Auswahl-Häkchen mehr). Version wird per `package_info_plus` aus der `pubspec.yaml` gelesen (Startbild, Rechtstext, PDF-Fußzeile) – bei Updates nur noch `version:` ändern. Auf dem Mac gebaut und gesehen.
- **Datenordner-Anbindung 4.2.0 (committet 18.11.2026):** Karte „Kleingartenverwaltung“ oben im Begehungs-Reiter – Datenordner wählen (Mac: Freigabe dauerhaft über Ordner-Lesezeichen), „Verein und Gärten laden“ (Vereinsname, Gesamtzahl, alle Gartennummern; Erfasstes bleibt), „PDFs im Datenordner ablegen“ (`dokumente/Begehung/Parzelle <Nr>/Begehung_<Nr>_<JJJJ-MM-TT>.pdf`, gleicher Tag ersetzt). Die Gartenbegehung liest `app_daten.json` nur und schreibt dort nie – keine Schreibsperre nötig. Getestet: 6 Protokolle im Testdatenordner abgelegt. Abgelegt wird jeder Garten mit Inhalt, auch „in Bearbeitung“ (so gewollt).
- `package_info_plus` steht jetzt unter `dependencies` (im Commit f1aa958 versehentlich unter `dev_dependencies` – dort fehlt es in Release-Builds).
- Offen: Datenordner auf iPad/Android/Windows testen (Ordnerauswahl dort eingeschränkt).
- `pubspec.yaml` steht auf `4.2.0+44`.
- Der Vereinsfelder-Fehler (Merkzettel unten) ist weiterhin offen.

## Versionen bei Apple

- **4.1.0 (42)**: iOS hochgeladen, macOS (Direct Distribution und App Store Connect) hochgeladen und in Prüfung. Enthält Nachkontrolle, Rechte-Text, neue Reiter-Leiste, macOS-Fenster.
- **4.1.0 (43)**: von Siegmar am 17.11.2026 für iOS und macOS bei Apple eingereicht. Enthält zusätzlich die Änderungen unten (neue Mängel, Vereinsfelder, Fotokorrektur, neue Optik). Android-APK und Windows-Installer wurden über den GitHub-Workflow „Windows und Android bauen" ebenfalls erzeugt.

## Apple-Prüffehler und Korrekturen (16.11.2026)

- macOS: `LSApplicationCategoryType` in der Info.plist ergänzt; Hardened Runtime für Direct Distribution.
- iOS „Multiple commands produce …/.app": `PRODUCT_NAME = "$(TARGET_NAME)"` in `ios/Runner.xcodeproj/project.pbxproj` (drei Stellen), Produktreferenz `Runner.app`.
- Apple-Fehler 90683: `NSPhotoLibraryUsageDescription` in iOS-Info.plist ergänzt (Build 42).
- `ITSAppUsesNonExemptEncryption = false` in beiden Info.plist (iOS und macOS). Hinweis: Backups sind ein normales ZIP ohne Passwortschutz.
- Xcode zeigt sonst alte Version: vor Archive immer `flutter clean`, `flutter pub get`, `flutter build ios|macos --release`.

## Änderungen für Build 43 (17.11.2026, alle committet und gepusht)

- **Vier neue Mängel** am Ende der Mängelliste: „flächig mit Wurzelunkräutern verkrautete Gemüsebeete", „verkrautete Flächen vor der Parzelle", „keine Bewirtschaftung von Gemüsebeeten", „blühende und aussamende Wildvegetation (z.B. Baumsämlinge, Wildpflanzen, Unkräuter,….)". Die Liste steht an zwei Stellen in `lib/main.dart` (`_defectFields` und Konstruktor von `GardenReview`); neue Mängel müssen in beiden ergänzt werden. Alte Daten bleiben lesbar. Auf dem Mac in der App sichtbar bestätigt (Screenshot).
- **Fotos** in der App im richtigen Seitenverhältnis (Breite 640, `BoxFit.contain`), Siegmar bestätigt: passt.
- **Zuschaltbare Vereinsfelder** (Idee von Siegmar, Andreas per E-Mail informiert; dessen Okay ist nicht mehr nötig): Klasse `CustomField` in `lib/main.dart`. Stehen im Garten-Reiter über der Bemerkung („Feld hinzufügen", Minus zum Entfernen, Haken „Als Standard für diesen Verein merken"), Anzahl unbegrenzt. Entscheidung: **ein Inhalt für alle Gärten** (Grunddaten des Vereins, nicht pro Garten). Felder mit Bezeichnung und Inhalt erscheinen in der Übersicht und in beiden PDF-Arten (Grunddaten-Tabelle). Geplante Speicherung: im Hauptdatensatz (`customFields`, damit im Backup) und zusätzlich getrennt unter `<storageKey>_vereinsfelder` (nur Standardfelder, nur Bezeichnung), damit sie App-Updates und „Alles zurücksetzen" überstehen. **Achtung: Speichern funktioniert laut Test vom 18.11. nicht zuverlässig – siehe Merkzettel.** Beim Zusammenführen von Backups werden Felder nicht übernommen.
- **Optik** an die Kleingartenverwaltung angeglichen (Referenz für alle Apps): Hintergrund weiß, kühle Hellgrau-Flächen, flache weiße Karten mit dünnem Rahmen, Akzentfarbe weiterhin Grün (Blau wie in der Kleingartenverwaltung wäre eine Zeile: `seedColor` im Theme am Anfang von `lib/main.dart`). Abstände, Schriftgrößen und Navigation wurden nicht angeglichen. Anlass: Einsatz im Freien, heller Bildschirm.
- Version `pubspec.yaml: 4.1.0+43`.
- Hinweis: Diese Dart-Änderungen wurden von Claude nicht kompiliert (Flutter nicht in der Cloud-Umgebung); Siegmar prüft mit `flutter run -d macos`.

## GitHub Actions

Workflow „Windows und Android bauen" (`.github/workflows/build-release.yml`) läuft. Der erste Android-Lauf mit Build 43 scheiterte, weil GitHub auf den Build-Rechnern inzwischen Java 25 voreinstellt und Gradle 8.14 damit nicht läuft; behoben durch einen zusätzlichen Schritt `actions/setup-java@v4` (Temurin, Java 17) im Job `build-apk` (Commit „Workflow: Java 17 …"). Danach APK und Windows-Installer (Inno Setup, `windows_installer.iss`) erfolgreich erzeugt. Für ein dauerhaftes Release (statt 90 Tage Artefakt) einen Tag wie `v4.1.0` pushen.

## Offen

- **Vereinsfelder-Speicherfehler beheben** (siehe Merkzettel), danach neuer Build (4.1.0 (44) oder 4.1.1) für iOS/macOS und neuer Workflow-Lauf. Erst wenn der Parallel-Betrieb an den gemeinsamen Datenordnern es zulässt.
- Vereinsfelder, Nachkontrolle und Einzelgarten-PDF auf iPad/Windows durchklicken; Kamera-Aufnahme unter macOS verifizieren.
- Windows: Programmsymbol noch Flutter-Standard; Fenstergröße/-position merken fehlt.
- AGB-Text (`lib/legal_text.dart`, Stand 16.11.2026) vom Verband gegenlesen lassen.
- Gemeinsamer Speicherort (SQLite, parallele Bearbeitung, Synchronisierung) für Kassenbuch, Kleingartenverwaltung, Gartenvergabe, Gartenbegehung: eigenes Projekt „Datensynchronisierung von 4 Apps". Die Vereinsfelder müssten dann in die gemeinsame Datenbank überführt werden.
- Optional: Farbliche Angleichung (Blau) und weitere Layout-Angleichung an die Kleingartenverwaltung.

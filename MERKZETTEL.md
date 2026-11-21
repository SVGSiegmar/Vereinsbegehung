# Gartenbegehung – Wunschzettel und Merkzettel (Stand 21.11.2026)

Ergänzung zu „ipad-portierung-analyse.md" (Phase 1, iPad-Portierung). Hier steht alles ab Phase 2 (ab 16.11.2026). Aktiver Arbeitsordner (Mac): `/Users/siegmarebert/X-Code-Projekte/Gartenbegehung/Flutter_Halle_Vereine_ohne_Bewertung/` (Repo: github.com/SVGSiegmar/Gartenbegehung, Branch `main`). Die alten Ordner `~/Gartenbegehung-App` und `~/Downloads/Gartenbegehung_Halle_Vereine_ohne_Bewertung_Quellcode` gibt es nicht mehr.

## Wo stehen wir? (21.11.2026)

| Plattform | Stand |
|---|---|
| iOS | 4.2.1 (45) – bei Apple „Bereit für Vertrieb" |
| macOS | 4.2.1 (46) – bei Apple „In Prüfung" |
| Android (APK) | Build 45 aus GitHub Actions |
| Windows (Installer) | Build 45 aus GitHub Actions |
| Im Quellcode (`pubspec.yaml`) | **4.2.2+47** – noch nicht gebaut/eingereicht |

Im Quellcode, aber noch in keinem Build (Apple, Android, Windows):

1. **Zusätzliche Felder** als Abhak-Zeilen am Ende der Mängelliste (siehe unten). Siegmar hat sie am 20.11.2026 getestet: Werte gesetzt, gedruckt, App neu gestartet – alles in Ordnung.
2. **Akzentfarbe Blau** wie in der Kleingartenverwaltung (Commit „Akzentfarbe Blau …", 21.11.2026). Bisher war die App in Grün; Anlass war der Vergleich der vier Apps auf einem Bildschirmfoto (Kassenbuch, Kleingartenverwaltung, Gartenvergabe, Gartenbegehung). Noch nicht auf dem Mac angesehen.

**Nächster Schritt:** Auf dem Mac `flutter run -d macos` und die blaue Optik ansehen. Wenn sie passt: Build 4.2.2 (47) für macOS und iOS (`flutter clean`, `flutter pub get`, `flutter build macos|ios --release`, dann Xcode Archive und Upload), Commits pushen, Workflow „Windows und Android bauen" starten. Falls Build 47 schon irgendwo hochgeladen wurde, vorher auf 48 erhöhen (Buildnummer darf bei Apple nur einmal vorkommen).

## Wunschzettel (offen)

- **Farben/Optik:** Blau ist umgestellt, aber noch nicht gesehen. Der genaue Blauton (`_akzentBlau` am Anfang von `lib/main.dart`, jetzt `0xFF1E88E5`) ist nach dem Screenshot geschätzt und kann mit dem Wert aus der Kleingartenverwaltung abgeglichen werden. Die Startseite (Willkommensbild mit dem Logo des Stadtverbands) ist noch grün (`gruen = Color(0xFF2E7D32)` in `lib/main.dart`); Statusfarben (fertig = grün, in Bearbeitung = orange) bleiben bewusst. Abstände, Schriftgrößen und Navigation sind noch nicht an die Kleingartenverwaltung angeglichen.
- **Datenordner (4.2.0) auf iPad, Android und Windows testen** (die Ordnerauswahl ist dort eingeschränkt).
- **Nachkontrolle, Einzelgarten-PDF und die neuen Felder** auf iPad und Windows durchklicken; Kamera-Aufnahme unter macOS prüfen (`image_picker` kann dort evtl. keine Kamera).
- **Windows:** eigenes Programmsymbol (Logo) statt Flutter-Standard; Fenstergröße und -position merken.
- **AGB-Text** (`lib/legal_text.dart`, Stand 16.11.2026) vom Verband gegenlesen lassen.
- **Gemeinsamer Speicherort** (SQLite, parallele Bearbeitung, Synchronisierung) für Kassenbuch, Kleingartenverwaltung, Gartenvergabe, Gartenbegehung: eigenes Projekt „Datensynchronisierung von 4 Apps". Die zusätzlichen Felder müssten später in die gemeinsame Datenbank überführt werden.
- **Dauerhafter Download:** Ein Tag wie `v4.2.2` im Repo (GitHub Desktop: History, Rechtsklick auf Commit, „Create Tag") lässt den Workflow ein GitHub-Release mit APK und Windows-Installer anlegen (statt 90 Tage Artefakt).
- Optional: `Share.shareXFiles` (nur Web-Zweig) auf `SharePlus.instance.share` umstellen; vor einem Flutter-Upgrade prüfen, ob das Plugin `printing` Swift Package Manager auf iOS unterstützt.

## Zusätzliche Felder (umgesetzt 20.11.2026)

- Idee von Siegmar: Vereine bekommen frei benennbare Zusatzfelder, die als Standard für den Verein gespeichert werden können; Anzahl unbegrenzt.
- **So funktioniert es:** Unter der Mängelliste „Feld hinzufügen" → Bezeichnung eintragen, optional „Als Standard für diesen Verein merken" → „Zur Liste hinzufügen". Das Feld steht danach als Abhak-Zeile am Ende der Mängelliste, der Editor bleibt für das nächste Feld offen, „Fertig" schließt ihn. Minus rechts an der Zeile entfernt das Feld (mit Rückfrage, wenn es in einem Garten angehakt ist).
- Die Bezeichnung gilt für den ganzen Verein, angehakt wird je Garten. Eigene Felder zählen wie Mängel (Statistik, Diagramm, Nachkontrolle, Übersicht, PDF). Eine Bezeichnung lässt sich nicht nachträglich ändern (entfernen und neu anlegen).
- **Speicherung:** Feldliste im Hauptdatensatz (`customFields`, damit im Backup); Standardfelder zusätzlich getrennt unter `<storageKey>_vereinsfelder` – sie überstehen App-Updates und „Alles zurücksetzen". Bei Deinstallation oder neuem Gerät kommen sie über das Einlesen eines Backups zurück. Beim Einlesen/Zusammenführen von Backups werden angehakte Felder automatisch in die Liste ergänzt.
- Technik: Klasse `CustomField` und `_allDefectLabels`, `_addCustomField`, `_removeCustomField`, `_buildCustomFieldsSection`, `_syncCustomFieldsFromReviews` in `lib/main.dart`. Frühere Variante (Felder mit Inhalt oben bei den Grunddaten) hatte den Speicherfehler vom 18.11.2026 und wurde dadurch ersetzt.

## Was seit dem 17.11.2026 geschah

- **17.11.:** Vier neue Mängel am Ende der Liste („flächig mit Wurzelunkräutern verkrautete Gemüsebeete", „verkrautete Flächen vor der Parzelle", „keine Bewirtschaftung von Gemüsebeeten", „blühende und aussamende Wildvegetation …"; Liste steht in `_defectFields` und im Konstruktor von `GardenReview`, neue Mängel an beiden Stellen ergänzen). Fotos in der App im richtigen Seitenverhältnis (Siegmar: passt). Optik: Hintergrund weiß, kühle Hellgrau-Flächen, flache Karten mit Rahmen. Build 4.1.0 (43) bei Apple.
- **17.11.:** GitHub-Workflow: Android-Build scheiterte, weil GitHub Java 25 voreinstellt und Gradle 8.14 das nicht verträgt; Schritt `actions/setup-java@v4` (Temurin 17) ergänzt.
- **18.11.:** Garten-Auswahl hebt geprüfte Gärten hervor (fertig = hellgrün mit Häkchen, in Bearbeitung = hellorange, ausgewählt = dunkelgrün). Version wird per `package_info_plus` aus der `pubspec.yaml` gelesen (Startbild, Rechtstext, PDF-Fußzeile) – bei Updates nur `version:` ändern; `package_info_plus` steht unter `dependencies`.
- **18.11., Version 4.2.0:** Anbindung an den gemeinsamen Datenordner der Kleingartenverwaltung. Karte „Kleingartenverwaltung" oben im Begehungs-Reiter: Datenordner wählen (Mac: dauerhafte Freigabe über Ordner-Lesezeichen), „Verein und Gärten laden" (Vereinsname, Gesamtzahl, Gartennummern; Erfasstes bleibt), „PDFs im Datenordner ablegen" (`dokumente/Begehung/Parzelle <Nr>/Begehung_<Nr>_<JJJJ-MM-TT>.pdf`, gleicher Tag ersetzt, jeder Garten mit Inhalt). Die Gartenbegehung liest `app_daten.json` nur und schreibt dort nie; keine Schreibsperre nötig.
- **19.11., Version 4.2.1:** Startseite ohne Animation, Haken startet die App; Workflow: Release mit Schreibrecht anlegen, Actions auf aktuelle Versionen; macOS-App-Datei heißt `Gartenbegehung.app` (Name im Dock und Finder).
- **20.11.:** Bauarbeiten an den gemeinsamen Datenordnern abgeschlossen; Beschränkung „nicht zeitgleich bauen" aufgehoben. Zusätzliche Felder umgebaut und von Siegmar getestet; Version 4.2.2 (47) gesetzt.

## Rechte, Fenster, Reiter, Plattformen (16.11.2026)

- Rechte an der App: Stadtverband der Gartenfreunde Halle/Saale e. V. (Startseite, PDF-Fußzeile, `lib/legal_text.dart`); Entwicklung: Andreas Klemmstein & Stephanie Schelenz. Keine Lizenzabfrage in der Gartenbegehung.
- macOS-Fenster: Mindestgröße 800 × 760, merkt Position und Größe (`macos/Runner/MainFlutterWindow.swift`). Reiter als Segment-Leiste mit deutlich abgesetztem aktivem Reiter.
- Nachkontrolle (optional): Schalter im Garten-Reiter, Mängel einzeln als behoben abhaken, Datum der letzten Nachkontrolle; im Einzelgarten-PDF eigene Spalte, in der Übersicht „x von y Mängeln behoben". PDF je einzelnem Garten und ZIP mit allen Einzel-PDFs.
- Bundle-ID iOS und macOS gleich: `de.sv-gartenfreunde-halle.gartenbegehung` (gemeinsamer App-Store-Connect-Eintrag). Android-Flavor `halleVereine`.

## Build und Verteilung je Plattform

| Plattform | Build | Verteilung |
|---|---|---|
| iOS | lokal in Xcode | App Store Connect / Custom Apps (Apple Business Manager), Einlösecodes über den geschützten Bereich der Verbandswebseite |
| macOS | lokal in Xcode (Archive) | Direct Distribution (Developer ID, notarisiert) über den geschützten Bereich; Upload nach App Store Connect zusätzlich möglich |
| Android | GitHub Actions („Windows und Android bauen") | APK-Download (Artefakt „Android-APK" oder Release) |
| Windows | GitHub Actions (Inno-Setup-Installer) | Installer-Download (Artefakt „Windows-Setup" oder Release) |

Release-Routine: macOS bauen, dann iOS in Xcode; in GitHub Desktop „Changes", „Commit N files to main", Push; auf github.com Actions, „Windows und Android bauen", „Run workflow" (ein Lauf genügt).

**Vor jedem Archive:** `flutter clean`, `flutter pub get`, `flutter build ios|macos --release` – sonst zeigt Xcode die alte Version.

## Apple-Prüffehler und ihre Lösungen (16.11.2026)

- macOS: `LSApplicationCategoryType` in der Info.plist; Hardened Runtime für Direct Distribution; `com.apple.security.print` in den Entitlements.
- iOS „Multiple commands produce …/.app": `PRODUCT_NAME = "$(TARGET_NAME)"` in `ios/Runner.xcodeproj/project.pbxproj`.
- Apple-Fehler 90683: `NSPhotoLibraryUsageDescription` in der iOS-Info.plist.
- `ITSAppUsesNonExemptEncryption = false` in beiden Info.plist (Backups sind ein normales ZIP ohne Passwortschutz).
- Das Flutter-Standardsymbol hatte bei der Kleingartenverwaltung zur Ablehnung geführt; iOS und macOS nutzen das Logo des Stadtverbands.

## Arbeitshinweise

- Claude kann in der Cloud nicht kompilieren (kein Flutter). Dart-Änderungen immer lokal mit `flutter run -d macos` prüfen.
- Git-Commits aus der Cloud hinterlassen im Projektordner Sperrdateien (`.git/HEAD.lock`, `.git/objects/maintenance.lock`); dafür muss die Löschfreigabe für den Ordner erteilt sein. GitHub Desktop zeigt Commits, die dort ankommen, unter „Push origin".
- Der Datenmodell-Abgleich der vier Apps läuft im Projekt „Datensynchronisierung von 4 Apps".

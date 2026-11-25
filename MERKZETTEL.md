# Gartenbegehung – Wunschzettel und Merkzettel (Stand 21.11.2026, abends, Symbol D1 eingebaut)

Ergänzung zu „ipad-portierung-analyse.md" (Phase 1, iPad-Portierung). Hier steht alles ab Phase 2 (ab 16.11.2026). Aktiver Arbeitsordner (Mac): `/Users/siegmarebert/X-Code-Projekte/Gartenbegehung/Flutter_Halle_Vereine_ohne_Bewertung/` (Repo: github.com/SVGSiegmar/Gartenbegehung, Branch `main`). Die alten Ordner `~/Gartenbegehung-App` und `~/Downloads/Gartenbegehung_Halle_Vereine_ohne_Bewertung_Quellcode` gibt es nicht mehr.

## Wo stehen wir? (21.11.2026)

**Version 4.2.2 (47) ist von Apple freigegeben** (Meldung von Siegmar am 21.11.2026). Sie enthält die zusätzlichen Felder als Abhak-Zeilen am Ende der Mängelliste (siehe unten; am 20.11.2026 von Siegmar getestet: Werte gesetzt, gedruckt, App neu gestartet – alles in Ordnung). **Sie enthält noch nicht das neue Blau:** Build 47 wurde am 19.11.2026 committet, die blaue Akzentfarbe erst am 21.11.2026 (Commit „Akzentfarbe Blau …"). Auf dem Bildschirmfoto vom 21.11. sind die Reiter und der PDF-Knopf noch grün. (Eine frühere Fassung dieses Zettels hatte irrtümlich behauptet, 47 sei schon blau.)

| Plattform | Stand |
|---|---|
| iOS und macOS | 4.2.2 (47) – von Apple freigegeben, noch grün (Vorgänger: iOS 4.2.1 (45), macOS 4.2.1 (46)) |
| Android (APK) und Windows (Installer) | zuletzt Build 45 aus GitHub Actions; Build 47 bzw. 48 noch zu erzeugen |
| Im Quellcode (`pubspec.yaml`) | **4.2.3+48** (gesetzt 22.11.2026): Blau, App-Symbol D1, svg_datenordner 0.4.0 mit „Inhalt mitnehmen“ – noch nicht gebaut |

**Nächste Schritte:**

1. **Das Blau ist für Apple eine neue Einreichung:** Version ist schon gesetzt: `4.2.3+48` (die Versionsnummer 4.2.2 ist bei Apple freigegeben, deshalb neue Versionsnummer und Build 48). `flutter clean`, `flutter pub get`, `flutter build macos|ios --release`, Xcode Archive, Upload. Das neue App-Symbol D1 (siehe unten) liegt ebenfalls schon im Quellcode und kommt mit demselben Build mit. Sinnvoll erst zusammen mit den nächsten Optik-Änderungen (Schriftgröße, Kopfzeile), damit nicht für jede Kleinigkeit neu eingereicht wird.
2. Commits pushen (GitHub Desktop) und auf github.com Actions, „Windows und Android bauen", „Run workflow" starten – dann bekommen APK und Windows-Installer die Felder (und das Blau, sobald es im Stand liegt).
3. Freigabe an die Vereine weitergeben: Einlösecodes (iOS) und Download (macOS) im geschützten Bereich der Verbandswebseite aktualisieren, APK und Windows-Installer dort austauschen.
4. Optional: Tag (z. B. `v4.2.2`) setzen (GitHub Desktop: History, Rechtsklick auf Commit, „Create Tag"), damit der Workflow ein dauerhaftes GitHub-Release anlegt.

## Wunschzettel (offen)

- **Referenz für alle Apps ist die Kleingartenverwaltung („Mitgliederverwaltung und Rechnungsprogramm"):** So soll die Gartenbegehung oben aussehen (Wunsch Siegmar, 21.11.2026): große, dunkle Titelzeile, rechts blaue Symbole (Schriftgröße, Sperren, Logout), darunter blauer Rahmen für Reiter bzw. Seitenleiste. Sperren/Logout gehören zur Lizenz/Anmeldung der Kleingartenverwaltung und entfallen in der Gartenbegehung; die Kopfzeile selbst (Titel links, Symbole rechts) soll angeglichen werden.
- **Schriftgröße verstellbar in allen Apps:** Kassenbuch, Kleingartenverwaltung und Gartenvergabe haben das Symbol „Tт" in der Kopfzeile, die Gartenbegehung noch nicht. Umsetzung vorschlagen: Einstellung (z. B. klein/normal/groß/sehr groß) im Gerät speichern, über `MediaQuery`-Textskalierung für die ganze App; sie darf beim „Alles zurücksetzen" nicht verloren gehen.
- **Grüne Reiter-Leiste, grüner PDF-Knopf, grüner „Übersicht"-Reiter passen nicht ins Farbkonzept:** das ist die Akzentfarbe Grün; im Quellcode bereits auf Blau umgestellt (Commit „Akzentfarbe Blau …", nach Build 47), erscheint ab dem nächsten Build. Der genaue Blauton (`_akzentBlau` am Anfang von `lib/main.dart`, jetzt `0xFF1E88E5`) ist nach dem Screenshot geschätzt und kann mit dem Wert aus der Kleingartenverwaltung abgeglichen werden. Die Startseite ist entfallen (siehe 25.11.). Statusfarben (fertig = grün, in Bearbeitung = orange) bleiben bewusst. Abstände, Schriftgrößen und Navigation sind noch nicht an die Kleingartenverwaltung angeglichen.
- **Datenordner (4.2.0) auf iPad, Android und Windows testen** (die Ordnerauswahl ist dort eingeschränkt).
- **Nachkontrolle, Einzelgarten-PDF und die neuen Felder** auf iPad und Windows durchklicken; Kamera-Aufnahme unter macOS prüfen (`image_picker` kann dort evtl. keine Kamera).
- **Windows:** Fenstergröße und -position merken (das Programmsymbol ist mit D1 erledigt, siehe App-Symbole).
- **AGB-Text** (`lib/legal_text.dart`, Stand 16.11.2026) vom Verband gegenlesen lassen.
- **Gemeinsamer Speicherort** (SQLite, parallele Bearbeitung, Synchronisierung) für Kassenbuch, Kleingartenverwaltung, Gartenvergabe, Gartenbegehung: eigenes Projekt „Datensynchronisierung von 4 Apps". Die zusätzlichen Felder müssten später in die gemeinsame Datenbank überführt werden.
- **Dauerhafter Download:** Ein Tag wie `v4.2.2` (siehe Nächste Schritte) im Repo (GitHub Desktop: History, Rechtsklick auf Commit, „Create Tag") lässt den Workflow ein GitHub-Release mit APK und Windows-Installer anlegen (statt 90 Tage Artefakt).
- Optional: `Share.shareXFiles` (nur Web-Zweig) auf `SharePlus.instance.share` umstellen; vor einem Flutter-Upgrade prüfen, ob das Plugin `printing` Swift Package Manager auf iOS unterstützt.

## App-Symbole im Quellcode (neu 21.11.2026: Symbol „D1“)

**Das neue Symbol „D1“** (von Siegmar am 21.11.2026 gewählt): dunkelgraue Kachel mit rotem Rand, weißes Klemmbrett mit rotem Clip und drei grünen Häkchen, grüne Blätter unten links, rotes Häkchen-Abzeichen unten rechts. Die Farben (Rot, Anthrazit, Grün, Weiß) passen zu den Symbolen von Kassenbuch, Kleingartenverwaltung und Gartenvergabe. Es ersetzt das Logo des Stadtverbands als App-Symbol; das Logo bleibt in der App (Kopfzeile, PDF).

- **Vorlagen und Erzeugung:** `tool/icons/` enthält die Vorlagen (`symbol_d1_ios_1024.png`, `symbol_d1_tile_1024.png`, `symbol_d1_macos_1024.png`, dazu SVG-Dateien) und das Skript `make_icons.py`. `python3 tool/icons/make_icons.py` (Pillow nötig) erzeugt daraus alle Symbole neu; so lässt sich das Symbol später ändern, ohne alles von Hand zu machen.
- **iOS:** `ios/Runner/Assets.xcassets/AppIcon.appiconset` (alle 15 Größen, ohne Transparenz, Vollfläche; iOS rundet selbst ab).
- **macOS:** `macos/Runner/Assets.xcassets/AppIcon.appiconset` (sieben Größen 16 bis 1024; Kachel mit Rand und Schatten).
- **Android:** `android/app/src/main/res/mipmap-*/ic_launcher.png` und identisch `android/app/src/halleVereine/res/mipmap-*/ic_launcher.png` (fünf Größen 48 bis 192 Pixel, abgerundete Kachel, kein adaptives Symbol).
- **Windows:** `tool/windows/app_icon.ico` (16, 24, 32, 48, 64, 128, 256 Pixel). Der Ordner `windows/` liegt nicht im Repo, der Workflow erzeugt ihn bei jedem Lauf; deshalb kopiert der Workflow-Schritt „App-Symbol (D1) in die Windows-App einsetzen“ die Datei nach `windows/runner/resources/app_icon.ico`, und `windows_installer.iss` setzt `SetupIconFile=tool\windows\app_icon.ico`. **Noch ungetestet:** Nach dem nächsten Lauf von „Windows und Android bauen“ prüfen, ob EXE, Installer und Verknüpfung das neue Symbol zeigen.
- **In der App:** `assets/branding/halle_saale.png` (225 × 225, Logo des Stadtverbands für Kopfzeile und PDF) – unverändert.
- Keine Web-Symbole (es gibt keinen Web-Build). Flutter-Standardsymbole gibt es nicht mehr.
- **Prüfen nach dem Build:** Home-Bildschirm von iPad/iPhone (bleibt nach dem Update das alte Symbol, hilft Löschen und Neuinstallieren), Dock/Launchpad am Mac, Android-Startbildschirm, Windows-Startmenü.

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
- **25.11.:** **Eröffnungsbildschirm (Startseite mit Logo, Hinweistext und Haken „App starten“) entfernt**; die App startet direkt in die Begehung (`home: const BegehungPage()` in `lib/main.dart`, Klasse `SplashScreen` gelöscht). Hintergrund (Siegmar): Es wird einen **einheitlichen Lizenztext** für alle Apps geben (Entwurf im Chat der Kleingartenverwaltung) und ein **gemeinsames Benutzerhandbuch** (wird im Chat des Kassenbuchs begonnen); die Beschreibung der Verflechtungen der Apps geht in das Projekt „Datensynchronisierung von 4 Apps“. Folgen: Der Dialog „AGB & rechtliche Hinweise“ (`LegalInfoDialog`, Text in `lib/legal_text.dart`) war nur von der Startseite aus erreichbar und ist jetzt in der App nicht mehr aufrufbar (Code bleibt erhalten); die Versionsnummer steht nur noch in den PDF-Fußzeilen. Wenn der einheitliche Lizenztext da ist, einen Eintrag „Info“ (Lizenz, Version, Handbuch) einbauen. **Noch ungetestet.**
- **25.11.:** **Seitenleiste statt Reiter** (Aufbau, Farben und Fußblock von Kleingartenverwaltung und Kassenbuch übernommen; noch ungetestet). Breit (ab 900 Pixel Fensterbreite und 560 Pixel Höhe: Mac, Windows, iPad quer) steht sie dauerhaft links mit Pfeil, Symbol und Name; schmal oder niedrig (iPhone, Android, kleines Fenster) bleiben wie im Kassenbuch nur die Symbole stehen (Namen als Tooltip, Version und Stand im Tooltip des oberen Symbols), es gibt kein ausklappbares Menü mehr. Punkte: **Begehung**, **Übersicht**, **Dokumente** (fertige PDFs aus dem Datenordner unter `dokumente/Begehung/`, antippen öffnet die Vorschau; ohne Datenordner ein Hinweis), **Einstellungen** (bündelt Datenordner-Karte, Backup erstellen/einlesen/zusammenführen, Garten-PDFs als ZIP exportieren, „Alles zurücksetzen“; diese Knöpfe liegen nicht mehr in der Übersicht, die Papierkorb-Taste aus der Kopfzeile ist entfallen), **Vereinsangaben** stehen jetzt auch in den Einstellungen (Kleingartenverein und Gesamtanzahl der Gärten; dieselben Felder und Daten wie in der Begehung, dort bleiben sie ebenfalls). **Lizenz / AGB** (öffnet den bisherigen Dialog `LegalInfoDialog`; später den einheitlichen Lizenztext einsetzen; Entwurf 2 liegt als `Lizenztext_einheitlich_Entwurf.md` bei Kassenbuch und Kleingartenverwaltung). Unten ein Block „Gartenbegehung / Version / Stand“ wie in den anderen Apps. Code: `_buildSeitenleiste`, `_buildSeiteninhalt`, `_buildEinstellungenSeite`, `_buildDokumenteSeite` in `lib/main.dart`; die Reiterleiste (TabController) ist entfallen. Kopfzeile jetzt weiß mit dunkler Schrift wie in der Verwaltung, PDF-Symbol blau.
- **25.11.:** **Backups: Liste und Teilen** (noch ungetestet). Jedes mit „Backup erstellen“ erzeugte Backup wird zusätzlich im App-Ordner `Backups` (in den Dokumenten der App, bleibt bei „Alles zurücksetzen“ erhalten; nie überschrieben, bei gleichem Namen `_2`, `_3`) abgelegt. Nach dem Erstellen fragt ein Dialog: **Teilen** (Teilen-Fenster des Geräts: AirDrop, Mail, Teams …, über `SharePlus.instance.share`), **Speichern unter …** (wie bisher) oder Fertig. Unter **Einstellungen › Datensicherung › „Backups auf diesem Gerät“** steht die Liste (Name, Datum und Uhrzeit, Größe) mit Auswahlkästchen, **Teilen**, Menü (Zusammenführen, Einlesen – ersetzt alle Daten –, Löschen) und „Ausgewählte zusammenführen“ für mehrere Backups auf einmal (älteste zuerst, einmalige Frage nach doppelten Gartennummern; beim Überschreiben gilt das neueste). Es erscheinen nur Backups; Garten-PDFs (ZIP) werden dort nicht gelistet. Ältere Backups (vor dieser Version, an anderen Orten) erscheinen nicht in der Liste, lassen sich aber weiter über „Backup zusammenführen“/„Backup einlesen“ aus einer Datei holen. Code: `_backupOrdner`, `_backupsLaden`, `_backupAblegen`, `_backupTeilen`, `_buildBackupListe`, `_mergeBackupDaten` (aus `_mergeBackupZip` herausgelöst) in `lib/main.dart`. Gleichzeitig Knöpfe entschärft: nicht mehr bildschirmbreit, sondern links ausgerichtet bzw. nebeneinander, „Alles zurücksetzen“ als roter Rahmenknopf, Platz unten für den PDF-Schwebeknopf. **Zu testen:** Teilen auf iPad/Mac/Android/Windows (Windows evtl. eingeschränkt), Zusammenführen mehrerer Backups.
- **25.11.:** **Stand (Datum und Uhrzeit)** im Fußblock: wie in Verwaltung und Kassenbuch trägt ein Git-Hook (`.githooks/pre-commit`) bei jedem Commit Datum und Uhrzeit in `lib/programm_stand.dart` (`kProgrammStand`) ein. Einmalig auf jedem Rechner aktivieren: `git config core.hooksPath .githooks` (in diesem Ordner schon gesetzt; GitHub Desktop führt den Hook aus). Der Stand ist die Zeit des letzten Commits, nicht der Build-Zeit.
- **25.11.:** Akzentblau auf `0xFF2F80ED` (`kAppBlau` der Kleingartenverwaltung) angepasst; vorher geschätzt `0xFF1E88E5`.
- **22.11., Fehler beim Drucken (macOS):** In der PDF-Vorschau blieb die Mac-App 4.2.2 (47) beim Druck-Knopf hängen. Die Prozess-Stichprobe (`sample`) zeigte: Hauptthread wartet in `PrintJob.knowsPageRange` des Plugins `printing` 5.14.3 auf eine Semaphore (Deadlock zwischen macOS-Druckdialog und Flutter; getestet unter macOS 27.3). Das Plugin hat das in 5.15.0 behoben („Fixed deadlock on macOS with newer Flutter versions“, „Fix thread issues on iOS and MacOS printing plugin“); 5.15.1 behebt zusätzlich ein Hängen von `layoutPdf` in iOS-App-Store-Builds. Deshalb `printing: ^5.15.1` in `pubspec.yaml`. Folgefehler im GitHub-Workflow (22.11.2026): `flutter pub get` scheiterte, weil `printing` ab 5.15 `pdf` ^3.13 und damit `archive` ^4.0.9 verlangt, die App aber `archive: ^3.6.1` festlegte. Deshalb auch `archive: ^4.0.9` in `pubspec.yaml`; die ZIP-Aufrufe (`Archive`, `ArchiveFile`, `ZipEncoder`, `ZipDecoder` für Backup und Garten-PDFs) sollten mit archive 4 unverändert laufen, sind aber **noch ungetestet**. **Noch zu prüfen:** nach `flutter pub get` und neuem Build Drucken am Mac und auf dem iPad testen sowie Backup erstellen/einlesen und „Alle Garten-PDFs als ZIP“.
- **22.11.:** Version auf 4.2.3+48 gesetzt (Siegmar: Build 48).
- **22.11.:** Gemeinsames Paket `svg_datenordner` von 0.3.0 auf **0.4.0** angehoben (`ref: 0.4.0` in `pubspec.yaml`). Neu im Paket: `OrdnerUmzug`. In der Gartenbegehung eingebaut in `_datenordnerWaehlen` / `_inhaltMitnehmen` (`lib/main.dart`): Wählt man einen anderen Datenordner, fragt die App „Inhalt in den neuen Ordner mitnehmen?“ (zeigt, was im alten Ordner liegt), kopiert mit Fortschrittsanzeige, überschreibt nie vorhandene Dateien, lässt den alten Ordner unverändert und zeigt das Ergebnis. **Noch ungetestet** (lokal mit `flutter run -d macos`). Lokal gilt `pubspec_overrides.yaml` mit `../../Pakete/svg_datenordner`; dieser Ordner muss ebenfalls auf 0.4.0 stehen (`git pull`/Tag `0.4.0`), sonst fehlt `OrdnerUmzug`.
- **21.11.:** Blaue Akzentfarbe (nach Build 47). Neues App-Symbol D1 für alle Plattformen erstellt und eingebaut (siehe App-Symbole); Windows-Symbol in Workflow und Installer eingebunden.

## Rechte, Fenster, Reiter, Plattformen (16.11.2026)

- Rechte an der App: Stadtverband der Gartenfreunde Halle/Saale e. V. (PDF-Fußzeile, `lib/legal_text.dart`; die frühere Startseite ist entfallen); Entwicklung: Andreas Klemmstein & Stephanie Schelenz. Keine Lizenzabfrage in der Gartenbegehung.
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

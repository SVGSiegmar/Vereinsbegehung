# Vereinsbegehung – Merkzettel

Aktiver Arbeitsordner (Mac): `/Users/siegmarebert/X-Code-Projekte/Vereinsbegehung/Vereinsbegehung/`
Repo: github.com/SVGSiegmar/Vereinsbegehung (Remote `origin`), Gartenbegehung als Remote `upstream`.
`MERKZETTEL.md` ist der Merkzettel der Gartenbegehung und kommt bei jeder Übernahme mit; dieser Zettel gilt nur für die Vereinsbegehung.

## Entscheidungen (10.12.2026, Siegmar)

- Eigenes Repo „Vereinsbegehung“, abgezweigt von der Gartenbegehung (Stand 65523ca, 4.3.2+51, Historie erhalten). Änderungen der Gartenbegehung kommen per `git merge upstream/main`.
- Grundlage ist die aktuelle Gartenbegehung, nicht der Stand 4.0.0 von Andreas (ZIP `Gartenbegehung_Halle-Saale_Quellcode_Xcode.zip`). Das Punkteprotokoll dort (4 Abschnitte, 100 Punkte) ist inhaltlich gleich mit dem in der Gartenbegehung, dort nur abgeschaltet.
- Ablauf: ein Verein nach dem anderen (erfassen, PDF, Sicherung, „Alles zurücksetzen“). Keine Vereinsliste in der App.
- Plattformen: Windows, macOS, iPad/iPhone, Android (Tabletts des Stadtverbands).
- Die App spricht den Stadtverband als Nutzer an, nicht einen Verein.

## Was gegenüber der Gartenbegehung geändert ist (10.12.2026; NICHT kompiliert, NICHT getestet)

- `lib/app_config.dart`: zwei Ausgaben in einer Datei, gewählt über `APP_PROFILE` (Standard hier `vereinsbegehung`). Neu in `AppBrand`: `verbandsAusgabe`, `updateAppNummer`, `nutzer`. Vereinsbegehung: Titel „Vereinsbegehung“, `storageKey` `vereinsbegehung_data`, Sicherungskennung `vereinsbegehung`, `includeClubRating: true`, keine Update-Prüfung.
- Schalter `verbandsAusgabe` in `lib/main.dart`: Betriebsart immer „Nur auf diesem Gerät“ ohne Auswahl beim ersten Start; Einstellungsbereich „Ordnerwahl“ ausgeblendet; „Vereinsdaten“ heißt „Begangener Verein“ ohne Logo-Karte; „Neues Begehungsjahr beginnen“ ausgeblendet; Markierung „im Vorjahr nicht begangen“ aus; Zusatzfelder „gilt für alle Begehungen“ / „Als Standard für alle Vereine merken“.
- `lib/vereinslogo.dart`: PDFs immer mit Logo des Stadtverbands.
- App-Name statt fest „Gartenbegehung“: Datenordner-/Gesamtsicherungs-Kennung (`app:`), Geräte-Datei (`BegehungAblage.geraeteApp`), Verschlüsselung der Sicherung, PDF-Überschriften („Protokoll zur Vereinsbegehung“), User-Agent der Update-Prüfung.
- `lib/update_pruefung.dart`: App-Nummer aus `AppConfig`; leer = keine Prüfung und kein Menüpunkt. Sobald die Vereinsbegehung auf der Website einen Eintrag hat, die Nummer in `app_config.dart` eintragen.
- `lib/nutzungsbedingungen.dart`: App-Name, Zweck und Nutzer („Der Stadtverband ist …“) aus `AppConfig`; Abschnitt 3 für die Verbandsausgabe: interne Nutzung des Stadtverbands, keine Weitergabe an Vereine. Rechteinhaber war schon der Stadtverband. Text vom Vorstand freigeben lassen.
- Kennungen: iOS/macOS `de.sv-gartenfreunde-halle.vereinsbegehung` (auch RunnerTests), macOS `PRODUCT_NAME = Vereinsbegehung`, Info.plist-Texte; Android `applicationId` `de.sv_gartenfreunde_halle.vereinsbegehung`, Name „Vereinsbegehung“, APK `Vereinsbegehung.apk`; Android-`namespace` bleibt `de.andre.klemmstein.gartenbegehung` (unsichtbar, nur Paketname von MainActivity).
- Windows: Installer-AppId `{38D51A34-D02C-41D9-B7FF-0A53270B9BDF}`, `vereinsbegehung.exe`, `Vereinsbegehung_Setup_<Version>_<Arch>.exe`; der Workflow benennt nach `flutter create` EXE, Produktname und Firma um (sonst teilen sich beide Apps auf einem PC die Einstellungen).
- App-Symbol **V1**: wie D1, aber Punktebalken statt Häkchen und Stern statt Häkchen-Abzeichen (`tool/icons/symbol_v1_*`, `make_icons.py` nimmt jetzt V1). `assets/branding/app_symbol_d1.png` enthält V1 (Dateiname bleibt, damit der Code gleich bleibt).
- Handbuch: Vorspann „Vereinsbegehung: was anders ist“ vor dem Handbuch der Gartenbegehung.
- Version `1.0.0+1`.

## 13.12.2026: Übernahme aus der Gartenbegehung, Vereinsregister, Teilnehmer (NICHT kompiliert, NICHT getestet)

- **Übernahme:** Die Gartenbegehung ist bis d21b145 eingemischt (SVGCloud/WebDAV, svg_oberflaeche 0.10.0, svg_datenordner 0.18.0). Konflikte gab es nur bei der Version (bleibt 1.0.0+1) und bei `programm_stand.dart`. Ein neues festes `app: 'Gartenbegehung'` (Datenordner-Wahl) wurde auf `AppConfig.current.appTitle` umgestellt.
- **Vereinsregister** (`lib/vereinsregister.dart`, `Vereinsregister`, `RegisterVerein`):
  - Liest .xlsx ohne Zusatzpaket (ZIP und XML über `archive`) oder CSV.
  - Spalten werden nach der Überschrift erkannt: Vereinsname, Vereinsname-Registergericht, SV-Nummer, VR-Nummer, Gruendungsjahr, Parzellenanzahl.
  - Gespeichert in den Einstellungen unter `<storageKey>_vereinsregister`. Es übersteht „Alles zurücksetzen“, nicht aber „Gerät leeren“.
  - Einstellungen › Begangener Verein: „Einlesen“ und „Verein aus dem Register wählen“ (Suche nach Name oder SV-Nummer).
  - Bei der Wahl wird der Kleingartenverein auf den Namen laut Registergericht gesetzt (sonst der Kurzname) und die Gesamtzahl der Gärten auf die Parzellenanzahl.
  - Im Gesamtprotokoll steht unter dem Verein die Zeile „Vereinsregister: SV-Nr. · VR · gegründet“. Sie wird über den Vereinsnamen im Register gefunden.
- **Personenkreis** (`Personenkreis`, `Person`):
  - Einstellungen › Personenkreis mit Name und Funktion, beliebig viele Personen, gespeichert unter `<storageKey>_personenkreis`.
  - Auf der Begehungsseite öffnet das Symbol im Feld „Teilnehmer Stadtverband“ eine Liste zum Ankreuzen. Das Feld bekommt „Name (Funktion), …“.
- **Vereinsvertreter:** Das neue Feld „Anwesend für den Verein“ auf der Begehungsseite wird unter `<storageKey>_vereinsvertreter` gespeichert und bei „Alles zurücksetzen“ geleert. Im PDF steht es als eigene Zeile. Es ist noch NICHT in der Sicherung enthalten (bei zusammengeführten Tabletts gilt das Feld des Geräts, das das PDF erstellt).
- **PDF:** `GesamtprotokollDaten.zusatzZeilen` ist ein freiwilliger Parameter. „Teilnehmer / Prüfer“ heißt in der Vereinsbegehung „Teilnehmer Stadtverband“.
- **Neue Tests:** `test/vereinsregister_test.dart`.
- **Zu prüfen:**
  - `flutter analyze`, `flutter test`, `flutter run -d macos`
  - `Register.xlsx` einlesen, das sollte „121 Vereine“ melden
  - einen Verein wählen
  - Personen anlegen und ankreuzen
  - Vertreter eintragen
  - Gesamtprotokoll erzeugen
  - „Alles zurücksetzen“: Register und Personenkreis bleiben
- **Offen:** Begehungsseite (Kacheln, Tabletts), Zusammenführen mit Prüfung doppelter Nummern, WebDAV.

## 13.12.2026 (abends): Begehungsakten je Verein (NICHT kompiliert, NICHT getestet)

- Anlass (Siegmar): Begehungen werden unterbrochen und später fortgesetzt, andere Vereine kommen dazwischen. Ein Verein wird von mehreren Personen des Stadtverbands begangen, jede mit einem Tablet.
- `lib/begehungsakten.dart` (`BegehungsAkten`, `AktenInfo`):
  - Die geöffnete Begehung liegt wie bisher im Hauptdatensatz.
  - Wird ein anderer Verein gewählt, wird sie unter `Dokumente/akten/<kennung>.json` „geparkt“ (Inhalt wie `backup.json`, Fotos bleiben an ihrem Ort), und die Akte des gewählten Vereins wird geöffnet oder neu begonnen.
  - Kennung: `sv<Nummer>` (Register), sonst `name-<name>`.
- Der Datensatz bekommt in der Vereinsbegehung den Block `vereinsbegehung` mit `akte` und `vertreter`. Damit sind die Vereinsvertreter jetzt auch in Sicherung und Akte (vorher eigener Schlüssel, der entfällt).
- Einstellungen › Begangener Verein › „Offene Begehungen“: Sie zeigt die geöffnete Begehung und je geparkter Akte Fortschritt, fertige Gärten, Punkte und den letzten Stand, mit „Fortsetzen“ und „Verwerfen“.
- „Alles zurücksetzen“ heißt in der Vereinsbegehung „Geöffnete Begehung abschließen“ (gleiche Rückfragen samt Sicherung) und entfernt auch die Akte der geöffneten Begehung.
- Vor „Sicherung einspielen“ wird die geöffnete Begehung geparkt.
- Ältere Daten ohne Akte: Beim Wählen eines Vereins wird die Kennung aus dem eingetragenen Vereinsnamen bestimmt; derselbe Verein heißt also kein Wechsel.
- Neue Tests: `test/begehungsakten_test.dart`.
- **Zu prüfen:**
  1. Verein A wählen, 2 Gärten erfassen und Punkte vergeben.
  2. Verein B wählen: Die Begehung ist leer und A steht unter „Offene Begehungen“.
  3. In B etwas erfassen, bei A „Fortsetzen“: Die Daten von A sind wieder da, B steht in der Liste.
  4. App neu starten: Alles ist noch da.
  5. „Geöffnete Begehung abschließen“: Die Akte verschwindet.
  6. Eine geparkte Akte verwerfen.

## 13.12.2026 (spät): Kacheln, Tablet-Aufteilung, Vorlage, Aufräumen (NICHT kompiliert, NICHT getestet)

- **Fehlerbehebung:** Dialog-Eingabefelder werden erst nach dem Schließen freigegeben (`_spaeterFreigeben`). Vorher kam im Debug-Lauf der rote Fehler „_dependents.isEmpty“ bei Dateiname, Unterschrift und „Gartennummer ändern“. Derselbe Fehler steckt in der Gartenbegehung.
- **`lib/kacheln.dart`** (`Kachel`, `Kachelplan`):
  - je Parzelle eine Kachel mit lfd. Nummer, zugeordneter Gartennummer (auch über der Parzellenzahl, z. B. 62, 58A) und Tablet 1–4
  - Position x/y für einen späteren Lageplan, noch ungenutzt
  - gespeichert in `vereinsbegehung.kacheln` (Datensatz, Akte, Sicherung, Vorlage)
- **Begehungsseite (Vereinsbegehung):**
  - kompakter Kopf (Datum, Verein, Teilnehmer mit Personenkreis-Knopf, Vertreter) ohne das Feld Gesamtzahl (steht in den Einstellungen)
  - statt Eingabefeld und Chips die Kachelkarte: Fortschritt (begangen, fertig, offen), Sortierung lfd. Nr. oder Gartennummer, „Nur Tablet n“ (die anderen werden blass), „Aufteilen“ (Tablet wählen, Kacheln antippen), „Kachel hinzufügen“
  - Kachel antippen: Garten öffnen oder Nummer zuordnen. Lange drücken: Nummer korrigieren.
  - Korrigieren geht nur bis zum Speichern des Gartens. Doppelte Nummern werden abgelehnt. Eine Zuordnung zu lösen geht nur ohne Einträge.
- **Im Garten:**
  - Umschalter „Ohne Mängel“ statt Knopf und Anzeige
  - „Kachel n: Nummer korrigieren“ statt „Gartennummer ändern“
- **Einstellungen:**
  - neuer Bereich „Tablet und Vorlage“: Dieses Gerät ist Tablet 1–4 (Gerätespeicher `<storageKey>_tablet`), „Vorlage weitergeben“ (JSON mit `art: vereinsbegehung-vorlage`, ohne Gärten, über das Teilen-Fenster) und „Vorlage einlesen“ (öffnet bzw. legt die Akte an und übernimmt Aufteilung und Teilnehmer)
  - Gesamtsicherung ausgeblendet; der Bereich heißt „Sicherungen“
- **Punkteprotokoll:** In der Vereinsbegehung keine Mängelstatistik, dafür eine „Hilfe zur Bewertung“ (begangen, ohne Mängel in %) für den Punkt „Pflegezustand der Gärten“.
- **Neue Tests:** `test/kacheln_test.dart`.
- **Noch offen:** „Sicherungen zusammenführen“ übernimmt die Kacheln der anderen Tabletts noch nicht. Die Gärten kommen dazu, ihre Kachel bekommen sie über `fehlendeZuordnen` (erste freie Kachel, nicht unbedingt dieselbe lfd. Nr.). Das kommt in Schritt 4.
- **Zu prüfen:**
  1. Verein wählen: 98 Kacheln mit „–“.
  2. Einstellungen › Tablet 1 wählen; „Aufteilen“, Tablet 1–4 wählen und Kacheln antippen; Rahmenfarben und Zähler prüfen.
  3. Kachel antippen und 62 eintragen; noch eine Kachel mit 62 muss abgelehnt werden.
  4. Ohne Mängel ein- und ausschalten.
  5. Garten speichern: Danach kein Korrigieren mehr.
  6. Sortierung umschalten, „Nur Tablet 1“.
  7. Vorlage weitergeben, auf einem zweiten Gerät (oder nach einem Vereinswechsel) einlesen.

## 15.12.2026: Altfehler-Prüfung (NICHT kompiliert, NICHT getestet)

- **Übernommen aus der Gartenbegehung (bis a0c7aa5):** deren Altfehler-Prüfung vom 14.12.
  - Punkteeingabe nur Ziffern bis zur Höchstzahl (`PunkteGrenzeFormatter`)
  - Punktfelder werden nach dem Zurücksetzen bzw. Einspielen neu aufgebaut (`_protokollVersion`)
  - Punkte werden beim Einlesen begrenzt
  - gemeinsame Mängelliste `kStandardMaengel`
  - abgeschlossene Gärten beim Zusammenführen geschützt (`gartenErsetzbar`)
  - Datum der Nachkontrolle im Altbestand
  - Konflikte gab es nur bei der Version (bleibt 1.0.0+1), `programm_stand.dart` und den Foto-Texten in der iOS-Info.plist (Vereinsbegehung beibehalten, `CFBundleName` vereinsbegehung).
- **Neu gefunden und behoben** (1 und 3 betreffen auch die Gartenbegehung, dort ebenfalls nachziehen):
  1. **Zusammenführen prüfte die App nicht.** Eine Sicherung der Gartenbegehung ließ sich in die Vereinsbegehung zusammenführen und umgekehrt (beim Einspielen wurde das schon geprüft). Jetzt wird sie abgelehnt.
  2. **Zusammenführen über Begehungen hinweg:** Eine Tablet-Sicherung von Verein B landete in der geöffneten Begehung von Verein A. Jetzt kommt ein Hinweis, die passende Begehung zuerst zu öffnen.
  3. **Datum und Prüfer vom Vortag:** Nach dem Fortsetzen einer Akte, dem Einlesen einer Vorlage oder dem Einspielen einer Sicherung galten Datum und Prüfer des letzten Tages auch für neu erfasste Gärten. Jetzt läuft danach die Tagesprüfung (`_kopfTagespruefung`): Datum heute, Prüfer neu.
  4. **„/ 100“ stand fest im Code** (Punkteprotokoll, Übersicht, PDF zweimal). Jetzt gilt die Summe der Höchstpunkte (`_protokollMaximum`, `GesamtprotokollDaten.punkteMaximum`), wichtig für andere Verbände mit anderen Kriterien.
  5. Nach dem Wechsel in eine neue Akte wurden die Punktfelder nicht neu aufgebaut (`_protokollVersion` fehlte in `_begehungLeeren`).
  6. „Hilfe zur Bewertung“: Der Anteil ohne Mängel bezieht sich jetzt auf die begangenen Gärten, nicht auf alle.
- **Zusammenführen der Tabletts (Teil von Schritt 4, vorgezogen):** Die Kacheln des anderen Tablets werden übernommen, die Gärten landen also auf ihrer lfd. Nummer. Punkte werden nur übernommen, wenn hier noch keine sind, Vertreter nur, wenn hier noch keine eingetragen sind. Fehlermeldungen kommen ohne „Bad state:“.
- **Geprüft ohne Befund:**
  - Summen des Punkteprotokolls (5+25+40+30)
  - Prozente und Rundung (`Auswertung`)
  - Gesamtzahl 0 (kein Teilen durch 0)
  - Lesen der Daten mit `tryParse`
  - Kennungen mit UTC-Zeit
- **Zu prüfen:**
  - `flutter analyze`, `flutter test`, `flutter run -d macos`
  - Punkte über der Höchstzahl lassen sich nicht eintippen
  - Akte von gestern fortsetzen: Datum heute, Prüfer leer
  - Sicherung von Verein B in Verein A zusammenführen: Hinweis
  - Sicherung eines anderen Tablets desselben Vereins zusammenführen: Gärten auf ihren Kacheln

## 15.12.2026: Vereinsauswahl ohne seitenbreiten Knopf (NICHT kompiliert)

- Wunsch Siegmar: keine seitenbreiten Knöpfe. Der Knopf „Verein aus dem Register wählen“ ist entfallen.
- Das Feld „Kleingartenverein“ ist bei eingelesenem Register selbst die Auswahl: Antippen oder die Lupe öffnet die Suche. Darunter stehen als Hilfetext SV-Nr., VR und Gründungsjahr.
- Die Felder sind begrenzt: Verein höchstens 640, Gesamtzahl 280 Pixel breit. Ohne Register lässt sich der Verein weiter eintippen.

## 15.12.2026: Dateinamen für einen gemeinsamen NAS-Ordner (NICHT kompiliert)

- Anlass: Die 4 Tabletts sollen im WLAN der Geschäftsstelle auf der DS224+ sichern und dort ablegen; vermutlich per SMB über eine Android-App, die SMB-Freigaben im System-Dateidialog anbietet. Die Dateien mehrerer Tabletts liegen dann in einem Ordner und müssen eindeutig heißen.
- `_dateiVorsatz`: `Vereinsbegehung_SV<Nr>_<Kurzname ohne e. V.>` (in der Gartenbegehung unverändert `backupFilePrefix`); `_tabletTeil`: `_Tablet-<n>`.
- Ergebnis, Beispiel Fasanenaue, Tablet 1:
  - Sicherung `Vereinsbegehung_SV113_Fasanenaue_Tablet-1_Sicherung_20270615_1430.svgsicherung`
  - Gesamtprotokoll `Vereinsbegehung_SV113_Fasanenaue_protokoll_….pdf`
  - Garten-PDF `Vereinsbegehung_SV113_Fasanenaue_garten_62_….pdf`
  - ZIP `…_Tablet-1_garten_protokolle_….zip`, darin `Vereinsbegehung_SV113_Fasanenaue_Garten-62.pdf`
  - Vorlage `Vereinsbegehung_SV113_Fasanenaue_Vorlage_….json`

## 15.12.2026: Stufe A – Datenordner bzw. WebDAV für den Verband (NICHT kompiliert, NICHT getestet)

- Anforderung (Siegmar): Begehungen werden dauerhaft und automatisch auf der NAS in passende Unterordner abgelegt, wie bei den anderen Apps, ohne Zutun der Benutzer. Andere Verbände müssen das ohne Umschweife nutzen können. Die Tabletts gleichen nur im WLAN der Geschäftsstelle ab; WebDAV ist auf der DS224+ installiert.
- Die **Ordnerwahl** (Betriebsart: SVGCloud/WebDAV, Gemeinsamer Ordner, Nur auf diesem Gerät) ist in der Vereinsbegehung wieder eingeblendet; die Kacheltexte sind verbandsgerecht. Beim ersten Start bleibt es ohne Frage bei „Nur auf diesem Gerät“.
- **Inhaber des Ordners ist der Verband** (`_ordnerInhaber` = `organizationName`), nicht der begangene Verein: Vereinsprüfung, Beitreten, Anlegen und Stand-Stempel nutzen ihn. Der Vereinsname im Feld wird beim Beitreten bzw. Verbinden nie aus dem Ordner überschrieben, und es wird nie nach einem Vereinsnamen gefragt. Der Vereinsdaten-Abgleich (`_vereinsdatenAbgleichen`) ist aus. Vorschlag für einen neuen WebDAV-Ordner: „Vereinsbegehung“.
- **Begehungen:** Sie bleiben wie bei allen Apps unter `begehungen/<Jahr>/<Kennung>/` (Kennungen sind eindeutig, jede Begehung trägt ihren Verein). Übernommen werden aus dem Ordner nur die des geöffneten Vereins.
- **Protokolle:** `dokumente/Vereinsbegehung/<SV-Nr Kurzname>/Parzelle <Nr>/Begehung_<Nr>_<Datum>.pdf` (`_vereinsOrdnerName`), damit gleiche Parzellennummern verschiedener Vereine getrennt bleiben.
- „Verein und Gärten laden“ (aus der Kleingartenverwaltung) ist ausgeblendet; die Vereine kommen aus dem Register.
- **Hinweise:**
  - Den Ordner am besten verbinden, bevor auf dem Gerät Begehungen erfasst sind; sonst fragt die App einmal, ob der vorhandene Inhalt mitgenommen werden soll.
  - Geparkte Akten liegen weiter nur auf dem Gerät.
  - Texte der Dialoge „Anderer Verein“ bzw. „Beitreten“ sprechen noch vom Verein.
- **Offen, Stufe B:** Kacheln, Punkte, Teilnehmer und Vertreter je Akte über den Ordner abgleichen (ersetzt das Zusammenführen von Hand); Gesamtprotokoll im Vereinsordner ablegen; Verbandsname einstellbar für andere Verbände.
- **Zu prüfen:**
  - `flutter analyze`, `flutter test`, `flutter run -d macos`
  - Am Mac die NAS-Freigabe als „Gemeinsamer Ordner“ wählen und neu anlegen: Der Ordner trägt den Verbandsnamen, der Vereinsname im Feld bleibt.
  - Einen Garten erfassen und speichern: Unter `begehungen/…` liegt die Begehung, unter `dokumente/Vereinsbegehung/SV… /Parzelle …/` das PDF.
  - Am Tablet „SVGCloud / WebDAV“ mit der NAS-Adresse verbinden und beitreten.
  - Einen anderen Verein öffnen: Es kommen keine fremden Gärten aus dem Ordner.

## 15.12.2026: Version 1.0.1+2

- Die APKs der Vereinsbegehung hatten alle `versionCode` 1 (pubspec 1.0.0+1); Android bzw. Intune erkannte neue Stände deshalb nicht als Update. Jetzt `1.0.1+2`.
- **Regel:** Vor jeder Verteilung (APK über Intune, Windows-Installer, Upload zu Apple) die Zahl hinter dem „+“ um 1 erhöhen, bei Änderungen auch die Version davor. Nur in der `pubspec.yaml`, nie in Xcode.

## Zu prüfen am Mac (vor dem ersten Push)

1. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run -d macos`.
2. Erster Start: keine Frage „Wo sollen die Daten liegen?“, Marke „Nur auf diesem Gerät“.
3. Seitenleiste mit „Punkteprotokoll“; Punkte vergeben; Gesamtprotokoll-PDF enthält „Punkteprotokoll Verein“ und „Gesamtpunktzahl Verein: x / 100“, Überschrift „Protokoll zur Vereinsbegehung“, Logo des Stadtverbands.
4. Einstellungen: kein Bereich „Ordnerwahl“, „Begangener Verein“ ohne Logo, kein „Neues Begehungsjahr“.
5. Sicherung erstellen und einspielen; eine Sicherung der Gartenbegehung muss abgelehnt werden.
6. Gartenbegehung und Vereinsbegehung gleichzeitig auf dem Mac: getrennte Daten.
7. Nutzungsbedingungen lesen (Stadtverband als Nutzer).

## Offen

- Apple: App-ID `de.sv-gartenfreunde-halle.vereinsbegehung` im Developer-Portal und App in App Store Connect anlegen (Custom App / Apple Business Manager wie die Gartenbegehung).
- GitHub: Repo anlegen, Secrets für die Android-Signierung eintragen.
- Website: Eintrag für die Update-Prüfung (Android/Windows) und Download-Bereich.
- Später (Stufe 2): Ablage der Begehungen je Verein (Archiv/Datenordner des Verbands), eigenes Handbuch, Kopfzeile wie Kleingartenverwaltung (kommt über die Gartenbegehung).

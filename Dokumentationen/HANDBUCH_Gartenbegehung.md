# Handbuch Gartenbegehung – Zuarbeit für das gemeinsame Handbuch

Stand: 3.12.2026 · getestet und von Apple geprüft: 4.3.1 (49) · im Quellcode: 4.3.2 (50) mit Begehungen im Datenordner, Gerätename und Gesamtsicherung (A12), noch nicht gebaut und nicht getestet. Alles andere in diesem Dokument gilt für 4.3.1.
Quelle: Programmcode `lib/main.dart` (Flutter) und `MERKZETTEL.md` der Gartenbegehung.
Aufbau wie das Handbuch der Kleingartenverwaltung: **Teil A** nennt, wo die Gartenbegehung von den gemeinsamen Kapiteln abweicht; **Teil B** ist das Kapitel der Gartenbegehung. Gemeint ist die Ausgabe **„Gartenbegehung für Vereine“** (ohne Punktebewertung des Vereins; das „Punkteprotokoll“ gibt es in dieser Ausgabe nicht).

---

# Teil A – Abweichungen zu den gemeinsamen Kapiteln

## A1. Die Apps im Verbund
- Die Gartenbegehung ist die einzige App, die **nicht** mit einer eigenen Datei im Ordner `daten/` arbeitet: Ihre Erfassung (Begehungen, Mängel, Fotos, Unterschriften) liegt **nur auf dem Gerät** (App-Speicher, mit Sicherung sicherbar).
- Aus dem gemeinsamen Datenordner **liest** sie nur `daten/app_daten.json` der Kleingartenverwaltung (Vereinsname, Gesamtzahl der Gärten, Gartennummern). Sie schreibt dort **nie** in Dateien der anderen Apps.
- In den Datenordner schreibt sie nur fertige **PDF-Protokolle** nach `dokumente/Begehung/Parzelle <Nr>/Begehung_<Nr>_<JJJJ-MM-TT>.pdf` (**ab Build 48 automatisch**, siehe A11; zusätzlich der Knopf „PDFs im Datenordner ablegen“). Im Datenordner wird ein PDF desselben Tages ersetzt; in der SVGCloud wird nie überschrieben (die App hängt „(2)“ an). Außerdem legt sie dort Sicherungen unter `backups/gartenbegehung/` ab (A6).
- Es gibt keinen Austausch mit Kassenbuch oder Gartenvergabe.
- Der Datenordner ist **freiwillig**: „Die Begehung funktioniert auch ohne.“

## A2. Gemeinsamen Datenordner einrichten
- **Betriebsart (ab Build 48):** Beim ersten Start fragt die App „Wo sollen die Daten liegen?“ mit Kacheln **SVGCloud** (gemeinsamer Datenordner beim Stadtverband, für Vereine ohne eigene NAS), **Gemeinsamer Ordner (NAS, FRITZ!Box, Cloud-Ordner)** und **Nur auf diesem Gerät**; **Datenbank** ist ausgegraut („in Vorbereitung“). Dieselbe Auswahl steht später unter **Einstellungen › Speicherort und Datensicherung**. Gemeinsamer Ordner öffnet die Ordnerauswahl. **SVGCloud (ab Build 48, `svg_datenordner` 0.10.4, Stand 1.12.2026):** über das WebDAV-Laufwerk des Vereins statt über einen Verbindungsschlüssel. Dialog „Gerätezugang“ mit Verbindungsadresse (Vorgabe `https://svgcloud.de/webdav/club-`), Benutzername und Passwort (verdeckt, Einfügen erlaubt; Hinweis: die Angaben stehen auf svgcloud.de unter Cloud-Zugänge, für jedes Gerät einen eigenen Zugang anlegen). Ablauf: `SvgWebDavVerbindung.anmelden` → `ordnerListe` (Auswahl des Datenordners, „Neuen Ordner anlegen“ → `ordnerAnlegen`) → `ordnerWaehlen` → Vereinsprüfung über `daten/verein.json` (gleiche Rückfragen wie beim Ordner; bei anderem Verein oder Abbruch wird der Zugang wieder gelöscht). Der Zugang liegt als JSON im sicheren Speicher (flutter_secure_storage, Schlüssel `svgcloud_geraetezugang_gartenbegehung`), nie in den Einstellungen. Gemeinsame Dateien über `CloudGemeinsameDaten` mit dem relativen Pfad des Datenordners (`daten/app_daten.json`, Versionsprüfung über das ETag), Dokumente über `cloudDokumentAblegen`. Die Gartenbegehung liest `daten/app_daten.json` nur und schreibt dort nichts; sie legt Protokolle (`dokumente/Begehung/Parzelle <Nr>/…pdf`) und Sicherungskopien (`backups/gartenbegehung/<Präfix>_Sicherung_<JJJJMMTT>_<HHMM>.svgsicherung`, Endung unverändert, bis 100 MB; ältere Kopien „….svgsicherung.zip“ bleiben einspielbar, die App erkennt eine Sicherung am Inhalt) ab, nie überschreibend (gleicher Name → „(2)“). Ohne Internet: letzter Stand aus dem Zwischenspeicher (je Datenordner eigener Unterordner), graue Statuszeile „SVGCloud nicht erreichbar – letzter Stand von <Zeit>“; Nachholen beim Start, bei der Rückkehr und mit „Jetzt neu laden“; bei Konflikt die Rückfrage „Neu laden / Meine Fassung“. Grüne Statuszeile „SVGCloud – <Ordner> (<Vereinsname>)“. Wechsel Ordner → SVGCloud: Umzug des eigenen Bereichs (`speichern` mit `erwarteteFassung: ''`, vorhandene Dateien werden gemeldet, nicht überschrieben). „Ordner trennen“ = `abmelden`: löscht Zugang und Zwischenspeicher auf diesem Gerät. Mac/Windows: beides bleibt möglich (im System verbundenes WebDAV-Laufwerk als „Gemeinsamer Ordner“ oder die Kachel); das Handbuch empfiehlt die Kachel.
- **Vereinsprüfung (ab Build 48, `svg_datenordner` 0.5.0):** Vor „Verein und Gärten laden“ und „PDFs im Datenordner ablegen“ prüft die App, ob der Ordner zum eigenen Verein gehört. Bei einem anderen Verein wird nichts geladen oder geschrieben; ist es unklar, fragt die App („Es ist unser Ordner“); danach legt sie `daten/verein.json` an (nie überschrieben) und merkt sich die Kennung je Gerät. Gilt auch für SVGCloud.
![Einstellungen › Speicherort und Datensicherung: Karte „Gemeinsamer Datenordner und Datensicherung“ mit „Ordner auswählen“ (Beispiel aus der Kleingartenverwaltung)](../assets/handbuch/bilder/gemeinsam_A2_ordner_auswaehlen.jpg)
- **Leerer Ordner (ab 4.3.2):** Wählt man einen Ordner, in dem noch nichts liegt, fragt die App „Hier einen neuen Vereinsordner anlegen?“ (statt einer Warnung). Nach „Hier neu anlegen“ fragt sie, falls noch nicht eingetragen, den Namen des Vereins und legt die Vereinskennung (`daten/verein.json`) an.
- **Mac-Fenster (ab 4.3.2):** Beim ersten Start öffnet sich das Fenster mit 1280 × 900 Punkten mittig (bei kleineren Bildschirmen etwas kleiner), Mindestgröße 900 × 640; danach merkt sich die App Größe und Lage.
- **Anderer Verein? (ab Build 48):** Wählt man einen Ordner (oder in der SVGCloud einen Datenordner), vergleicht die App den Vereinsnamen und die Kennung in `daten/verein.json` mit dem eigenen Verein. Die Meldung **„Anderer Verein“** heißt: Dieser Ordner gehört nach seiner Kennung zu einem anderen Verein. Die App hat **nichts geladen und nichts geschrieben**. Dann bitte den Ordner des eigenen Vereins wählen (in der SVGCloud den Gerätezugang des eigenen Vereins eingeben). **Gehört das Gerät in Wahrheit zu diesem Verein** (typisch: die App wurde neu installiert und der Ordner gehört dem Verein, in dem man arbeitet), bietet die Meldung **„Verein beitreten“** (ab 4.3.2): Die App übernimmt Namen und Kennung des Vereins aus dem Ordner und arbeitet danach normal mit ihm; im Ordner wird dabei nichts verändert. Liegen auf dem Gerät schon Begehungen oder steht ein anderer Vereinsname, fragt die App vorher noch einmal nach; schon vorhandene Begehungen werden **nicht** in den Ordner dieses Vereins geschrieben (siehe „Lokale Daten fließen nie in einen fremden Ordner“ in A12). Wird das Gerät künftig für einen anderen Verein genutzt, zuerst „Ordner trennen“. Die Meldung **„Ordner prüfen“** erscheint, wenn die App es nicht entscheiden kann (zum Beispiel ein neuer, leerer Ordner oder ein Ordner ohne Kennung). **Im Zweifel „Abbrechen“:** Es passiert nichts, und man kann nachfragen. „Es ist unser Ordner“ nur wählen, wenn man sicher ist; die App legt dann `daten/verein.json` an (nie überschrieben).
- **Umzug mit Problemen (ab Build 48):** Bricht der Umzug in einen neuen Ordner ab (Netz weg, Ordner nicht erreichbar, Gerät eingeschlafen), ist nichts verloren: Der alte Ordner bleibt unverändert, und im neuen Ordner liegt, was schon kopiert war. **Einfach noch einmal denselben Ordner wählen** und „Inhalt mitnehmen“ bestätigen: Fehlendes wird nachgeholt, Vorhandenes bleibt unberührt und wird nie überschrieben.
- **SVGCloud: Registrierung und Vereinsbereich (Stand 29.11.2026):** Die SVGCloud ist der gemeinsame Datenordner des Stadtverbands für Vereine ohne eigene NAS. Der Verein registriert sich einmal auf svgcloud.de; dort richtet der Vereins-Admin auch die Cloud-Zugänge für die Geräte ein (die App fragt danach den „Gerätezugang“, siehe oben). Die Schritte mit Bildschirmfotos der Website:
  1. Startseite svgcloud.de.
  2. „Registrierung“: Antrag für den Verein ausfüllen.
  3. Der Antrag ist eingegangen (Bestätigungsseite).
  4. Per E-Mail kommt ein Bestätigungslink (24 Stunden gültig).
  5. Die E-Mail-Adresse ist bestätigt; der Stadtverband gibt den Verein frei.
  6. Anmelden mit dem Vereinszugang.
  7. Der Vereinsbereich zeigt Cloud-Zugänge, Mitglieder unterwegs und das Vereinslaufwerk.
  8. Im Arbeitsplatz liegen die Ordner des Vereins.
  9. Ein gemeinsamer Ordner (hier mit Lesezugriff).
![svgcloud.de: Startseite](../assets/handbuch/bilder/svgcloud_1_startseite.jpg)
![svgcloud.de: Registrierungsantrag des Vereins](../assets/handbuch/bilder/svgcloud_2_registrierung.jpg)
![svgcloud.de: Antrag erhalten](../assets/handbuch/bilder/svgcloud_3_antrag_erhalten.jpg)
![E-Mail mit Bestätigungslink (24 Stunden gültig)](../assets/handbuch/bilder/svgcloud_4_mail_bestaetigen.jpg)
![svgcloud.de: E-Mail-Adresse bestätigt](../assets/handbuch/bilder/svgcloud_5_email_bestaetigt.jpg)
![svgcloud.de: Anmeldung des Vereins](../assets/handbuch/bilder/svgcloud_6_login.jpg)
![svgcloud.de: Vereinsbereich mit Cloud-Zugängen, Mitgliedern unterwegs und Vereinslaufwerk](../assets/handbuch/bilder/svgcloud_7_vereinsbereich.jpg)
![svgcloud.de: Arbeitsplatz des Vereins](../assets/handbuch/bilder/svgcloud_8_arbeitsplatz.jpg)
![svgcloud.de: gemeinsamer Ordner mit Lesezugriff](../assets/handbuch/bilder/svgcloud_9_gemeinsamer_ordner.jpg)
- **Speicherorte auf diesem Gerät (ab Build 48):** Unter Einstellungen › „Speicherort und Datensicherung“ listet die App unter „Speicherorte auf diesem Gerät“ (einheitliche Bezeichnungen in allen vier Apps) Datenbereich der App, Gemeinsamer Datenordner, Begehungen und Fotos, PDFs, Sicherungen und eigenes Vereinslogo (Mac und Windows: Ordner-Symbol öffnet den Ordner).
- **Einstellungen › Speicherort und Datensicherung** (einheitliche Seite, Stand Build 48): Oben die vier Kacheln, darunter die gleich benannten Knöpfe **„Ordner auswählen“** (bietet beim Wechsel den Umzug an), **„Ordnerpfad speichern“** (nur Windows und Android; am Mac nicht nötig), **„Jetzt neu laden“** (liest Verein, Logo und Erreichbarkeit neu ein) und **„Ordner trennen“**. Darunter die app-eigenen Knöpfe „Verein und Gärten laden“ und „PDFs im Datenordner ablegen“. Es folgen die Liste der Speicherorte, **eine grüne Statuszeile** „Verbunden: <Vereinsname> · zuletzt gespeichert <Datum Uhrzeit>“ (Zeitpunkt der letzten Speicherung der Begehungsdaten auf diesem Gerät; grau „<Name> – nicht erreichbar“; Rot nur bei einem echten Fehler wie „Anderer Verein“) und **ein grauer Hinweis**: „Auf dem Mac den Ordner immer über „Ordner auswählen“ festlegen. Auf jedem Gerät darf der Pfad anders lauten – entscheidend ist derselbe Vereinsordner.“ Technische Angaben (Arbeitsbereich-ID, Datenstand) gehören nur ins Protokoll; die Gartenbegehung hat kein Protokoll und zeigt sie nicht. Paket `svg_datenordner` jetzt **0.10.4** (SVGCloud über das WebDAV-Laufwerk; Dateien bis 100 MB, Sicherungen unter `backups/`).
- Auf dem Mac den Ordner über die Auswahl festlegen (nur so gibt macOS die Freigabe).
![Rückfrage beim Wechsel des Datenordners (Beispiel aus der Kleingartenverwaltung, in der Gartenbegehung gleich)](../assets/handbuch/bilder/gemeinsam_A2_ordner_umzug.jpg)
- **Ordner wechseln:** Beim Wählen eines anderen Ordners zeigt die App, was im bisherigen Ordner liegt, und bietet „Inhalt mitnehmen“ an (kopiert mit Fortschrittsanzeige, überschreibt nie Vorhandenes, lässt den alten Ordner unverändert; Paket `svg_datenordner` 0.4.0, **ab Build 48**).
- **Vereinslogo:** Die App sucht ein Logo im Ordner `logos` (bevorzugt `vereinslogo.png|jpg`), sobald die Verwaltung dort eines ablegt (**ab Build 48**; Ablage durch die Verwaltung noch offen).

## A3. Mehrere Rechner und gleichzeitiges Arbeiten
- Es gibt keine gemeinsame Bearbeitung und keine Schreibsperre, weil die Erfassung lokal liegt. **Jedes Gerät hat seinen eigenen Stand.**
- Wird ein Verein mit mehreren Tablets oder Laptops begangen: je Gerät eine Sicherung erstellen und die Sicherungen auf **einem** Gerät **zusammenführen** (siehe B9). Sicherungen lassen sich dafür mit „Teilen“ (AirDrop, Mail, Teams …) senden (**ab Build 48**).
- In der Statuszeile der Kleingartenverwaltung steht, wann zuletzt gespeichert und mit dem Kassenbuch ausgetauscht wurde. In der Gartenbegehung zeigt die grüne Zeile unter „Speicherort und Datensicherung“ den letzten Speicherstand.
![Statuszeile: letzter Speicherstand (Beispiel aus der Kleingartenverwaltung)](../assets/handbuch/bilder/gemeinsam_A3_statuszeile.jpg)
- Hat jemand anderes in der Zwischenzeit gespeichert, zeigt die Verwaltung die rote Leiste „Nicht gespeichert“ und die Rückfrage „Änderung wurde nicht gespeichert“ (Neu laden / Meine Fassung speichern / Später). Die Gartenbegehung schreibt keine gemeinsamen Datendateien, sondern nur Protokolle und Sicherungen, und die werden nie überschrieben; deshalb gibt es dort kaum Konflikte.
![Konflikt: Rückfrage „Änderung wurde nicht gespeichert“ (Beispiel aus der Kleingartenverwaltung)](../assets/handbuch/bilder/gemeinsam_A3_konflikt.jpg)

## A4. Benutzer und Anmeldung
- **Start ohne Anmeldung.** Die Apps mit Seriennummer starten nach der einmaligen Aktivierung ohne Anmeldung. Die Gartenbegehung braucht keine Aktivierung, keine Anmeldung, keine Benutzer, keine Sperre und keinen Lizenzschlüssel. Wer die App und das Gerät hat, sieht alle Daten – das Gerät entsprechend schützen (Bildschirmsperre).
- **Mein Name auf diesem Gerät.** Damit Sperrmeldungen und Änderungsverlauf zeigen, wer gearbeitet hat, trägt jeder in den Einstellungen einmal „Mein Name auf diesem Gerät“ ein (Schlüssel `mein_name_v1`, nur auf dem Gerät, nie im Datenordner oder in der SVGCloud). Beim ersten Ablegen in den Datenordner oder die SVGCloud fragt die App einmal („Wie heißt du?“, überspringbar, `mein_name_gefragt_v1`). Der Name geht als `benutzer` an `svg_datenordner` (die Gartenbegehung schreibt dort keine Datendateien und nutzt keine Schreibsperre, deshalb ohne sichtbare Wirkung) und wird je Garten als **„erfasst von“** festgehalten (`GardenReview.erfasstVon`, gesetzt, wenn der Garten Inhalt bekommt; in Übersicht, Einzel- und Gesamtprotokoll, zusätzlich zu Teilnehmer / Prüfer; leer ohne Namen). Ein erster Name nachträglich: schon erfasste Gärten ohne Namen bekommen ihn; ein späterer anderer Name ändert Bestehendes nicht.
![Gartenbegehung: Einstellungen mit dem Feld „Mein Name auf diesem Gerät“](../assets/handbuch/bilder/gemeinsam_A4_mein_name.jpg)
- **Optionale Anmeldung (nur Kassenbuch und Kleingartenverwaltung).** Vereine mit mehreren Nutzern schalten dort unter Einstellungen › „Benutzer und Rechte“ eine einfache Anmeldung mit Benutzername oder E-Mail und Passwort ein (Schalter „Anmeldung beim Start“). Vorher muss ein Administrator registriert sein; er legt die Benutzer an und vergibt die Rechte, auch für die Übertragungen zwischen den Apps (zum Beispiel Forderungen übergeben oder Zahlungen zurückmelden). Eine Person hat ein Konto für beide Apps (`daten/benutzer.json`, Passwörter nur als Hash). Gartenvergabe und Gartenbegehung bleiben vorerst ohne Anmeldung; bei Bedarf lässt sie sich dort genauso einschalten. Später kann der Anmeldename den Wert „Mein Name“ ersetzen (alle Stellen lesen `_meinName` bzw. `KgvAnbindung.benutzerName`).
![Kassenbuch: Einstellungen › Benutzer und Rechte, Anmeldung optional (Schalter „Anmeldung beim Start“ aus)](../assets/handbuch/bilder/gemeinsam_A4_anmeldung.jpg)
![Kassenbuch: Dialog „Benutzer anlegen“](../assets/handbuch/bilder/gemeinsam_A4_benutzerverwaltung.jpg)
- **Passwort vergessen.** Ein Administrator setzt das Passwort zurück, oder es wird über die E-Mail-Adresse zurückgesetzt.
- **Was die Rechte leisten.** Die Rechte schützen **vor Versehen** in den Apps, nicht vor dem Zugriff auf den Datenordner: Wer an den Ordner selbst herankommt, kann die Dateien dort weiterhin öffnen. Die eigentliche Absicherung bleibt der Zugang zum Ordner (NAS-Konto, Cloud-Freigabe, SVGCloud-Zugang).
- Entfallen sind die frühere Anmeldeseite, der Demo-Modus und das Wiederherstellungs-PDF.

## A5. Lizenz
- **Keine Schlüsselabfrage** (auch nicht unter Windows und Android).
- **Ab Build 48:** Die Seitenleiste hat die Einträge **„Handbuch“** und **„Nutzungsbedingungen“** (in allen Apps gleich benannt). Der einheitliche Text (Rechteinhaber Stadtverband der Gartenfreunde Halle/Saale e. V.; Entwicklung Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert; Impressum; `https://sv-gartenfreunde-halle.de`) ist fest in die App eingebaut und wird nie aus dem Datenordner gelesen. Die Seite hat eine sichtbare Bildlaufleiste, „Schließen“ steht erst am Ende. In der Apple-Fassung (iPad, Mac) werden andere Plattformen nicht genannt. Der alte Eintrag „Lizenz / AGB“ und der Eröffnungsbildschirm sind entfallen.

## A6. Datensicherung
- **Nur von Hand**, keine automatische Sicherung. **Einstellungen › Speicherort und Datensicherung:** „Sicherung erstellen“, „Sicherung einspielen“ (ersetzt **alle** Daten des Geräts), „Sicherungen zusammenführen“ (nur Gartenbegehung).
- **Ab Build 48 verschlüsselt:** Beim Erstellen fragt die App ein Passwort (mindestens 8 Zeichen, zweimal). Gemeinsamer Baustein `SvgSicherung` aus `svg_datenordner` (AES-256-GCM, Schlüssel per PBKDF2); Dateiendung `.svgsicherung`; Inhalt ist weiterhin die ZIP-Datei mit Erfassung, Fotos, Unterschriften und eigenen Feldern. Das Passwort wird nirgends gespeichert. Ältere ZIP-Sicherungen ohne Passwort lassen sich weiterhin einspielen und zusammenführen.
- Jede erstellte Sicherung liegt zusätzlich im App-Ordner und erscheint in der Liste „Sicherungen auf diesem Gerät“. Ist ein Datenordner verbunden (und gehört zum eigenen Verein), liegt außerdem eine Kopie unter `backups/gartenbegehung/` im Datenordner. Der Dateiname ist überall gleich: `<Präfix>_Sicherung_<JJJJMMTT>_<HHMM>.svgsicherung`. Wird die Kopie nicht abgelegt (zu groß, abgelehnt, Ordner oder SVGCloud nicht erreichbar), meldet die App im Dialog „Sicherung erstellt“: „Sicherung auf diesem Gerät gespeichert, aber nicht in der SVGCloud (bzw. im Datenordner) abgelegt: <Grund>“. „Aus dem Datenordner wählen“ (SVGCloud) listet alle Dateien aus `backups/gartenbegehung/`, neueste zuerst.
- Vor „Alles zurücksetzen“ bietet die App „Sicherung vorher erstellen“ an.
![Karte „Datensicherung“ mit „Backup exportieren / importieren“ (Beispiel aus der Kleingartenverwaltung; in der Gartenbegehung heißt es „Sicherung erstellen / einspielen“)](../assets/handbuch/bilder/gemeinsam_A6_datensicherung.jpg)

## A7. Bedienung
- **Seitenleiste** links: in der Mitte das Menü (Begehung, Übersicht, Dokumente, Einstellungen); **unten** (ab 4.3.2, wie in der Gartenvergabe) Handbuch und Nutzungsbedingungen, darunter ein Block mit „Mein Name“ dieses Geräts und dem Vereinsnamen (Antippen öffnet die Einstellungen) und die Karte des Stadtverbands. Auf schmalen oder niedrigen Bildschirmen (iPhone, Android, kleines Fenster) bleiben nur die **Symbole** stehen, die Namen erscheinen als Hinweis beim Antippen/Darüberfahren.
- **Unten links** (ab Build 48, in allen Apps gleich): Logo des Stadtverbands, „Stadtverband der Gartenfreunde Halle/Saale e. V.“, App-Name, Version mit Build-Nummer und **Stand** (Datum und Uhrzeit des Programmstands) – bei Rückfragen bitte diese Angaben nennen. Benutzername und Funktion entfallen, weil es keine Anmeldung gibt.
- **Speicherort-Marke (ab 4.3.1):** In der Titelleiste, rechts neben dem Titel, steht in allen vier Apps gleich eine kleine Marke (Chip): gemeinsamer Ordner = Ordner-Symbol und letzter Teil des Pfades (z. B. „Cloud 113“), SVGCloud = Wolken-Symbol und „SVGCloud · <Ordner>“, sonst Laptop-Symbol und „Nur auf diesem Gerät“. Blau = verbunden, grau = nicht erreichbar (Text „<Name> – nicht erreichbar“), rot = echter Fehler (z. B. „Anderer Verein“). Hinweis beim Überfahren/langen Drücken: vollständiger Pfad bzw. Adresse (ohne Zugangsdaten) und „zuletzt gespeichert …“; Antippen öffnet Einstellungen › Speicherort und Datensicherung. **Verhalten bei fehlendem Ordner (ab 4.3.1):** Start ohne Wartezeit; die Marke zeigt höchstens ca. 10 s „<Name> – wird verbunden …“ mit Drehsymbol. Nicht erreichbar (z. B. VPN aus; auch ein Mac-Lesezeichen, das sich nicht auflösen lässt) = grau „<Name> – nicht erreichbar“ plus gelbes Band mit „Erneut verbinden“ und „Einstellungen“. Die App prüft alle 30 s und bei der Rückkehr in die App selbst, löst auf dem Mac das gespeicherte Lesezeichen neu auf (ohne Meldung des Systems) und meldet „Wieder verbunden mit <Name>“; eine neue Ordnerwahl ist nicht nötig. Löst die Freigabe zuerst ohne Einhängen, dann mit stillem Einhängen des NAS auf und übernimmt einen geänderten Einhängepunkt („Cloud 113-1“); lässt sie sich nicht einlösen, nennt Band und Hinweis den Grund und das Band bietet „Ordner neu freigeben“ (Ordnerwahl im bisherigen Ordner). Rot nur bei einem echten Fehler (anderer Verein, keine Zugriffsrechte, Datei beschädigt) mit dem Grund im Hinweis; der Fehlerzustand wird nie gespeichert, sondern bei jedem Start und Verbinden neu ermittelt. Anders als in den anderen Apps sperrt die Gartenbegehung das Bearbeiten nicht, weil die Begehungsdaten auf dem Gerät liegen. Schmal (iPhone): nur das Symbol, der Name steht im Hinweis. Dieselbe Schreibweise gilt in der Statuszeile der Speicherort-Seite.

**Dateidialoge merken sich den Ordner (ab 4.3.1).** Jeder Öffnen- und Speichern-Dialog startet im zuletzt für diesen Zweck benutzten Ordner (nur auf diesem Gerät gemerkt). Noch nichts gemerkt: bei Dateien, die die App selbst erzeugt, im passenden Unterordner des Datenordners, bei fremden Dateien in Downloads. Ist der gemerkte Ordner nicht erreichbar (VPN aus, Stick fehlt), startet der Dialog still im Ersatzordner, ohne Fehlermeldung; der gemerkte Ordner bleibt gespeichert. Auf iPad, iPhone und Android bestimmt das System den Startordner. Die Dialoge der Gartenbegehung:

| Dialog | Zweck | Startordner, wenn nichts gemerkt |
|---|---|---|
| Sicherung speichern („Speichern unter“, Vorschlag z. B. Sicherungsname mit Datum) | backup | <Datenordner>/backups/gartenbegehung, sonst Downloads |
| Sicherung einspielen / Sicherungen zusammenführen | backup | wie oben; bei der SVGCloud zuerst die Liste „Aus dem Datenordner wählen“ (backups/gartenbegehung), darunter „Andere Datei vom Gerät …“ |
| Garten-PDFs (ZIP) speichern | garten_zip | <Datenordner>/dokumente/Begehung, sonst Downloads |
| PDF speichern (PDF-Vorschau) | pdf | <Datenordner>/dokumente/Begehung, sonst Downloads |
| Foto Upload | foto | Downloads |
| Vereinslogo auswählen | logo | Downloads |
| Datenordner wählen | datenordner | der bisherige Datenordner, sonst zuletzt gewählter Ordner, sonst Downloads |
- **Schriftgröße:** Symbol „Tт“ in der Kopfzeile, 70 bis 140 % in Zehnerschritten (**ab Build 48**; Mac-Standard 110 %); gilt auch für den Text in den PDFs. Die Einstellung gilt nur für dieses Gerät und bleibt bei „Alles zurücksetzen“ erhalten.
- **Vereinslogo:** Einstellungen › Logo (**ab Build 48**): Umschalter „Stadtverband / Vereinslogo“ für die PDFs; „Logo auswählen …“ (png oder jpg). Ohne Vereinslogo steht auf den PDFs das Logo des Stadtverbands (Platzhalter) und oben links in der Seitenleiste das App-Symbol; sobald ein Vereinslogo vorhanden ist (eigene Datei oder Ordner `logos`), zeigt die Seitenleiste dieses. Vorgabe für die PDFs ist dann das Vereinslogo. **Entfernen:** „Gewähltes Logo entfernen“ löscht die eigene Datei (dann gilt ein Logo aus `logos`, falls vorhanden, sonst App-Symbol und Stadtverbandslogo); „Logo aus dem Datenordner nicht verwenden“ schaltet das Logo aus `logos` ab (Datei bleibt unverändert; „… wieder verwenden“ macht es rückgängig; beim Wechsel des Datenordners wird die Sperre aufgehoben). Beschädigte Bilder werden ignoriert. Das Verbandslogo unten links bleibt immer.
![Seitenleiste und Nutzungsbedingungen der Gartenbegehung](../assets/handbuch/bilder/gemeinsam_A5_nutzungsbedingungen.jpg)
![Seitenleiste der Kleingartenverwaltung 8.5.0 mit Handbuch, Nutzungsbedingungen und Fußblock (in der Gartenbegehung gleich aufgebaut)](../assets/handbuch/bilder/gemeinsam_A7_seitenleiste.jpg)
![Schriftgröße: Auswahl 70 bis 140 Prozent (Beispiel aus der Kleingartenverwaltung)](../assets/handbuch/bilder/gemeinsam_A7_schriftgroesse.jpg)
- **Farben:** blaue Akzentfarbe; Statusfarben (fertig grün, in Bearbeitung orange) bleiben.

## A8. Entfällt
- Das gemeinsame Kapitel „Demo: Musteranlage“ entfällt: Den Demo-Modus gibt es in keiner App mehr. (Zum Ausprobieren legt man in der Gartenbegehung Gartennummern von Hand an und setzt danach „Alles zurücksetzen“ ein.) Die Nummerierung bleibt bestehen, damit die Verweise stimmen.

## A9. Ausgefüllte Tabellenvorlagen einlesen
- Die Gartenbegehung liest **keine Tabellen oder Vorlagen** ein; es gibt keinen Import. Aus dem Datenordner übernimmt sie nur Verein und Gartennummern (siehe A1).
- Für die Apps mit Import gelten gemeinsam diese Regeln (Stand 25.11.2026): Excel (.xlsx) wird direkt gelesen, CSV nur ersatzweise (Trennzeichen und Zeichensatz werden erkannt, sonst Rückfrage). Die App schlägt die Zuordnung der Spalten anhand der Überschriften vor, der Verein bestätigt. Danach wird bereinigt und in einer **Vorschau** (Original und Ergebnis) gezeigt; jede geänderte oder nicht verstandene Zeile ist markiert. Übernommen wird erst nach Bestätigung, mit vorheriger Sicherung und Protokoll.
- Regeln für Werte: Zahlen je Spalte (deutsch oder englisch) erkennen und Einheiten entfernen; Datum nie raten (TT/MM gegen MM/TT: Wert über 12 entscheidet, sonst Rückfrage); Platzhalter wie „????“ oder „-“ werden leer; Gartennummern ohne Präfix und führende Nullen („Garten 01“ → 1, „58 a“ → 58a); Telefon und PLZ immer als Text (fehlende führende 0 ergänzen und markieren; PLZ auf 5 Stellen); Zähler-, Mitglieds- und Uhrnummern behalten ihre führenden Nullen; IBAN prüfen, fehlerhafte nicht übernehmen; Summen- und Fußzeilen nicht als Garten übernehmen.
- Quelle der Regeln: Dokument „Zusammenführungs-Assistent: Bestandsaufnahme und Bauplan“, Abschnitt „Importregeln“. Bilder folgen später nach der Bilderliste.

## A10. Update-Prüfung (nur Android und Windows)
- **Ab Build 48:** Die Android- und die Windows-Fassung fragen beim Start im Hintergrund (höchstens einmal in 24 Stunden) die Website `sv-gartenfreunde-halle.de` nach der neuesten Version dieser App. Ist sie höher und nicht pausiert, erscheint „Neue Version verfügbar“ mit „Jetzt laden“ (öffnet den Browser), „Später“ und „Diese Version überspringen“. Die neue Version wird über die vorhandene installiert, die Daten bleiben erhalten.
- Von Hand: **Einstellungen › Programm › „Nach Updates suchen“** (meldet auch „Sie haben die neueste Version“).
- Gesendet werden nur App-Nummer und Plattform. Fehler und fehlendes Netz bleiben unbemerkt; der Start wird nie aufgehalten.
- iOS und macOS prüfen nicht (dort aktualisiert der App Store); der Menüpunkt fehlt dort.

---

## A11. Protokolle sicher im Datenordner (ab Build 48)
- **Automatisch ablegen:** Sobald der Datenordner erreichbar ist (App-Start, Rückkehr in die App, nach „Garten als fertig markieren“, nach dem Verbinden oder „Jetzt neu laden“), legt die App die Protokolle **aller fertigen Gärten** selbst unter `dokumente/Begehung/Parzelle <Nr>/` ab, **nur neue oder geänderte**, mit Vereinsprüfung (still, ohne Rückfragen; bei „anderer Verein“ oder „unklar“ wird nichts geschrieben). Kurze Meldung „3 Protokolle im Datenordner abgelegt“. Je Garten merkt sich die App einen Fingerabdruck von Mängeln, Bemerkung, Fotos, Datum, Verein und Unterschriften; ändert sich etwas, wird das Protokoll neu abgelegt. Der Stand gilt je Datenordner (Pfad) und wird bei „Alles zurücksetzen“ gelöscht.
- Der Knopf „PDFs im Datenordner ablegen“ bleibt für den Fall von Hand (alle Gärten mit Inhalt).
- **Vor „Alles zurücksetzen“:** Gibt es fertige Gärten, deren Protokoll noch nicht im Datenordner liegt, bietet die App zuerst „Jetzt im Datenordner ablegen“ an und nennt die Zahl. Ist kein Datenordner verbunden oder erreichbar, warnt sie: „X Protokolle liegen nur auf diesem Tablet (auf dem Mac/PC: Gerät) und gehen beim Zurücksetzen verloren.“
- **Neues Begehungsjahr beginnen** (Einstellungen › Export und Programm; ab 4.3.2, noch nicht gebaut): schließt das Begehungsjahr ab. Die App legt zuerst alle Begehungen und Protokolle im Datenordner ab (ohne Verbindung geht es nicht weiter), bietet eine Sicherung an und leert dann die Gärten auf diesem Gerät. Verein, Standardfelder, Logo und Einstellungen bleiben. Im Datenordner wird nichts gelöscht: Die Protokolle der früheren Jahre bleiben dort unter `dokumente/Begehung/Parzelle …` und `begehungen/<Jahr>/` liegen und sind in der Kleingartenverwaltung aufrufbar. Aus früheren Jahren übernimmt die App keine Begehungen mehr zurück auf das Gerät.
- **Im Vorjahr nicht begangen:** Gärten, die im Vorjahr nicht gespeichert wurden, tragen in der Gartenliste das Zeichen „Uhr mit Strich“; der Filter „Im Vorjahr nicht begangen“ zeigt nur diese, die Übersicht nennt ihre Nummern. Das Zeichen verschwindet, sobald der Garten im neuen Jahr gespeichert ist. Ohne Angaben zum Vorjahr (erstes Jahr) wird nichts gekennzeichnet. Damit alle Gärten erscheinen, vorher „Verein und Gärten laden“ ausführen.
- **Übersicht:** Am fertigen Garten zeigt ein kleines Wolkenzeichen „im Datenordner“ (grün) oder „nur auf dem Tablet“ (durchgestrichene Wolke; orange bei verbundenem Datenordner, grau ohne). Darüber steht eine Legende.
- Ersetzt den früheren Vorschlag „Fotos abgeschlossener Begehungen löschen“.

## A12. Begehungen im Datenordner und Gesamtsicherung (ab 4.3.2, noch nicht gebaut; Ablageorte laut „Datensync“, svg_datenordner 0.11.0)
- **Ablage:** Ist ein Datenordner oder die SVGCloud verbunden, legt die App jede Begehung samt Fotos, Unterschriften und Nachkontrollen dort ab: `begehungen/<Jahr>/<Kennung>/begehung_<Geräte-Kennung>.json` und die Fotos unter `begehungen/<Jahr>/<Kennung>/fotos/`. Gearbeitet wird weiter zuerst auf dem Gerät; ohne Verbindung (VPN aus, Stick fehlt) geht alles wie bisher, die Ablage wird beim nächsten Zugriff nachgeholt.
- **Automatisch:** Wenige Sekunden nach jedem Speichern, beim App-Start, bei Rückkehr in die App und nach dem Wiederverbinden schreibt die App neue und geänderte Begehungen selbst in den Ordner (still, nur Neues oder Geändertes; Fotos nur einmal). Der Knopf „Begehungen jetzt abgleichen“ stößt es von Hand an.
- **Anzeige:** Im Kasten „Speicherort“ steht „n Begehungen noch nicht im Datenordner“ (orange) bzw. „Alle n Begehungen liegen im Datenordner“ (grün); bei der SVGCloud „… in der SVGCloud“. Dieselbe Zahl steht im Hinweis des Speicherort-Zeichens. Meldet der Abgleich einen Fehler, steht der Grund dahinter.
- **Eigene Kennung, nichts wird überschrieben:** Jede Begehung bekommt beim Anlegen eine Kennung `<Geräte-Kennung>-<Zeit UTC>-<Zufall>` (daraus ergibt sich das Jahr im Ordnernamen). Jedes Gerät schreibt nur seine **eigene** Fassungsdatei `begehung_<Geräte-Kennung>.json`. Ändert ein Gerät eine Begehung, die auf einem anderen Gerät entstanden ist, legt es daneben seine eigene Fassung ab; die Datei des anderen Geräts bleibt unberührt. Beim Übernehmen auf ein neues Gerät gilt die zuletzt abgelegte Fassung, die anderen bleiben als Verlauf im Ordner und in der Gesamtsicherung.
- **Geräte-Datei:** `geraete/gartenbegehung/<Gerätename>.json` (über den Baustein, Format `svg-geraeteabgleich`): Gerätename, Zeitpunkt des letzten Abgleichs, Zahl der Begehungen im Ordner, Zahl der noch nicht abgelegten. Der **Gerätename** steht unter Einstellungen › „Mein Name auf diesem Gerät“ und lässt sich ändern (Vorgabe: Systemname; auf iPad/iPhone, wo das System keinen brauchbaren Namen liefert: „Tablet“ plus vier Zeichen). Jedes Gerät braucht einen eigenen Namen, sonst überschreiben sich zwei Geräte die Datei. Wird der Name geändert, ersetzt die App die alte Datei im Ordner (nicht in der SVGCloud). Sie wird nach jedem Abgleich und mindestens alle 10 Minuten erneuert; die Gesamtsicherung zeigt daran, welches Gerät länger als 14 Tage nicht verbunden war.
- **Alte Ablage:** Dateien der ersten Fassung unter `daten/gartenbegehung/begehungen`, `…/fotos` und `…/geraete` verschiebt die App beim ersten Abgleich je Ordner an die neuen Orte, ohne etwas zu überschreiben (in der SVGCloud wird kopiert; das Alte bleibt dort liegen, weil es kein Löschen gibt).
- **Standardfelder:** `daten/gartenbegehung/einstellungen.json` ({standardfelder: [{id, label}], geaendertVon, geaendertAm}). Beim ersten Kontakt mit einem Ordner übernimmt die App fehlende Standardfelder von dort, danach schreibt sie bei jeder Änderung.
- **Vereinslogo:** Das eigene Logo wird nach `logos/vereinslogo.png|jpg` gelegt, aber nur, wenn dort noch keines liegt (ein von der Kleingartenverwaltung abgelegtes wird nie überschrieben).
- **Aus dem Ordner holen:** „Begehungen aus dem Datenordner übernehmen“ (neues Gerät, Neuinstallation) lädt Begehungen samt Fotos, die hier noch nicht vorkommen und deren Gartennummer hier noch leer ist. Vorhandenes wird nie überschrieben; die Meldung nennt übernommene, schon vorhandene und übersprungene Begehungen.
- **Gesamtsicherung:** Einstellungen › „Speicherort und Datensicherung“, direkt unter „Ordner auswählen“: Überschrift „Gesamtsicherung“, Erklärung und die Knöpfe „Gesamtsicherung erstellen …“ und „Gesamtsicherung zurückspielen …“ (Texte aus dem Baustein, in allen vier Apps gleich). Vor dem Erstellen legt die App die eigenen Begehungen ab, zeigt den Bericht (Zahl der Dateien, Größe, letzter Abgleich je Gerät; bei Geräten, die länger nicht verbunden waren, farbig hervorgehoben) und fragt nach dem Ziel (am Mac/PC Ordnerwahl, am besten ein USB-Stick; liegt das Ziel im Datenordner, folgt eine Rückfrage; auf iPad/iPhone/Android wird im Zwischenspeicher gepackt und über „Teilen“ gespeichert). Der Fortschritt zeigt „n von m“ und hat „Abbrechen“. Das Zurückspielen prüft die Datei und den Verein (bei einem anderen Verein wird nur der Text gezeigt, bei Unklarheit gibt es eine zweite Bestätigung), zeigt, was ersetzt wird, sichert den bisherigen Stand unter `backups/vor_wiederherstellung/` und lädt danach neu; Begehungen aus der Sicherung, die auf diesem Gerät fehlen, werden übernommen. Belegt gerade ein anderes Gerät die Schreibsperre, nennt die App es und bittet, es gleich noch einmal zu versuchen. Bei „Nur auf diesem Gerät“ arbeitet die Gesamtsicherung mit dem lokalen Datenordner der App (dort liegen ebenfalls `begehungen/` und `logos/`). Bei der SVGCloud (WebDAV) sind die Knöpfe ausgegraut: „Gesamtsicherung am Mac oder PC mit verbundenem Vereinslaufwerk erstellen.“
- **Speicherorte auf diesem Gerät:** Mit Datenordner zeigen „Begehungen und Fotos“ und „Eigenes Vereinslogo“ den Ort im Datenordner (`begehungen/`, `logos/`); der Datenbereich der App heißt dann „Zwischenspeicher der App“ (Arbeit ohne Verbindung).
- **Lokale Daten fließen nie in einen fremden Ordner (ab 4.3.2, svg_datenordner 0.14.0 „LokalerStand“; noch nicht gebaut):** Das Gerät trägt einen Stempel (`svg_lokaler_stand.json` im Datenbereich der App): Ort und Vereinskennung des Ordners, mit dem sein Stand zuletzt abgeglichen wurde, dazu die Betriebsart („gemeinsam“ oder „lokal“). Die App schreibt Begehungen, zusätzliche Felder, Logo, Protokolle und Sicherungskopien nur in einen Ordner, dessen Kennung (`daten/verein.json`) zum Stempel passt; der Ort darf sich ändern (NAS neu eingebunden). Sonst gewinnt der Ordner: nichts wird geschrieben, der Grund steht in der Begehungen-Zeile der Speicherort-Karte, der Stand des Geräts bleibt unberührt. Ist lokal nichts, was geschützt werden müsste, gehört der leere Bestand ab dem Verbinden zum Ordner. Unter „Ordner auswählen“ (auch „Jetzt neu laden“) entscheiden Sie bei abweichendem oder fehlendem Stempel: **Mitnehmen** (nur, wenn die Begehungen noch zu keinem anderen Verein gehörten), **Beiseitelegen und Ordner laden** (Sicherung als JSON unter `backups/verworfene_lokale_kopie/` im Datenbereich der App, Begehungen, Standardfelder und eigenes Logo werden hier geleert, der Stand des Ordners wird geladen; die Fotodateien bleiben im App-Ordner liegen) oder **Abbrechen** (nichts wird geschrieben). Leerer Ordner mit lokalem Bestand: Frage „Diesen Bestand als Erstbestand verwenden?“, „Nein, leer beginnen“ legt den Bestand beiseite. „Verein beitreten“ legt vorhandene Begehungen eines anderen Vereins nur beiseite. Beim ersten Start der Version bekommen verbundene Geräte den Stempel aus ihrer gemerkten Kennung (`verein_kennung_v1`). **Betriebsart:** Beim ersten Verbinden mit einem gemeinsamen Ordner gilt der bisherige lokale Datenordner als getrennt (Hinweisdatei `NICHT_MEHR_BENUTZT.txt` darin); die App fällt nie auf ihn zurück, auch nicht bei Verbindungsabbruch oder verlorener Ordnerwahl (dann Hinweis „Keine Verbindung zum Datenordner …“). Erst „Nur auf diesem Gerät“ oder „Ordner trennen“ stellt wieder auf lokal um. Erfassen bleibt auch ohne Verbindung möglich: Begehungen liegen auf dem Gerät und werden nachgereicht (eigene Fassung je Gerät, nichts wird überschrieben).
- **Gerät leeren (ab 4.3.2, noch nicht gebaut; svg_datenordner 0.13.0):** Einstellungen › „Sicherungen und Gesamtsicherung“, ganz unten: roter Knopf „Gerät leeren …“ mit Erklärung (Texte aus dem Baustein). Setzt die App auf diesem Gerät auf „wie neu installiert“: Der Datenbereich der App (Begehungen, Fotos, PDFs, Sicherungen auf dem Gerät, Logo, Zwischenspeicher der SVGCloud), alle gemerkten Einstellungen (Ordner, Name, Gerätename, Fensterlage), der gespeicherte SVGCloud-Zugang und auf dem Mac die gemerkten Ordnerfreigaben werden entfernt. Der **Datenordner des Vereins bleibt unverändert**. Ablauf: Bericht (Zahl und Größe der Dateien, Zahl der Einstellungen; bei „Nur auf diesem Gerät“ der Hinweis, dass der lokale Datenordner mit entfernt wird) mit Rückfrage „Jetzt leeren“ (rot) oder „Abbrechen“ → Ziel der Sicherung (am Mac/PC Ordnerwahl, am besten USB-Stick oder „Downloads“; ein Ordner im Datenbereich der App wird abgelehnt; auf iPad/iPhone/Android im Zwischenordner packen und über „Teilen“ speichern) → Wartedialog mit „n von m“ (ohne Abbrechen) → Meldung mit Namen der Sicherung und „Bitte die App jetzt beenden und neu öffnen.“ Die Sicherung `Geraet_leeren_Gartenbegehung_<Gerät>_<Datum>.zip` wird nach dem Schreiben Datei für Datei mit Prüfsummen kontrolliert; scheitert das, wird **nichts** entfernt. Bis zum Neustart schreibt die App nichts mehr (kein Speichern, keine Ablage, kein Abgleich), und die Meldung lässt sich nicht schließen. Unter Windows und Linux werden nur die eigenen Unterordner der App im Dokumente-Ordner geleert, nie der Dokumente-Ordner selbst.
- **Ohne Verbindung weiterarbeiten (ab 4.3.2, noch nicht gebaut; svg_datenordner 0.15.0):** Bricht die Verbindung ab (NAS aus, VPN weg, kein Internet), arbeitet die App auf dem Gerät weiter; „Nur Lesen“ gibt es nicht. Das gelbe Band und die Speicherort-Marke („Ohne Verbindung – wird später übertragen“) nennen, wie viel wartet: Begehungen und Protokolle, die noch nicht im Datenordner liegen, und bei der SVGCloud Dateien mit Änderungen. Übertragen wird automatisch beim Start, beim Zurückkommen in die App und alle 30 Sekunden, solange die Verbindung fehlt; danach meldet die App „Verbindung wieder da – n Änderungen in den Datenordner übertragen.“ Hat in der Zwischenzeit ein anderes Gerät dieselbe SVGCloud-Datei geändert, fragt die App mit dem Text des Bausteins „Neu laden“ (Änderungen dieses Geräts werden beiseitegelegt) oder „Meine Fassung speichern“. Die Begehungen selbst bekommen nie einen Konflikt: Jedes Gerät legt seine eigene Fassung ab. Auf den alten lokalen Datenordner fällt die App nie zurück. „Gerät leeren“ warnt vorher, wenn noch etwas wartet.
- **Eigene ZIP-Sicherungen** (`.svgsicherung`) bleiben möglich; für die Gesamtsicherung sind sie nicht mehr nötig.
- **Bewusst nur auf dem Gerät:** Mein Name, Schriftgröße, Betriebsart und Zugangsdaten, Kopfdaten der laufenden Begehung (Datum, Teilnehmer, Gesamtzahl), lokale PDF-Kopien.

# Teil B – Gartenbegehung

## B1. Überblick und Ablauf einer Begehung
Die Gartenbegehung hält fest, welche Mängel auf den Parzellen eines Vereins gefunden wurden, und erzeugt daraus ein Protokoll als PDF. Sie arbeitet auch **ohne Netz** (Kamera, Speicherung und PDF laufen auf dem Gerät) – ideal in der Gartenanlage ohne WLAN und Mobilfunk.

Typischer Ablauf:
1. **Grunddaten** prüfen: Datum (mit heute vorbelegt), Verein (fest aus den Einstellungen), Prüfer (jeden Tag neu eintragen) – oder mit „Verein und Gärten laden“ aus der Kleingartenverwaltung übernehmen.
2. Gartennummer auswählen oder neu anlegen.
3. **Mängel abhaken**, Bemerkung schreiben, Fotos machen.
4. Im Garten **unterschreiben** lassen (Verein, Prüfer) und den Garten mit **Garten als fertig markieren** speichern: danach unveränderbar. Weiter mit dem nächsten.
5. In der **Übersicht** kontrollieren.
6. **PDF erstellen** (ganzes Protokoll oder je Garten), speichern, teilen oder drucken.
7. Bei Bedarf **Nachkontrolle** (behobene Mängel abhaken, neu unterschreiben, unveränderbar speichern; mehrere möglich) und neues PDF.
8. Eine **Sicherung** erstellen, bevor die App aktualisiert wird oder das Gerät wechselt.

## B2. Seite „Begehung“: Grunddaten
Oben stehen vier Felder: **Datum** (antippen für Kalender), **Kleingartenverein** (nur Anzeige, wird unter Einstellungen › Vereinsangaben festgelegt), darunter **Teilnehmer / Prüfer** und **Gesamtzahl Anlage** (Gesamtzahl der Gärten). Diese Eingaben werden sofort gespeichert. Das Datum steht am ersten Start eines Tages auf heute; der **Prüfer wird an jedem neuen Tag geleert** und muss neu eingetragen werden. Jede Begehung hält Datum, Verein und Prüfer fest, sobald der Garten Inhalt bekommt; spätere Änderungen oben ändern erfasste Gärten nicht. Im Garten stehen die Zeilen „Begehung am …“, „Verein“ und „Prüfer“; **Datum/Prüfer ändern** (unter dem Datum) wirkt nur für diesen Garten und nur bis zum Speichern.

Darunter vier Kennzahlen: **Gesamtzahl Anlage**, **fertig bewertet**, **ohne Mängel**, **gespeicherte Fotos**.

![Seite Begehung: Grunddaten und Kennzahlen](../assets/handbuch/bilder/gb_B2_grunddaten.jpg)

Datum und Teilnehmer / Prüfer gelten für **neu erfasste Gärten** (**ab Build 48**, Fehlerbehebung 27.11.2026). Jede Begehung (jeder Garten) hält beides fest, sobald sie Inhalt bekommt (Mangel, Bemerkung, Foto, „ohne Mängel“); ein anderes Datum oder ein anderer Prüfer oben ändert bereits erfasste Begehungen nicht. Im Garten steht „Begehung am <Datum> · <Prüfer>“ mit „Datum/Prüfer ändern“ (nur dieser Garten). Einzel-PDF, ZIP, Protokoll im Datenordner (Dateiname `Begehung_<Nr>_<Datum>.pdf`) und Übersicht nutzen das Datum der jeweiligen Begehung; das Gesamtprotokoll nennt im Kopf den Tag (oder von – bis) und die Prüfer, jeder Garten trägt sein „Begehung am“ und seinen Prüfer. Die Unterschriften (Kenntnisnahme) bleiben für die ganze Anlage gemeinsam.

## B3. Garten auswählen oder neu anlegen
- Gartennummer eintippen (z. B. `42` oder `42 B`) und bestätigen: Ein neuer Garten wird angelegt, ein vorhandener ausgewählt.
- **Garten suchen** filtert die Liste. Die Gärten stehen als Kacheln: **fertig** hellgrün mit Häkchen, **in Bearbeitung** hellorange, ausgewählt dunkelgrün.
- **Gartennummer ändern** korrigiert eine falsch angelegte Nummer, möglich bis zum Speichern des Gartens.
- **Verein und Gärten laden** (Einstellungen › Datenordner) legt alle Gartennummern des Vereins aus der Kleingartenverwaltung an, ohne bereits Erfasstes zu verändern.

![Gartenkacheln](../assets/handbuch/bilder/gb_B3_gartenkacheln.jpg)

## B4. Bewertung eines Gartens (Mängelliste)
Unter „Bewertung Garten <Nr>“ steht die Liste der Mängel zum Abhaken. Zurzeit 25 Standardmängel, zum Beispiel: „1/3 Wirtschaft fehlt“, „Zu hohe Hecke am Weg“, „Beete fehlen“, „Obstbäume fehlen“, „Garten verwildert“, „Vermüllung der Parzelle“, „unzulässige Bebauung und Versiegelung von Flächen“, „Solaranlage vorhanden“, „Invasive Pflanzen vorhanden“.
- **Ohne Mängel erfassen:** Wenn die Parzelle ohne Beanstandung ist, diesen Knopf antippen. Der Garten zählt dann als „ohne Mängel geprüft“. Wird danach ein Mangel angehakt, entfällt diese Markierung. Die Parzelle ist damit noch nicht gespeichert (erst unterschreiben, dann **Garten als fertig markieren**).
- **Bemerkung:** freier Text je Garten.
- **Status** (Chip am Garten): **offen** (noch nichts erfasst), **in Bearbeitung** (sobald ein Mangel, ein Foto, eine Bemerkung oder „ohne Mängel“ erfasst ist), **fertig** (Knopf **Garten als fertig markieren** = Speichern, danach gesperrt, siehe B7). Fällt der Inhalt ganz weg, wird der Garten wieder „offen“.

![Mängelliste eines Gartens](../assets/handbuch/bilder/gb_B4_maengelliste.jpg)

## B5. Zusätzliche Felder
Eigene Mängel/Kriterien, die der Verein zusätzlich prüfen möchte:
1. Unter der Mängelliste **Feld hinzufügen**, Bezeichnung eintragen.
2. Optional **„Als Standard für diesen Verein merken“**: Das Feld steht dann bei jeder künftigen Begehung bereit und überlebt App-Updates und „Alles zurücksetzen“. Bei neuem Gerät kommt es über eine eingespielte Sicherung zurück.
3. **Zur Liste hinzufügen**; **Fertig** schließt den Editor.
- Die Bezeichnung gilt für den ganzen Verein, angehakt wird je Garten. Zusatzfelder zählen wie Mängel (Statistik, Diagramm, Nachkontrolle, Übersicht, PDF).
- Entfernen: Minus rechts an der Zeile (mit Rückfrage, wenn das Feld irgendwo angehakt ist). Eine Bezeichnung lässt sich nicht ändern – entfernen und neu anlegen.

![Zusätzliches Feld hinzufügen](../assets/handbuch/bilder/gb_B5_zusatzfelder.jpg)

## B6. Fotos
- **Foto machen:** nimmt mit der Kamera des Geräts auf (iPad, iPhone, Android). Am Mac und unter Windows kann die Kamera eingeschränkt sein; dort **Foto Upload** nehmen.
- **Foto Upload:** Bild aus Fotos/Dateien wählen.
- Die Fotos stehen unter „Fotos zu Garten <Nr>“ im richtigen Seitenverhältnis und lassen sich mit **Bild löschen** entfernen. Sie werden in der App gespeichert (Kameraaufnahmen komprimiert) und kommen mit in die Sicherung und ins PDF.

![Fotos zu einem Garten](../assets/handbuch/bilder/gb_B6_fotos.jpg)

## B7. Garten speichern, Unterschriften und Nachkontrolle
**Unterschriften je Garten.** Unter der Mängelliste jedes Gartens stehen zwei Felder, **Unterschrift Verein** und **Unterschrift Prüfer / Teilnehmer**. Mit dem Finger oder Stift unterschreiben, **Übernehmen**. Die Unterschriften bestätigen nur die **Kenntnisnahme**; sie **ersetzen keine qualifizierte elektronische Signatur** und keine gesetzlich vorgeschriebene Schriftform. Misslingt eine Unterschrift, lässt sie sich **bis zum Speichern löschen** und neu erfassen.

**Speichern = unveränderbares Dokument.** Der Knopf **Garten als fertig markieren** speichert die Begehung. Danach lässt sich nichts mehr ändern: Mängel, Bemerkung, Fotos, Gartennummer, Datum, Verein, Prüfer und Unterschriften sind gesperrt, die Unterschriftenfelder deaktiviert; ein Hinweis „Gespeichert am … – unveränderbar“ erscheint. Vor dem Speichern ist die Gartennummer änderbar. Ein gespeicherter Garten lässt sich nicht wieder öffnen (nur Sicherung zurückspielen). Frühere, schon „fertige“ Gärten gelten als gespeichert.

**Nachkontrolle (mehrere möglich).** Bei einem gespeicherten Garten mit Mängeln startet **Nachkontrolle durchführen** einen neuen Eintrag mit dem heutigen Datum und einem eigenen Prüfer. Jeder noch offene Mangel wird als **behoben** markiert oder bleibt offen. Jede Nachkontrolle hat einen **eigenen Prüfer und eigene Unterschriften** von Verein und Prüfer; **Nachkontrolle speichern** macht sie zu einem **unveränderlichen Eintrag**, weitere sind später möglich; **Verwerfen** bricht eine noch nicht gespeicherte Nachkontrolle ab. Die ursprüngliche Begehung bleibt unverändert. Beliebig viele Nachkontrollen nacheinander, jede mit Datum, Prüfer und Unterschriften. Im Einzelgarten-PDF erscheinen sie mit ihren Unterschriften, in der Übersicht „x von y Mängeln behoben“.

![Nachkontrolle](../assets/handbuch/bilder/gb_B7_nachkontrolle.jpg)
![Nachkontrolle mit eigenen Unterschriften und „Nachkontrolle speichern“](../assets/handbuch/bilder/gb_B7_nachkontrolle_speichern.jpg)

## B8. Seite „Übersicht“
- **Gesamtübersicht der Anlage:** je Garten Status, Mängel („ohne Mängel geprüft“ oder Aufzählung), Nachkontrolle und Bemerkung; dazu die **Mängelstatistik** (wie oft jeder Mangel vorkommt, Zahl der Gärten ohne Mängel).
- **Unterschriften** gibt es in der Übersicht nicht mehr; sie werden je Garten geleistet (B7).
- Der Knopf **PDF erstellen** erzeugt das Gesamtprotokoll.

![Gesamtübersicht der Anlage mit Mängelstatistik](../assets/handbuch/bilder/gb_B8_uebersicht.jpg)

## B9. PDF erstellen, speichern, teilen
- **Gesamtprotokoll** („Protokoll zur Gartenbegehung“): Kopf mit Logo und Datum, Grunddaten (Verein, Prüfer, Zahl der bewerteten Gärten, Gärten mit/ohne Mängel), Mängelstatistik mit Diagramm, je Parzelle Status, Mängel, Bemerkung, Fotos, **ohne Unterschriften** (diese stehen nur im Einzelgarten-PDF). Fußzeile mit Version und Seitenzahl.
- **PDF für diesen Garten:** Einzelprotokoll („Protokoll zur Gartenbegehung – Einzelgarten“) mit Mängeln, Bemerkung, Fotos, den **Unterschriften der Begehung** und allen **Nachkontrollen** mit Datum, Prüfer, behobenen Mängeln und Unterschriften.
- **Garten-PDFs (ZIP) exportieren** (Einstellungen › Export): ein PDF je Garten in einer ZIP-Datei zum Speichern oder Teilen.
- **PDF-Vorschau:** unten **Drucken**, **Teilen** (fehlt unter Windows) und **Speichern** (**ab Build 48**; Systemdialog „Speichern unter“ – geht ohne WLAN und Mobilfunk).
- **PDFs auf diesem Gerät (ab Build 48):** „Speichern“ legt zuerst eine Kopie im App-Ordner ab (Seite **Dokumente › Auf diesem Gerät gespeichert**; öffnen, teilen, löschen) und bietet danach „Speichern unter …“ an.
- **Im Datenordner ablegen:** Fertige Gärten legt die App selbst ab (A11). Von Hand: Einstellungen › Speicherort und Datensicherung › „PDFs im Datenordner ablegen“ speichert für jeden Garten mit Inhalt ein PDF bei der Parzelle (siehe A1). Die Seite **Dokumente › Im Datenordner abgelegt** zeigt sie an; Antippen öffnet die Vorschau.
- **Logo auf dem PDF:** Stadtverbandslogo (Standard) oder Vereinslogo (Einstellungen › Logo, **ab Build 48**).

![Gesamtprotokoll als PDF, erste Seite](../assets/handbuch/bilder/gb_B9_protokoll_pdf.jpg)

## B10. Einstellungen im Überblick
Vereinsangaben · Logo (ab Build 48) · Speicherort und Datensicherung (Betriebsart, Datenordner; Sicherung erstellen, einspielen, zusammenführen; Liste „Sicherungen auf diesem Gerät“ mit Teilen, Zusammenführen, Einspielen, Löschen – ab Build 48) · Export (Garten-PDFs als ZIP) · Zurücksetzen („Alles zurücksetzen“ löscht alle Eingaben, Fotos und Bewertungen; Sicherungen, Standardfelder, Schriftgröße und Vereinslogo bleiben erhalten; vorher Prüfung der Protokolle, siehe A11).

## B11. Sicherungen zusammenführen (mehrere Geräte)
1. Auf jedem Gerät **Sicherung erstellen** (Passwort vergeben; Dialog: „Teilen“, „Speichern unter …“ oder „Fertig“).
2. Die Sicherungsdateien auf **ein** Gerät bringen (AirDrop, Mail, Teams, Dateien-App) und das Passwort weitergeben.
3. Dort **Sicherungen zusammenführen** wählen (eine Datei) oder in der Liste mehrere Sicherungen ankreuzen und **„Ausgewählte zusammenführen“** (älteste zuerst). Die App fragt je Datei das Passwort.
4. Gibt es dieselbe Gartennummer auf mehreren Geräten, fragt die App einmal, ob vorhandene Gärten **überschrieben** werden sollen. Beim Überschreiben gilt die neueste Sicherung.
5. Danach die Daten durchsehen und eine neue Sicherung erstellen.
**Nicht** verwenden: „Sicherung einspielen“ – es ersetzt alle Daten des Geräts.

![Rückfrage beim Zusammenführen von Sicherungen](../assets/handbuch/bilder/gb_B11_backups.jpg)

## B12. Häufige Fragen
- **Neuinstallation am Mac:** Die App in den Papierkorb zu ziehen reicht nicht, die Einstellungen und die auf dem Gerät gespeicherten Begehungen bleiben im Ordner `~/Library/Containers/de.sv-gartenfreunde-halle.gartenbegehung`. Für eine echte Neuinstallation diesen Ordner löschen. **Vorher** prüfen, dass alle Begehungen im Datenordner liegen („Alle n Begehungen liegen im Datenordner“) oder eine Sicherung erstellen: Mit dem Ordner gehen die auf dem Gerät gespeicherten Begehungen und Fotos verloren.
- **Ich habe kein WLAN/Mobilfunk in der Anlage.** Alles läuft lokal. Die PDF-Vorschau hat „Speichern“; die PDFs liegen auf dem Gerät und lassen sich später teilen.
- **Das Foto-Symbol macht am Mac/PC kein Bild.** „Foto Upload“ nehmen.
- **Ich habe die falsche Sicherung eingespielt.** „Sicherung einspielen“ ersetzt alle Daten; Sicherungen vor jeder größeren Änderung aufbewahren.
- **Ich habe das Sicherungspasswort vergessen.** Ohne Passwort lässt sich die Sicherung nicht öffnen.
- **Wo ist mein PDF?** Dokumente › „Auf diesem Gerät gespeichert“ (ab Build 48) bzw. „Im Datenordner abgelegt“.
- **Welche Version läuft?** Unten links: Version und Stand.
- **Falsche Gartennummer?** „Gartennummer ändern“ geht bis zum Speichern.
- **Gespeicherten Garten ändern?** Nicht möglich (gewollt); Ergänzungen über eine Nachkontrolle.
- **Unterschrift misslungen?** Vor dem Speichern löschen und neu schreiben.
- **Prüfer fehlt am nächsten Tag?** Der Name wird jeden Tag neu eingetragen.
- **Drucken am Mac hängt.** In 4.2.2 (47) ein Fehler des Druckplugins; in Build 48 behoben.

---

# Anhang – Wie die vier Apps zusammenarbeiten
(Übernommen aus dem Dokument „Wie die vier Apps zusammenarbeiten“, Stand 25.11.2026, ohne den technischen Anhang; angepasst am 29.11.2026: Gerätezugang statt Verbindungsschlüssel, Verhalten der Gartenbegehung bei Protokollen.)

Die vier Apps des Stadtverbandes arbeiten mit **einem gemeinsamen Datenordner**. Jede Angabe wird nur in einer App erfasst und von den anderen mitgenutzt. Ein neuer Pächter aus der Gartenvergabe steht so sofort in der Kleingartenverwaltung, und eine Zahlung im Kassenbuch senkt dort automatisch die offene Forderung.

Dieses Kapitel gehört zum gemeinsamen Benutzerhandbuch. Es richtet sich an Vorstände, Schatzmeister und Fachberater der Vereine und erklärt, welche App was führt, wie die Daten von einer App zur anderen kommen und was ein Verein dabei beachten muss.

## Überblick: wer führt was
Die Kleingartenverwaltung ist der Mittelpunkt. Sie führt Verein, Parzellen, Mitglieder und Rechnungen; die drei anderen Apps lesen daraus und liefern ihr zu. Gartenvergabe und Gartenbegehung haben keine Verbindung zum Kassenbuch.

| App | führt selbst | liest aus anderen Apps | liefert an andere Apps |
|---|---|---|---|
| Kleingartenverwaltung | Verein, Parzellen, Mitglieder, Zähler, Rechnungen, Ratenpläne, Sicherheitsleistungen | Zahlungen aus dem Kassenbuch | Forderungen an das Kassenbuch; Verein und Parzellen an Gartenvergabe und Gartenbegehung |
| Gartenvergabe | Vergaben (Bewerber, Übernahme, Vertragsunterlagen) | Verein, Parzellen, Zähler, Vorpächter | neue Pächter und Mitpächter, Austritt des Vorpächters, Pachtvertrag als PDF |
| Gartenbegehung | Begehungen und Protokolle | Verein und Parzellennummern | Begehungsprotokolle als PDF |
| Kassenbuch | Kontoumsätze, Barzahlungen, Belege, Eingangsrechnungen, Kontenplan | offene Forderungen aus der Verwaltung | Zahlungen mit Zuordnung zur Rechnung |

Der Grundsatz dahinter: Die Verwaltung führt alles, was **gefordert** wird; das Kassenbuch führt alles, was **tatsächlich fließt**. Was eine App liest, ändert sie nicht. Einzige Ausnahme ist die Übergabe aus der Gartenvergabe: Sie trägt den neuen Pächter auf Knopfdruck direkt in die Mitglieder der Verwaltung ein.

(Das Schaubild „Verbindungen der vier Apps · ein Datenordner“ steht im Quelldokument und wird beim Zusammenführen des gemeinsamen Handbuchs übernommen.)

## Die Verbindungen im Einzelnen

### Gartenvergabe → Kleingartenverwaltung: der neue Pächter
Die Gartenvergabe übernimmt Verein, Parzellen, Zähler und Vorpächter aus der Verwaltung, damit nichts doppelt eingegeben wird. Ist die Vergabe fertig, übergibt sie den Pächter mit **„An Kleingartenverwaltung übergeben“**:

1. Der Pächter wird als Mitglied der Parzelle angelegt, mit Eintrittsdatum und als Rechnungsempfänger. Ein Mitpächter kommt dazu, aber ohne Rechnung.
2. Beim bisherigen Pächter trägt sie den Austritt zum Übernahmedatum ein. Eine Parzelle im Leerstand gilt danach als verpachtet.
3. Die Vertragsunterlagen liegen danach als PDF beim Pächter unter **Dokumente › Pachtvertrag › Parzelle …**.

Voraussetzung: Die Parzelle ist in der Verwaltung angelegt, Gartennummer, Übernahmedatum und Name sind ausgefüllt. Eine zweite Übergabe aktualisiert dieselben Mitglieder, statt sie doppelt anzulegen. In der Verwaltung danach einmal **„Jetzt neu laden“**.

### Gartenbegehung ↔ Kleingartenverwaltung: die Protokolle
Die Gartenbegehung übernimmt Vereinsnamen und Parzellennummern aus der Verwaltung. Begangen wird oft ohne Netz: Die Tablets speichern alles auf dem Gerät. Zurück im Netz legt die App je Garten ein Protokoll unter **Dokumente › Begehung › Parzelle …** ab, und die Verwaltung zeigt es beim Pächter an. In einem Ordner (NAS, Cloud-Ordner) ersetzt eine zweite Ablage am selben Begehungstag das Protokoll; in der SVGCloud wird nie überschrieben, dort hängt die App „(2)“ an den Dateinamen.

### Kleingartenverwaltung ↔ Kassenbuch: Forderungen und Zahlungen
Die Rechnung schreibt die Verwaltung, die Zahlung bucht das Kassenbuch. Beide tauschen sich über zwei Dateien im Ordner `austausch` aus, jede wird nur von ihrer App geschrieben:

- **Forderungen** (von der Verwaltung, nach jedem Speichern): die Rechnungsempfänger mit Mitgliedsnummer, Garten und Mandatsreferenz, alle Rechnungen des offenen Jahres mit ihren Positionen, dazu Überträge, Altbestand, Stornos und Ratenpläne. Anschriften stehen nicht darin.
- **Zahlungen** (vom Kassenbuch, nach jedem Speichern): jede Einzahlung mit der Rechnung, auf die sie geht, auch Teil-, Über- und Rückzahlungen.

So läuft eine Zahlung durch:

1. Der Schatzmeister liest den Kontoauszug als Datei ins Kassenbuch ein (CAMT.053; Sammeleinzug mit den Einzelposten aus camt.054).
2. Das Kassenbuch ordnet jede Zahlung zu: zuerst über die Rechnungsnummer im Verwendungszweck, dann über die Mandatsreferenz der Lastschrift. Übrig gebliebene schlägt es nach Garten oder Name vor; der Schatzmeister bestätigt unter **Journal › „Zahlungen zuordnen“**.
3. Die Zahlung wird nach Kostenart auf die Konten verteilt. Bei einer Teilzahlung wird die **Pacht immer zuletzt** beglichen. Geht eine Zahlung auf mehrere Rechnungen, zuerst auf die mit der frühesten Fälligkeit.
4. Die Verwaltung liest die Zahlungen und zeigt bei jeder Rechnung, was bezahlt und was offen ist. Ein Überschuss wird Guthaben des Pächters (im Kassenbuch auf Konto 35100) und mit der nächsten Rechnung verrechnet.

Eine Rücklastschrift macht die Rechnung wieder offen. Eine Buchung, die im Kassenbuch gelöscht oder storniert wird, nimmt die Zahlung in der Verwaltung zurück.

## Der gemeinsame Datenordner
Alle Vereinsdaten liegen in einem Ordner, den jede App unter **„Ordner auswählen“** einmal eingestellt bekommt. Wo er liegt, entscheidet der Verein:

- auf einer **NAS** (z. B. Synology) oder dem Speicher der **FRITZ!Box**,
- in einem **Cloud-Ordner** wie OneDrive, iCloud Drive oder der Telekom-Cloud,
- auf der **SVGCloud** des Stadtverbandes – für Vereine ohne eigene NAS. Der Verein registriert sich auf svgcloud.de; dort legt der Vereins-Admin unter „Cloud-Zugänge“ für jedes Gerät einen eigenen Zugang an. In jeder App wird einmal der Gerätezugang (Verbindungsadresse, Benutzername, Passwort) eingegeben und der Datenordner gewählt. Ohne Internet arbeitet die App mit dem zuletzt geladenen Stand weiter und speichert nach, sobald die Verbindung wieder da ist.

Von unterwegs oder vom Tablet erreicht man eine NAS über das VPN der FRITZ!Box (WireGuard). Für NAS und Cloud-Ordner brauchen die Apps keinen eigenen Netzzugang, nur für die SVGCloud eine Internetverbindung.

**Was im Ordner liegt**

| Ordner | Inhalt | geschrieben von |
|---|---|---|
| `daten` | die Datenbestände der Apps, je App eine Datei | jede App ihre eigene (Gartenvergabe zusätzlich bei der Übergabe in die der Verwaltung) |
| `austausch` | Forderungen und Zahlungen zwischen Verwaltung und Kassenbuch | Verwaltung bzw. Kassenbuch |
| `dokumente` | je Art und Parzelle: Pachtvertrag, Begehung, Briefwechsel, Sonstiges | Gartenvergabe, Gartenbegehung, Verwaltung |
| `rechnungen` | Rechnungen als PDF je Parzelle | Verwaltung |
| `backups` | Sicherungen | alle Apps |
| `locks` | Schreibsperre und angemeldete Sitzungen | alle Apps, automatisch |
| `logos`, `protokoll` | Vereinslogo, Änderungsprotokoll | Verwaltung |

Das Kassenbuch hat daneben noch eigene Ordner für Belege, Journal, Steuer und Jahresabschlüsse; sie werden später mit der Archivierung geordnet.

**Mehrere Personen gleichzeitig.** Mehrere Rechner und Apps können gleichzeitig mit dem Ordner arbeiten. Beim Speichern setzt jede App für einen Augenblick eine **Schreibsperre**; wer gerade dran ist, steht darin. Kommt eine zweite App in diesem Moment, meldet sie „Gerade nicht möglich“ und man versucht es gleich noch einmal. Hat jemand anderes inzwischen gespeichert, lädt die App erst den neuen Stand, statt ihn zu überschreiben. (Die Gartenbegehung schreibt keine Datendateien in den Ordner und braucht die Schreibsperre nicht.)

**Benutzer und Anmeldung.** Die Apps starten nach der einmaligen Aktivierung mit der Seriennummer ohne Anmeldung. Damit Sperrmeldungen und Änderungsverlauf zeigen, wer gearbeitet hat, trägt jeder in den Einstellungen einmal „Mein Name auf diesem Gerät“ ein. Vereine mit mehreren Nutzern können in Kassenbuch und Kleingartenverwaltung zusätzlich eine einfache Anmeldung mit Benutzername oder E-Mail und Passwort einschalten. Vorher muss ein Administrator registriert sein. Er vergibt die Rechte, auch für die Übertragungen zwischen den Apps. Eine Person hat ein Konto für beide Apps. Ein vergessenes Passwort setzt ein Administrator zurück, oder es wird über die E-Mail-Adresse zurückgesetzt. Gartenvergabe und Gartenbegehung bleiben vorerst ohne Anmeldung. Die Rechte schützen vor Versehen in den Apps. Wer an den Datenordner selbst herankommt, kann die Dateien dort weiterhin öffnen – die eigentliche Absicherung bleibt der Zugang zum Ordner (NAS-Konto, Cloud-Freigabe, SVGCloud).

**Was auf jedem Gerät bleibt.** Wo der Ordner liegt, merkt sich jedes Gerät selbst, denn jeder Rechner erreicht ihn unter einem anderen Pfad. Auch Ansichtseinstellungen und heruntergeladene Kopien bleiben lokal. Vereinsdaten liegen dagegen nur im Datenordner (die Erfassung der Gartenbegehung bleibt auf dem Gerät und kommt in die Sicherung).

## Nutzungsarten und Aufrüsten
Jede App läuft auch allein voll. Ein Verein kann mit einer App beginnen und jederzeit weitere dazunehmen, ohne Daten neu einzugeben.

| Der Verein nutzt … | so arbeitet er |
|---|---|
| eine App allein | Daten nur auf diesem Gerät oder schon im gemeinsamen Ordner. Das Kassenbuch allein ist ein digitaler Kassenhefter. |
| Verwaltung + Gartenvergabe und/oder Gartenbegehung | Pächterwechsel und Begehungsprotokolle kommen ohne Abtippen in die Verwaltung. |
| Verwaltung + Kassenbuch | Zahlungen werden nur einmal gebucht; die Verwaltung weiß ohne Handeingabe, was offen ist. Die beste Variante für den Schatzmeister. |
| alle vier Apps | alles oben zusammen, in einem Ordner |

**Eine weitere App dazunehmen:** In der neuen App unter „Ordner auswählen“ denselben Datenordner wählen, den die anderen schon benutzen. Die App findet Verein und Parzellen dort vor.

**Den Ordner wechseln**, etwa von „nur auf diesem Gerät“ auf die NAS: In der App einfach den neuen Ordner wählen. Die App zählt, was im bisherigen Ordner liegt (z. B. „4 Datendateien, 78 Rechnungen, 18 Dokumente“), und nimmt auf Wunsch alles mit. Dabei wird nichts überschrieben, was im neuen Ordner schon liegt, und der alte Ordner bleibt als Sicherung erhalten. Von Hand kopieren geht auch, dann aber immer zusammenführen, nie ersetzen (Finder: ⌥ gedrückt halten → „Zusammenführen“; Windows: „Diese Dateien überspringen“).

**Eine Programmsicherung ist kein Umzug:** Die Sicherungen der Apps enthalten die Daten, aber nicht die abgelegten PDFs (Rechnungen, Verträge, Protokolle).

## Ablauf im Vereinsjahr
Im Jahreslauf greifen die Apps an diesen Stellen ineinander:

1. **Pächterwechsel (laufend):** Vergabe in der Gartenvergabe, Übergabe an die Verwaltung, Vertrag liegt beim Pächter. Zählerstände bei der Übergabe ablesen.
2. **Gartenbegehung (meist Sommer):** Begehung auf dem Tablet, danach Protokolle im Datenordner ablegen; die Verwaltung zeigt sie beim Pächter.
3. **Rechnungen (ein- oder zweimal im Jahr):** Die Verwaltung schreibt die Jahresrechnungen. Mit dem Speichern stehen sie als Forderungen für das Kassenbuch bereit. Nur der Rechnungsempfänger zahlt; Mit- und Zweitpächter erhalten eine Kopie ohne Forderung.
4. **Zahlungen (laufend):** Kontoauszüge als Datei ins Kassenbuch einlesen, zuordnen, fertig. Bar- und Teilzahlungen, Lastschriften, Daueraufträge und Raten werden genauso gebucht.
5. **Mahnen:** In der Verwaltung sieht man ohne Handeingabe, wer noch offen ist.
6. **Jahresende, immer in dieser Reihenfolge:** (a) Das Kassenbuch bucht alle Einzahlungen des Jahres. (b) Die Verwaltung schließt das Rechnungsjahr; Guthaben und offene Beträge gehen ins neue Jahr. (c) Danach folgt der Kassenabschluss.

Umgekehrt ließen sich späte Zahlungen im alten Jahr nicht mehr zuordnen. Eine Zahlung vom Februar auf die Rechnung des Vorjahres ordnet das Kassenbuch trotzdem richtig zu, solange die Rechnung noch offen ist.

## Was bewusst nicht verbunden ist
- **Gartenvergabe und Gartenbegehung ↔ Kassenbuch:** keine Verbindung. Geld läuft immer über die Rechnung der Verwaltung.
- **Sicherheitsleistungen** führt nur die Verwaltung; sie stehen nicht in den Austauschdateien.
- **Anschriften und Bankdaten der Mitglieder** gehen nicht ans Kassenbuch. Es bekommt nur Name, Garten, Mitgliedsnummer und Mandatsreferenz.
- **Bank:** Die Apps sind nicht mit dem Bankkonto verbunden. Kontoauszüge kommen als Datei aus dem Online-Banking (CAMT.053), Lastschriften gehen als Datei hinaus.
- **Eingangsrechnungen von Strom und Wasser** führt das Kassenbuch. Die Verwaltung rechnet die Verbräuche der Gärten selbst ab.
- **Gleichzeitiges Bearbeiten derselben Daten** verhindert die Schreibsperre (in der SVGCloud die Versionsprüfung des Servers). Gleichzeitig am selben Datensatz zu arbeiten, ginge erst mit einer Datenbank – die ist zurückgestellt.
- **Deinstallation:** Löscht man eine App, bleiben die Vereinsdaten im Datenordner unberührt. Windows zeigt danach nur einen Hinweis, wo sie liegen.

**Noch im Aufbau** (Stand 25.11.2026): Lastschriftdatei der Verwaltung mit der Rechnungsnummer als Referenz, GiroCode auf der Rechnung, Archivierung und Jahresabschluss über beide Apps, Wahl der Betriebsart beim ersten Start.

---

## Offen für die Zusammenführung
- A1/A12: Ab 4.3.2 legt die Gartenbegehung ihre Begehungen unter `begehungen/<Jahr>/<Kennung>/` im Datenordner ab (Orte mit „Datensync“ abgestimmt) und hat den Menüpunkt „Gesamtsicherung“ aus svg_datenordner 0.11.0. A1, A3 und A6 nach dem Test neu schreiben (A1 sagt noch, die Erfassung liege nur auf dem Gerät).
- Stand 30.11.2026: B2, B4, B7, B8, B9 und B12 beschreiben Speichern/Sperre/Unterschrift je Garten/Nachkontrolle (Code noch nicht kompiliert und nicht getestet). Die Bilder `gb_B2`, `gb_B4`, `gb_B7`, `gb_B8` wurden am 30.11.2026 erneuert; neu ist `gb_B7_nachkontrolle_speichern`.
- Entschieden am 26.11.2026: Schreibweise „e. V.“ (mit Leerzeichen), Entwicklung „Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert" (auch in der PDF-Fußzeile). Der Vereinsregistereintrag schreibt „e.V.“.
- Mit den anderen Apps abgleichen: Betriebsart-Kacheln, Fußblock der Seitenleiste, Handbuchseite mit eingebauter Datei.
- Neu aufnehmen nach den Umbauten: Seite „Speicherort und Datensicherung“, Übersicht mit Wolkenzeichen, Sicherungs-Dialog; `gb_B11_backups.jpg` zeigt noch die alten Bezeichnungen „Backup“.
- Bildschirmfotos (Stand 29.11.2026, aus „Bildschirmfotos für die Handbücher“): eingebaut sind alle abgehakten Bilder der Gartenbegehung (`gb_B2` … `gb_B9_protokoll_pdf`, `gb_B11_backups`), alle `gemeinsam_…`-Bilder (A2, A3, A4, A5, A6, A7; mehrere zeigen Kassenbuch oder Verwaltung und sind in der Bildunterschrift so gekennzeichnet) und `svgcloud_1` bis `svgcloud_9`; alle auf höchstens 1600 px Breite (JPEG 80). Nicht eingebaut: `gb_B9_datenordner` (alte Karte „Kleingartenverwaltung“ mit „Anderen Datenordner“ / „Trennen“; Datei nach `_to_delete` verschoben) und alle `kgv_…`-Bilder (gehören zum Handbuch der Verwaltung). Fehlende Bilder (bewusst ohne Platzhalter): Kassenbuch erster Start, Import-Vorschau, SVGCloud in der App (siehe MERKZETTEL).
- Mit den anderen Apps abgleichen: Seitenleiste, Schriftgröße 70–140 %, Logo-Regeln (Vereinslogo-Datei `logos/vereinslogo.png` muss die Verwaltung ablegen), „Speichern“ in der PDF-Vorschau in allen Apps.

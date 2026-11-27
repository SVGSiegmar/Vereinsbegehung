# Handbuch Gartenbegehung – Zuarbeit für das gemeinsame Handbuch

Stand: 26.11.2026 · veröffentlicht: 4.2.2 (47) · im Quellcode: 4.2.3 (48), noch nicht gebaut (Build 48 enthält die gemeinsamen Festlegungen vom 26.11.2026, alles noch ungetestet). Abschnitte mit „(ab Build 48)“ gelten erst nach dem nächsten Build und sind noch nicht getestet.
Quelle: Programmcode `lib/main.dart` (Flutter) und `MERKZETTEL.md` der Gartenbegehung.
Aufbau wie das Handbuch der Kleingartenverwaltung: **Teil A** nennt, wo die Gartenbegehung von den gemeinsamen Kapiteln abweicht; **Teil B** ist das Kapitel der Gartenbegehung. Gemeint ist die Ausgabe **„Gartenbegehung für Vereine“** (ohne Punktebewertung des Vereins; das „Punkteprotokoll“ gibt es in dieser Ausgabe nicht).

---

# Teil A – Abweichungen zu den gemeinsamen Kapiteln

## A1. Die Apps im Verbund
- Die Gartenbegehung ist die einzige App, die **nicht** mit einer eigenen Datei im Ordner `daten/` arbeitet: Ihre Erfassung (Begehungen, Mängel, Fotos, Unterschriften) liegt **nur auf dem Gerät** (App-Speicher, mit Backup sicherbar).
- Aus dem gemeinsamen Datenordner **liest** sie nur `daten/app_daten.json` der Kleingartenverwaltung (Vereinsname, Gesamtzahl der Gärten, Gartennummern). Sie schreibt dort **nie** in Dateien der anderen Apps.
- In den Datenordner schreibt sie nur fertige **PDF-Protokolle** nach `dokumente/Begehung/Parzelle <Nr>/Begehung_<Nr>_<JJJJ-MM-TT>.pdf` (Knopf „PDFs im Datenordner ablegen“). Ein PDF desselben Tages wird ersetzt.
- Es gibt keinen Austausch mit Kassenbuch oder Gartenvergabe.
- Der Datenordner ist **freiwillig**: „Die Begehung funktioniert auch ohne.“

## A2. Gemeinsamen Datenordner einrichten
- **Betriebsart (ab Build 48):** Beim ersten Start fragt die App „Wo sollen die Daten liegen?“ mit Kacheln **SVGCloud** (gemeinsamer Datenordner beim Stadtverband, für Vereine ohne eigene NAS), **Gemeinsamer Ordner (NAS, FRITZ!Box, Cloud-Ordner)** und **Nur auf diesem Gerät**; **Datenbank** ist ausgegraut („in Vorbereitung“). Dieselbe Auswahl steht später unter **Einstellungen › Speicherort**. SVGCloud und Gemeinsamer Ordner öffnen die Ordnerauswahl; bei SVGCloud wählt man den Vereinsordner im eingebundenen oder synchronisierten Laufwerk des Stadtverbands.
- **Vereinsprüfung (ab Build 48, `svg_datenordner` 0.5.0):** Vor „Verein und Gärten laden“ und „PDFs im Datenordner ablegen“ prüft die App, ob der Ordner zum eigenen Verein gehört. Bei einem anderen Verein wird nichts geladen oder geschrieben; ist es unklar, fragt die App („Es ist unser Ordner“); danach legt sie `daten/verein.json` an (nie überschrieben) und merkt sich die Kennung je Gerät. Gilt auch für SVGCloud.
- **Speicherorte auf diesem Gerät (ab Build 48):** Unter Einstellungen › „Speicherort und Datensicherung“ listet die App Datenbereich, Fotos, PDFs, Backups, eigenes Vereinslogo und den gemeinsamen Datenordner mit Pfad (Mac und Windows: Ordner-Symbol öffnet den Ordner), dazu Statuszeile und Hinweise zu Cloud-Ordnern (wie in der Kleingartenverwaltung).
- **Einstellungen › Speicherort** (Karte „Kleingartenverwaltung“): „Datenordner wählen“ bzw. „Anderen Datenordner“, „Verein und Gärten laden“, „PDFs im Datenordner ablegen“, „Trennen“.
- Auf dem Mac den Ordner über die Auswahl festlegen (nur so gibt macOS die Freigabe).
- **Ordner wechseln:** Beim Wählen eines anderen Ordners zeigt die App, was im bisherigen Ordner liegt, und bietet „Inhalt mitnehmen“ an (kopiert mit Fortschrittsanzeige, überschreibt nie Vorhandenes, lässt den alten Ordner unverändert; Paket `svg_datenordner` 0.4.0, **ab Build 48**).
- **Vereinslogo:** Die App sucht ein Logo im Ordner `logos` (bevorzugt `vereinslogo.png|jpg`), sobald die Verwaltung dort eines ablegt (**ab Build 48**; Ablage durch die Verwaltung noch offen).

## A3. Mehrere Rechner und gleichzeitiges Arbeiten
- Es gibt keine gemeinsame Bearbeitung und keine Schreibsperre, weil die Erfassung lokal liegt. **Jedes Gerät hat seinen eigenen Stand.**
- Wird ein Verein mit mehreren Tablets oder Laptops begangen: je Gerät ein Backup erstellen und die Backups auf **einem** Gerät **zusammenführen** (siehe B9). Backups lassen sich dafür mit „Teilen“ (AirDrop, Mail, Teams …) senden (**ab Build 48**).

## A4. Zugänge, Sperre und Passwort
- Die Gartenbegehung hat **keine Anmeldung, keine Benutzer, keine Sperre und keinen Lizenzschlüssel**. Wer die App und das Gerät hat, sieht alle Daten – das Gerät entsprechend schützen (Bildschirmsperre).

## A5. Lizenz
- **Keine Schlüsselabfrage** (auch nicht unter Windows und Android).
- **Ab Build 48:** Die Seitenleiste hat die Einträge **„Handbuch“** und **„Nutzungsbedingungen“** (in allen Apps gleich benannt). Der einheitliche Text (Rechteinhaber Stadtverband der Gartenfreunde Halle/Saale e. V.; Entwicklung Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert; Impressum; `https://sv-gartenfreunde-halle.de`) ist fest in die App eingebaut und wird nie aus dem Datenordner gelesen. Die Seite hat eine sichtbare Bildlaufleiste, „Schließen“ steht erst am Ende. In der Apple-Fassung (iPad, Mac) werden andere Plattformen nicht genannt. Der alte Eintrag „Lizenz / AGB“ und der Eröffnungsbildschirm sind entfallen.

## A6. Datensicherung
- **Nur von Hand**, keine automatische Sicherung. **Einstellungen › Datensicherung:** „Backup erstellen“, „Backup einlesen“ (ersetzt **alle** Daten des Geräts), „Backup zusammenführen“.
- Das Backup ist eine ZIP-Datei mit der Erfassung samt Fotos, Unterschriften und eigenen Feldern. Es ist **nicht passwortgeschützt** – sicher aufbewahren.
- Jedes erstellte Backup liegt zusätzlich im App-Ordner und erscheint in der Liste „Backups auf diesem Gerät“ (**ab Build 48**).

## A7. Bedienung
- **Seitenleiste** links: Begehung, Übersicht, Dokumente, Einstellungen, Handbuch, Nutzungsbedingungen (ab Build 48). Auf schmalen oder niedrigen Bildschirmen (iPhone, Android, kleines Fenster) bleiben nur die **Symbole** stehen, die Namen erscheinen als Hinweis beim Antippen/Darüberfahren.
- **Unten links** (ab Build 48, in allen Apps gleich): Logo des Stadtverbands, „Stadtverband der Gartenfreunde Halle/Saale e. V.“, App-Name, Version mit Build-Nummer und **Stand** (Datum und Uhrzeit des Programmstands) – bei Rückfragen bitte diese Angaben nennen. Benutzername und Funktion entfallen, weil es keine Anmeldung gibt.
- **Schriftgröße:** Symbol „Tт“ in der Kopfzeile, 70 bis 140 % in Zehnerschritten (**ab Build 48**; Mac-Standard 110 %); gilt auch für den Text in den PDFs. Die Einstellung gilt nur für dieses Gerät und bleibt bei „Alles zurücksetzen“ erhalten.
- **Vereinslogo:** Einstellungen › Logo (**ab Build 48**): Umschalter „Stadtverband / Vereinslogo“ für die PDFs; „Logo auswählen …“ (png oder jpg). Ohne Vereinslogo steht auf den PDFs das Logo des Stadtverbands (Platzhalter) und oben links in der Seitenleiste das App-Symbol; sobald ein Vereinslogo vorhanden ist (eigene Datei oder Ordner `logos`), zeigt die Seitenleiste dieses. Vorgabe für die PDFs ist dann das Vereinslogo. **Entfernen:** „Gewähltes Logo entfernen“ löscht die eigene Datei (dann gilt ein Logo aus `logos`, falls vorhanden, sonst App-Symbol und Stadtverbandslogo); „Logo aus dem Datenordner nicht verwenden“ schaltet das Logo aus `logos` ab (Datei bleibt unverändert; „… wieder verwenden“ macht es rückgängig; beim Wechsel des Datenordners wird die Sperre aufgehoben). Beschädigte Bilder werden ignoriert. Das Verbandslogo unten links bleibt immer.
- **Farben:** blaue Akzentfarbe; Statusfarben (fertig grün, in Bearbeitung orange) bleiben.

## A8. Demo: Musteranlage
- Die Gartenbegehung hat keinen Demo-Modus. Zum Ausprobieren kann man Gartennummern von Hand anlegen (Beispiel: 1, 2, 3) und danach **„Alles zurücksetzen“** (Einstellungen) oder ein vorher erstelltes Backup einlesen. Mit verbundenem Datenordner der Musteranlage kommen Name und Gartennummern der Musteranlage.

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

# Teil B – Gartenbegehung

## B1. Überblick und Ablauf einer Begehung
Die Gartenbegehung hält fest, welche Mängel auf den Parzellen eines Vereins gefunden wurden, und erzeugt daraus ein Protokoll als PDF. Sie arbeitet auch **ohne Netz** (Kamera, Speicherung und PDF laufen auf dem Gerät) – ideal in der Gartenanlage ohne WLAN und Mobilfunk.

Typischer Ablauf:
1. **Grunddaten** eintragen (Datum, Verein, Prüfer) – oder mit „Verein und Gärten laden“ aus der Kleingartenverwaltung übernehmen.
2. Gartennummer auswählen oder neu anlegen.
3. **Mängel abhaken**, Bemerkung schreiben, Fotos machen.
4. Garten als **fertig** markieren; weiter mit dem nächsten.
5. In der **Übersicht** kontrollieren und die Unterschriften (Kenntnisnahme) einholen.
6. **PDF erstellen** (ganzes Protokoll oder je Garten), speichern, teilen oder drucken.
7. Bei Bedarf **Nachkontrolle** (behobene Mängel abhaken) und neues PDF.
8. Ein **Backup** erstellen, bevor die App aktualisiert wird oder das Gerät wechselt.

## B2. Seite „Begehung“: Grunddaten
Oben stehen vier Felder: **Datum** (antippen für Kalender), **Kleingartenverein**, **Teilnehmer / Prüfer**, **Gesamtzahl Anlage** (Gesamtzahl der Gärten). Diese Eingaben werden sofort gespeichert. Kleingartenverein und Gesamtzahl stehen auch unter **Einstellungen › Vereinsangaben** (dieselben Daten).

Darunter vier Kennzahlen: **Gesamtzahl Anlage**, **fertig bewertet**, **ohne Mängel**, **gespeicherte Fotos**.

![Seite Begehung: Grunddaten und Kennzahlen](../assets/handbuch/bilder/gb_B2_grunddaten.jpg)

## B3. Garten auswählen oder neu anlegen
- Gartennummer eintippen (z. B. `42` oder `42 B`) und bestätigen: Ein neuer Garten wird angelegt, ein vorhandener ausgewählt.
- **Garten suchen** filtert die Liste. Die Gärten stehen als Kacheln: **fertig** hellgrün mit Häkchen, **in Bearbeitung** hellorange, ausgewählt dunkelgrün.
- **Gartennummer ändern** korrigiert eine falsch angelegte Nummer.
- **Verein und Gärten laden** (Einstellungen › Datenordner) legt alle Gartennummern des Vereins aus der Kleingartenverwaltung an, ohne bereits Erfasstes zu verändern.

![Gartenkacheln](../assets/handbuch/bilder/gb_B3_gartenkacheln.jpg)

## B4. Bewertung eines Gartens (Mängelliste)
Unter „Bewertung Garten <Nr>“ steht die Liste der Mängel zum Abhaken. Zurzeit 25 Standardmängel, zum Beispiel: „1/3 Wirtschaft fehlt“, „Zu hohe Hecke am Weg“, „Beete fehlen“, „Obstbäume fehlen“, „Garten verwildert“, „Vermüllung der Parzelle“, „unzulässige Bebauung und Versiegelung von Flächen“, „Solaranlage vorhanden“, „Invasive Pflanzen vorhanden“.
- **Ohne Mängel erfassen:** Wenn die Parzelle ohne Beanstandung ist, diesen Knopf antippen. Der Garten zählt dann als „ohne Mängel geprüft“. Wird danach ein Mangel angehakt, entfällt diese Markierung.
- **Bemerkung:** freier Text je Garten.
- **Status** (Chip am Garten): **offen** (noch nichts erfasst), **in Bearbeitung** (sobald ein Mangel, ein Foto, eine Bemerkung oder „ohne Mängel“ erfasst ist), **fertig** (Knopf **Garten als fertig markieren**). Fällt der Inhalt ganz weg, wird der Garten wieder „offen“.

![Mängelliste eines Gartens](../assets/handbuch/bilder/gb_B4_maengelliste.jpg)

## B5. Zusätzliche Felder
Eigene Mängel/Kriterien, die der Verein zusätzlich prüfen möchte:
1. Unter der Mängelliste **Feld hinzufügen**, Bezeichnung eintragen.
2. Optional **„Als Standard für diesen Verein merken“**: Das Feld steht dann bei jeder künftigen Begehung bereit und überlebt App-Updates und „Alles zurücksetzen“. Bei neuem Gerät kommt es über ein eingelesenes Backup zurück.
3. **Zur Liste hinzufügen**; **Fertig** schließt den Editor.
- Die Bezeichnung gilt für den ganzen Verein, angehakt wird je Garten. Zusatzfelder zählen wie Mängel (Statistik, Diagramm, Nachkontrolle, Übersicht, PDF).
- Entfernen: Minus rechts an der Zeile (mit Rückfrage, wenn das Feld irgendwo angehakt ist). Eine Bezeichnung lässt sich nicht ändern – entfernen und neu anlegen.

![Zusätzliches Feld hinzufügen](../assets/handbuch/bilder/gb_B5_zusatzfelder.jpg)

## B6. Fotos
- **Foto machen:** nimmt mit der Kamera des Geräts auf (iPad, iPhone, Android). Am Mac und unter Windows kann die Kamera eingeschränkt sein; dort **Foto Upload** nehmen.
- **Foto Upload:** Bild aus Fotos/Dateien wählen.
- Die Fotos stehen unter „Fotos zu Garten <Nr>“ im richtigen Seitenverhältnis und lassen sich mit **Bild löschen** entfernen. Sie werden in der App gespeichert (Kameraaufnahmen komprimiert) und kommen mit ins Backup und ins PDF.

![Fotos zu einem Garten](../assets/handbuch/bilder/gb_B6_fotos.jpg)

## B7. Nachkontrolle (optional)
Schalter **„Nachkontrolle (optional)“** im Garten: Danach lässt sich jeder festgestellte Mangel als **behoben** oder **offen** markieren. Die App merkt sich das Datum der letzten Nachkontrolle. Im Einzelgarten-PDF erscheint eine eigene Spalte „Nachkontrolle“, in der Übersicht „x von y Mängeln behoben“.

![Nachkontrolle](../assets/handbuch/bilder/gb_B7_nachkontrolle.jpg)

## B8. Seite „Übersicht“ und Unterschriften
- **Gesamtübersicht der Anlage:** je Garten Status, Mängel („ohne Mängel geprüft“ oder Aufzählung), Nachkontrolle und Bemerkung; dazu die **Mängelstatistik** (wie oft jeder Mangel vorkommt, Zahl der Gärten ohne Mängel).
- **Unterschriften / Kenntnisnahme:** zwei Felder, **Unterschrift Verein** (Vertreter Verein) und **Unterschrift Prüfer / Teilnehmer**. Mit dem Finger oder Stift auf dem Bildschirm unterschreiben, Namen eintragen, speichern. Die Unterschriften bestätigen nur die **Kenntnisnahme** des Protokolls; sie **ersetzen keine qualifizierte elektronische Signatur** und keine gesetzlich vorgeschriebene Schriftform.
- Der Knopf **PDF erstellen** erzeugt das Gesamtprotokoll.

![Gesamtübersicht und Unterschrift](../assets/handbuch/bilder/gb_B8_uebersicht.jpg)

## B9. PDF erstellen, speichern, teilen
- **Gesamtprotokoll** („Protokoll zur Gartenbegehung“): Kopf mit Logo und Datum, Grunddaten (Verein, Prüfer, Zahl der bewerteten Gärten, Gärten mit/ohne Mängel), Mängelstatistik mit Diagramm, je Parzelle Status, Mängel, Bemerkung, Fotos, zuletzt die digitale Kenntnisnahme mit Unterschriften. Fußzeile mit Version und Seitenzahl.
- **PDF für diesen Garten:** Einzelprotokoll („Protokoll zur Gartenbegehung – Einzelgarten“) mit Mängeln, Nachkontroll-Spalte, Bemerkung und Fotos.
- **Garten-PDFs (ZIP) exportieren** (Einstellungen › Export): ein PDF je Garten in einer ZIP-Datei zum Speichern oder Teilen.
- **PDF-Vorschau:** unten **Drucken**, **Teilen** (fehlt unter Windows) und **Speichern** (**ab Build 48**; Systemdialog „Speichern unter“ – geht ohne WLAN und Mobilfunk).
- **PDFs auf diesem Gerät (ab Build 48):** „Speichern“ legt zuerst eine Kopie im App-Ordner ab (Seite **Dokumente › Auf diesem Gerät gespeichert**; öffnen, teilen, löschen) und bietet danach „Speichern unter …“ an.
- **Im Datenordner ablegen:** Einstellungen › Speicherort › „PDFs im Datenordner ablegen“ speichert für jeden Garten mit Inhalt ein PDF bei der Parzelle (siehe A1). Die Seite **Dokumente › Im Datenordner abgelegt** zeigt sie an; Antippen öffnet die Vorschau.
- **Logo auf dem PDF:** Stadtverbandslogo (Standard) oder Vereinslogo (Einstellungen › Logo, **ab Build 48**).

![Gesamtprotokoll als PDF, erste Seite](../assets/handbuch/bilder/gb_B9_protokoll_pdf.jpg)

## B10. Einstellungen im Überblick
Vereinsangaben · Logo (ab Build 48) · Speicherort (Betriebsart, Datenordner) · Datensicherung (Backup erstellen, einlesen, zusammenführen; Liste „Backups auf diesem Gerät“ mit Teilen, Zusammenführen, Einlesen, Löschen – ab Build 48) · Export (Garten-PDFs als ZIP) · Zurücksetzen („Alles zurücksetzen“ löscht alle Eingaben, Fotos und Bewertungen; Backup-Liste, Standardfelder, Schriftgröße und Vereinslogo bleiben erhalten).

## B11. Backups zusammenführen (mehrere Geräte)
1. Auf jedem Gerät **Backup erstellen** (Dialog: „Teilen“, „Speichern unter …“ oder „Fertig“).
2. Die Backup-Dateien auf **ein** Gerät bringen (AirDrop, Mail, Teams, Dateien-App).
3. Dort **Backup zusammenführen** wählen (eine Datei) oder in der Liste mehrere Backups ankreuzen und **„Ausgewählte zusammenführen“** (älteste zuerst).
4. Gibt es dieselbe Gartennummer auf mehreren Geräten, fragt die App einmal, ob vorhandene Gärten **überschrieben** werden sollen. Beim Überschreiben gilt das neueste Backup.
5. Danach die Daten durchsehen und ein neues Backup erstellen.
**Nicht** verwenden: „Backup einlesen“ – es ersetzt alle Daten des Geräts.

![Rückfrage beim Zusammenführen von Backups](../assets/handbuch/bilder/gb_B11_backups.jpg)

## B12. Häufige Fragen
- **Ich habe kein WLAN/Mobilfunk in der Anlage.** Alles läuft lokal. Die PDF-Vorschau hat „Speichern“; die PDFs liegen auf dem Gerät und lassen sich später teilen.
- **Das Foto-Symbol macht am Mac/PC kein Bild.** „Foto Upload“ nehmen.
- **Ich habe das falsche Backup eingelesen.** „Backup einlesen“ ersetzt alle Daten; Backups vor jeder größeren Änderung aufbewahren.
- **Wo ist mein PDF?** Dokumente › „Auf diesem Gerät gespeichert“ (ab Build 48) bzw. „Im Datenordner abgelegt“.
- **Welche Version läuft?** Unten links: Version und Stand.
- **Drucken am Mac hängt.** In 4.2.2 (47) ein Fehler des Druckplugins; in Build 48 behoben.

---

## Offen für die Zusammenführung
- A1: Gartenbegehung hat keine eigene Datei im Ordner `daten/` (Erfassung lokal). Falls später ein gemeinsames Datenmodell kommt („Datensynchronisierung von 4 Apps“), müssen Gärten, Mängel, Zusatzfelder, Fotos und Unterschriften dorthin überführt werden; A3 und A6 dann neu schreiben.
- Entschieden am 26.11.2026: Schreibweise „e. V.“ (mit Leerzeichen), Entwicklung „Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert" (auch in der PDF-Fußzeile). Der Vereinsregistereintrag schreibt „e.V.“.
- Mit den anderen Apps abgleichen: Betriebsart-Kacheln, Fußblock der Seitenleiste, Handbuchseite mit eingebauter Datei.
- Bildschirmfotos (iPad, Musteranlage) sind eingebaut; neu aufnehmen nach den Umbauten von Build 48 (Seitenleiste mit Handbuch/Nutzungsbedingungen und Fußblock, Speicherort mit Betriebsart) – `gb_B9_datenordner.png` zeigt noch die alte Karte und ist deshalb nicht eingebaut.
- Mit den anderen Apps abgleichen: Seitenleiste, Schriftgröße 70–140 %, Logo-Regeln (Vereinslogo-Datei `logos/vereinslogo.png` muss die Verwaltung ablegen), „Speichern“ in der PDF-Vorschau in allen Apps.

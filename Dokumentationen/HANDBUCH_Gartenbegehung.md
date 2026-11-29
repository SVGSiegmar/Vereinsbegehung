# Handbuch Gartenbegehung – Zuarbeit für das gemeinsame Handbuch

Stand: 26.11.2026 · veröffentlicht: 4.2.2 (47) · im Quellcode: 4.2.3 (48), noch nicht gebaut (Build 48 enthält die gemeinsamen Festlegungen vom 26.11.2026, alles noch ungetestet). Abschnitte mit „(ab Build 48)“ gelten erst nach dem nächsten Build und sind noch nicht getestet.
Quelle: Programmcode `lib/main.dart` (Flutter) und `MERKZETTEL.md` der Gartenbegehung.
Aufbau wie das Handbuch der Kleingartenverwaltung: **Teil A** nennt, wo die Gartenbegehung von den gemeinsamen Kapiteln abweicht; **Teil B** ist das Kapitel der Gartenbegehung. Gemeint ist die Ausgabe **„Gartenbegehung für Vereine“** (ohne Punktebewertung des Vereins; das „Punkteprotokoll“ gibt es in dieser Ausgabe nicht).

---

# Teil A – Abweichungen zu den gemeinsamen Kapiteln

## A1. Die Apps im Verbund
- Die Gartenbegehung ist die einzige App, die **nicht** mit einer eigenen Datei im Ordner `daten/` arbeitet: Ihre Erfassung (Begehungen, Mängel, Fotos, Unterschriften) liegt **nur auf dem Gerät** (App-Speicher, mit Sicherung sicherbar).
- Aus dem gemeinsamen Datenordner **liest** sie nur `daten/app_daten.json` der Kleingartenverwaltung (Vereinsname, Gesamtzahl der Gärten, Gartennummern). Sie schreibt dort **nie** in Dateien der anderen Apps.
- In den Datenordner schreibt sie nur fertige **PDF-Protokolle** nach `dokumente/Begehung/Parzelle <Nr>/Begehung_<Nr>_<JJJJ-MM-TT>.pdf` (**ab Build 48 automatisch**, siehe A11; zusätzlich der Knopf „PDFs im Datenordner ablegen“). Ein PDF desselben Tages wird ersetzt. Außerdem legt sie dort Sicherungen unter `backups/gartenbegehung/` ab (A6).
- Es gibt keinen Austausch mit Kassenbuch oder Gartenvergabe.
- Der Datenordner ist **freiwillig**: „Die Begehung funktioniert auch ohne.“

## A2. Gemeinsamen Datenordner einrichten
- **Betriebsart (ab Build 48):** Beim ersten Start fragt die App „Wo sollen die Daten liegen?“ mit Kacheln **SVGCloud** (gemeinsamer Datenordner beim Stadtverband, für Vereine ohne eigene NAS), **Gemeinsamer Ordner (NAS, FRITZ!Box, Cloud-Ordner)** und **Nur auf diesem Gerät**; **Datenbank** ist ausgegraut („in Vorbereitung“). Dieselbe Auswahl steht später unter **Einstellungen › Speicherort und Datensicherung**. Gemeinsamer Ordner öffnet die Ordnerauswahl. **SVGCloud (ab Build 48, `svg_datenordner` 0.10.1, Stand 29.11.2026):** über das WebDAV-Laufwerk des Vereins statt über einen Verbindungsschlüssel. Dialog „Gerätezugang“ mit Verbindungsadresse (Vorgabe `https://svgcloud.de/webdav/club-`), Benutzername und Passwort (verdeckt, Einfügen erlaubt; Hinweis: die Angaben stehen auf svgcloud.de unter Cloud-Zugänge, für jedes Gerät einen eigenen Zugang anlegen). Ablauf: `SvgWebDavVerbindung.anmelden` → `ordnerListe` (Auswahl des Datenordners, „Neuen Ordner anlegen“ → `ordnerAnlegen`) → `ordnerWaehlen` → Vereinsprüfung über `daten/verein.json` (gleiche Rückfragen wie beim Ordner; bei anderem Verein oder Abbruch wird der Zugang wieder gelöscht). Der Zugang liegt als JSON im sicheren Speicher (flutter_secure_storage, Schlüssel `svgcloud_geraetezugang_gartenbegehung`), nie in den Einstellungen. Gemeinsame Dateien über `CloudGemeinsameDaten` mit dem relativen Pfad des Datenordners (`daten/app_daten.json`, Versionsprüfung über das ETag), Dokumente über `cloudDokumentAblegen`. Die Gartenbegehung liest `daten/app_daten.json` nur und schreibt dort nichts; sie legt Protokolle (`dokumente/Begehung/Parzelle <Nr>/…pdf`) und Sicherungskopien (`backups/gartenbegehung/<Name>.svgsicherung.zip`) ab, nie überschreibend (gleicher Name → „(2)“). Ohne Internet: letzter Stand aus dem Zwischenspeicher (je Datenordner eigener Unterordner), graue Statuszeile „SVGCloud nicht erreichbar – letzter Stand von <Zeit>“; Nachholen beim Start, bei der Rückkehr und mit „Jetzt neu laden“; bei Konflikt die Rückfrage „Neu laden / Meine Fassung“. Grüne Statuszeile „SVGCloud – <Ordner> (<Vereinsname>)“. Wechsel Ordner → SVGCloud: Umzug des eigenen Bereichs (`speichern` mit `erwarteteFassung: ''`, vorhandene Dateien werden gemeldet, nicht überschrieben). „Ordner trennen“ = `abmelden`: löscht Zugang und Zwischenspeicher auf diesem Gerät. Mac/Windows: beides bleibt möglich (im System verbundenes WebDAV-Laufwerk als „Gemeinsamer Ordner“ oder die Kachel); das Handbuch empfiehlt die Kachel.
- **Vereinsprüfung (ab Build 48, `svg_datenordner` 0.5.0):** Vor „Verein und Gärten laden“ und „PDFs im Datenordner ablegen“ prüft die App, ob der Ordner zum eigenen Verein gehört. Bei einem anderen Verein wird nichts geladen oder geschrieben; ist es unklar, fragt die App („Es ist unser Ordner“); danach legt sie `daten/verein.json` an (nie überschrieben) und merkt sich die Kennung je Gerät. Gilt auch für SVGCloud.
- **Speicherorte auf diesem Gerät (ab Build 48):** Unter Einstellungen › „Speicherort und Datensicherung“ listet die App unter „Speicherorte auf diesem Gerät“ (einheitliche Bezeichnungen in allen vier Apps) Datenbereich der App, Gemeinsamer Datenordner, Begehungen und Fotos, PDFs, Sicherungen und eigenes Vereinslogo (Mac und Windows: Ordner-Symbol öffnet den Ordner).
- **Einstellungen › Speicherort und Datensicherung** (einheitliche Seite, Stand Build 48): Oben die vier Kacheln, darunter die gleich benannten Knöpfe **„Ordner auswählen“** (bietet beim Wechsel den Umzug an), **„Ordnerpfad speichern“** (nur Windows und Android; am Mac nicht nötig), **„Jetzt neu laden“** (liest Verein, Logo und Erreichbarkeit neu ein) und **„Ordner trennen“**. Darunter die app-eigenen Knöpfe „Verein und Gärten laden“ und „PDFs im Datenordner ablegen“. Es folgen die Liste der Speicherorte, **eine grüne Statuszeile** „Verbunden: <Vereinsname> · zuletzt gespeichert <Datum Uhrzeit>“ (Zeitpunkt der letzten Speicherung der Begehungsdaten auf diesem Gerät; Rot nur bei einem echten Fehler wie „Datenordner nicht erreichbar“) und **ein grauer Hinweis**: „Auf dem Mac den Ordner immer über „Ordner auswählen“ festlegen. Auf jedem Gerät darf der Pfad anders lauten – entscheidend ist derselbe Vereinsordner.“ Technische Angaben (Arbeitsbereich-ID, Datenstand) gehören nur ins Protokoll; die Gartenbegehung hat kein Protokoll und zeigt sie nicht. Paket `svg_datenordner` jetzt **0.10.1** (SVGCloud über das WebDAV-Laufwerk; Tag 0.10.1 erst nach bestandenem Gerätetest, Veröffentlichung erst nach Abstimmung der Schreibrechte je Programm mit Andreas).
- Auf dem Mac den Ordner über die Auswahl festlegen (nur so gibt macOS die Freigabe).
![Rückfrage beim Wechsel des Datenordners (Beispiel aus der Kleingartenverwaltung, in der Gartenbegehung gleich)](../assets/handbuch/bilder/gemeinsam_A2_ordner_umzug.jpg)
- **Ordner wechseln:** Beim Wählen eines anderen Ordners zeigt die App, was im bisherigen Ordner liegt, und bietet „Inhalt mitnehmen“ an (kopiert mit Fortschrittsanzeige, überschreibt nie Vorhandenes, lässt den alten Ordner unverändert; Paket `svg_datenordner` 0.4.0, **ab Build 48**).
- **Vereinslogo:** Die App sucht ein Logo im Ordner `logos` (bevorzugt `vereinslogo.png|jpg`), sobald die Verwaltung dort eines ablegt (**ab Build 48**; Ablage durch die Verwaltung noch offen).

## A3. Mehrere Rechner und gleichzeitiges Arbeiten
- Es gibt keine gemeinsame Bearbeitung und keine Schreibsperre, weil die Erfassung lokal liegt. **Jedes Gerät hat seinen eigenen Stand.**
- Wird ein Verein mit mehreren Tablets oder Laptops begangen: je Gerät eine Sicherung erstellen und die Sicherungen auf **einem** Gerät **zusammenführen** (siehe B9). Sicherungen lassen sich dafür mit „Teilen“ (AirDrop, Mail, Teams …) senden (**ab Build 48**).

## A4. Zugänge, Sperre und Passwort
- Die Gartenbegehung hat **keine Anmeldung, keine Benutzer, keine Sperre und keinen Lizenzschlüssel**. Wer die App und das Gerät hat, sieht alle Daten – das Gerät entsprechend schützen (Bildschirmsperre).

- **Name statt Anmeldung (Entscheidung 28.11.2026):** Die App bleibt ohne Anmeldung. **Einstellungen › „Mein Name“** (Feld „Mein Name auf diesem Gerät“, Schlüssel `mein_name_v1`, nur auf dem Gerät, nie im Datenordner). Beim ersten Ablegen in den Datenordner oder die SVGCloud fragt die App einmal („Wie heißt du?“, überspringbar, `mein_name_gefragt_v1`). Der Name geht als `benutzer` an `svg_datenordner` (`GemeinsameDaten`; die Gartenbegehung schreibt dort nichts und nutzt keine Schreibsperre, deshalb hier ohne sichtbare Wirkung) und wird je Garten als **„erfasst von“** festgehalten (`GardenReview.erfasstVon`, gesetzt wenn der Garten Inhalt bekommt; in Übersicht, Einzel- und Gesamtprotokoll, zusätzlich zu Teilnehmer / Prüfer; leer ohne Namen). Erster Name nachträglich: schon erfasste Gärten ohne Namen bekommen ihn. Vorbereitet: Später kann der Anmeldename aus `daten/benutzer.json` den Wert ersetzen (alle Stellen lesen `_meinName` bzw. `KgvAnbindung.benutzerName`).

## A5. Lizenz
- **Keine Schlüsselabfrage** (auch nicht unter Windows und Android).
- **Ab Build 48:** Die Seitenleiste hat die Einträge **„Handbuch“** und **„Nutzungsbedingungen“** (in allen Apps gleich benannt). Der einheitliche Text (Rechteinhaber Stadtverband der Gartenfreunde Halle/Saale e. V.; Entwicklung Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert; Impressum; `https://sv-gartenfreunde-halle.de`) ist fest in die App eingebaut und wird nie aus dem Datenordner gelesen. Die Seite hat eine sichtbare Bildlaufleiste, „Schließen“ steht erst am Ende. In der Apple-Fassung (iPad, Mac) werden andere Plattformen nicht genannt. Der alte Eintrag „Lizenz / AGB“ und der Eröffnungsbildschirm sind entfallen.

## A6. Datensicherung
- **Nur von Hand**, keine automatische Sicherung. **Einstellungen › Speicherort und Datensicherung:** „Sicherung erstellen“, „Sicherung einspielen“ (ersetzt **alle** Daten des Geräts), „Sicherungen zusammenführen“ (nur Gartenbegehung).
- **Ab Build 48 verschlüsselt:** Beim Erstellen fragt die App ein Passwort (mindestens 8 Zeichen, zweimal). Gemeinsamer Baustein `SvgSicherung` aus `svg_datenordner` (AES-256-GCM, Schlüssel per PBKDF2); Dateiendung `.svgsicherung`; Inhalt ist weiterhin die ZIP-Datei mit Erfassung, Fotos, Unterschriften und eigenen Feldern. Das Passwort wird nirgends gespeichert. Ältere ZIP-Sicherungen ohne Passwort lassen sich weiterhin einspielen und zusammenführen.
- Jede erstellte Sicherung liegt zusätzlich im App-Ordner und erscheint in der Liste „Sicherungen auf diesem Gerät“. Ist ein Datenordner verbunden (und gehört zum eigenen Verein), liegt außerdem eine Kopie unter `backups/gartenbegehung/` im Datenordner.
- Vor „Alles zurücksetzen“ bietet die App „Sicherung vorher erstellen“ an.

## A7. Bedienung
- **Seitenleiste** links: Begehung, Übersicht, Dokumente, Einstellungen, Handbuch, Nutzungsbedingungen (ab Build 48). Auf schmalen oder niedrigen Bildschirmen (iPhone, Android, kleines Fenster) bleiben nur die **Symbole** stehen, die Namen erscheinen als Hinweis beim Antippen/Darüberfahren.
- **Unten links** (ab Build 48, in allen Apps gleich): Logo des Stadtverbands, „Stadtverband der Gartenfreunde Halle/Saale e. V.“, App-Name, Version mit Build-Nummer und **Stand** (Datum und Uhrzeit des Programmstands) – bei Rückfragen bitte diese Angaben nennen. Benutzername und Funktion entfallen, weil es keine Anmeldung gibt.
- **Schriftgröße:** Symbol „Tт“ in der Kopfzeile, 70 bis 140 % in Zehnerschritten (**ab Build 48**; Mac-Standard 110 %); gilt auch für den Text in den PDFs. Die Einstellung gilt nur für dieses Gerät und bleibt bei „Alles zurücksetzen“ erhalten.
- **Vereinslogo:** Einstellungen › Logo (**ab Build 48**): Umschalter „Stadtverband / Vereinslogo“ für die PDFs; „Logo auswählen …“ (png oder jpg). Ohne Vereinslogo steht auf den PDFs das Logo des Stadtverbands (Platzhalter) und oben links in der Seitenleiste das App-Symbol; sobald ein Vereinslogo vorhanden ist (eigene Datei oder Ordner `logos`), zeigt die Seitenleiste dieses. Vorgabe für die PDFs ist dann das Vereinslogo. **Entfernen:** „Gewähltes Logo entfernen“ löscht die eigene Datei (dann gilt ein Logo aus `logos`, falls vorhanden, sonst App-Symbol und Stadtverbandslogo); „Logo aus dem Datenordner nicht verwenden“ schaltet das Logo aus `logos` ab (Datei bleibt unverändert; „… wieder verwenden“ macht es rückgängig; beim Wechsel des Datenordners wird die Sperre aufgehoben). Beschädigte Bilder werden ignoriert. Das Verbandslogo unten links bleibt immer.
![Seitenleiste und Nutzungsbedingungen der Gartenbegehung](../assets/handbuch/bilder/gemeinsam_A5_nutzungsbedingungen.jpg)
![Schriftgröße: Auswahl 70 bis 140 Prozent (Beispiel aus der Kleingartenverwaltung)](../assets/handbuch/bilder/gemeinsam_A7_schriftgroesse.jpg)
- **Farben:** blaue Akzentfarbe; Statusfarben (fertig grün, in Bearbeitung orange) bleiben.

## A8. Demo: Musteranlage
- Die Gartenbegehung hat keinen Demo-Modus. Zum Ausprobieren kann man Gartennummern von Hand anlegen (Beispiel: 1, 2, 3) und danach **„Alles zurücksetzen“** (Einstellungen) oder eine vorher erstellte Sicherung einspielesen. Mit verbundenem Datenordner der Musteranlage kommen Name und Gartennummern der Musteranlage.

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
- **Übersicht:** Am fertigen Garten zeigt ein kleines Wolkenzeichen „im Datenordner“ (grün) oder „nur auf dem Tablet“ (durchgestrichene Wolke; orange bei verbundenem Datenordner, grau ohne). Darüber steht eine Legende.
- Ersetzt den früheren Vorschlag „Fotos abgeschlossener Begehungen löschen“.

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
8. Eine **Sicherung** erstellen, bevor die App aktualisiert wird oder das Gerät wechselt.

## B2. Seite „Begehung“: Grunddaten
Oben stehen vier Felder: **Datum** (antippen für Kalender), **Kleingartenverein**, **Teilnehmer / Prüfer**, **Gesamtzahl Anlage** (Gesamtzahl der Gärten). Diese Eingaben werden sofort gespeichert. Kleingartenverein und Gesamtzahl stehen auch unter **Einstellungen › Vereinsangaben** (dieselben Daten).

Darunter vier Kennzahlen: **Gesamtzahl Anlage**, **fertig bewertet**, **ohne Mängel**, **gespeicherte Fotos**.

![Seite Begehung: Grunddaten und Kennzahlen](../assets/handbuch/bilder/gb_B2_grunddaten.jpg)

Datum und Teilnehmer / Prüfer gelten für **neu erfasste Gärten** (**ab Build 48**, Fehlerbehebung 27.11.2026). Jede Begehung (jeder Garten) hält beides fest, sobald sie Inhalt bekommt (Mangel, Bemerkung, Foto, „ohne Mängel“); ein anderes Datum oder ein anderer Prüfer oben ändert bereits erfasste Begehungen nicht. Im Garten steht „Begehung am <Datum> · <Prüfer>“ mit „Datum/Prüfer ändern“ (nur dieser Garten). Einzel-PDF, ZIP, Protokoll im Datenordner (Dateiname `Begehung_<Nr>_<Datum>.pdf`) und Übersicht nutzen das Datum der jeweiligen Begehung; das Gesamtprotokoll nennt im Kopf den Tag (oder von – bis) und die Prüfer, jeder Garten trägt sein „Begehung am“ und seinen Prüfer. Die Unterschriften (Kenntnisnahme) bleiben für die ganze Anlage gemeinsam.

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
- **Ich habe kein WLAN/Mobilfunk in der Anlage.** Alles läuft lokal. Die PDF-Vorschau hat „Speichern“; die PDFs liegen auf dem Gerät und lassen sich später teilen.
- **Das Foto-Symbol macht am Mac/PC kein Bild.** „Foto Upload“ nehmen.
- **Ich habe die falsche Sicherung eingespielt.** „Sicherung einspielen“ ersetzt alle Daten; Sicherungen vor jeder größeren Änderung aufbewahren.
- **Ich habe das Sicherungspasswort vergessen.** Ohne Passwort lässt sich die Sicherung nicht öffnen.
- **Wo ist mein PDF?** Dokumente › „Auf diesem Gerät gespeichert“ (ab Build 48) bzw. „Im Datenordner abgelegt“.
- **Welche Version läuft?** Unten links: Version und Stand.
- **Drucken am Mac hängt.** In 4.2.2 (47) ein Fehler des Druckplugins; in Build 48 behoben.

---

## Offen für die Zusammenführung
- A1: Gartenbegehung hat keine eigene Datei im Ordner `daten/` (Erfassung lokal). Falls später ein gemeinsames Datenmodell kommt („Datensynchronisierung von 4 Apps“), müssen Gärten, Mängel, Zusatzfelder, Fotos und Unterschriften dorthin überführt werden; A3 und A6 dann neu schreiben.
- Entschieden am 26.11.2026: Schreibweise „e. V.“ (mit Leerzeichen), Entwicklung „Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert" (auch in der PDF-Fußzeile). Der Vereinsregistereintrag schreibt „e.V.“.
- Mit den anderen Apps abgleichen: Betriebsart-Kacheln, Fußblock der Seitenleiste, Handbuchseite mit eingebauter Datei.
- Neu aufnehmen nach den Umbauten: Seite „Speicherort und Datensicherung“, Übersicht mit Wolkenzeichen, Sicherungs-Dialog; `gb_B11_backups.jpg` zeigt noch die alten Bezeichnungen „Backup“.
- Bildschirmfotos (iPad, Musteranlage) sind eingebaut; neu aufnehmen nach den Umbauten von Build 48 (Seitenleiste mit Handbuch/Nutzungsbedingungen und Fußblock, Speicherort mit Betriebsart) – `gb_B9_datenordner.png` zeigt die alte Karte „Kleingartenverwaltung“ (Knöpfe „Anderen Datenordner“, „Trennen“) und ist deshalb nicht eingebaut; neu aufnehmen. Die Bilder `gemeinsam_A2_umzug`, `gemeinsam_A5_nutzungsbedingungen` (Gartenbegehung) und `gemeinsam_A7_schriftgroesse` (Verwaltung) sind auf 1600 px eingebaut; die übrigen `gemeinsam_*`-Bilder zeigen Verwaltungsfunktionen, die es hier nicht gibt (Anmeldung, Benutzerverwaltung, Konflikt) oder die alte Oberfläche (MagentaCloud, „Rechner“) und sind bewusst nicht eingebaut.
- Mit den anderen Apps abgleichen: Seitenleiste, Schriftgröße 70–140 %, Logo-Regeln (Vereinslogo-Datei `logos/vereinslogo.png` muss die Verwaltung ablegen), „Speichern“ in der PDF-Vorschau in allen Apps.

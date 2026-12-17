# Handbuch Kleingartenverwaltung

Stand: 12.12.2026

# Teil A – Gemeinsame Kapitel

## A1. Die Apps im Verbund
Die Apps des Stadtverbands arbeiten mit **einem gemeinsamen Datenordner**:

| App | Aufgabe | eigene Datei im Ordner `daten/` |
|---|---|---|
| Kleingartenverwaltung | Mitglieder, Parzellen, Verbrauch, Rechnungen, Forderungen | `app_daten.json` |
| Kassenbuch | Buchungen, Kontoauszüge, Zahlungseingänge | `kassenbuch.json` |
| Gartenvergabe | Neuvergaben, Formulare | `gartenvergabe.json` |
| Gartenbegehung | Begehungen, Fotos, Protokolle | Protokolle unter `dokumente/` |

Verwaltung und Kassenbuch tauschen Daten über den Ordner `austausch/` aus:

- Die Verwaltung schreibt `verwaltung_forderungen.json` (Rechnungen, Positionen mit Kostenart, Schuldner, Mandatsreferenz).
- Das Kassenbuch schreibt `kassenbuch_zahlungen.json` (Zahlungen mit Zuordnung zur Rechnung).
- Jede App schreibt nur ihre eigene Datei und liest die der anderen. Niemand muss etwas doppelt eingeben.

Wie die Apps im Einzelnen zusammenarbeiten, steht im Anhang am Ende des Handbuchs.

## A2. Speicherort wählen und Datenordner einrichten
Beim **ersten Start** fragt die App, wo die Daten liegen sollen:

| Kachel | Wann |
|---|---|
| **SVGCloud / WebDAV** | gemeinsamer Datenbereich beim Stadtverband – für Vereine ohne eigene NAS. Ohne Internet arbeitet die App mit dem letzten Stand weiter und überträgt die Änderungen, sobald die Verbindung wieder da ist. |
| **Gemeinsamer Ordner (NAS, FRITZ!Box, Cloud-Ordner)** | eigener Ordner des Vereins, den mehrere Geräte nutzen (NAS, FRITZ!Box-Speicher, OneDrive, Dropbox, iCloud Drive). |
| **Nur auf diesem Gerät** | Einzelplatz; die Daten bleiben auf diesem Gerät – im Ordner `Kleingartenverwaltung` im Datenbereich der App, mit denselben Unterordnern wie ein gemeinsamer Ordner (`daten/app_daten.json`, `daten/benutzer.json`, `dokumente/`, `rechnungen/`, `logos/`, `protokoll/`, `backups/kleingartenverwaltung/`). Geräte, die ihre Daten bisher nur in den App-Einstellungen hatten, ziehen beim ersten Start einmal um; ein blaues Band nennt den neuen Ort, „Verstanden“ entfernt die alte Kopie. In den App-Einstellungen bleiben danach nur Angaben zum Gerät (Pfad, Schriftgröße, Name auf diesem Gerät, Sperrzeit). |
| Datenbank | in Vorbereitung, noch nicht wählbar |

Später lässt sich das unter **Einstellungen › Speicherort und Datensicherung** ändern (dieselben Kacheln). Darunter die Knöpfe **Ordner auswählen** (bietet beim Wechsel den Umzug an), **Jetzt neu laden**, **Ordner trennen** und unter Windows und Android **Ordnerpfad speichern**, dann die Liste **Speicherorte auf diesem Gerät** und die Statuszeile (grün „Verbunden: <Verein> · zuletzt gespeichert …“; rot nur bei Fehlern).

### Gemeinsamen Ordner einrichten
1. Ordner wählen, auf den alle berechtigten Geräte zugreifen. Nie den ganzen Benutzerordner oder einen Systemordner wählen – das lehnt die App ab. Auf dem Mac den Ordner immer über „Ordner auswählen“ festlegen, nicht eintippen – nur so erteilt macOS die Freigabe.
2. **Vereinsprüfung:** Bevor die App etwas lädt oder schreibt, prüft sie, ob der Ordner zum eigenen Verein gehört (siehe „Anderer Verein?“ unten).
3. **Liegen im Ordner schon Daten** und hat dieses Gerät eigene Daten, sichert die App zuerst den Stand dieses Geräts als Datei (`backups/KGV_vor_Ordnerwechsel_…json`) und zeigt beide Stände nebeneinander – Verein, Mitglieder, Rechnungen, Stand der Datei. Erst nach „Daten aus dem Ordner übernehmen“ ersetzen sie den Stand auf diesem Gerät.
4. Ist der Ordner leer, bietet die App an, den bisherigen Stand dort anzulegen. Sie legt die Unterordner an: `daten/`, `rechnungen/`, `dokumente/`, `austausch/`, `locks/`, `backups/`, `protokoll/`.
5. **Ordner oder Betriebsart wechseln:** Die App zählt, was im bisherigen Ordner liegt (z. B. „4 Datendateien, 78 Rechnungen, 18 Dokumente“), und bietet an, alles mitzunehmen. Vorhandene Dateien werden dabei nie überschrieben; der alte Ordner bleibt als Sicherung.

**NAS auf Telefon und Tablet:** Zuerst die NAS im Gerät einbinden, dann in der App „Ordner auswählen“ und den Vereinsordner auf der NAS wählen.
- **Android-Tablet und -Telefon:** Wie man die NAS einbindet, hängt vom Hersteller ab. Bei Samsung ist die App **„Eigene Dateien“** schon dabei: dort **„Netzwerkspeicher“** wählen, einen Netzwerkspeicher hinzufügen, Adresse der NAS und NAS-Konto eingeben. Bei anderen Herstellern einen Dateimanager verwenden, der Netzwerkspeicher (SMB) einbinden kann.

![Speicherort und Datenordner](bilder/gemeinsam_A2_ordner_auswaehlen.jpg)

![Rückfrage beim Ordnerwechsel: Inhalt mitnehmen?](bilder/gemeinsam_A2_ordner_umzug.jpg)

### Anderer Verein?
In jedem Datenordner liegt die Datei `daten/verein.json` mit dem Namen und einer festen Kennung des Vereins. Sie entsteht, wenn sich die erste App mit dem Ordner verbindet. Bei älteren Ordnern ohne diese Datei vergleicht die App den Vereinsnamen.

- **„Der Ordner gehört zu einem anderen Verein“** heißt: Der gewählte Ordner gehört nicht zu dem Verein, dessen Daten auf diesem Gerät liegen – zum Beispiel ein Ordner mit Testdaten, der Ordner eines Nachbarvereins oder ein falsch gewählter Unterordner. Die App lädt dann **nichts** und schreibt **nichts**; beide Bestände bleiben, wie sie sind.
- **Ist es unklar** (etwa weil der Vereinsname anders geschrieben ist), fragt die App nach und zeigt beide Namen.
- **Im Zweifel „Abbrechen“** und erst klären, welcher Ordner der richtige ist – mit dem Vorstand oder mit dem, der den Ordner eingerichtet hat. Die Datei `daten/verein.json` nie löschen oder von Hand ändern, um die Meldung loszuwerden.
- Eine neue Installation ohne eigene Daten übernimmt den Verein aus dem Ordner ohne Rückfrage.
- **Diesem Verein beitreten:** Liegt auf dem Gerät noch der Stand eines anderen Vereins (z. B. aus einem früheren Test) oder war das Gerät bisher mit einem anderen Verein verbunden, fragt die App „Ordner von <Verein>“ und zeigt, was auf dem Gerät liegt. Vorgabe ist **„Abbrechen“**. Mit **„Diesem Verein beitreten“** wird der bisherige Stand des Geräts zuerst gesichert (im Datenbereich der App unter `backups/verworfene_lokale_kopie/`), nie in den Ordner geschrieben, und danach der Stand aus dem Ordner geladen. Nur wählen, wenn es sicher der Ordner des eigenen Vereins ist.

### Ordner nicht erreichbar (z. B. VPN aus)
Die App startet trotzdem sofort. Oben steht grau „<Ordner> – wird verbunden …“ und nach höchstens etwa 10 Sekunden **„<Ordner> – Ohne Verbindung – wird später übertragen“**; warten Änderungen, steht ihre Zahl in Klammern dahinter.

- **Es wird weitergearbeitet:** Ein gelbes Band meldet „Keine Verbindung zum Datenordner – es wird auf diesem Gerät weitergearbeitet“ und wie viele Änderungen auf die Übertragung warten. Man kann ganz normal erfassen und ändern; die Änderungen warten im **Zwischenspeicher** des Geräts.
- **Übertragen wird von selbst,** sobald der Ordner wieder erreichbar ist – beim Start, beim Zurückholen des Fensters, alle 30 Sekunden und sofort mit **„Erneut verbinden“** im gelben Band. Danach meldet die App „Verbindung wieder da – … Änderungen in den Datenordner übertragen“, und der Zwischenspeicher ist leer. Der Ordner muss dafür **nicht** neu gewählt werden.
- **Hat in der Zwischenzeit ein anderes Gerät gespeichert,** fragt die App: **„Neu laden“** (die Änderungen dieses Geräts werden beiseitegelegt) oder **„Meine Fassung speichern“** (die Änderungen des anderen Geräts gehen verloren). Im Zweifel „Neu laden“ und die eigenen Änderungen noch einmal eintragen.
- **Liegt auf dem Gerät noch gar kein Stand aus dem Ordner** (neue Installation), zeigt die App nichts an und bittet, die Verbindung herzustellen.

![Ohne Verbindung: gelbes Band „es wird auf diesem Gerät weitergearbeitet“ mit wartenden Änderungen](bilder/gemeinsam_A3_ohne_verbindung.jpg)

- **Schutz vor Rückkopplung:** Die App merkt sich, mit welchem Datenordner (Vereinskennung) ihr Stand zuletzt abgeglichen wurde. Gehört der Stand dieses Geräts nicht nachweislich zum gewählten Ordner, wird er nie in den Ordner geschrieben: Der Ordner gilt, der bisherige Stand wird unter `backups/verworfene_lokale_kopie/` gesichert, und eine Meldung nennt den Grund.
- Nach dem Wechsel von „Nur auf diesem Gerät“ in einen gemeinsamen Ordner oder die SVGCloud wird der bisherige Datenordner auf dem Gerät getrennt und nie mehr als Ersatz benutzt.
- Rot wird die Anzeige nur bei einem echten Fehler – anderer Verein, keine Schreibrechte, beschädigte Datei. Der genaue Grund steht im Hinweis an der Marke und im Band.

### Umzug mit Problemen
Bricht ein Umzug mittendrin ab – Netz weg, Ordner voll, Gerät in den Ruhezustand gegangen – oder meldet die App einzelne Dateien als „nicht übertragen“: **einfach noch einmal denselben Zielordner wählen.** Die App vergleicht dann wieder, nimmt nur mit, was noch fehlt, und überschreibt nichts, was schon angekommen ist. Der bisherige Ordner bleibt dabei unverändert, es geht also nichts verloren.

### SVGCloud: Verein registrieren und Vereinsbereich
Die SVGCloud ist der gemeinsame Datenbereich des Stadtverbands für Vereine ohne eigene NAS. Sie steht nur Vereinen offen, die dem Stadtverband der Gartenfreunde Halle/Saale e. V. angeschlossen sind; freigeschaltet wird nach Prüfung durch den Stadtverband.

1. **svgcloud.de** im Browser öffnen und **„Neuen Verein registrieren“** wählen. Die Startseite führt auch zum Login für den Verein und für den Verband.
2. Den **Registrierungsantrag** ausfüllen: Vereinsdaten und Ansprechpartner.
3. Die Seite bestätigt: **„Registrierungsantrag erhalten“**.
4. Per E-Mail kommt ein **Bestätigungslink**. Er ist 24 Stunden gültig.
5. Nach dem Klick auf den Link: **„E-Mail bestätigt“**. Jetzt prüft der Stadtverband den Antrag und schaltet den Verein frei.
6. Nach der Freischaltung über **„Login Verein“** anmelden.
7. Der **Vereinsbereich** zeigt die **Cloud-Zugänge** (für jedes Gerät einen eigenen Zugang anlegen – Verbindungsadresse, Benutzername und Passwort stehen dort), **Mitglieder unterwegs** (nur lesen), **Kontosicherheit** und das **Vereinslaufwerk** mit dem SVGCloud-Datenordner und dem belegten Speicherplatz.
8. Der **Vereinsarbeitsplatz** zeigt die Programme, den Papierkorb, den gemeinsamen Ordner, die Speicherübersicht und die Berechtigungen.
9. Im **gemeinsamen Ordner** (Lesezugriff) liegen die Bereiche der Programme – dieselbe Ordnerstruktur wie bei einem gemeinsamen Ordner auf der NAS.

![SVGCloud: Startseite mit Login Verein, Login Verband und „Neuen Verein registrieren“](bilder/svgcloud_1_startseite.jpg)

![Registrierungsantrag](bilder/svgcloud_2_registrierung.jpg)

![Registrierungsantrag erhalten](bilder/svgcloud_3_antrag_erhalten.jpg)

![E-Mail mit Bestätigungslink (24 Stunden gültig)](bilder/svgcloud_4_mail_bestaetigen.jpg)

![E-Mail bestätigt – Prüfung durch den Stadtverband](bilder/svgcloud_5_email_bestaetigt.jpg)

![Login Verein](bilder/svgcloud_6_login.jpg)

![Vereinsbereich mit Cloud-Zugängen und Vereinslaufwerk](bilder/svgcloud_7_vereinsbereich.jpg)

![Vereinsarbeitsplatz](bilder/svgcloud_8_arbeitsplatz.jpg)

![Gemeinsamer Ordner mit den Bereichen der Programme](bilder/svgcloud_9_gemeinsamer_ordner.jpg)

### SVGCloud in der App
1. Kachel **SVGCloud / WebDAV** wählen. Im Dialog **Gerätezugang (WebDAV)** die Verbindungsadresse (vorgegeben `https://svgcloud.de/webdav/club-` – die Nummer des Vereins ergänzen), den Benutzernamen und das Passwort aus den Cloud-Zugängen eintragen (Einfügen ist erlaubt) und „Anmelden“ wählen.
2. Den **Datenordner** im Vereinslaufwerk auswählen oder mit **Neuen Ordner anlegen** einen neuen anlegen. Die Vereinsprüfung gilt wie beim gemeinsamen Ordner.

![Neuen Ordner anlegen. Achtung: Anführungszeichen wie in diesem Beispiel sind im Namen nicht erlaubt, ebenso / \ : * ? < > |. Besser kurz, z. B. „Sonnenblume“](bilder/gemeinsam_A2_neuer_ordner.jpg)

3. War bisher ein Ordner verbunden, bietet die App an, dessen Daten, Rechnungen und Dokumente zu übertragen. Was es in der Cloud schon gibt, wird nicht überschrieben, sondern gemeldet.

Beim Übertragen zählt die App mit („14 von 68 Dateien“), am Ende meldet sie **„Umzug abgeschlossen“**. Je nach Menge dauert das einige Minuten; die App so lange geöffnet lassen. Bricht es ab, einfach denselben Ordner noch einmal wählen: Fehlendes wird nachgeholt, doppelt wird nichts.

![Rückfrage: Inhalt in die SVGCloud/WebDAV mitnehmen? (Beispiel aus der Gartenbegehung)](bilder/gemeinsam_A2_mitnehmen.jpg)

![Die App zählt beim Übertragen mit](bilder/gemeinsam_A2_uebertragung.jpg)

![Umzug abgeschlossen](bilder/gemeinsam_A2_umzug_fertig.jpg)

4. Die Statuszeile zeigt grün „SVGCloud – <Ordner> (<Verein>)“. Ohne Internet wird sie grau; die App arbeitet mit dem letzten Stand weiter und überträgt die Änderungen beim nächsten Start, bei der Rückkehr in die App oder mit „Jetzt neu laden“.
5. **Gerätezugang / Ordner ändern** wechselt Zugang oder Ordner, **Ordner trennen** löscht nur den Zugang auf diesem Gerät.

**Mac und Windows:** Hier lässt sich das Vereinslaufwerk auch im System verbinden (WebDAV-Laufwerk) und als gemeinsamer Ordner wählen – beide Wege sehen denselben Ordner. Empfohlen ist die Kachel **SVGCloud / WebDAV**: Sie ist schneller und arbeitet ohne Netz mit dem letzten Stand weiter.

### Eigene NAS per WebDAV
Statt der SVGCloud verbindet die Kachel **SVGCloud / WebDAV** auch die eigene NAS des Vereins.
Das hilft vor allem auf Android-Geräten, die die NAS nicht als Netzlaufwerk einbinden.
1. Auf der NAS den WebDAV-Dienst mit HTTPS einschalten (Synology: Paket „WebDAV Server“, Port 5006) und ein gültiges Zertifikat einrichten (z. B. Let's Encrypt für `name.myds.me`).
2. Für jedes Gerät ein eigenes NAS-Konto mit Rechten auf die Freigabe des Vereins anlegen.
3. In der App die Kachel **SVGCloud / WebDAV** wählen, im Dialog **Gerätezugang (WebDAV)** die Adresse `https://name.myds.me:5006/`, Benutzername und Passwort eintragen und **Anmelden**. Unter **Datenordner wählen** den Ordner des Vereins wählen.
4. Oben in der Kopfzeile steht dann „WebDAV · <Ordner>“ statt „SVGCloud · <Ordner>“.

**Wenn es nicht klappt:**
- **„Die sichere Verbindung wurde abgelehnt“:** Der Name in der Adresse passt nicht zum Zertifikat, oder das Zertifikat ist abgelaufen. Die Adresse genau mit dem Namen aus dem Zertifikat eingeben.
- **„Zeitüberschreitung“:** Im Vereinsnetz blockiert oft der DNS-Rebind-Schutz der FRITZ!Box den Namen der NAS. In der FRITZ!Box unter Heimnetz › Netzwerk › Netzwerkeinstellungen › DNS-Rebind-Schutz den Namen als Ausnahme eintragen. Nach einer neuen IP-Adresse der FRITZ!Box kann es eine Weile dauern, bis der Name wieder auf die richtige Adresse zeigt.
- **„Benutzername oder Passwort wurden nicht angenommen“:** Das Konto auf der NAS prüfen (Recht für WebDAV und für die Freigabe des Vereins).

## A3. Mehrere Rechner und gleichzeitiges Arbeiten
- Beim Speichern setzt die App eine kurze **Schreibsperre** (`locks/`). Speichert gerade eine andere App oder ein anderer Rechner, wartet sie und versucht es nach wenigen Sekunden erneut. In der SVGCloud übernimmt das die Versionsprüfung des Servers.
- Hat ein anderer Rechner inzwischen gespeichert, zeigt die App einen Hinweis und lässt wählen: **neu laden** oder **eigene Fassung speichern** (der überschriebene Stand wird vorher unter `daten/konflikt_sicherungen/` gesichert).
- Empfehlung: Vor Arbeitsbeginn einmal „Jetzt neu laden“; App auf anderen Rechnern beenden, wenn dort nicht gearbeitet wird.
- Die Statuszeile in den Einstellungen zeigt den letzten Speicherstand und den Stand des Austauschs mit dem Kassenbuch.

![Statuszeile: letzter Speicherstand und Austausch mit dem Kassenbuch](bilder/gemeinsam_A3_statuszeile.jpg)

![Änderung wurde nicht gespeichert: Neu laden, Meine Fassung speichern oder Später](bilder/gemeinsam_A3_konflikt.jpg)

## A4. Benutzer und Anmeldung
- **Start ohne Anmeldung:** Unter Windows und Android wird die App einmal mit der Seriennummer aktiviert, auf iPad und Mac entfällt das. Danach startet sie ohne Anmeldung. Beim allerersten Start wählt man einmal den Speicherort (oder spielt eine Sicherung ein) und tippt auf **„Ohne Anmeldung starten“**.
- **Mein Name auf diesem Gerät:** Solange die Anmeldung ausgeschaltet ist, steht in den Einstellungen das Feld „Mein Name auf diesem Gerät“. Der Name wird nur auf diesem Gerät gespeichert und erscheint in der Schreibsperre („gerade speichert …“) und im Änderungsverlauf, damit man sieht, wer gearbeitet hat. Mit eingeschalteter Anmeldung tritt der Anmeldename an seine Stelle.
- **Anmeldung (optional, nur Kassenbuch und Kleingartenverwaltung):** Vereine mit mehreren Nutzern können eine einfache Anmeldung mit Benutzername oder E-Mail und Passwort einschalten. Zuerst unter **Einstellungen › Mein Name, Benutzer und Rechte** mindestens einen **Administrator mit E-Mail-Adresse** anlegen, dann den Schalter **„Anmeldung beim Start“** einschalten. Ab dann fragt die App beim Start nach der Anmeldung und sperrt sich nach der eingestellten Zeit ohne Eingabe (5 Minuten bis 2 Stunden, je Gerät). Gartenvergabe und Gartenbegehung bleiben ohne Anmeldung.
- **Benutzer und Rechte:** Unter **Einstellungen › Mein Name, Benutzer und Rechte** – in Verwaltung und Kassenbuch gleich aufgebaut. Administratoren dürfen alles, auch Benutzer verwalten. Für alle anderen öffnet man in der Karte des Benutzers **„Rechte für Bereiche vergeben“**: je Bereich der Seitenleiste zwei Häkchen, **sichtbar** und **schreiben**. Ohne „sichtbar“ fehlt der Bereich im Menü; „sichtbar“ allein heißt nur lesen. In der Karte stehen außerdem die Schalter **„freigegeben“** (vorübergehend sperren) und **„Admin“** sowie die Knöpfe für E-Mail-Adresse, Passwort und Löschen. Die Benutzer liegen im Datenordner in `daten/benutzer.json` und gelten für alle Geräte und **für Kassenbuch und Kleingartenverwaltung gemeinsam**: eine Person, ein Konto für beide Apps, die Rechte je App getrennt. Passwörter (mindestens 8 Zeichen) werden nur verschlüsselt gespeichert. Der letzte Administrator kann nicht gelöscht, gesperrt oder herabgestuft werden; den eigenen Zugang kann man nicht selbst sperren.
- **Passwort vergessen:** Entweder setzt ein **Administrator** das Passwort unter Einstellungen › Mein Name, Benutzer und Rechte neu (Symbol „Passwort setzen“), oder man tippt beim Anmelden auf **„Passwort vergessen“** und bekommt einen sechsstelligen Code **per E-Mail** (15 Minuten gültig). Dafür braucht der Benutzer eine hinterlegte E-Mail-Adresse, und ein Administrator richtet einmal den **Postausgang des Vereins** ein (Server, Anschluss, Benutzer, Absender; mit „Test senden“). Das Passwort des Postausgangs liegt nur im sicheren Speicher des Geräts und wird auf jedem Gerät einmal eingetragen.
- **Zugang freischalten lassen (ohne E-Mail):** Ist kein Administrator erreichbar und kein Postausgang eingerichtet, hilft der Stadtverband am Telefon. Beim Anmelden auf **„Zugang freischalten lassen“** tippen, den Benutzernamen eintragen und **„Anfragecode anzeigen“** wählen. Den zehnstelligen Anfragecode (z. B. 7K4-92M-Q1XA) telefonisch oder per E-Mail an den Stadtverband geben. Von dort kommt ein Antwortcode zurück; ihn eintragen, das neue Passwort zweimal eingeben und **„Neues Passwort speichern“**. Der Anfragecode gilt 30 Minuten, nach fünf falschen Antwortcodes ist er verbraucht, und jeder Antwortcode passt nur einmal.
- **Kein Administrator des Vereins mehr erreichbar:** Hat zum Beispiel der einzige Administrator sein Passwort vergessen, muss ein Administrator des Stadtverbands das Passwort zurücksetzen – über „Zugang freischalten lassen“ (siehe oben). Am Telefon nennt man dem Stadtverband Verein und Benutzernamen; der Stadtverband ruft im Zweifel unter der bekannten Nummer des Vereins zurück.
- **Wichtig:** Die Rechte schützen vor Versehen in den Apps, **nicht vor dem Zugriff auf den Datenordner**. Wer an den Ordner selbst herankommt, kann die Dateien dort weiterhin öffnen. Die eigentliche Absicherung bleibt der Zugang zum Ordner (NAS-Konto, Cloud-Freigabe, SVGCloud-Zugang).

![Mein Name auf diesem Gerät](bilder/gemeinsam_A4_mein_name.jpg)

![Benutzer und Rechte (optional): Schalter „Anmeldung beim Start“, Benutzerliste, Postausgang](bilder/gemeinsam_A4_anmeldung.jpg)

![Benutzer und Rechte: Karte eines Benutzers mit „Rechte für Bereiche vergeben“ (sichtbar/schreiben)](bilder/gemeinsam_A4_benutzerverwaltung.jpg)

![Anmeldeseite mit „Passwort vergessen“ und „Zugang freischalten lassen“](bilder/kgv_A4_anmeldeseite.jpg)

![Passwort vergessen: Code per E-Mail über den Postausgang des Vereins](bilder/gemeinsam_A4_passwort_vergessen.jpg)

![Zugang freischalten lassen: Anfragecode für den Stadtverband, darunter Antwortcode und neues Passwort](bilder/gemeinsam_A4_freischalten_anfrage.jpg)

![Neues Passwort gespeichert – danach mit „Zur Anmeldung“ anmelden](bilder/gemeinsam_A4_freischalten_fertig.jpg)

## A5. Lizenz
- **Windows und Android:** Beim ersten Start erscheint „Lizenz aktivieren“. Den vom Stadtverband ausgegebenen Lizenzschlüssel eingeben. Liegt im gemeinsamen Datenordner bereits eine Lizenz, wird sie übernommen. Lizenzschlüssel und Installationsdateien nicht weitergeben.
- **iPad und Mac:** keine Schlüsselabfrage; die App wird über den Stadtverband bereitgestellt.
- Die Nutzungsbedingungen stehen in jeder App über den Link **„Nutzungsbedingungen“** unten in der Seitenleiste (Seite „Nutzungsbedingungen und rechtliche Hinweise“, mit Impressum).
- **Updates (Windows und Android):** Die App prüft einmal am Tag, ob eine neue Version bereitsteht, und bietet sie an („Jetzt laden“, „Später“, „Diese Version überspringen“). Sofort prüfen: Link **„Nach Updates suchen“** in der Seitenleiste.

![Nutzungsbedingungen und rechtliche Hinweise](bilder/gemeinsam_A5_nutzungsbedingungen.jpg)

## A6. Datensicherung
Unter **Einstellungen › Speicherort und Datensicherung**, Karte **Datensicherung**:

- **Sicherung erstellen:** fragt nach einem Passwort (mindestens 8 Zeichen) und legt eine verschlüsselte Datei `Kleingartenverwaltung_Sicherung_<JJJJMMTT>_<HHMM>.svgsicherung` an – am selbst gewählten Ort (z. B. USB-Stick) und, wenn ein Datenordner verbunden ist, zusätzlich unter `backups/kleingartenverwaltung/` im Datenordner. Alle Apps des Stadtverbands verschlüsseln gleich (AES-256). Vor Updates, vor dem Jahresabschluss und vor einem Gerätewechsel.
- **Sicherung einspielen:** Datei wählen (bei der SVGCloud zuerst aus der Liste der Sicherungen im Datenordner, neueste zuerst), Passwort eingeben, dann „Temporär ansehen“ oder „Überschreiben“. Die App erkennt die Sicherung am Inhalt, nicht an der Endung: Ältere Sicherungen (`.kgvbak`, `.json`) und Kopien mit angehängtem `.zip` lassen sich weiter einspielen. Konnte eine Sicherung nicht in der SVGCloud abgelegt werden (z. B. zu groß), meldet die App das ausdrücklich. Bei einer Neuinstallation direkt beim ersten Start „Sicherung einspielen“.
- **Automatisch:** in einstellbarem Abstand (Tage) mit einstellbarer Zahl von Versionen, im Datenordner unter `backups/kleingartenverwaltung/`; zusätzlich auf Wunsch automatische Excel-Sicherungen (Funktionen).
- **Gesamtsicherung** (direkt unter „Ordner auswählen“): sichert den **ganzen Datenordner** als eine ZIP-Datei `Gesamtsicherung_<Verein>_<JJJJ-MM-TT_HHMM>.zip` – Vereinsdaten, Benutzer, Dokumente, Rechnungen, Logos, Protokolle, Austausch und Sicherungen aller Apps. Ausgenommen sind nur Sperrdateien und frühere Gesamtsicherungen. Gilt für den gemeinsamen Ordner und für „Nur auf diesem Gerät“.
  - **Gesamtsicherung erstellen …:** Die App zeigt zuerst, was gesichert wird (Zahl der Dateien, Größe, Geräte, die länger nicht verbunden waren – hervorgehoben). Nach „Weiter“ den Zielordner wählen, am besten außerhalb des Datenordners (z. B. USB-Stick); liegt er im Datenordner, fragt die App nach. Offene Änderungen werden vorher gespeichert. Fortschritt „n von m“, jederzeit abbrechbar.
  - **Gesamtsicherung zurückspielen …:** ZIP-Datei wählen. Die App prüft die Datei und vergleicht den Verein (ändert dabei nichts). Gehört sie zu einem anderen Verein, endet es hier. Nach der Warnung „Jetzt zurückspielen“ (rot); lässt sich der Verein nicht sicher zuordnen, kommt eine zweite Bestätigung. Der bisherige Stand wird vorher unter `backups/vor_wiederherstellung/` gesichert. Danach lädt die App alles neu.
  - Gerade speichert eine andere App: kurz warten und noch einmal versuchen.
  - Bei der SVGCloud direkt (iPad/iPhone ohne verbundenes Vereinslaufwerk) ist der Punkt ausgegraut: Gesamtsicherung am Mac oder PC mit verbundenem Vereinslaufwerk erstellen.
- Passwort und Sicherungen getrennt vom Gerät aufbewahren und gelegentlich testweise einspielen.

![Datensicherung](bilder/gemeinsam_A6_datensicherung.jpg)

## A7. Bedienung
- **Seitenleiste** links mit allen Reitern; auf schmalen Bildschirmen (iPad hochkant, kleines Fenster) über ☰.
- **Oben links** das Logo der App, sobald ein Vereinslogo eingetragen ist, das Vereinslogo.
- **Speicherort in der Titelleiste:** rechts neben dem Seitentitel eine kleine Marke – Ordner-Symbol und Name des Ordners (z. B. „Verein“), Wolke und „SVGCloud · <Ordner>“ oder „Nur auf diesem Gerät“. Blau = verbunden, grau = gerade nicht erreichbar („… – nicht erreichbar“), rot nur bei einem echten Fehler (z. B. „Anderer Verein“). Beim Darüberfahren bzw. langen Drücken stehen der vollständige Pfad bzw. die Adresse und „zuletzt gespeichert …“ da; Antippen öffnet Einstellungen › Speicherort und Datensicherung. Auf dem iPhone nur das Symbol.
- **Unten links** die Links **„Handbuch“**, **„Nutzungsbedingungen“** und (Windows und Android) **„Nach Updates suchen“**, darunter: Logo des Stadtverbands, Stadtverband der Gartenfreunde Halle/Saale e. V., App-Name, Version mit Build-Nummer und **Stand** (Datum und Uhrzeit des Programmstands); Benutzername und Funktion nur bei eingeschalteter Anmeldung. Bei Rückfragen bitte immer Version und Stand nennen.
- **Schriftgröße:** Symbol oben rechts, 70 bis 140 % in Zehnerschritten. Für Rechnungs-PDFs gilt dieselbe Auswahl (Einstellungen › Rechnungsdaten).
- **Farben:** Felder zum Ausfüllen sind hell (bzw. dezent gelb), berechnete Werte stehen in der Farbe der Beschriftung. Ein **orangefarbener Speichern-Knopf** zeigt ungespeicherte Änderungen.
- **Vereinslogo:** in den Einstellungen hinterlegen. Ohne Vereinslogo steht in der App das Logo der App und auf Dokumenten das Logo des Stadtverbands. Alle PDFs haben dafür einen Platz oben rechts.

**Dateidialoge merken sich den Ordner.** Jeder Öffnen- und Ordner-Dialog startet in dem Ordner, der zuletzt für denselben Zweck benutzt wurde (je Gerät). Ist noch nichts gemerkt, gilt der Startordner aus der Tabelle. Ist der gemerkte Ordner gerade nicht erreichbar (VPN aus, Stick fehlt), startet der Dialog ohne Meldung im Startordner bzw. in Downloads.

| Dialog | Zweck | Startordner, wenn noch nichts gemerkt |
|---|---|---|
| Sicherung einspielen | backup | `backups/kleingartenverwaltung/` im Datenordner, sonst der zuletzt gewählte Speicherort für Sicherungen, sonst Downloads. Bei der SVGCloud zuerst die Liste „Aus dem Datenordner wählen“, darunter „Andere Datei vom Gerät …“ |
| Speicherort für die Sicherung | backup_ziel | Downloads (zusätzlich immer `backups/kleingartenverwaltung/` im Datenordner bzw. in der SVGCloud) |
| Listen und Exporte speichern (Excel, PDF) | export | Downloads |
| Ordner für die Rechnungsablage | rechnungsablage | Downloads |
| Gemeinsamen Datenordner wählen | datenordner | der bisherige Datenordner |
| Gesamtsicherung (Ziel und ZIP-Datei) | gesamtsicherung | Downloads |
| Excel-Import Strom, Wasser, Pachtflächen, Pachtflächen an Dritte (Assistent) | import_strom, import_wasser … | Downloads |
| Excel-Import Mitglieder, Pachtflächen (alt), Allgemeine Kosten, Versicherung, Zusatzkosten, Pflichtstunden | import_mitglieder, import_allgemeine_kosten … | Downloads |
| Rechnungen (Altbestand) (Assistent) | import_rechnungen (altbestand) | Downloads |
| E-Rechnung einlesen (XML, PDF) | erechnung | Downloads |
| Dokumente hochladen (Parzelle, Mitglied) | dokument | Downloads |
| Vereinslogo | logo | Downloads |

![Seitenleiste mit Logo des Stadtverbands, App, Version und Stand](bilder/gemeinsam_A7_seitenleiste.jpg)

![Menü Schriftgröße (70–140 %)](bilder/gemeinsam_A7_schriftgroesse.jpg)

## A8. Ausgefüllte Tabellenvorlagen einlesen
Vorhandene Listen des Vereins – Excel-Tabellen oder CSV-Dateien aus anderen Programmen, Kontoauszüge, Kontakte – lassen sich einlesen, ohne sie vorher umzubauen. Alle Apps des Stadtverbands lesen nach denselben Regeln.

**Vorlagen:** Jede App bietet zu ihren Bereichen eine Excel-Vorlage mit Beispielzeilen und Anleitung (Verwaltung: Einstellungen › „Datenübernahme aus einem anderen Programm“). Am einfachsten ist es, die Vorlage auszufüllen. Eigene Tabellen gehen aber auch.

**Ablauf in fünf Schritten**

1. **Datei wählen:** Excel (.xlsx) direkt; CSV nur, wenn es nichts anderes gibt. Bei mehreren Tabellenblättern wählt man das richtige.
2. **Spalten zuordnen:** Die App schlägt die Zuordnung anhand der Überschriften und der Werte vor (z. B. wird „Garten 41“ als Gartennummer erkannt). Jede Spalte lässt sich ändern oder auf „nicht übernehmen“ stellen. Spalten ohne Überschrift werden angezeigt und können zugeordnet werden.
3. **Bereinigen:** nach den Regeln unten.
4. **Vorschau:** Original und Ergebnis nebeneinander. **Orange** = ergänzt oder umgedeutet, **rot** = nicht verstanden (das Feld bleibt dann unverändert). Summen- und Fußzeilen (Summe, Gesamt, Hauptuhr …) stehen getrennt. Nichts wird stillschweigend geändert.
5. **Übernehmen:** erst nach Bestätigung. Vorher legt die App automatisch eine Sicherung an, danach ein Protokoll (`protokoll/Import_…txt`). Es werden nur die zugeordneten Spalten geändert.

**Datei und Zeichen**

- Excel: Die Werte kommen aus der Zelle selbst; bei Formeln der zuletzt berechnete Wert. Ausgeblendete Zeilen und Spalten werden gemeldet, Kommentare angezeigt.
- CSV: Trennzeichen (Semikolon, Komma, Tabulator) und Zeichensatz (UTF-8 oder ANSI) erkennt die App; ist es nicht eindeutig, fragt sie.
- Überschrift: Die erste Zeile mit mehreren Texten gilt als Überschrift; Titel- und Leerzeilen davor werden übersprungen.

**Regeln für die Werte**

| Art | Regel |
|---|---|
| Zahlen | Schreibweise je Spalte (1.234,56 oder 1,234.56); €, m², m³, kWh und Leerzeichen werden entfernt; Minus vorn oder hinten. Ist eine Zahl wie „1.234“ mehrdeutig, fragt die App mit Beispiel. |
| Datum | TT.MM.JJJJ, JJJJ-MM-TT oder Excel-Datum; zweistellige Jahre 00–69 → 20xx. Tag und Monat werden nie geraten: ein Wert über 12 entscheidet, sonst wird gefragt. Ein Jahr allein bleibt ein Jahr. |
| Platzhalter | ????, -, „n. v.“, „keine Uhr“ werden leer („keine Uhr“ zusätzlich als Hinweis). |
| Gartennummer | „Garten“, „Parzelle“, „Nr.“ und führende Nullen entfallen, Buchstaben klein: „Garten 03“ → 3, „58 A“ → 58a. |
| Telefon | immer Text; fehlt bei 8–11 Ziffern die führende 0 (von Excel entfernt), wird sie ergänzt und markiert. Eine Nummer in wissenschaftlicher Schreibweise (3,45E+08) ist verloren und wird nicht übernommen. |
| PLZ | Text mit fünf Ziffern: 6258 → 06258. |
| Zähler-, Mitglieds- und Uhrnummern | immer Text, führende Nullen bleiben; als Zahl gespeicherte Nummern werden markiert. |
| IBAN | ohne Leerzeichen, Großbuchstaben, Prüfziffer wird geprüft. Ungültige oder als Zahl gespeicherte IBAN werden markiert und nicht übernommen. |
| Namen | Leerzeichen am Rand entfallen; steht der ganze Name in einer Spalte, gilt das letzte Wort als Nachname. |
| Gemischte Spalten | z. B. „Uhrentausch“: Zahl → Ausbaustand, Datum → Tauschdatum. |

**Ohne Gartennummer:** Die App schlägt die Zuordnung über den Namen vor; übernommen wird nur nach Bestätigung, gleiche Namen nie automatisch.

**Tipp:** Lange Nummern (IBAN, Telefon, Zählernummern) in Excel als Text formatieren, bevor man sie eintippt – sonst schneidet Excel Stellen ab oder entfernt führende Nullen.

---

# Teil B – Kleingartenverwaltung

## B1. Überblick und Jahresablauf
Die Kleingartenverwaltung führt Mitglieder und Parzellen, erfasst Verbrauch und Kosten, stellt Rechnungen und überwacht die Zahlungen.

Typischer Jahresablauf:

1. Einstellungen und Kosten des Jahres prüfen (Pachtpreis, allgemeine und anteilige Kosten, Strom- und Wasserpreise).
2. Zählerstände Strom und Wasser erfassen, Pflichtstunden und Zusatzkosten eintragen.
3. Nebenrechnungen Strom und Wasser kontrollieren.
4. **Jahresrechnung** als Rechnungslauf für alle Parzellen erstellen.
5. Zahlungen verfolgen (**Forderungen**; mit Kassenbuch automatisch), bei Bedarf **Ratenplan**.
6. Im Laufe des Jahres: Einzelrechnungen, Pächterwechsel mit Abschluss- und Einstiegsrechnung.
7. **Jahresabschluss:** offene Beträge und Guthaben werden ins neue Jahr übertragen.

## B2. Einstellungen
Reihenfolge der Karten:

1. **Vereinsdaten:** Name, Anschrift, Kontakt, Bankverbindung, IBAN für Sicherheitsleistungen, Registergericht und VR-Nummer, Finanzamt und Steuernummer, SVG-Nummer (Nummer beim Stadtverband), Vereinslogo.
2. **Vorstand / Funktionszeilen** für Rechnungen und Schreiben.
3. **Wege der Gartenanlage** (abschaltbar unter Funktionen).
4. **Nummernsysteme** je Rechnungsart und für die Mitgliedsnummer, mit Platzhaltern wie `{Garten}`, `{Jahr}`, `{Vorjahr}`, `{Folgejahr}`, `{Lfd}`; je Zeile Beispiel, Platzhalter, eigene Vorlage und Ergebnis. Änderbar bis zur ersten gestellten Rechnung.
5. **Speicherort und Datensicherung** (siehe A2, A6): Betriebsart, Datenordner, Speicherorte auf diesem Gerät mit „Ordner öffnen“.

Anzahl der Parzellen: Sie folgt der Parzellenliste. Gartennummern sind Zahl plus optional Buchstabe a–k (z. B. 58a) und dürfen größer sein als die Anzahl der Gärten. Neue Parzellen werden hinter der höchsten Nummer angelegt.

![Vereinsdaten](bilder/kgv_B2_vereinsdaten.jpg)

![Nummernsysteme mit Platzhaltern und Beispiel](bilder/kgv_B2_nummernsysteme.jpg)

## B3. Funktionen (nur Admin)
Unter **Funktionen** werden Bereiche ein- und ausgeschaltet, damit jeder Verein nur sieht, was er braucht, z. B.:

- Pacht, Strom, Wasser, allgemeine und anteilige Kosten, Versicherungen, Pflichtstunden, Zusatzkosten, Ratenplan
- Abschlagsregelung Strom und Wasser (Vorauszahlungen), automatische Excel-Sicherungen
- Mitgliedsnummern anzeigen, Sicherheitsleistung, Vereinsheim
- Wege der Gartenanlage, **Pachtflächen an Dritte** (z. B. verpachtete Gaststätte), **zweite Wasseruhr je Parzelle**
- einzelne Spalten der Versicherung und der Zusatzkosten

![Funktionen ein- und ausschalten](bilder/kgv_B3_funktionen.jpg)

## B4. Mitglieder
- **Neues Mitglied / Bearbeiten:** Geburts-, Eintritts- und Austrittsdatum werden geprüft (gültiges Datum, Geburtsdatum nicht in der Zukunft und höchstens 120 Jahre zurück, Austritt nicht vor dem Eintritt); ein falsches Datum wird rot markiert und muss vor dem Speichern korrigiert werden. Name, Anschrift, Kontakt, Parzelle, Eintritt und Austritt, Mitglied und/oder Pächter, **Rechnungsempfänger** (Schuldner der Parzelle), **Bankeinzug** mit **Mandatsreferenz**, Datenschutzerklärung, Sicherheitsleistung, Notizen.
- Je Parzelle muss genau ein Rechnungsempfänger markiert sein; der Rechnungslauf meldet Parzellen ohne Rechnungsempfänger.
- **Mitgliedsnummer:** wird nach der Vorlage vergeben; gesperrt, sobald das Mitglied eine Rechnung hat. Anzeige abschaltbar.
- **Excel:** Export, Vorlage und Import. Der Import vorhandener Mitglieder **gleicht ab** (Erkennung über „Interne Nr“, sonst Mitgliedsnummer bzw. Name und Parzelle) – Rechnungen und Zahlungen bleiben zugeordnet. „Alle ersetzen“ ist gesperrt, sobald Rechnungen gestellt wurden.
- **Ehemalige Mitglieder (Archiv):** Ein Mitglied kommt ins Archiv, wenn das Austrittsdatum erreicht und sein Konto ausgeglichen ist.
- **Parzellenliste sortieren:** Parzelle, Leere zuerst, Größe, Weg (nochmals tippen = umgekehrt).
- **Mitglieder ohne Parzelle** stehen über den Parzellen als eigene Zeile mit Kontakt und Ordnersymbolen; Bearbeiten, Hochladen, Mitgliedsausweis und Löschen im Menü „…“.
- **Runde Geburtstage** (ab 50 in Fünferschritten) stehen als Marke in der Liste; der Knopf **„Runde Geburtstage <Jahr>“** zeigt alle des Jahres nach Datum mit Parzelle, Telefon und Alter (Jahr mit den Pfeilen umschaltbar, Klick öffnet das Mitglied).
- **Dokumente:** je Parzelle bzw. Mitglied, mit eigenen Dokumentenordnern (Pachtvertrag, Briefwechsel, Mahnungen, Zahlungen, Abmahnung nach BKleingG, Begehung, Sonstiges). „Begehung“ füllt die App Gartenbegehung mit den Protokollen; dort lädt man nichts selbst hoch; „Zahlungen“ füllt die Kleingartenverwaltung selbst – wie „Begehung“ lädt man dort nichts hoch: die Datei „Zahlungsuebersicht.pdf“ (alle Zahlungen laut Kassenbuch, bei jeder neuen Zahlung erneuert) sowie die Erstattungsbelege und Korrekturrechnungen; ein Klick auf das Symbol zeigt die Zahlungen als Liste; beim Pächterwechsel wird jedes Dokument zugeordnet (Archiv, beide, neue Parzelle).

![Mitgliederliste: Mitglieder ohne Parzelle, Sortierleiste, Geburtstagsmarken](bilder/kgv_B4_mitgliederliste.jpg)

![Mitglied bearbeiten: Rechnungsempfänger, Bankeinzug, Kündigung](bilder/kgv_B4_mitglied_bearbeiten.jpg)

![Runde Geburtstage des Jahres](bilder/kgv_B4_geburtstage.jpg)

## B5. Pachtflächen
- Je Parzelle die Pachtfläche in m², Leerstand, Gartenweg.
- Übersicht: Gesamtfläche, fest hinterlegte Gemeinschaftsfläche, **Pachtflächen an Dritte**, verfügbare und vergebene Parzellenfläche, Leerstand, Kontrollsumme.
- **Pachtflächen an Dritte** (Funktion): Bezeichnung, Pächter, Fläche, Bemerkung. Sie zählen zur Gesamtfläche, werden aber nicht auf die Pächter umgelegt; die Rechnung an den Dritten läuft über das Kassenbuch. Wer eine Gaststätte bisher in der Gemeinschaftsfläche hatte, muss sie dort abziehen.
- Umlage der Gemeinschaftsfläche: (Gemeinschaftsfläche + Leerstand) × Pachtpreis ÷ Zahl der belegten Parzellen.
- Excel-Export und -Import mit Spalte Gartenweg; PDF-Liste. Gartengrößen-Listen mit den Zeilen **Verwaltungsauftrag**, **Vereinsfläche intern** und **Parkflächen** lassen sich mit einlesen: Nach Rückfrage wird der Verwaltungsauftrag zur Gesamtfläche der Anlage, Parkflächen plus Vereinsfläche intern zu den Gemeinschaftsflächen.

![Pachtflächen: Übersicht mit Kontrollsumme](bilder/kgv_B5_pachtflaechen.jpg)

## B6. Kosten
- **Allgemeine Kosten:** feste Beträge je Rechnungsempfänger (z. B. Vereinsbeitrag, Mitgliedsbeitrag Stadtverband, Verwaltungsgebühr). Eigener Betrag für Mitglieder ohne Parzelle (z. B. Fördermitglied). **Excel importieren / exportieren / Vorlage** mit den Spalten Art (Position 1–8, Nur für Mitglieder), Bezeichnung, Betrag in €.
- **Anteilige Kosten:** Gesamtbeträge, die auf die **belegten Parzellen am Tag der Rechnungserstellung** verteilt werden (z. B. Grundsteuer). Jede Parzelle zählt einmal, auch beim Pächterwechsel; Leerstand zählt nicht.
- **Versicherung:** bis zu drei Spalten mit frei benennbaren Bezeichnungen, Beträge je Parzelle.
- **Zusatzkosten:** bis zu fünf Positionen je Parzelle (z. B. Mahngebühren, Grünschnitt). „Alle Eingaben speichern“ übernimmt alle geänderten Karten auf einmal. Export, Vorlage und Import haben dieselben Spalten (Parzelle, je Position Bezeichnung und Betrag); die Pflichtstunden stehen nicht mehr darin – sie haben ihre eigene Seite und werden nur über die Funktion „Pflichtstunden“ ein- und ausgeschaltet.

![Allgemeine Kosten mit Excel-Import, -Export und -Vorlage](bilder/kgv_B6_kosten.jpg)

## B7. Strom und Wasser
- **Erfassung je Parzelle:** Zählernummer, geeicht bis, alter und neuer Stand, Verbrauch. Zählerwechsel per Haken mit Ausbau- und Einbaustand, neuer Zählernummer und Datum.
- **Zweite Wasseruhr** (Funktion): eigene Zeile „Uhr 2“; auf der Rechnung getrennt aufgeführt, gerechnet wird mit der Summe. Die zweite Uhr ist ein eigener Anschluss (kein Reservezähler) und kann ebenfalls gewechselt werden: in der Zeile „Uhr 2“ den Haken **Zählerwechsel** setzen, Ausbaustand eintragen und den neuen Zähler in der Zeile „Uhr 2 neu“ erfassen (Nummer, geeicht bis, Einbaustand, Stand, Datum). Der Zählerwechsel an Uhr 2 wird nur in der App erfasst, nicht über die Excel-Vorlage.
- **Abschläge** (Funktion): Vorauszahlungen werden berechnet und auf der nächsten Rechnung angerechnet.
- **Nebenrechnung Strom / Wasser:** Hauptzähler, Vereinsheim, Toiletten und Sonstiges gegen die Summe der Parzellen; zeigt Verlust bzw. Differenz. Nur die auszufüllenden Felder sind hell.
- **Excel:** Vorlagen „mit Gartennummern“ (alle Parzellen mit aktuellen Werten – nur noch die neuen Stände eintragen) oder leer für die Übernahme aus anderen Programmen. Spalten auch für Zählerwechsel (Zählernummer neu, geeicht bis neu, Wechseldatum) und Uhr 2. **„geeicht bis“** steht je Zähler in Vorlage, Export und Import – als Jahr (2031) oder Datum (TT.MM.JJJJ, gelesen nach den Importregeln).

![Wassererfassung mit Zählerwechsel und zweiter Uhr](bilder/kgv_B7_wasser_erfassung.jpg)

![Nebenrechnung Strom](bilder/kgv_B7_nebenrechnung_strom.jpg)

![Nebenrechnung Wasser](bilder/kgv_B7_nebenrechnung.jpg)

## B8. Pflichtstunden
- Je Parzelle: Soll, geleistete Stunden, Übertrag aus dem Vorjahr, Übertrag ins Folgejahr, zu zahlende Stunden und Betrag. Preis je Stunde oben mit eigenem Speichern-Knopf.
- **Übertrag abschaltbar:** Schalter „Stunden aus dem Vorjahr übernehmen / Übertrag ins Folgejahr“ oben auf der Seite (Standard: an). Ausgeschaltet gelten die Pflichtstunden nur im Geschäftsjahr: Die Spalten Vorjahr und Übertrag sind ausgeblendet, nicht geleistete Stunden werden mit der Jahresrechnung abgerechnet, beim Jahresabschluss wird nichts übertragen.
- Eingaben gehen beim Blättern nicht verloren; „Alle Eingaben speichern“ übernimmt alle Karten.
- Die nicht geleisteten Stunden erscheinen als Position der Jahresrechnung.

![Pflichtstunden mit dem Schalter für den Übertrag (hier aus)](bilder/kgv_B8_pflichtstunden.jpg)

## B9. Rechnungen
Fünf Rechnungsarten:

| Reiter | Zweck |
|---|---|
| **Jahresrechnung** | Pacht, Umlagen, Kosten, Verbrauch, Pflichtstunden, Zusatzkosten je Parzelle – einzeln oder als Rechnungslauf |
| **Rechnung** | freie Rechnung an ein Mitglied (nur Mitglieder; Rechnungen an Außenstehende im Kassenbuch) |
| **Einstiegsrechnung** | neuer Pächter: Zählerstand bei Übergabe, Pacht anteilig, Sicherheitsleistung |
| **Abschlussrechnung** | abgebender Pächter: Zählerstand bei Abgabe, Gutschrift geleisteter Vorauszahlung |
| **E-Rechnungen** | eingehende E-Rechnungen (XRechnung, ZUGFeRD, CII) lesen und prüfen |

**Jahresrechnung, Ablauf:**

1. Rechnungsbereich wählen (Rechnungsempfänger der Parzellen, Mitglieder ohne Parzelle, Kopien zur Information), Druckbereich und Ausgabe (PDF oder PDF + E-Rechnung).
2. Rechnungsdatum, Fälligkeit und Hinweistext prüfen. Hinweistexte lassen sich als Vorlagen speichern und je Rechnungsart als Standard festlegen.
3. **Einzelne Rechnung** über das Suchfeld oder **Rechnungslauf** für alle Parzellen bzw. von–bis. Über dem Verzeichnis erscheint eine **Vorschau der Positionen je Parzelle**.
4. „Rechnungen erstellen“: PDFs liegen unter `rechnungen/Parzelle X/`, ein Lauf zusätzlich als ZIP. Bereits gestellte Rechnungen werden übersprungen.
- **Zwei Rechnungen im Jahr** (z. B. Fixkosten im Voraus, Abrechnung des Vorjahres): Aufteilung mit Kürzeln und eigenen Fälligkeiten.
- **Bankeinzug:** Statt der Überweisungsbitte steht der Abbuchungssatz aus den Einstellungen.

**Rechnungsverzeichnis:** Jede gestellte Rechnung wird mit festem Inhalt gespeichert (Nummer, Empfänger, Positionen mit Kostenart, Summe). Rechnungsnummer als Link zum PDF.

- **Ändern heißt stornieren:** Rechnung(en) oder ganzen Lauf markieren → stornieren. Es entsteht ein Stornobeleg `ST-<Nummer>`; die neue Rechnung erhält `<Nummer>-2`.
- **Gleicher Export, gleicher Betrag:** Ausgabe als Kopie, das Verzeichnis bleibt unverändert.

**Rechnung / Einstieg / Abschluss:** nur mit Gartennummer; Empfänger ist der Rechnungsempfänger der Parzelle (beim Abschluss der abgebende). „Zwischenspeichern“ hält einen Entwurf fest. Je Mitglied nur eine Einstiegs- und eine Abschlussrechnung.

![Jahresrechnung: Rechnungslauf mit Vorschau je Parzelle](bilder/kgv_B9_rechnungslauf.jpg)

![Jahresrechnung als PDF](bilder/kgv_B9_rechnung_pdf.jpg)

![Anlage zur Jahresrechnung: Pflichtstunden, Strom und Wasser](bilder/kgv_B9_rechnung_pdf_2.jpg)

![Rechnungsverzeichnis mit Storno und neuer Rechnung](bilder/kgv_B9_verzeichnis_storno.jpg)

## B10. Pächterwechsel
**Kündigung Parzelle oder Kündigung Mitgliedschaft:** Beim Mitglied unter „Kündigung“ wählen. *Kündigung Mitgliedschaft* = Austritt aus dem Verein (Abschlussrechnung, danach Archiv, wenn das Konto ausgeglichen ist). *Kündigung Parzelle* = nur die Pacht endet: Über „Abschlussrechnung“ entsteht eine **Abrechnung Parzelle** (keine Endabrechnung, Mitgliedsbeiträge nicht gutschreiben); nach dem Ende der Pacht führt die App den Pächter als Mitglied ohne Parzelle weiter. In den Pachtflächen steht die Kündigung unter „Status“.

1. Beim abgebenden Pächter Kündigung bzw. Austrittsdatum eintragen (Vorschlag 30.11.).
2. **Abschlussrechnung** mit Zählerstand bei Abgabe; Dokumente der Parzelle zuordnen.
3. Neuen Pächter anlegen (auch direkt bei der Einstiegsrechnung) und **Einstiegsrechnung** mit Zählerstand bei Übergabe.
- Die Parzellenliste zeigt „bis …“ und „ab …“. Der Abgebende behält sein eigenes Konto, bis es ausgeglichen ist; in den Forderungen steht er direkt vor dem neuen Pächter.

![Parzellenliste mit „bis …“ und „ab …“](bilder/kgv_B10_paechterwechsel.jpg)

## B11. Forderungen und Zahlungen
- Je Rechnungsempfänger: Gesamtbetrag laut gestellten Rechnungen, **Gezahlt**, **Offener Betrag**, Status (offen, teilweise gezahlt, bezahlt, Guthaben). Die Rechnungen sind als Links aufgeführt.
- **Mit Kassenbuch:** Zahlungseingänge kommen automatisch aus `kassenbuch_zahlungen.json`. Unter „Gezahlt“ steht „davon … aus dem Kassenbuch“; der Knopf **„Zahlungen aus dem Kassenbuch (n)“** zeigt jede Zahlung mit Datum, Beleg, Zahlungsart, Rechnungen und Verwendungszweck (storniert durchgestrichen, Rücklastschrift rot) sowie keiner Rechnung zugeordnetes Guthaben. Korrigiert wird im Kassenbuch.
- **Ohne Kassenbuch:** Zahlungen von Hand unter „Gezahlt“ eintragen; Sammelaktionen „Offene als gezahlt buchen“ und „Zahlungen löschen“. Wird „Gezahlt“ trotz Kassenbuch von Hand geändert, speichert die App nur den Unterschied.
- **Abgebende / ausgetretene Pächter mit offenem Konto** stehen in einem eigenen Abschnitt.
- **Ratenplan:** bestehende Pläne oben mit Start, Monaten, Ratensumme und Gezahltem („Bearbeiten“), darunter neue Pläne. Raten erscheinen auch in der Austauschdatei für das Kassenbuch.

![Forderungen mit Zahlungen aus dem Kassenbuch](bilder/kgv_B11_forderungen.jpg)

![Ratenplan](bilder/kgv_B11_ratenplan.jpg)

### Mahnwesen
Eigener Bereich in der Seitenleiste, unter den E-Rechnungen. Recht: Bereich „Mahnwesen“ (sichtbar/schreiben).

- **Einrichten** (unten im Bereich): die Stufen **Zahlungserinnerung**, **1. Mahnung**, **2. Mahnung** und **letzte Mahnung** (mit Kündigungshinweis). Je Stufe: einschalten, Tage bis zur Stufe (ab Fälligkeit bzw. ab dem Zahlungsziel der vorigen Stufe), Mahngebühr, neue Zahlungsfrist und Text (Platzhalter {Zahlungsziel}). Dazu ein Mindestbetrag und die Wahl, Mitglieder mit **Bankeinzug** oder **Ratenplan** auszulassen (voreingestellt). Auf Wunsch **Verzugszinsen** nach § 288 BGB (5 Prozentpunkte über dem Basiszinssatz, ab der 1. Mahnung). Mahnnummern nach dem Schema „M-{Jahr}-{Lfd}“.
- **Mahnlauf:** Knopf **„Mahnlauf“** (auch in den Forderungen). Er liest zuerst die Zahlungen aus dem Kassenbuch neu ein und zeigt deren Stand, damit niemand gemahnt wird, der schon überwiesen hat. Dann listet er alle Konten, deren nächste Stufe fällig ist: offener Betrag, Gebühr, Zinsen, fällig seit. Ausgelassene (Bankeinzug, Ratenplan) sind nicht angehakt. Nach dem Erstellen liegt jede Mahnung als PDF im Ordner **„Mahnungen“** des Pächters; alle zusammen öffnen sich als PDF-Stapel zum Drucken. Konnte ein PDF nicht abgelegt werden, meldet die App das mit Mahnnummer und Garten.
- **Mahngebühr:** Eine Mahnung ist keine neue Forderung, sie verweist auf die offenen Rechnungen. Nur die Gebühr (und Zinsen) wird eine eigene Forderung mit der Nummer der Mahnung und „-G“ (z. B. M-2026-0001-G). Sie steht in den Forderungen und geht ans Kassenbuch.
- **Zurücknehmen:** mit Grund. Die Mahnung bleibt sichtbar, die Gebühr wird storniert, das PDF im Ordner heißt dann „Mahnung_…_zurueckgenommen.pdf“.
- **Zahlung:** Steht die Mahnnummer im Verwendungszweck, ordnet das Kassenbuch die Zahlung der gemahnten Rechnung und der Gebühr zu. Die Gebühr wird immer zuletzt bedient. Überweist jemand Rechnung und Gebühr, nennt aber nur die Rechnungsnummer, geht der Mehrbetrag auf die Gebühr – nicht als Guthaben, das später erstattet würde.

![Bereich Mahnwesen: Mahnlauf, Mahnungen und Einstellungen der Stufen](bilder/kgv_B11_mahnwesen.jpg)

![Mahnlauf: fällige Konten mit offenem Betrag, „fällig seit“ und Hinweis auf Ratenplan bzw. Bankeinzug](bilder/kgv_B11_mahnlauf.jpg)

![Zahlungserinnerung als PDF mit den offenen Rechnungen und der Mahnnummer im Verwendungszweck](bilder/kgv_B11_mahnung_pdf.jpg)

## B12. Statistik
Flächen (mit Kreisdiagramm, einschließlich Pachtflächen an Dritte), Mitglieder, Verbrauch und Rechnungssummen als Übersicht und PDF.

![Statistik Flächen](bilder/kgv_B12_statistik.jpg)

## B13. Jahresabschluss und Jahreswechsel
1. Vorher **Vorschau Jahreswechsel** ansehen (Jahresrechnung › „Jahresabschluss / Backup“): Sie zeigt ohne etwas zu ändern, welche offenen Beträge und Guthaben übertragen werden, die neuen Anfangsstände und Abschläge für Strom und Wasser, den Pflichtstunden-Übertrag – und Auffälligkeiten wie fehlende Zählerstände (Anfangsstand wäre 0), neue Stände unter den alten, Zählerwechsel ohne Nummer oder Ratenpläne, die zurückgesetzt werden. Dieselbe Vorschau erscheint als letzte Rückfrage vor „Neues Jahr starten“.
2. **Sicherung erstellen**.
3. Jahresabschluss ausführen: Je Konto werden gestellte Rechnungen minus Zahlungen gerechnet. Offenes wird als „Offener Betrag aus <Jahr>“ zum 01.01. übertragen (Nummer `UE<Jahr>-…`), Guthaben als negativer Betrag. Die alten Rechnungen werden abgeschlossen.
4. Zählerstände rücken vor (neuer Stand wird alter Stand), Abschläge werden neu berechnet, Pflichtstunden-Übertrag übernommen.
5. Kassenbuch-Zahlungen, die im Übertrag stecken, zählen im neuen Jahr nicht erneut.

![Jahresabschluss](bilder/kgv_B13_jahresabschluss.jpg)

## B14. Datenübernahme aus anderen Programmen
- **Excel-Vorlagen** für Mitglieder, Pachtflächen, Versicherungen, Strom, Wasser, Pflichtstunden, Zusatzkosten, **Startwerte** und **Rechnungen (Altbestand)** – leer (Datenübernahme) oder mit Gartennummern vorbelegt. Strom und Wasser haben die Spalte „geeicht bis“ auch für den ersten Zähler.
- **Einlesen** nach den gemeinsamen Regeln (siehe A8): bisher für **Pachtflächen, Strom und Wasser** mit Zuordnung, Vorschau, Sicherung und Protokoll; die übrigen Bereiche folgen.
- **Mitglieder importieren:** „Abgleichen“ (empfohlen) erkennt vorhandene Mitglieder und ändert nur die Spalten der Datei; „Alle ersetzen“ ist gesperrt, sobald Rechnungen gestellt wurden.
- **Rechnungen (Altbestand)** (Forderungen › „Rechnungen (Altbestand) importieren“, über den Assistenten; die frühere Vorlage „Offene Posten“ wird weiter gelesen): je Zeile eine Rechnung aus dem bisherigen Programm, höchstens drei Jahre zurück – Rechnungsnummer, Rechnungsdatum und Fälligkeit (Pflicht), Parzelle bzw. Mitgliedsnummer, Betrag, Status (offen, bezahlt, storniert), bereits gezahlt, bezahlt am und die **Aufteilung nach Kostenart** (Pacht, Gemeinschaftsfläche, Mitgliedsbeitrag, allgemeine und anteilige Kosten, Versicherung, Strom, Wasser, Pflichtstunden, Zusatzkosten, Sonstiges).
  - **Offene Rechnungen** werden offene Posten: einzeln als „Rechnung (Altbestand)“ in Verzeichnis und Forderungen, „bereits gezahlt“ als Zahlung, und sie gehen an das Kassenbuch (Kostenart Altbestand).
  - **Bezahlte und stornierte Rechnungen** gehören ins Rechnungsarchiv; die Vorschau zählt sie, übernommen werden sie mit dem Archiv.
  - **Vorschau:** **rot** = wird nicht übernommen (Rechnungsnummer, Rechnungsdatum oder Fälligkeit fehlt, Empfänger unbekannt, Betrag 0 oder negativ, Aufteilung ergibt nicht den Betrag, schon vollständig bezahlt). Es wird nichts ergänzt oder geraten – die Angaben in der Datei nachtragen und neu einlesen. **Gelb** = Vorschlag: Gibt es die Nummer in der App schon oder würde der eigene Nummernkreis sie noch vergeben, schlägt die App „A-“ + alte Nummer vor; ohne Aufteilung entsteht eine Position „Altbestand“. Gelbe Zeilen lassen sich abwählen.
  - Ein **Guthaben** ist keine Rechnung: Es gehört als „Guthaben (Altbestand)“ zu den Startwerten.
- **Startwerte** (Einstellungen › Datenübernahme › „Startwerte importieren“, über den Assistenten): je Parzelle eine Zeile, Mitglieder ohne Parzelle über die Mitgliedsnummer. Leere Felder bleiben unverändert.
  - **Zählerstände mit Ablesedatum** je Zähler (Strom, Wasser, Uhr 2): Der letzte abgelesene Stand wird „Stand alt“ für die nächste Abrechnung. Ein Stand ohne Ablesedatum wird nicht übernommen.
  - **Guthaben (Altbestand)** des Rechnungsempfängers mit Datum: bleibt in der Verwaltung und wird **an den Pächter erstattet** (Erstattungsbeleg, siehe Anhang „Überzahlung erstatten“). Guthaben werden nie mit einer Rechnung verrechnet (Festlegung 09.12.2026). Offene Beträge gehören dagegen in „Rechnungen (Altbestand)“.
  - **Sicherheitsleistung** mit Betrag und Datum (nur in der Verwaltung).
  - **Übertrag der Pflichtstunden** aus dem Vorjahr in Stunden.
  - Vorschau wie bei den Rechnungen (Altbestand): rot = wird nicht übernommen, gelb = bitte prüfen (z. B. neue Zählernummer, ersetzter Betrag, „Stand neu“ unter dem Startwert).

![Excel-Vorlagen: leer oder mit Gartennummern](bilder/kgv_B14_vorlagen.jpg)

![Mitglieder importieren: Abgleichen (empfohlen) oder Alle ersetzen](bilder/kgv_B14_import_abgleich.jpg)

## B15. Häufige Fragen
- **„Keine Berechtigung zum Öffnen“ einer Rechnung (Mac):** Die Rechnung stammt aus einem früheren Datenordner. PDF in den Rechnungsordner der Parzelle im aktuellen Datenordner kopieren oder neu als PDF erzeugen.
- **Austausch mit dem Kassenbuch:** Die Statuszeile in den Einstellungen zeigt „Austausch-Datei geschrieben / aktuell“ bzw. „Kassenbuch: n Zahlungen eingelesen“. Bei „NICHT geschrieben“ steht der Grund dabei (zusätzlich `austausch/verwaltung_forderungen.fehler.txt`).
- **Zahlung fehlt in den Forderungen:** Im Kassenbuch prüfen, ob sie zugeordnet ist (Journal → „Zahlungen zuordnen“). Zahlungen nur mit Gartennummer oder Namen müssen dort bestätigt werden.
- **Welche Version läuft?** Unten links: Version und Stand.

---

# Anhang: Wie die vier Apps zusammenarbeiten

Die vier Apps des Stadtverbands arbeiten mit **einem gemeinsamen Datenordner**. Jede Angabe wird nur in einer App erfasst und von den anderen mitgenutzt. Ein neuer Pächter aus der Gartenvergabe steht so sofort in der Kleingartenverwaltung, und eine Zahlung im Kassenbuch senkt dort automatisch die offene Forderung.

Dieser Anhang richtet sich an Vorstände, Schatzmeister und Fachberater der Vereine. Er erklärt, welche App was führt, wie die Daten von einer App zur anderen kommen und was ein Verein dabei beachten muss.

## Überblick: wer führt was
Die Kleingartenverwaltung ist der Mittelpunkt. Sie führt Verein, Parzellen, Mitglieder und Rechnungen; die drei anderen Apps lesen daraus und liefern ihr zu. Gartenvergabe und Gartenbegehung haben keine Verbindung zum Kassenbuch.

| App | führt selbst | liest aus anderen Apps | liefert an andere Apps |
|---|---|---|---|
| Kleingartenverwaltung | Verein, Parzellen, Mitglieder, Zähler, Rechnungen, Ratenpläne, Sicherheitsleistungen | Zahlungen aus dem Kassenbuch | Forderungen an das Kassenbuch; Verein und Parzellen an Gartenvergabe und Gartenbegehung |
| Gartenvergabe | Vergaben (Bewerber, Übernahme, Vertragsunterlagen) | Verein, Parzellen, Zähler, Vorpächter | neue Pächter und Mitpächter, Austritt des Vorpächters, Pachtvertrag als PDF |
| Gartenbegehung | Begehungen und Protokolle | Verein und Parzellennummern | Begehungsprotokolle als PDF |
| Kassenbuch | Kontoumsätze, Barzahlungen, Belege, Eingangsrechnungen, Kontenplan | offene Forderungen aus der Verwaltung | Zahlungen mit Zuordnung zur Rechnung |

Der Grundsatz dahinter: Die Verwaltung führt alles, was **gefordert** wird; das Kassenbuch führt alles, was **tatsächlich fließt**. Was eine App liest, ändert sie nicht. Einzige Ausnahme ist die Übergabe aus der Gartenvergabe: Sie trägt den neuen Pächter auf Knopfdruck direkt in die Mitglieder der Verwaltung ein.

## Die Verbindungen im Einzelnen

### Gartenvergabe → Kleingartenverwaltung: der neue Pächter
Die Gartenvergabe übernimmt Verein, Parzellen, Zähler und Vorpächter aus der Verwaltung, damit nichts doppelt eingegeben wird. Ist die Vergabe fertig, übergibt sie den Pächter mit **„An Kleingartenverwaltung übergeben“**:

1. Der Pächter wird als Mitglied der Parzelle angelegt, mit Eintrittsdatum und als Rechnungsempfänger. Ein Mitpächter kommt dazu, aber ohne Rechnung.
2. Beim bisherigen Pächter trägt sie den Austritt zum Übernahmedatum ein. Eine Parzelle im Leerstand gilt danach als verpachtet.
3. Die Vertragsunterlagen liegen danach als PDF beim Pächter unter **Dokumente › Pachtvertrag › Parzelle …**.

Voraussetzung: Die Parzelle ist in der Verwaltung angelegt, Gartennummer, Übernahmedatum und Name sind ausgefüllt. Eine zweite Übergabe aktualisiert dieselben Mitglieder, statt sie doppelt anzulegen. In der Verwaltung danach einmal **„Jetzt neu laden“**.

### Gartenbegehung ↔ Kleingartenverwaltung: die Protokolle
Die Gartenbegehung übernimmt Vereinsnamen und Parzellennummern aus der Verwaltung. Begangen wird oft ohne Netz: Die Tablets speichern alles auf dem Gerät. Zurück im Netz legt die App je Garten ein Protokoll unter **Dokumente › Begehung › Parzelle …** ab, und die Verwaltung zeigt es beim Pächter an. Eine zweite Ablage am selben Begehungstag ersetzt das Protokoll.

### Kleingartenverwaltung ↔ Kassenbuch: Forderungen und Zahlungen
Die Rechnung schreibt die Verwaltung, die Zahlung bucht das Kassenbuch. Beide tauschen sich über zwei Dateien im Ordner `austausch` aus, jede wird nur von ihrer App geschrieben:

- **Forderungen** (von der Verwaltung, nach jedem Speichern): die Rechnungsempfänger mit Mitgliedsnummer, Garten und Mandatsreferenz, alle Rechnungen des offenen Jahres mit ihren Positionen, dazu Überträge, Altbestand, Stornos und Ratenpläne. Anschriften stehen nicht darin.
- **Zahlungen** (vom Kassenbuch, nach jedem Speichern): jede Einzahlung mit der Rechnung, auf die sie geht, auch Teil-, Über- und Rückzahlungen.

So läuft eine Zahlung durch:

1. Der Schatzmeister liest den Kontoauszug als Datei ins Kassenbuch ein (CAMT.053; Sammeleinzug mit den Einzelposten aus camt.054).
2. Das Kassenbuch ordnet jede Zahlung zu: zuerst über die Rechnungs- oder Mahnnummer im Verwendungszweck, dann über die Mandatsreferenz der Lastschrift. Übrig gebliebene schlägt es nach Garten oder Name vor; der Schatzmeister bestätigt unter **Journal › „Zahlungen zuordnen“**.
3. Die Zahlung wird nach Kostenart auf die Konten verteilt. Bei einer Teilzahlung wird die **Pacht immer zuletzt** beglichen. Geht eine Zahlung auf mehrere Rechnungen, zuerst auf die mit der frühesten Fälligkeit.
4. Die Verwaltung liest die Zahlungen und zeigt bei jeder Rechnung, was bezahlt und was offen ist. Ein Überschuss wird dem Pächter sofort erstattet (bis dahin im Kassenbuch auf Konto 35100). Guthaben werden nie mit einer Rechnung verrechnet – auf einer Rechnung stehen keine Zahlungsvorgänge.

Eine Rücklastschrift macht die Rechnung wieder offen. Eine Buchung, die im Kassenbuch gelöscht oder storniert wird, nimmt die Zahlung in der Verwaltung zurück.

**Überzahlung erstatten.** Hat ein Pächter mehr gezahlt als gefordert, steht bei ihm in den Forderungen „Überzahlung (zu erstatten)“ und der Knopf **„Erstattungsbeleg erstellen“**. Der Beleg (Nummer ER-Jahr-laufende Nummer) nennt Empfänger, Kontoinhaber, IBAN aus den Mitgliederdaten, Betrag, Verwendungszweck und die betroffenen Rechnungen und hat Felder für „Angewiesen“ und „Freigegeben – zweite Person“. Überwiesen wird nur auf Grundlage dieses freigegebenen Belegs; im Kassenbuch wird die Auszahlung als „Erstattung an den Pächter“ gebucht und dem Beleg zugeordnet. Danach zeigt die Verwaltung den Beleg als „ausgezahlt“. Ein falscher Beleg wird mit Grund zurückgezogen, nicht gelöscht. Ein neuer Beleg für dasselbe Konto verweist dann als Ersatzbeleg auf ihn. Ein Beleg gilt für genau eine Auszahlung über den ganzen Betrag; er gilt auch für eine Barauszahlung aus der Kasse (dann ohne IBAN, mit Unterschrift des Empfängers). Das Nummernschema legt der Verein unter Einstellungen › Nummernsysteme fest (voreingestellt „ER-{Jahr}-{Lfd}“; änderbar bis zum ersten Beleg). Hat das Kassenbuch ausnahmsweise eine Auszahlung ohne Beleg gebucht, zeigt die Verwaltung beim Pächter „Auszahlung ohne Beleg“ mit dem Knopf „Beleg nachträglich erstellen“. Liegt der Fehler beim Verein, gilt: Vor der Zahlung wird die Rechnung storniert und neu gestellt. War die Rechnung schon bezahlt und zu hoch, wird im Rechnungsverzeichnis mit dem Symbol ⊖ am Ende der Zeile eine **Korrekturrechnung** erstellt (Nummer „KR-“ + Rechnungsnummer): je Position der zu viel berechnete Betrag und ein Grund. Sie ist der Beleg für die Rückzahlung; das Kassenbuch bucht die Rückzahlung über die Kostenarten (z. B. Pacht) zurück, nicht als Überzahlung. Für diesen Betrag wird kein Erstattungsbeleg erstellt.

**IBAN-Änderungen.** Jede Änderung einer IBAN oder eines Kontoinhabers – bei Mitgliedern und bei den Vereinskonten in den Einstellungen, gleich ob von Hand oder durch einen Import – hält die App mit Zeitpunkt, Benutzer, alter und neuer IBAN fest (Datenbestand und Datei `protokoll/IBAN_Aenderungen.txt`). Wurde die IBAN eines Pächters in den letzten 90 Tagen geändert, weist der Erstattungsbeleg deutlich darauf hin: Die neue Bankverbindung vor der Freigabe beim Pächter bestätigen lassen. Die Empfängerüberprüfung der Bank warnt nur beim Erteilen der Überweisung; auf dem Kontoauszug ist ihr Ergebnis nicht zu sehen.

## Der gemeinsame Datenordner
Alle Vereinsdaten liegen in einem Ordner, den jede App unter **„Ordner auswählen“** einmal eingestellt bekommt. Wo er liegt, entscheidet der Verein:

- auf einer **NAS** (z. B. Synology) oder dem Speicher der **FRITZ!Box**,
- in einem **Cloud-Ordner** wie OneDrive, iCloud Drive oder der Telekom-Cloud,
- auf der **SVGCloud** des Stadtverbands – für Vereine ohne eigene NAS. Der Verein registriert sich auf svgcloud.de und legt dort für jedes Gerät einen Cloud-Zugang an, der in der App einmal eingetragen wird. Ohne Internet arbeitet die App mit dem zuletzt geladenen Stand weiter und speichert nach, sobald die Verbindung wieder da ist.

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

**Mehrere Personen gleichzeitig**

Mehrere Rechner und Apps können gleichzeitig mit dem Ordner arbeiten. Beim Speichern setzt jede App für einen Augenblick eine **Schreibsperre**; wer gerade dran ist, steht darin. Kommt eine zweite App in diesem Moment, meldet sie „Gerade nicht möglich“ und man versucht es gleich noch einmal. Hat jemand anderes inzwischen gespeichert, lädt die App erst den neuen Stand, statt ihn zu überschreiben.

**Benutzer und Anmeldung**

Die Apps starten ohne Anmeldung. Damit Sperrmeldungen und Änderungsverlauf zeigen, wer gearbeitet hat, trägt jeder in den Einstellungen einmal „Mein Name auf diesem Gerät“ ein. Vereine mit mehreren Nutzern können in Kassenbuch und Kleingartenverwaltung zusätzlich eine einfache Anmeldung einschalten (siehe A4). Die Rechte schützen vor Versehen in den Apps; die eigentliche Absicherung bleibt der Zugang zum Ordner (NAS-Konto, Cloud-Freigabe, SVGCloud).

**Was auf jedem Gerät bleibt**

Wo der Ordner liegt, merkt sich jedes Gerät selbst, denn jeder Rechner erreicht ihn unter einem anderen Pfad. Auch Ansichtseinstellungen und heruntergeladene Kopien bleiben lokal. Vereinsdaten liegen dagegen nur im Datenordner.

## Nutzungsarten und Aufrüsten
Jede App läuft auch allein voll. Ein Verein kann mit einer App beginnen und jederzeit weitere dazunehmen, ohne Daten neu einzugeben.

| Der Verein nutzt … | so arbeitet er |
|---|---|
| eine App allein | Daten nur auf diesem Gerät oder schon im gemeinsamen Ordner. Das Kassenbuch allein ist ein digitaler Kassenhefter. |
| Verwaltung + Gartenvergabe und/oder Gartenbegehung | Pächterwechsel und Begehungsprotokolle kommen ohne Abtippen in die Verwaltung. |
| Verwaltung + Kassenbuch | Zahlungen werden nur einmal gebucht; die Verwaltung weiß ohne Handeingabe, was offen ist. Die beste Variante für den Schatzmeister. |
| alle vier Apps | alles oben zusammen, in einem Ordner |

**Eine weitere App dazunehmen:** In der neuen App unter „Ordner auswählen“ denselben Datenordner wählen, den die anderen schon benutzen. Die App findet Verein und Parzellen dort vor.

**Den Ordner wechseln**, etwa von „nur auf diesem Gerät“ auf die NAS: In der App einfach den neuen Ordner wählen. Die App zählt, was im bisherigen Ordner liegt, und nimmt auf Wunsch alles mit. Dabei wird nichts überschrieben, was im neuen Ordner schon liegt, und der alte Ordner bleibt als Sicherung erhalten. Von Hand kopieren geht auch, dann aber immer zusammenführen, nie ersetzen (Finder: ⌥ gedrückt halten → „Zusammenführen“; Windows: „Diese Dateien überspringen“).

**Eine Programmsicherung ist kein Umzug:** Die Sicherungen der Apps enthalten die Daten, aber nicht die abgelegten PDFs (Rechnungen, Verträge, Protokolle). Den ganzen Ordner samt PDFs sichert die **Gesamtsicherung** (Einstellungen › Speicherort und Datensicherung).

## Ablauf im Vereinsjahr
Im Jahreslauf greifen die Apps an diesen Stellen ineinander:

1. **Pächterwechsel (laufend):** Vergabe in der Gartenvergabe, Übergabe an die Verwaltung, Vertrag liegt beim Pächter. Zählerstände bei der Übergabe ablesen.
2. **Gartenbegehung (meist Sommer):** Begehung auf dem Tablet, danach Protokolle im Datenordner ablegen; die Verwaltung zeigt sie beim Pächter.
3. **Rechnungen (ein- oder zweimal im Jahr):** Die Verwaltung schreibt die Jahresrechnungen. Mit dem Speichern stehen sie als Forderungen für das Kassenbuch bereit. Nur der Rechnungsempfänger zahlt; Mit- und Zweitpächter erhalten eine Kopie ohne Forderung.
4. **Zahlungen (laufend):** Kontoauszüge als Datei ins Kassenbuch einlesen, zuordnen, fertig. Bar- und Teilzahlungen, Lastschriften, Daueraufträge und Raten werden genauso gebucht.
5. **Mahnen:** In der Verwaltung sieht man ohne Handeingabe, wer noch offen ist. Bereich **Mahnwesen › „Mahnlauf“**; die Zahlungen aus dem Kassenbuch liest er vorher neu ein.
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

**Noch im Aufbau:** GiroCode auf der Rechnung, Archivierung und Jahresabschluss über beide Apps.

import 'app_config.dart';
import 'app_version.dart';

String legalTextFor(AppBrand brand) => '''
AGB, IMPRESSUM, DATENSCHUTZ UND NUTZUNGSHINWEISE

${brand.appTitle}
Version ${appVersion.replaceFirst('v ', '')}

1. Anbieter und Rechte

Anbieter und Rechteinhaber:
Stadtverband der Gartenfreunde Halle/Saale e. V.

Entwicklung:
Andreas Klemmstein und Stephanie Schelenz

Die Anwendung sowie ihre individuelle Zusammenstellung, Gestaltung und Anpassung sind urheberrechtlich geschützt. Die verwendeten Verbands- und Vereinslogos bleiben Eigentum der jeweiligen Rechteinhaber.

Die Anwendung wird für ${brand.organizationName} bereitgestellt.

2. Geltungsbereich und Zweck

Diese Nutzungsbedingungen gelten für die Nutzung der Anwendung zur Erfassung, Dokumentation und Auswertung von Gartenbegehungen. Die Anwendung ist ein Dokumentations- und Organisationswerkzeug. Sie ersetzt keine rechtliche Beratung, keine fachliche Begutachtung und keine verbindliche Entscheidung eines Vereins, Verbandes oder Vorstands.

3. Nutzungsrecht

Der Nutzer erhält ein einfaches, nicht übertragbares Nutzungsrecht für die bestimmungsgemäße interne Vereins- und Prüfungsarbeit. Eine Vermietung, ein Verkauf, eine Bearbeitung, eine öffentliche Weitergabe oder eine Nutzung außerhalb des vereinbarten Zwecks ist nur mit vorheriger Zustimmung der Rechteinhaber zulässig. Die Anwendung darf nicht zurückentwickelt, dekompiliert oder in Bestandteile zerlegt werden, soweit dies nicht gesetzlich zwingend erlaubt ist.

4. Verantwortung für Eingaben

Der Nutzer ist für alle eingegebenen Daten, Bewertungen, Fotos, Namen, Unterschriften und Bemerkungen verantwortlich. Alle Angaben sind vor dem Speichern, dem Erstellen eines PDFs und der Weitergabe sorgfältig zu prüfen. Die Anwendung nimmt keine eigenständige rechtliche oder fachliche Bewertung vor.

5. Fotos, Unterschriften und personenbezogene Daten

Fotos, Namen, Unterschriften und sonstige personenbezogene Daten dürfen nur rechtmäßig und für einen festgelegten Zweck verarbeitet werden. Der einsetzende Verein oder Verband ist für Information, Einwilligungen, Zugriffsberechtigungen, Aufbewahrung und Löschung verantwortlich. Es dürfen nur Daten erfasst werden, die für die jeweilige Gartenbegehung erforderlich sind.

Die Daten werden in der Anwendung grundsätzlich lokal auf dem Gerät gespeichert. Eine Weitergabe erfolgt nur durch eine vom Nutzer ausgelöste Funktion, zum Beispiel beim Teilen eines Backups oder PDFs. Der Nutzer muss das Gerät, seine Zugänge und exportierte Dateien gegen unbefugten Zugriff schützen.

6. Backups und Datenverlust

Der Nutzer muss regelmäßig vollständige Backups erstellen und diese getrennt vom Gerät sicher aufbewahren. Vor Updates, Gerätewechseln oder einer Deinstallation ist ein Backup zu erstellen und testweise zu prüfen. Für Verlust, Beschädigung, Unlesbarkeit oder versehentliches Löschen von Daten und Backups wird – soweit gesetzlich zulässig – keine Haftung übernommen.

7. Digitale Kenntnisnahmen und Unterschriften

Die in der Anwendung erfassten Unterschriften dienen der Dokumentation einer Kenntnisnahme. Sie ersetzen keine qualifizierte elektronische Signatur und keine gesetzlich oder vertraglich vorgeschriebene Schriftform, sofern diese erforderlich ist.

8. PDF-Protokolle

PDF-Dateien werden aus den vom Nutzer eingegebenen Daten erzeugt. Der Nutzer ist für die inhaltliche Richtigkeit, die Freigabe und die sichere Weitergabe verantwortlich. Vor einer Weitergabe ist das PDF einschließlich Fotos, Bewertungen und Unterschriften zu prüfen.

9. Verfügbarkeit, Updates und Haftung

Die Anwendung wird nach bestem Wissen bereitgestellt. Eine jederzeit fehlerfreie, vollständige oder mit jedem Gerät kompatible Funktion kann nicht zugesichert werden. Updates können technische Änderungen enthalten. Eine Haftung für mittelbare Schäden, Folgeschäden, Datenverluste oder entgangene Vorteile ist ausgeschlossen, soweit gesetzlich zulässig. Die Haftung für Vorsatz, grobe Fahrlässigkeit sowie zwingende gesetzliche Ansprüche bleibt unberührt.

10. Datenschutzanfragen und Kontakt

Verantwortlicher für die Anwendung ist der Stadtverband der Gartenfreunde Halle/Saale e. V. Für Datenschutzanfragen, Berichtigungs- oder Löschbegehren ist der jeweilige einsetzende Verein oder Verband die erste Anlaufstelle, sofern er die Daten erhoben und verwendet hat.

Anschrift und E-Mail-Adresse des konkreten Anbieters sind vor einer öffentlichen oder geschäftsmäßigen Veröffentlichung in der Anbieterkennzeichnung zu ergänzen. Die Anwendung ist für die interne Nutzung vorgesehen.

11. Schlussbestimmungen

Sollten einzelne Bestimmungen unwirksam sein oder werden, bleibt die Wirksamkeit der übrigen Bestimmungen unberührt. Es gilt das Recht der Bundesrepublik Deutschland, soweit dem keine zwingenden gesetzlichen Vorschriften entgegenstehen.

Stand: 16.11.2026
''';

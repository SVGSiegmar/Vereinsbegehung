import 'dart:io';

import 'package:flutter/material.dart';

import 'app_config.dart';

/// Einheitliche „Nutzungsbedingungen und rechtliche Hinweise“ der vier Apps
/// des Stadtverbands (Quelle: Lizenztext_einheitlich_Entwurf.md, Stand
/// 26.11.2026). Der Text ist fest in die App eingebaut und wird nie aus dem
/// Datenordner gelesen, damit jede App ihn in jeder Lage anbieten kann.
///
/// Abschnitt 3 gibt es in zwei Fassungen: Apple-Geräte (iPad, Mac) ohne
/// Nennung anderer Plattformen, sonst mit Lizenzschlüssel.
class Nutzungsbedingungen {
  Nutzungsbedingungen._();

  static const String ueberschrift = 'Nutzungsbedingungen und rechtliche Hinweise';
  static String get appName => AppConfig.current.appTitle;
  static bool get _verband => AppConfig.current.verbandsAusgabe;
  static String get _nutzer => AppConfig.current.nutzer;
  static const String rechteinhaber =
      'Stadtverband der Gartenfreunde Halle/Saale e. V.';
  static const String entwicklung =
      'Andreas Klemmstein, Stephanie Schelenz und Siegmar Ebert';
  static const String standDatum = '26.11.2026';

  static String get zweck => _verband
      ? 'der Erfassung, Dokumentation und Punktebewertung von '
          'Vereinsbegehungen'
      : 'der Erfassung, Dokumentation und Auswertung von Gartenbegehungen';
  static const String zusatzAbschnitt4 =
      'Das gilt besonders für Bewertungen, Fotos, Namen, Unterschriften und '
      'Bemerkungen.';

  static bool get apple {
    try {
      return Platform.isIOS || Platform.isMacOS;
    } catch (_) {
      return false;
    }
  }

  static const String impressum =
      'Stadtverband der Gartenfreunde Halle/Saale e. V.\n'
      'Krausenstraße 22, 06112 Halle (Saale), Deutschland\n'
      'Vertreten durch den Vorsitzenden Andreas Klemmstein '
      '(alleinvertretungsberechtigt)\n'
      'Registergericht: Amtsgericht Stendal, VR 20237\n'
      'Telefon: 0345 2026929 · E-Mail: info@SV-Gartenfreunde-Halle.de\n'
      'Internet: https://sv-gartenfreunde-halle.de';

  static List<NutzungsAbschnitt> get abschnitte => [
        const NutzungsAbschnitt('1. Anbieter und Rechte', [
          NutzungsAbsatz(
            'Anbieter und Rechteinhaber ist der Stadtverband der Gartenfreunde '
            'Halle/Saale e. V. Die Anwendung sowie ihre Zusammenstellung, '
            'Gestaltung und Anpassung sind urheberrechtlich geschützt. '
            'Verbands- und Vereinslogos bleiben Eigentum ihrer jeweiligen '
            'Rechteinhaber.',
          ),
        ]),
        NutzungsAbschnitt('2. Geltungsbereich und Zweck', [
          NutzungsAbsatz(
            'Diese Bedingungen gelten für die Nutzung von „$appName“. Die '
            'Anwendung unterstützt ${_verband ? 'den Stadtverband' : 'Kleingartenvereine'} '
            'bei $zweck. Sie ist ein Arbeits- und Dokumentationswerkzeug für '
            'die interne ${_verband ? 'Verbandsarbeit' : 'Vereinsarbeit'} '
            'und ersetzt keine rechtliche, steuerliche oder fachliche Beratung '
            'und keine verbindliche Entscheidung eines Vereins, Verbandes oder '
            'Vorstands.',
          ),
        ]),
        NutzungsAbschnitt('3. Nutzungsrecht und Lizenz', [
          if (_verband)
            const NutzungsAbsatz(
              'Die Anwendung ist für die interne Arbeit des Stadtverbands '
              'bestimmt. Sie wird nur auf Geräten des Stadtverbands oder von '
              'ihm beauftragten Personen genutzt und nicht an Vereine '
              'weitergegeben.',
            )
          else if (apple)
            const NutzungsAbsatz(
              'Der berechtigte Verein erhält ein einfaches, nicht übertragbares '
              'Nutzungsrecht für die eigene Vereinsarbeit. Die Anwendung wird '
              'über den Stadtverband bereitgestellt.',
            )
          else
            const NutzungsAbsatz(
              'Der berechtigte Verein erhält ein einfaches, nicht übertragbares '
              'Nutzungsrecht für die eigene Vereinsarbeit. Die Nutzung setzt '
              'einen gültigen Lizenzschlüssel voraus, den der Stadtverband '
              'ausgibt. Lizenzschlüssel und Installationsdateien dürfen nicht '
              'an Dritte weitergegeben werden.',
            ),
          const NutzungsAbsatz(
            'Verkauf, Vermietung, Weitergabe, Veröffentlichung, '
            'Vervielfältigung oder Veränderung der Software – außer einer '
            'zulässigen Sicherungskopie – bedürfen der vorherigen schriftlichen '
            'Zustimmung des Rechteinhabers. Die Anwendung darf nicht '
            'zurückentwickelt, dekompiliert oder in Bestandteile zerlegt '
            'werden, soweit dies nicht gesetzlich zwingend erlaubt ist.',
          ),
        ]),
        NutzungsAbschnitt('4. Verantwortung für Eingaben und PDF-Dokumente', [
          NutzungsAbsatz(
            'Der $_nutzer ist für alle eingegebenen Daten verantwortlich. '
            '$zusatzAbschnitt4 PDF-Dateien und andere Ausgaben werden aus den '
            'eingegebenen Daten erzeugt; der $_nutzer ist für ihre inhaltliche '
            'Richtigkeit, die Freigabe und die sichere Weitergabe '
            'verantwortlich. Alle Angaben sind vor dem Speichern, vor dem '
            'Erstellen von PDFs und vor der Weitergabe sorgfältig zu prüfen. '
            'Die Anwendung nimmt keine eigenständige rechtliche oder '
            'fachliche Bewertung vor.',
          ),
          const NutzungsAbsatz(
            'Die in der Anwendung erfassten Unterschriften dienen der '
            'Dokumentation einer Kenntnisnahme. Sie ersetzen keine '
            'qualifizierte elektronische Signatur und keine gesetzlich oder '
            'vertraglich vorgeschriebene Schriftform, sofern diese '
            'erforderlich ist.',
            fett: 'Digitale Kenntnisnahmen und Unterschriften. ',
          ),
        ]),
        NutzungsAbschnitt('5. Datenschutz und Speicherort', [
          NutzungsAbsatz(
            'Personen- und Vereinsdaten werden auf dem Gerät oder in einem vom '
            '$_nutzer gewählten gemeinsamen Datenordner (z. B. NAS oder '
            'Cloud-Ordner) gespeichert, den die Apps des Stadtverbands '
            'gemeinsam nutzen können. Eine Weitergabe an andere erfolgt nur '
            'durch eine vom Nutzer ausgelöste Funktion, etwa beim Teilen eines '
            'Backups oder PDFs. Der $_nutzer ist für Zugriffsrechte, '
            'Einwilligungen, Information der Betroffenen, Aufbewahrung, '
            'Löschfristen und die Einhaltung des Datenschutzrechts '
            'verantwortlich. Es dürfen nur Daten erfasst werden, die für den '
            'jeweiligen Zweck erforderlich sind. Geräte, Zugänge und '
            'exportierte Dateien sind gegen unbefugten Zugriff zu schützen.',
          ),
        ]),
        const NutzungsAbschnitt('6. Datenschutzanfragen und Kontakt', [
          NutzungsAbsatz(
            'Für Auskunfts-, Berichtigungs- oder Löschbegehren ist der '
            'jeweilige Verein oder Verband die erste Anlaufstelle, der die '
            'Daten erhoben hat und verwendet. Fragen zur Anwendung selbst '
            'richten Sie an den Stadtverband (siehe Impressum).',
          ),
        ]),
        NutzungsAbschnitt('7. Datensicherung', [
          NutzungsAbsatz(
            'Der $_nutzer muss regelmäßig vollständige Sicherungen erstellen und '
            'getrennt vom Gerät aufbewahren, besonders vor Updates, '
            'Gerätewechseln und Deinstallationen; eine Sicherung sollte '
            'testweise geprüft werden. Wiederherstellungspasswörter, Backups, '
            'PDF-Ausdrucke und Belege sind sicher aufzubewahren, zum Beispiel '
            'in einem Tresor oder verschlossenen '
            '${_verband ? 'Aktenschrank' : 'Vereinsordner'}.',
          ),
        ]),
        const NutzungsAbschnitt('8. Verfügbarkeit, Updates und Haftung', [
          NutzungsAbsatz(
            'Die Anwendung wird nach bestem Wissen bereitgestellt. Eine '
            'jederzeit fehlerfreie, vollständige oder mit jedem Gerät '
            'kompatible Funktion kann nicht zugesichert werden. Updates können '
            'technische Änderungen enthalten. Eine Haftung für mittelbare '
            'Schäden, Folgeschäden, Datenverluste, Synchronisationsfehler oder '
            'entgangene Vorteile ist ausgeschlossen, soweit gesetzlich '
            'zulässig. Die Haftung für Vorsatz, grobe Fahrlässigkeit sowie '
            'zwingende gesetzliche Ansprüche bleibt unberührt.',
          ),
        ]),
        NutzungsAbschnitt('9. Fremde Dokumente und Kennzeichen', [
          NutzungsAbsatz(
            'Rechte an hochgeladenen Satzungen, Ordnungen, Formularen, Logos, '
            'Fotos und Versicherungsunterlagen verbleiben bei den jeweiligen '
            'Rechteinhabern. Der $_nutzer muss die erforderlichen Nutzungsrechte '
            'selbst sicherstellen.',
          ),
        ]),
        const NutzungsAbschnitt('10. Schlussbestimmungen', [
          NutzungsAbsatz(
            'Sollten einzelne Bestimmungen unwirksam sein oder werden, bleibt '
            'die Wirksamkeit der übrigen Bestimmungen unberührt. Es gilt das '
            'Recht der Bundesrepublik Deutschland, soweit dem keine '
            'zwingenden gesetzlichen Vorschriften entgegenstehen.',
          ),
        ]),
      ];
}

class NutzungsAbsatz {
  const NutzungsAbsatz(this.text, {this.fett});

  /// Fett gesetzter Anfang des Absatzes (optional).
  final String? fett;
  final String text;
}

class NutzungsAbschnitt {
  const NutzungsAbschnitt(this.titel, this.absaetze);

  final String titel;
  final List<NutzungsAbsatz> absaetze;
}

/// Seite „Nutzungsbedingungen“: Kopf, Abschnitte, Impressum, Stand. Mit
/// sichtbarer Bildlaufleiste; „Schließen“ steht erst am Ende.
class NutzungsbedingungenSeite extends StatefulWidget {
  const NutzungsbedingungenSeite({
    super.key,
    required this.version,
    required this.programmStand,
    required this.onSchliessen,
  });

  /// Version mit Build-Nummer, z. B. „4.3.0 (Build 48)“.
  final String version;

  /// Datum und Uhrzeit des Programmstands.
  final String programmStand;
  final VoidCallback onSchliessen;

  @override
  State<NutzungsbedingungenSeite> createState() =>
      _NutzungsbedingungenSeiteState();
}

class _NutzungsbedingungenSeiteState extends State<NutzungsbedingungenSeite> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _absatz(NutzungsAbsatz a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(
          children: [
            if (a.fett != null)
              TextSpan(
                text: a.fett,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            TextSpan(text: a.text),
          ],
        ),
        style: const TextStyle(height: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Nutzungsbedingungen.appName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Version ${widget.version} – Stand '
                            '${widget.programmStand}',
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Rechteinhaber: ${Nutzungsbedingungen.rechteinhaber}',
                          ),
                          const Text(
                            '© 2026 ${Nutzungsbedingungen.rechteinhaber} '
                            'Alle Rechte vorbehalten.',
                          ),
                          const Text(
                            'Entwicklung: ${Nutzungsbedingungen.entwicklung}',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Nutzungsbedingungen.ueberschrift,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final abschnitt in Nutzungsbedingungen.abschnitte) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Text(
                        abschnitt.titel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final a in abschnitt.absaetze) _absatz(a),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 6),
                    child: Text(
                      'Impressum',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SelectableText(
                    Nutzungsbedingungen.impressum,
                    style: TextStyle(height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Stand der Nutzungsbedingungen: '
                    '${Nutzungsbedingungen.standDatum}',
                  ),
                  const SizedBox(height: 24),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: widget.onSchliessen,
                      child: const Text('Schließen'),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

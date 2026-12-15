import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'app_config.dart';
import 'app_version.dart' as ver;
import 'modelle.dart';
import 'nutzungsbedingungen.dart';
import 'photo_support.dart';
import 'schriftgroesse.dart';

// Einzelgarten-PDF der Gartenbegehung samt gemeinsamer PDF-Bausteine
// (Zellen, Unterschriftenkästen, Textstil). Aus main.dart ausgelagert;
// der Inhalt ist unverändert, nur die Zugriffe auf den Zustand der Seite
// (Verein, Teilnehmer) werden als Parameter übergeben.

/// Textstil für PDFs: die gewählte Schriftgröße (70–140 %) gilt auch dort.
pw.TextStyle pdfStil({double fontSize = 12, pw.FontWeight? fontWeight}) {
  return pw.TextStyle(
    fontSize: fontSize * schriftFaktor.value,
    fontWeight: fontWeight,
  );
}

pw.Font? _schriftNormal;
pw.Font? _schriftFett;

/// Lädt die eingebettete Schrift (Liberation Sans, Maße wie Helvetica/Arial;
/// Lizenz: assets/fonts/LICENSE-LiberationSans.txt). Die PDF-Standardschrift
/// kennt nur westeuropäische Zeichen: „ “ – € u. a. kämen als Kästchen heraus.
/// Vor dem Bauen eines PDFs aufrufen; ohne geladene Schrift fällt das PDF auf
/// die Standardschrift zurück.
Future<void> pdfSchriftenLaden() async {
  if (_schriftNormal != null && _schriftFett != null) return;
  try {
    final normal = await rootBundle.load('assets/fonts/LiberationSans-Regular.ttf');
    final fett = await rootBundle.load('assets/fonts/LiberationSans-Bold.ttf');
    _schriftNormal = pw.Font.ttf(normal);
    _schriftFett = pw.Font.ttf(fett);
  } catch (_) {
    _schriftNormal = null;
    _schriftFett = null;
  }
}

/// Grundstil für alle PDF-Texte ohne eigene Größe.
pw.ThemeData pdfTheme() {
  final normal = _schriftNormal;
  final fett = _schriftFett;
  if (normal != null && fett != null) {
    final mitSchrift = pw.ThemeData.withFont(
      base: normal,
      bold: fett,
      italic: normal,
      boldItalic: fett,
    );
    return mitSchrift.copyWith(
      defaultTextStyle: mitSchrift.defaultTextStyle.copyWith(
        fontSize: 12 * schriftFaktor.value,
      ),
    );
  }
  return pw.ThemeData(
    defaultTextStyle: pw.TextStyle(fontSize: 12 * schriftFaktor.value),
  );
}

pw.TableRow pdfRow(String label, String value) {
  return pw.TableRow(children: [pdfHeaderCell(label), pdfCell(value)]);
}

pw.Widget pdfHeaderCell(String text) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(
      text,
      style: pdfStil(fontWeight: pw.FontWeight.bold, fontSize: 10),
    ),
  );
}

pw.Widget pdfCheckCell(bool checked) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Row(
      children: [
        pw.Container(
          width: 10,
          height: 10,
          decoration: pw.BoxDecoration(border: pw.Border.all()),
          child: checked
              ? pw.Center(
                  child: pw.Container(
                    width: 6,
                    height: 6,
                    color: PdfColors.black,
                  ),
                )
              : null,
        ),
        pw.SizedBox(width: 6),
        pw.Text(
          checked ? 'behoben' : 'offen',
          style: pdfStil(fontSize: 10),
        ),
      ],
    ),
  );
}

pw.Widget pdfCell(String text) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(text, style: pdfStil(fontSize: 10)),
  );
}

/// Kasten mit den beiden Unterschriften eines Dokuments.
pw.Widget pdfUnterschriftenBlock(String titel, Unterschriften u) {
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(border: pw.Border.all()),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(titel, style: pdfStil(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Text(
          'Mit den folgenden Unterschriften wird bestätigt, dass das Protokoll zur Kenntnis genommen wurde. Diese digitalen Unterschriften ersetzen keine qualifizierte elektronische Signatur und keine gesetzlich vorgeschriebene Schriftform.',
          style: pdfStil(fontSize: 9),
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pdfSignaturBox(
              title: 'Unterschrift Verein',
              role: 'Vertreter Verein',
              signatureBytes: u.vereinPng,
              name: u.vereinName,
              date: u.vereinZeit,
            ),
            pdfSignaturBox(
              title: 'Unterschrift Prüfer / Teilnehmer',
              role: 'Vertreter Prüfer / Teilnehmer',
              signatureBytes: u.prueferPng,
              name: u.prueferName,
              date: u.prueferZeit,
            ),
          ],
        ),
      ],
    ),
  );
}

/// Eine gespeicherte Nachkontrolle im Einzelgarten-PDF.
List<pw.Widget> pdfNachkontrolle(GardenReview review, Nachkontrolle n) {
  final nummer = review.nachkontrollen.where((x) => x.gespeichert).toList().indexOf(n) + 1;
  return [
    pw.SizedBox(height: 18),
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all()),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Nachkontrolle $nummer',
            style: pdfStil(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(5),
            },
            children: [
              pdfRow('Datum', DateFormat('dd.MM.yyyy').format(n.datum)),
              pdfRow('Prüfer', n.pruefer.isEmpty ? '-' : n.pruefer),
              pdfRow(
                'Behoben',
                n.behoben.isEmpty ? 'nichts als behoben abgehakt' : n.behoben.join(', '),
              ),
              if (n.gespeichertAm != null)
                pdfRow(
                  'Gespeichert am',
                  DateFormat('dd.MM.yyyy HH:mm').format(n.gespeichertAm!),
                ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pdfSignaturBox(
                title: 'Unterschrift Verein',
                role: 'Vertreter Verein',
                signatureBytes: n.unterschriften.vereinPng,
                name: n.unterschriften.vereinName,
                date: n.unterschriften.vereinZeit,
              ),
              pdfSignaturBox(
                title: 'Unterschrift Prüfer / Teilnehmer',
                role: 'Vertreter Prüfer / Teilnehmer',
                signatureBytes: n.unterschriften.prueferPng,
                name: n.unterschriften.prueferName,
                date: n.unterschriften.prueferZeit,
              ),
            ],
          ),
        ],
      ),
    ),
  ];
}

pw.Widget pdfSignaturBox({
  required String title,
  required String role,
  required Uint8List? signatureBytes,
  required String name,
  required DateTime? date,
}) {
  return pw.SizedBox(
    width: 245,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pdfStil(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Container(
          height: 70,
          width: double.infinity,
          alignment: pw.Alignment.bottomLeft,
          child: signatureBytes == null
              ? pw.SizedBox()
              : pw.Image(
                  pw.MemoryImage(signatureBytes),
                  fit: pw.BoxFit.contain,
                ),
        ),
        pw.Container(
          height: 1,
          color: PdfColors.black,
          width: double.infinity,
        ),
        pw.SizedBox(height: 4),
        pw.Text(role, style: pdfStil(fontSize: 9)),
        pw.SizedBox(height: 2),
        pw.Text(
          'Name: ${name.isEmpty ? '-' : name}',
          style: pdfStil(fontSize: 8),
        ),
        pw.Text(
          'Datum/Zeit: ${date == null ? '-' : DateFormat('dd.MM.yyyy HH:mm').format(date)}',
          style: pdfStil(fontSize: 8),
        ),
      ],
    ),
  );
}

pw.Document einzelgartenPdf(
  GardenReview review, {
  required pw.MemoryImage? logoImage,
  required String dateText,
  required String verein,
  required String teilnehmer,
}) {
  final pdf = pw.Document(theme: pdfTheme());
  final activeDefects = review.defects.entries
      .where((entry) => entry.value)
      .map((entry) => entry.key)
      .toList();

  final photoWidgets = review.photos
      .map(buildPdfPhotoWidget)
      .whereType<pw.Widget>()
      .toList();

  pdf.addPage(
    pw.MultiPage(
      margin: const pw.EdgeInsets.all(24),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(width: 1)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logoImage != null)
                pw.Image(logoImage, width: 56, height: 56),
              if (logoImage != null) pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      AppConfig.current.appTitle,
                      style: pdfStil(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      AppConfig.current.organizationName,
                      style: pdfStil(fontSize: 10),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Protokoll zur ${AppConfig.current.appTitle} - Einzelgarten',
                      style: pdfStil(fontSize: 12),
                    ),
                  ],
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: pw.BoxDecoration(border: pw.Border.all()),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Datum',
                      style: pdfStil(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(dateText),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(border: pw.Border.all()),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Grunddaten',
                style: pdfStil(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(5),
                },
                children: [
                  pdfRow(
                    'Kleingartenverein',
                    verein.isEmpty ? '-' : verein,
                  ),
                  pdfRow(
                    'Teilnehmer / Prüfer',
                    teilnehmer.isEmpty
                        ? '-'
                        : teilnehmer,
                  ),
                  if ((review.erfasstVon ?? '').isNotEmpty)
                    pdfRow('Erfasst von', review.erfasstVon!),
                  pdfRow('Garten', review.number),
                  pdfRow('Status', review.statusLabel),
                  if (review.gespeichertAm != null)
                    pdfRow(
                      'Gespeichert am',
                      DateFormat('dd.MM.yyyy HH:mm').format(review.gespeichertAm!),
                    ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 18),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(border: pw.Border.all()),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Garten ${review.number}',
                style: pdfStil(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Mängel',
                style: pdfStil(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              if (activeDefects.isEmpty)
                pw.Text(
                  review.checkedWithoutDefects
                      ? 'ohne Mängel geprüft'
                      : 'keine Auswahl',
                  style: pdfStil(fontSize: 10),
                )
              else
                pw.Table(
                  border: pw.TableBorder.all(),
                  columnWidths: review.recheckEnabled
                      ? {
                          0: const pw.FlexColumnWidth(6),
                          1: const pw.FlexColumnWidth(2),
                        }
                      : {0: const pw.FlexColumnWidth(1)},
                  children: [
                    if (review.recheckEnabled)
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.grey200,
                        ),
                        children: [
                          pdfHeaderCell('Mangel'),
                          pdfHeaderCell('Nachkontrolle'),
                        ],
                      ),
                    for (final defect in activeDefects)
                      pw.TableRow(
                        children: [
                          pdfCell(defect),
                          if (review.recheckEnabled)
                            pdfCheckCell(
                              review.fixedDefects.contains(defect),
                            ),
                        ],
                      ),
                  ],
                ),
              if (review.recheckEnabled && review.recheckDate != null) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  'Letzte Nachkontrolle: ${DateFormat('dd.MM.yyyy').format(review.recheckDate!)}',
                  style: pdfStil(fontSize: 9),
                ),
              ],
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(6),
                },
                children: [
                  pdfRow(
                    'Bemerkung',
                    review.remarkController.text.trim().isEmpty
                        ? '-'
                        : review.remarkController.text.trim(),
                  ),
                  pdfRow('Anzahl Fotos', '${review.photos.length}'),
                ],
              ),
              if (photoWidgets.isNotEmpty) ...[
                pw.SizedBox(height: 8),
                pw.Text(
                  'Fotos',
                  style: pdfStil(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 6),
                pw.Wrap(spacing: 8, runSpacing: 8, children: photoWidgets),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 24),
        pdfUnterschriftenBlock(
          'Digitale Kenntnisnahme',
          review.unterschriften,
        ),
        for (final n in review.nachkontrollen.where((n) => n.gespeichert))
          ...pdfNachkontrolle(review, n),
      ],
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Rechte: Stadtverband der Gartenfreunde Halle/Saale e. V.',
              style: pdfStil(fontSize: 8),
            ),
            pw.Text(
              'Entwicklung: ${Nutzungsbedingungen.entwicklung} ${ver.appVersion}',
              style: pdfStil(fontSize: 8),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Seite ${context.pageNumber} / ${context.pagesCount}',
              style: pdfStil(fontSize: 9),
            ),
          ],
        ),
      ),
    ),
  );

  return pdf;
}

/// Alles, was das Gesamtprotokoll aus dem Zustand der Seite braucht.
class GesamtprotokollDaten {
  GesamtprotokollDaten({
    required this.reviews,
    required this.dateText,
    required this.vereinText,
    required this.teilnehmerText,
    required this.logoImage,
    required this.gesamtzahl,
    required this.mitMaengeln,
    required this.ohneMaengel,
    required this.mitMaengelProzent,
    required this.ohneMaengelProzent,
    required this.maengelStatistik,
    required this.punkteAbschnitte,
    required this.punkteGesamt,
    required this.prozentDe,
    required this.datumVon,
    required this.teilnehmerVon,
    this.zusatzZeilen = const [],
  });

  /// Weitere Zeilen im Kopf nach dem Verein (Bezeichnung, Wert), z. B.
  /// Vereinsregister und Vertreter des Vereins in der Vereinsbegehung.
  final List<(String, String)> zusatzZeilen;

  /// Gärten mit Inhalt, in der Reihenfolge des Protokolls.
  final List<GardenReview> reviews;
  final String dateText;
  final String vereinText;
  final String teilnehmerText;
  final pw.MemoryImage? logoImage;
  final int gesamtzahl;
  final int mitMaengeln;
  final int ohneMaengel;
  final double mitMaengelProzent;
  final double ohneMaengelProzent;

  /// Mangel → Anzahl Gärten.
  final Map<String, int> maengelStatistik;
  final List<ProtocolSection> punkteAbschnitte;
  final int punkteGesamt;

  /// Höchstpunktzahl aus den Abschnitten (statt fest 100).
  int get punkteMaximum =>
      punkteAbschnitte.fold(0, (s, a) => s + a.maxPoints);

  /// Prozent mit einer Nachkommastelle und deutschem Komma.
  final String Function(double) prozentDe;
  final DateTime Function(GardenReview) datumVon;
  final String Function(GardenReview) teilnehmerVon;
}

PdfColor _maengelFarbe(double percent) {
  if (percent > 75) {
    return PdfColor(0.85, 0.2, 0.2);
  }
  if (percent >= 50) {
    return PdfColor(0.95, 0.45, 0.2);
  }
  if (percent >= 30) {
    return PdfColor(0.95, 0.8, 0.2);
  }
  return PdfColor(0.4, 0.73, 0.42);
}

pw.Widget _maengelDiagramm(GesamtprotokollDaten d) {
  if (d.gesamtzahl <= 0) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all()),
      child: pw.Text(
        'Kein Diagramm möglich, da keine Gesamtanzahl der Gärten eingetragen ist.',
      ),
    );
  }

  final stats = d.maengelStatistik.entries.where((e) => e.value > 0).toList();

  if (stats.isEmpty) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all()),
      child: pw.Text('Keine Mängel für ein Diagramm vorhanden.'),
    );
  }

  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(border: pw.Border.all()),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Diagramm der Mängel in Abhängigkeit der Gesamtanzahl der Gärten',
          style: pdfStil(fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Grundlage: ${d.gesamtzahl} Gärten = 100 %',
          style: pdfStil(fontSize: 9),
        ),
        pw.SizedBox(height: 10),
        ...stats.map((entry) {
          final percent = (entry.value / d.gesamtzahl) * 100;
          final barColor = _maengelFarbe(percent);

          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${entry.key}: ${entry.value} von ${d.gesamtzahl} Gärten (${d.prozentDe(percent)} %)',
                  style: pdfStil(fontSize: 9),
                ),
                pw.SizedBox(height: 3),
                pw.Container(
                  height: 14,
                  width: 400,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.5),
                  ),
                  child: pw.Row(
                    children: [
                      pw.Container(
                        width: 400.0 * percent.clamp(0, 100).toDouble() / 100,
                        height: 14,
                        color: barColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        pw.SizedBox(height: 6),
        pw.Text(
          'Farblogik: ab 30 % gelb, ab 50 % gelb/rot, über 75 % rot',
          style: pdfStil(fontSize: 8),
        ),
      ],
    ),
  );
}

/// Gesamtprotokoll der Begehung (Kopf, Grunddaten, optional Punkteprotokoll,
/// Gesamtübersicht, Mängeldiagramm und alle Gärten).
pw.Document gesamtprotokollPdf(GesamtprotokollDaten d) {
  final pdf = pw.Document(theme: pdfTheme());
  final reviews = d.reviews;
  final dateText = d.dateText;
  final logoImage = d.logoImage;

  pdf.addPage(
    pw.MultiPage(
      margin: const pw.EdgeInsets.all(24),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(width: 1)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logoImage != null)
                pw.Image(logoImage, width: 56, height: 56),
              if (logoImage != null) pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      AppConfig.current.appTitle,
                      style: pdfStil(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      AppConfig.current.organizationName,
                      style: pdfStil(fontSize: 10),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Protokoll zur ${AppConfig.current.appTitle}',
                      style: pdfStil(fontSize: 12),
                    ),
                  ],
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: pw.BoxDecoration(border: pw.Border.all()),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Datum',
                      style: pdfStil(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(dateText),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(border: pw.Border.all()),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Grunddaten',
                style: pdfStil(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(5),
                },
                children: [
                  pdfRow('Kleingartenverein', d.vereinText),
                  for (final z in d.zusatzZeilen) pdfRow(z.$1, z.$2),
                  pdfRow(
                    AppConfig.current.verbandsAusgabe
                        ? 'Teilnehmer Stadtverband'
                        : 'Teilnehmer / Prüfer',
                    d.teilnehmerText,
                  ),
                  pdfRow('Anzahl bewerteter Gärten', '${reviews.length}'),
                  pdfRow('Gesamtzahl der Gärten', '${d.gesamtzahl}'),
                  pdfRow(
                    'Gärten mit Mängeln',
                    '${d.mitMaengeln} (${d.prozentDe(d.mitMaengelProzent)} %)',
                  ),
                  pdfRow(
                    'Gärten ohne Mängel',
                    '${d.ohneMaengel} (${d.prozentDe(d.ohneMaengelProzent)} %)',
                  ),
                  if (AppConfig.current.includeClubRating)
                    pdfRow(
                      'Gesamtpunktzahl Verein',
                      '${d.punkteGesamt} / ${d.punkteMaximum}',
                    ),
                ],
              ),
            ],
          ),
        ),
        if (AppConfig.current.includeClubRating) ...[
          pw.SizedBox(height: 18),
          pw.Text(
            'Punkteprotokoll Verein',
            style: pdfStil(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          ...d.punkteAbschnitte.map((section) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 12),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(border: pw.Border.all()),
                    child: pw.Text(
                      section.title,
                      style: pdfStil(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Table(
                    border: pw.TableBorder.all(),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(6),
                      1: const pw.FlexColumnWidth(1.5),
                      2: const pw.FlexColumnWidth(1.5),
                    },
                    children: [
                      pw.TableRow(
                        children: [
                          pdfHeaderCell('Bewertungspunkt'),
                          pdfHeaderCell('Soll'),
                          pdfHeaderCell('Ist'),
                        ],
                      ),
                      ...section.items.map(
                        (item) => pw.TableRow(
                          children: [
                            pdfCell(item.label),
                            pdfCell('0-${item.maxPoints}'),
                            pdfCell('${item.currentPoints}'),
                          ],
                        ),
                      ),
                      pw.TableRow(
                        children: [
                          pdfHeaderCell('Abschnittssumme'),
                          pdfHeaderCell('0-${section.maxPoints}'),
                          pdfHeaderCell('${section.totalPoints}'),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Text(
              'Gesamtpunktzahl Verein: ${d.punkteGesamt} / ${d.punkteMaximum}',
              style: pdfStil(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
        pw.SizedBox(height: 20),
        pw.Text(
          'Gartenbegehung je Parzelle',
          style: pdfStil(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(border: pw.Border.all()),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Gesamtübersicht der Anlage',
                style: pdfStil(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                '${d.gesamtzahl} Gärten, davon ${d.mitMaengeln} mit Mängeln (${d.prozentDe(d.mitMaengelProzent)} %) und ${d.ohneMaengel} ohne Mängel (${d.prozentDe(d.ohneMaengelProzent)} %)',
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 8),
        _maengelDiagramm(d),
        pw.SizedBox(height: 8),
        ...reviews.map((review) {
          final activeDefects = review.defects.entries
              .where((entry) => entry.value)
              .map((entry) => entry.key)
              .toList();

          final photoWidgets = review.photos
              .map(buildPdfPhotoWidget)
              .whereType<pw.Widget>()
              .toList();

          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 16),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Garten ${review.number}',
                      style: pdfStil(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text('Status: ${review.statusLabel}'),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Table(
                  border: pw.TableBorder.all(),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(6),
                  },
                  children: [
                    pdfRow(
                      'Begehung am',
                      DateFormat('dd.MM.yyyy').format(d.datumVon(review)),
                    ),
                    pdfRow(
                      'Teilnehmer / Prüfer',
                      d.teilnehmerVon(review).isEmpty
                          ? '-'
                          : d.teilnehmerVon(review),
                    ),
                    if ((review.erfasstVon ?? '').isNotEmpty)
                      pdfRow('Erfasst von', review.erfasstVon!),
                    pdfRow(
                      'Mängel',
                      activeDefects.isEmpty
                          ? (review.checkedWithoutDefects
                                ? 'ohne Mängel geprüft'
                                : 'keine Auswahl')
                          : activeDefects.join(', '),
                    ),
                    pdfRow(
                      'Bemerkung',
                      review.remarkController.text.trim().isEmpty
                          ? '-'
                          : review.remarkController.text.trim(),
                    ),
                    pdfRow('Anzahl Fotos', '${review.photos.length}'),
                  ],
                ),
                if (photoWidgets.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Fotos',
                    style: pdfStil(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Wrap(spacing: 8, runSpacing: 8, children: photoWidgets),
                ],
              ],
            ),
          );
        }),
      ],
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Rechte: Stadtverband der Gartenfreunde Halle/Saale e. V.',
              style: pdfStil(fontSize: 8),
            ),
            pw.Text(
              'Entwicklung: ${Nutzungsbedingungen.entwicklung} ${ver.appVersion}',
              style: pdfStil(fontSize: 8),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Seite ${context.pageNumber} / ${context.pagesCount}',
              style: pdfStil(fontSize: 9),
            ),
          ],
        ),
      ),
    ),
  );

  return pdf;
}

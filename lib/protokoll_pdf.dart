import 'dart:typed_data';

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

/// Grundstil für alle PDF-Texte ohne eigene Größe.
pw.ThemeData pdfTheme() {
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
                      'Protokoll zur Gartenbegehung - Einzelgarten',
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

import 'dart:convert';
import 'dart:io';

import 'package:pdf/widgets.dart' as pw;

import '../lib/photo_support.dart';

Future<void> main() async {
  const pngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';
  final bytes = base64Decode(pngBase64);
  final directory = await Directory.systemTemp.createTemp('gartenbegehung');
  final photo = File('${directory.path}${Platform.pathSeparator}garten_1.png');
  await photo.writeAsBytes(bytes, flush: true);

  try {
    final widget = buildPdfPhotoWidget(photo.path);
    if (widget == null) throw StateError('Dateifoto konnte nicht geladen werden.');

    final dataImage = dataImageFromBytes(bytes, '.png');
    if (loadPhotoBytes(dataImage) == null ||
        buildPdfPhotoWidget(dataImage) == null) {
      throw StateError('Data-Image konnte nicht geladen werden.');
    }

    final pdf = pw.Document();
    pdf.addPage(pw.Page(build: (_) => pw.Center(child: widget)));
    final pdfBytes = await pdf.save();
    if (pdfBytes.length < 500 ||
        pdfBytes.sublist(0, 4).join(',') != '37,80,68,70') {
      throw StateError('PDF wurde ohne gültigen Inhalt erzeugt.');
    }

    stdout.writeln(
      'OK: Dateifoto, Data-Image und PDF geprüft (${pdfBytes.length} Bytes).',
    );
  } finally {
    await directory.delete(recursive: true);
  }
}

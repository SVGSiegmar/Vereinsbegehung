import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import '../lib/photo_support.dart';

void main() {
  const pngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

  test('übernommenes Foto wird geladen und in ein PDF eingebettet', () async {
    final directory = await Directory.systemTemp.createTemp('gartenbegehung');
    final photo = File('${directory.path}${Platform.pathSeparator}garten_1.png');
    await photo.writeAsBytes(base64Decode(pngBase64), flush: true);

    try {
      final photoWidget = buildPdfPhotoWidget(photo.path);
      expect(photoWidget, isNotNull);

      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          build: (_) => pw.Center(child: photoWidget),
        ),
      );

      final pdfBytes = await pdf.save();
      expect(pdfBytes.sublist(0, 4), equals(<int>[37, 80, 68, 70]));
      expect(pdfBytes.length, greaterThan(500));
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('übernommenes Data-Image wird ebenfalls für das PDF erkannt', () {
    final dataImage = dataImageFromBytes(base64Decode(pngBase64), '.png');

    expect(loadPhotoBytes(dataImage), isNotNull);
    expect(buildPdfPhotoWidget(dataImage), isNotNull);
  });
}

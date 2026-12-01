import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/widgets.dart' as pw;

bool isDataImage(String value) => value.startsWith('data:image/');

Uint8List? bytesFromDataImage(String value) {
  final commaIndex = value.indexOf(',');
  if (commaIndex == -1) return null;
  try {
    return base64Decode(value.substring(commaIndex + 1));
  } catch (_) {
    return null;
  }
}

String dataImageFromBytes(Uint8List bytes, String extension) {
  final mime = switch (extension.toLowerCase()) {
    '.png' => 'image/png',
    '.webp' => 'image/webp',
    _ => 'image/jpeg',
  };
  return 'data:$mime;base64,${base64Encode(bytes)}';
}

String imageExtension(String path) {
  if (path.startsWith('data:image/png')) return '.png';
  if (path.startsWith('data:image/jpeg') || path.startsWith('data:image/jpg')) {
    return '.jpg';
  }
  if (path.startsWith('data:image/webp')) return '.webp';

  final cleanPath = path.split('?').first;
  final index = cleanPath.lastIndexOf('.');
  if (index == -1) return '.jpg';

  final extension = cleanPath.substring(index).toLowerCase();
  if (extension.length > 6) return '.jpg';
  return extension;
}

Uint8List? loadPhotoBytes(String source) {
  if (isDataImage(source)) {
    return bytesFromDataImage(source);
  }

  try {
    final file = File(source);
    if (!file.existsSync()) return null;
    final klein = _pdfFotoCache['$source|${file.lengthSync()}'];
    if (klein != null) return klein;
    return file.readAsBytesSync();
  } catch (_) {
    return null;
  }
}

/// Verkleinerte Fotos für die PDFs (Quelle + Dateigröße → JPEG). In den PDFs
/// stehen die Fotos nur als kleine Vorschau; Originale mit mehreren
/// Megabyte (Panoramen, 12-Megapixel-Aufnahmen) machten die PDFs riesig.
final Map<String, Uint8List> _pdfFotoCache = {};

/// Längste Seite eines Fotos im PDF (Pixel) und Dateigröße, ab der verkleinert wird.
const int pdfFotoMaxSeite = 1200;
const int _pdfFotoAbBytes = 300 * 1024;

/// Verkleinert große Fotos vor dem Erzeugen eines PDFs (im Hintergrund, die
/// Oberfläche bleibt bedienbar). Originale bleiben unverändert; ist ein Foto
/// nicht lesbar oder wird nicht kleiner, bleibt es, wie es ist.
Future<void> pdfFotosVorbereiten(Iterable<String> quellen) async {
  for (final quelle in quellen.toSet()) {
    if (isDataImage(quelle)) continue;
    try {
      final datei = File(quelle);
      if (!await datei.exists()) continue;
      final laenge = await datei.length();
      final schluessel = '$quelle|$laenge';
      if (laenge < _pdfFotoAbBytes || _pdfFotoCache.containsKey(schluessel)) {
        continue;
      }
      final bytes = await datei.readAsBytes();
      final klein = await Isolate.run(() => _fotoVerkleinern(bytes));
      if (klein != null && klein.length < bytes.length) {
        _pdfFotoCache[schluessel] = klein;
      }
    } catch (_) {
      // Foto bleibt unverändert
    }
  }
}

Uint8List? _fotoVerkleinern(Uint8List bytes) {
  final bild = img.decodeImage(bytes);
  if (bild == null) return null;
  var b = img.bakeOrientation(bild);
  if (b.width > pdfFotoMaxSeite || b.height > pdfFotoMaxSeite) {
    b = b.width >= b.height
        ? img.copyResize(
            b,
            width: pdfFotoMaxSeite,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            b,
            height: pdfFotoMaxSeite,
            interpolation: img.Interpolation.average,
          );
  }
  return Uint8List.fromList(img.encodeJpg(b, quality: 80));
}

pw.Widget? buildPdfPhotoWidget(
  String source, {
  double width = 120,
  double height = 90,
}) {
  final bytes = loadPhotoBytes(source);
  if (bytes == null || bytes.isEmpty) return null;

  return pw.SizedBox(
    width: width,
    child: pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all()),
      child: pw.Image(
        pw.MemoryImage(bytes),
        width: width,
        height: height,
        fit: pw.BoxFit.cover,
      ),
    ),
  );
}

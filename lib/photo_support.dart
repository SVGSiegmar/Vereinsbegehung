import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
    return file.readAsBytesSync();
  } catch (_) {
    return null;
  }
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

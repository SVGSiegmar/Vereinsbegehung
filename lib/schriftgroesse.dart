import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show ValueNotifier;

/// Schriftgröße der Oberfläche (Faktor; nur auf diesem Gerät gespeichert,
/// bleibt bei „Alles zurücksetzen“ erhalten). Wie in den anderen Apps.
/// Gilt auch für die PDFs (siehe protokoll_pdf.dart).
final ValueNotifier<double> schriftFaktor = ValueNotifier<double>(
  Platform.isMacOS ? 1.1 : 1.0,
);

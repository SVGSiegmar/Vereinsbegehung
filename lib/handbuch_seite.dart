import 'package:flutter/material.dart';
import 'package:svg_oberflaeche/svg_oberflaeche.dart' show SvgHandbuchSeite;

/// Seite „Handbuch“: zeigt `assets/handbuch/handbuch.md` mit Bildern in der
/// App an (fest eingebaut, geht ohne Netz). Seit 08.12.2026 aus dem Baustein
/// svg_oberflaeche (SvgHandbuchSeite), in allen vier Apps gleich. Zeilen mit
/// `[WA] ` erscheinen nur auf Windows und Android, `[AP] ` nur auf iPad/Mac.
class HandbuchSeite extends StatelessWidget {
  const HandbuchSeite({super.key});

  static const String asset = 'assets/handbuch/handbuch.md';

  @override
  Widget build(BuildContext context) => const SvgHandbuchSeite(quelle: asset);
}

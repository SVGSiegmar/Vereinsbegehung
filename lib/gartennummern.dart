/// Schreibweise und Reihenfolge von Gartennummern („7“, „10“, „10A“, „42 b“).
/// Aus main.dart ausgelagert; reine Textfunktionen.

/// Einheitliche Schreibweise: ohne Rand-Leerzeichen, groß, mehrere
/// Leerzeichen zu einem („42  b“ → „42 B“).
String gartennummerNormalisieren(String value) {
  return value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
}

/// Vergleichsschreibweise: „42 b“ und „42B“ sind gleich (ohne Leerzeichen,
/// groß). Nur zum Vergleichen, nicht zum Anzeigen.
String gartennummerVergleich(String nummer) =>
    nummer.toUpperCase().replaceAll(RegExp(r'\s+'), '');

/// Sortierreihenfolge: zuerst die Zahl („2“ vor „10“), dann der Buchstabe
/// („10“ vor „10A“ vor „10B“), zuletzt der Text. Nummern ohne Zahl kommen
/// ans Ende.
int gartennummernVergleichen(String a, String b) {
  final pa = _zerlegen(a);
  final pb = _zerlegen(b);

  final numCompare = pa.zahl.compareTo(pb.zahl);
  if (numCompare != 0) return numCompare;

  final suffixCompare = pa.zusatz.compareTo(pb.zusatz);
  if (suffixCompare != 0) return suffixCompare;

  return a.compareTo(b);
}

class _Teile {
  _Teile({required this.zahl, required this.zusatz});

  final int zahl;
  final String zusatz;
}

_Teile _zerlegen(String input) {
  final value = gartennummerNormalisieren(input);
  final match = RegExp(r'^(\d+)\s*([A-ZÄÖÜ]*)$').firstMatch(value);

  if (match != null) {
    return _Teile(
      zahl: int.tryParse(match.group(1) ?? '') ?? 999999,
      zusatz: match.group(2) ?? '',
    );
  }

  final fallback = RegExp(r'(\d+)').firstMatch(value);
  if (fallback != null) {
    return _Teile(
      zahl: int.tryParse(fallback.group(1) ?? '') ?? 999999,
      zusatz: value.replaceAll(RegExp(r'\d'), '').trim(),
    );
  }

  return _Teile(zahl: 999999, zusatz: value);
}

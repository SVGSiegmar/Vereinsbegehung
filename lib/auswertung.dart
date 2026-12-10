import 'modelle.dart';

/// Auswertung der Begehung: Gärten mit und ohne Mängel, Prozente und
/// Mängelstatistik. Aus main.dart ausgelagert; reine Rechnung auf den Gärten
/// und der eingetragenen Gesamtzahl.
class Auswertung {
  const Auswertung._();

  /// Gärten, in denen mindestens ein Mangel angehakt ist.
  static int gaertenMitMaengeln(Iterable<GardenReview> reviews) =>
      reviews.where((r) => r.defects.values.any((v) => v)).length;

  /// Gärten, die ausdrücklich als „ohne Mängel geprüft“ gelten.
  static int gaertenOhneMaengel(Iterable<GardenReview> reviews) => reviews
      .where((r) => r.checkedWithoutDefects && !r.hasDefects)
      .length;

  /// [teil] in Prozent von [gesamt] (0, wenn die Gesamtzahl fehlt).
  static double prozent(int teil, int gesamt) =>
      gesamt == 0 ? 0 : (teil / gesamt) * 100;

  /// Prozent mit einer Nachkommastelle und deutschem Komma (06.12.2026,
  /// nach einer Tiefenprüfung).
  static double rund1(double v) => (v * 10 + 1e-7).round() / 10;

  static String prozentDe(double v) =>
      rund1(v).toStringAsFixed(1).replaceAll('.', ',');

  /// „ohne Mängel“ in Prozent für die Anzeige: ergänzt die gerundeten „mit
  /// Mängeln“ genau auf 100 %, wenn jeder Garten in einer der beiden zählt;
  /// sonst die einfache Prozentzahl.
  static double ohneMaengelAnzeige({
    required int gesamt,
    required int mit,
    required int ohne,
  }) {
    if (gesamt > 0 && mit + ohne == gesamt) {
      return 100 - rund1(prozent(mit, gesamt));
    }
    return prozent(ohne, gesamt);
  }

  /// Mangel → Anzahl der Gärten, in denen er angehakt ist (alle [labels]
  /// kommen vor, auch mit 0).
  static Map<String, int> maengelStatistik(
    Iterable<GardenReview> reviews,
    Iterable<String> labels,
  ) {
    final stats = {for (final key in labels) key: 0};
    for (final review in reviews) {
      review.defects.forEach((key, value) {
        if (value && stats.containsKey(key)) {
          stats[key] = (stats[key] ?? 0) + 1;
        }
      });
    }
    return stats;
  }
}

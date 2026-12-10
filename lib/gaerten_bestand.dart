import 'gartennummern.dart';
import 'modelle.dart';

/// Alle Gärten der laufenden Begehung (Nummer → Garten) samt den einfachen
/// Auswertungen darüber. Aus main.dart ausgelagert.
///
/// Anlegen, Umbenennen und Einlesen aus Sicherungen bleiben vorerst in
/// main.dart, weil dabei Speichern, Anzeige und Eingabefelder mitspielen.
class GaertenBestand {
  /// Die Gärten selbst. Die Map bleibt dasselbe Objekt, die Seite darf sie
  /// direkt lesen und ändern.
  final Map<String, GardenReview> reviews = {};

  /// Alle Nummern in der Reihenfolge der Gartenliste (2, 10, 10A, …).
  List<String> get nummern {
    final list = reviews.keys.toList();
    list.sort(gartennummernVergleichen);
    return list;
  }

  /// Gärten, die gespeichert (abgeschlossen) sind.
  List<GardenReview> get fertige =>
      reviews.values
          .where((review) => review.status == GardenStatus.finished)
          .toList()
        ..sort((a, b) => gartennummernVergleichen(a.number, b.number));

  int get fertigeAnzahl => reviews.values
      .where((review) => review.status == GardenStatus.finished)
      .length;

  /// Zahl aller Fotos in allen Gärten.
  int get fotoAnzahl =>
      reviews.values.fold(0, (sum, review) => sum + review.photos.length);

  /// Alle Gärten vergessen. Die Eingabefelder der Bemerkungen werden dabei
  /// freigegeben.
  void verwerfen() {
    for (final review in reviews.values) {
      review.remarkController.dispose();
    }
    reviews.clear();
  }
}

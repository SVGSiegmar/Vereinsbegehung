import 'begehungsjahr.dart';
import 'modelle.dart';

/// Rechenanteile von „Neues Begehungsjahr beginnen“. Aus main.dart
/// ausgelagert; die Dialoge, das Ablegen im Datenordner und das Leeren der
/// Gärten bleiben dort.

/// Das Jahr, das abgeschlossen wird: das jüngste Jahr unter den gespeicherten
/// (fertigen) Gärten, nach dem Datum der Begehung. Null, wenn es keinen
/// gespeicherten Garten gibt.
int? abschlussJahr(
  Iterable<GardenReview> fertige,
  DateTime Function(GardenReview) datumVon,
) {
  int? jahr;
  for (final r in fertige) {
    final y = datumVon(r).year;
    if (jahr == null || y > jahr) jahr = y;
  }
  return jahr;
}

/// Gärten mit Eintragungen, die noch nicht gespeichert sind. Sie gehen beim
/// Leeren verloren, davor wird gewarnt.
int gaertenInArbeit(Iterable<GardenReview> gaerten) =>
    gaerten.where((r) => r.hasContent && !r.gesperrt).length;

/// Die im [jahr] begangenen Gärten, als Vergleichsnummern („42 b“ = „42B“):
/// die gespeicherten Gärten dieses Geräts aus diesem Jahr, dazu die im
/// Datenordner gefundenen ([ausOrdner], darf fehlen).
Set<String> begangeneImJahr(
  Iterable<GardenReview> fertige,
  int jahr,
  DateTime Function(GardenReview) datumVon, {
  Iterable<String>? ausOrdner,
}) {
  final begangen = <String>{
    for (final r in fertige)
      if (datumVon(r).year == jahr) Begehungsjahr.vergleichsNummer(r.number),
  };
  if (ausOrdner != null) begangen.addAll(ausOrdner);
  return begangen;
}

import 'begehungsjahr.dart';
import 'gartennummern.dart';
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

/// Die Nummern der Gärten „in Arbeit“ (Eintragungen, nicht gespeichert) in der
/// Reihenfolge der Gartenliste.
List<String> gaertenInArbeitNummern(Iterable<GardenReview> gaerten) =>
    (gaerten.where((r) => r.hasContent && !r.gesperrt).map((r) => r.number)
        .toList())
      ..sort(gartennummernVergleichen);

/// Die Vorschau vor „Neues Begehungsjahr beginnen“: was abgeschlossen, was
/// abgelegt und was geleert wird, mit den Zahlen dieses Geräts.
///
/// [imJahrBegangen]: im [jahr] begangene Gärten (dieses Gerät und, wenn
/// gelesen, der Datenordner); [ordnerGelesen] false, wenn der Datenordner
/// verbunden, aber nicht lesbar war. [gesamtGaerten] 0 = unbekannt.
String jahresabschlussVorschau({
  required int jahr,
  required int gespeichert,
  required int imJahrBegangen,
  required List<String> inArbeit,
  required int gesamtGaerten,
  required bool datenordner,
  required bool ordnerGelesen,
  required int nochNichtImOrdner,
  required String ablageWort,
  required String geraetWort,
}) {
  String garten(int n) => n == 1 ? '1 Garten' : '$n Gärten';
  final zeilen = <String>[
    'Das Begehungsjahr $jahr wird abgeschlossen.',
    gespeichert == 1
        ? '1 gespeicherter Garten, davon im Jahr $jahr begangen: $imJahrBegangen.'
        : '$gespeichert gespeicherte Gärten, davon im Jahr $jahr begangen: $imJahrBegangen.',
  ];
  if (datenordner && !ordnerGelesen) {
    zeilen.add(
      'Der Datenordner war gerade nicht lesbar; gezählt sind nur die Gärten '
      'dieses Geräts.',
    );
  }
  if (gesamtGaerten > 0) {
    final nicht = gesamtGaerten > imJahrBegangen
        ? gesamtGaerten - imJahrBegangen
        : 0;
    zeilen.add(
      'Von $gesamtGaerten Gärten des Vereins wurden voraussichtlich '
      '${nicht == 1 ? '1 Garten' : '$nicht Gärten'} nicht begangen; '
      '${nicht == 1 ? 'er wird' : 'sie werden'} im neuen Jahr gekennzeichnet.',
    );
  } else {
    zeilen.add(
      'Gärten, die $jahr nicht begangen wurden, werden im neuen Jahr '
      'gekennzeichnet.',
    );
  }
  if (datenordner) {
    zeilen.add(
      nochNichtImOrdner > 0
          ? (nochNichtImOrdner == 1
                ? '1 Begehung liegt noch nicht $ablageWort und wird vorher abgelegt.'
                : '$nochNichtImOrdner Begehungen liegen noch nicht $ablageWort und werden vorher abgelegt.')
          : 'Alle Begehungen liegen schon $ablageWort.',
    );
  } else {
    zeilen.add(
      'Es ist kein Datenordner verbunden. Bitte vorher eine Sicherung '
      'erstellen.',
    );
  }
  if (inArbeit.isNotEmpty) {
    const zeigen = 12;
    final nummern = inArbeit.take(zeigen).join(', ');
    final rest = inArbeit.length > zeigen
        ? ' … und ${inArbeit.length - zeigen} weitere'
        : '';
    zeilen.add(
      'Noch in Bearbeitung (nicht gespeichert) und beim Leeren verloren: '
      '${garten(inArbeit.length)} ($nummern$rest).',
    );
  }
  zeilen.add(
    'Danach sind alle Gärten auf diesem $geraetWort leer. Verein, Gesamtzahl '
    'der Gärten, Standardfelder, Logo und Einstellungen bleiben.',
  );
  if (datenordner) {
    zeilen.add(
      'Im Datenordner wird nichts gelöscht; die Protokolle bleiben dort '
      'aufrufbar.',
    );
  }
  zeilen.add(
    'Das neue Begehungsjahr lässt sich danach nicht zurücknehmen.',
  );
  return zeilen.join('\n\n');
}

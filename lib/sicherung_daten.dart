import 'gartennummern.dart';
import 'kopf_unterschriften.dart';
import 'modelle.dart';
import 'punkte_eingabe.dart';

/// Format der Sicherung der App-Daten (die Datei `backup.json` in der
/// Sicherung und der Stand auf dem Gerät). Aus main.dart ausgelagert: nur
/// Umwandlung von und nach Json, ohne Speichern und ohne Bildschirm.
///
/// Die Schlüssel und ihre Bedeutung dürfen sich nicht ändern, sonst lesen
/// alte Sicherungen nicht mehr (und neue nicht auf alten App-Ständen).

/// Baut die Sicherungsdaten. Mit [fotoNamen] (Gartennummer → Dateinamen)
/// stehen statt der vollen Foto-Pfade nur die Namen darin (für die ZIP-
/// Sicherung); ein Garten ohne Eintrag bekommt eine leere Fotoliste.
Map<String, dynamic> sicherungDatenBauen({
  required String app,
  required DateTime datum,
  required String verein,
  required String teilnehmer,
  required int gesamtGaerten,
  required Iterable<CustomField> zusatzfelder,
  required String ausgewaehlterGarten,
  required String kopfTag,
  required KopfUnterschriften kopfUnterschriften,
  required Iterable<ProtocolSection> protokoll,
  required Iterable<GardenReview> gaerten,
  Map<String, List<String>>? fotoNamen,
}) {
  return {
    'app': app,
    'datum': datum.toIso8601String(),
    'verein': verein,
    'teilnehmer': teilnehmer,
    'gesamtGaerten': gesamtGaerten,
    'customFields': zusatzfelder.map((f) => f.toJson()).toList(),
    'selectedGarden': ausgewaehlterGarten,
    'kopfTag': kopfTag,
    ...kopfUnterschriften.zuSicherung(),
    'protocolSections': protokoll
        .map(
          (section) => {
            'title': section.title,
            'maxPoints': section.maxPoints,
            'items': section.items
                .map(
                  (item) => {
                    'label': item.label,
                    'maxPoints': item.maxPoints,
                    'currentPoints': item.currentPoints,
                  },
                )
                .toList(),
          },
        )
        .toList(),
    'reviews': gaerten.map((review) {
      final json = review.toJson();
      if (fotoNamen != null) {
        json['photos'] = fotoNamen[review.number] ?? <String>[];
      }
      return json;
    }).toList(),
  };
}

/// Die einfachen Angaben aus den Sicherungsdaten (Kopf der Begehung).
class SicherungKopfdaten {
  SicherungKopfdaten({
    required this.verein,
    required this.teilnehmer,
    required this.gesamtGaerten,
    required this.datum,
    required this.kopfTag,
    required this.ausgewaehlterGarten,
  });

  final String verein;
  final String teilnehmer;

  /// Zahl aller Gärten des Vereins, 0 bis 700 (fehlend oder unlesbar: 0).
  final int gesamtGaerten;

  /// Datum der Begehung; null, wenn keins oder ein unlesbares drinsteht.
  final DateTime? datum;
  final String kopfTag;

  /// Zuletzt gewählter Garten in der einheitlichen Schreibweise ('' = keiner).
  final String ausgewaehlterGarten;

  static SicherungKopfdaten lesen(Map<String, dynamic> data) {
    final gesamtRoh = data['gesamtGaerten'];
    final datumRoh = data['datum'] as String?;
    final gewaehlt = data['selectedGarden'];
    return SicherungKopfdaten(
      verein: (data['verein'] as String?) ?? '',
      teilnehmer: (data['teilnehmer'] as String?) ?? '',
      gesamtGaerten: (int.tryParse(gesamtRoh?.toString() ?? '') ?? 0).clamp(
        0,
        700,
      ),
      datum: datumRoh == null || datumRoh.isEmpty
          ? null
          : DateTime.tryParse(datumRoh),
      kopfTag: (data['kopfTag'] as String?) ?? '',
      ausgewaehlterGarten: gartennummerEinheitlich(
        gewaehlt == null ? '' : gewaehlt.toString(),
      ),
    );
  }
}

/// Trägt die Punkte aus den Sicherungsdaten in das Punkteprotokoll ein. Die
/// Zuordnung geht nach Stelle (Abschnitt, Punkt), nicht nach Name; fehlende
/// Stellen bleiben unverändert, fehlende Punktzahlen werden 0; zu große oder negative
/// Werte werden auf 0 bis zur Höchstzahl des Punkts begrenzt.
void protokollPunkteLesen(
  Map<String, dynamic> data,
  List<ProtocolSection> protokoll,
) {
  final protocolData = (data['protocolSections'] as List<dynamic>?) ?? [];
  for (var s = 0; s < protokoll.length; s++) {
    if (s >= protocolData.length) break;
    final sectionMap = protocolData[s] as Map<String, dynamic>;
    final itemData = (sectionMap['items'] as List<dynamic>?) ?? [];
    for (var i = 0; i < protokoll[s].items.length; i++) {
      if (i >= itemData.length) break;
      final itemMap = itemData[i] as Map<String, dynamic>;
      protokoll[s].items[i].currentPoints = punkteBegrenzen(
        (itemMap['currentPoints'] as num?)?.toInt() ?? 0,
        protokoll[s].items[i].maxPoints,
      );
    }
  }
}

/// Die Gärten aus den Sicherungsdaten (neue Objekte, noch ohne Beobachter
/// auf dem Bemerkungsfeld).
List<GardenReview> gaertenAusSicherung(Map<String, dynamic> data) {
  final reviewsData = (data['reviews'] as List<dynamic>?) ?? [];
  return [
    for (final entry in reviewsData)
      GardenReview.fromJson(entry as Map<String, dynamic>),
  ];
}

// Entscheidungen und Texte beim Abgleich der Begehungen mit dem Datenordner.
// Aus main.dart ausgelagert; das Lesen und Schreiben im Ordner bleibt dort.

import 'modelle.dart';

/// Wie oft die Datei dieses Geräts im Datenordner (Zahl der Begehungen,
/// Zeitpunkt) erneuert wird, wenn sich sonst nichts geändert hat.
const Duration geraetAbgleichIntervall = Duration(minutes: 10);

/// Ist die Gerätedatei im Datenordner zu erneuern? Ja beim ersten Mal und
/// danach, wenn der letzte Abgleich länger als [geraetAbgleichIntervall]
/// zurückliegt.
bool geraetAbgleichFaellig(DateTime? zuletzt, DateTime jetzt) =>
    zuletzt == null || jetzt.difference(zuletzt) > geraetAbgleichIntervall;

/// Merker „Speicherort | Gerätename“: unter welchem Namen dieses Gerät zuletzt
/// in diesen Speicherort geschrieben hat.
String geraeteMerke(String ortKennung, String geraeteName) =>
    '$ortKennung|$geraeteName';

/// Der Name, unter dem das Gerät früher im selben Speicherort stand und dessen
/// Gerätedatei nach einer Umbenennung gelöscht wird. Null, wenn nichts zu
/// löschen ist: kein Merker, anderer Speicherort oder derselbe Name.
String? alteGeraeteDatei(String alterMerker, String ortKennung, String merke) {
  final vorsatz = '$ortKennung|';
  if (alterMerker.startsWith(vorsatz) && alterMerker != merke) {
    return alterMerker.substring(vorsatz.length);
  }
  return null;
}

/// Die jüngste von mehreren Fassungen einer Begehung (Dokumente aus dem
/// Datenordner, jedes mit `abgelegtAm` als Zeitangabe). Bei gleicher Zeit
/// gilt die erste; ohne Fassung null.
Map<String, dynamic>? neuesteFassung(Iterable<Map<String, dynamic>> fassungen) {
  Map<String, dynamic>? beste;
  var besteZeit = '';
  for (final m in fassungen) {
    final zeit = (m['abgelegtAm'] ?? '').toString();
    if (beste == null || zeit.compareTo(besteZeit) > 0) {
      beste = m;
      besteZeit = zeit;
    }
  }
  return beste;
}

/// Meldung nach „Begehungen aus dem Datenordner holen“.
String uebernahmeText({
  required int neu,
  required int schonDa,
  required int belegt,
  required int fehlerhaft,
  required int fruehere,
}) =>
    '${[
      neu == 1 ? '1 Begehung übernommen' : '$neu Begehungen übernommen',
      if (schonDa > 0) '$schonDa schon vorhanden',
      if (belegt > 0) '$belegt übersprungen (Garten hier schon erfasst)',
      if (fehlerhaft > 0) '$fehlerhaft nicht lesbar',
      if (fruehere > 0) '$fruehere aus früheren Jahren nicht übernommen',
    ].join(', ')}.';

/// Hinweis vor „Gesamtsicherung zurückspielen“: Die Begehungen auf dem Gerät
/// gehören nicht zum Stand der Sicherung. Leer, wenn das Gerät keine hat.
String zurueckspielenGeraetHinweis({
  required int begehungen,
  required String geraetWort,
  required String ablageWort,
}) {
  if (begehungen <= 0) return '';
  final einzahl = begehungen == 1;
  return [
    einzahl
        ? 'Auf diesem $geraetWort liegt 1 Begehung. Sie gehört nicht zur '
              'Gesamtsicherung: Sie bleibt beim Zurückspielen unverändert und '
              'wird danach wieder $ablageWort abgelegt.'
        : 'Auf diesem $geraetWort liegen $begehungen Begehungen. Sie gehören '
              'nicht zur Gesamtsicherung: Sie bleiben beim Zurückspielen '
              'unverändert und werden danach wieder $ablageWort abgelegt.',
    'Auch die Einstellungen dieses $geraetWort (zum Beispiel der Beginn des '
        'Begehungsjahres) werden nicht zurückgespielt.',
    'Soll auch das $geraetWort den Stand der Sicherung bekommen, danach unter '
        'Einstellungen › Sicherungen „Gerät leeren …“ ausführen (die App wird '
        'dabei auf „wie neu installiert“ gesetzt, vorher wird automatisch eine '
        'Sicherung angelegt) und die Begehungen aus dem Datenordner holen.',
  ].join(' ');
}

/// Darf beim Zusammenführen einer Sicherung der vorhandene Garten [lokal]
/// durch den Garten [neu] aus der Sicherung ersetzt werden? Ein noch nicht
/// abgeschlossener Garten ja (die Entscheidung „überschreiben“ gilt). Ein
/// abgeschlossener Garten ist unveränderbar und wird nur ersetzt, wenn [neu]
/// dieselbe Begehung (gleiche Kennung) ist und mehr abgeschlossene
/// Nachkontrollen hat, also die Fortsetzung. Eine Kopie, eine ältere Fassung
/// oder eine andere Begehung desselben Gartens ersetzt ihn nie.
bool gartenErsetzbar(GardenReview lokal, GardenReview neu) {
  if (!lokal.gesperrt) return true;
  if (!neu.gesperrt) return false;
  if (lokal.id.isEmpty || lokal.id != neu.id) return false;
  int fertige(GardenReview r) =>
      r.nachkontrollen.where((n) => n.gespeichert).length;
  return fertige(neu) > fertige(lokal);
}

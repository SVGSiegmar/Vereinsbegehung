import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/begehung_ablage.dart';
import 'package:gartenbegehung_app/modelle.dart';

GardenReview _garten({String id = 'geraet1-20261210101500-abc'}) {
  final g = GardenReview(number: '42 B')..id = id;
  g.defects['Garten verwildert'] = true;
  g.remarkController.text = 'Bauschutt';
  return g;
}

void main() {
  test('Prüfsumme bleibt über Versionen hinweg gleich', () {
    // Fester Wert: ändert sich er, würden alle Begehungen neu abgelegt.
    expect(pruefsummeVon('abc'), '1a47e90b0c09c5a93');
    expect(pruefsummeVon('abc'), pruefsummeVon('abc'));
    expect(pruefsummeVon('abd'), isNot(pruefsummeVon('abc')));
  });

  test('Dokument enthält Kennung, Gerät und Fotos nur als Dateinamen', () {
    final g = _garten();
    g.photos.add('/Users/x/Documents/fotos/IMG_1.jpg');
    g.photos.add(r'C:\Fotos\IMG_2.jpg');
    g.photos.add('data:image/png;base64,AAEC');

    final dok = begehungDokument(g, 'anderes-geraet');
    final begehung = dok['begehung'] as Map<String, dynamic>;

    expect(dok['schema'], BegehungAblage.schema);
    expect(dok['id'], g.id);
    expect(dok['geraetId'], 'geraet1');
    expect(begehung['photos'], [
      'IMG_1.jpg',
      'IMG_2.jpg',
      'data:image/png;base64,AAEC',
    ]);
    g.remarkController.dispose();
  });

  test('Ohne Bindestrich in der Kennung gilt die Geräte-Kennung dieses Geräts', () {
    final g = _garten(id: 'altekennung');

    expect(begehungDokument(g, 'dieses-geraet')['geraetId'], 'dieses-geraet');
    g.remarkController.dispose();
  });

  test('Fingerabdruck ändert sich nur, wenn sich die Begehung ändert', () {
    final g = _garten();
    g.photos.add('/Users/x/Documents/fotos/IMG_1.jpg');
    final vorher = begehungFingerabdruck(g, 'geraet1');

    // Anderer Speicherort desselben Fotos ändert nichts.
    g.photos[0] = '/private/var/neu/IMG_1.jpg';
    expect(begehungFingerabdruck(g, 'geraet1'), vorher);

    g.defects['Beete fehlen'] = true;
    expect(begehungFingerabdruck(g, 'geraet1'), isNot(vorher));
    g.remarkController.dispose();
  });

  test('Protokoll-Fingerabdruck folgt Datum, Verein und Teilnehmern', () {
    final g = _garten();
    String fp({
      DateTime? datum,
      String verein = 'Am Stadtpark',
      String teilnehmer = 'Erika Muster',
    }) => protokollFingerabdruck(
      g,
      datum: datum ?? DateTime(2026, 12, 10),
      verein: verein,
      teilnehmer: teilnehmer,
    );

    final basis = fp();
    expect(fp(), basis);
    expect(fp(datum: DateTime(2026, 12, 11)), isNot(basis));
    expect(fp(verein: 'Am Teich'), isNot(basis));
    expect(fp(teilnehmer: 'Max Mustermann'), isNot(basis));
    // Uhrzeit ändert nichts, nur der Tag zählt.
    expect(fp(datum: DateTime(2026, 12, 10, 18, 30)), basis);
    g.remarkController.dispose();
  });
}

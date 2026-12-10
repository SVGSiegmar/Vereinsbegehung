import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/gaerten_bestand.dart';
import 'package:gartenbegehung_app/modelle.dart';

void main() {
  GardenReview garten(
    String nr, {
    GardenStatus status = GardenStatus.open,
    int fotos = 0,
  }) {
    final g = GardenReview(number: nr)..status = status;
    for (var i = 0; i < fotos; i++) {
      g.photos.add('foto_$i.jpg');
    }
    return g;
  }

  GaertenBestand bestand(List<GardenReview> liste) {
    final b = GaertenBestand();
    for (final g in liste) {
      b.reviews[g.number] = g;
    }
    return b;
  }

  test('Leerer Bestand', () {
    final b = GaertenBestand();

    expect(b.nummern, isEmpty);
    expect(b.fertige, isEmpty);
    expect(b.fertigeAnzahl, 0);
    expect(b.fotoAnzahl, 0);
  });

  test('Nummern stehen in der Reihenfolge der Gartenliste', () {
    final b = bestand([garten('10B'), garten('2'), garten('10'), garten('10A')]);

    expect(b.nummern, ['2', '10', '10A', '10B']);
    b.verwerfen();
  });

  test('Fertige Gärten: gezählt und sortiert', () {
    final b = bestand([
      garten('12', status: GardenStatus.finished),
      garten('3', status: GardenStatus.inProgress),
      garten('4', status: GardenStatus.finished),
      garten('9'),
    ]);

    expect(b.fertigeAnzahl, 2);
    expect(b.fertige.map((g) => g.number), ['4', '12']);
    b.verwerfen();
  });

  test('Fotos aller Gärten werden zusammengezählt', () {
    final b = bestand([garten('1', fotos: 2), garten('2'), garten('3', fotos: 3)]);

    expect(b.fotoAnzahl, 5);
    b.verwerfen();
  });

  test('Verwerfen leert den Bestand und gibt die Eingabefelder frei', () {
    final g = garten('1');
    final b = bestand([g]);

    b.verwerfen();

    expect(b.reviews, isEmpty);
    // Ein freigegebenes Eingabefeld darf nicht mehr benutzt werden.
    expect(() => g.remarkController.addListener(() {}), throwsFlutterError);
  });
}

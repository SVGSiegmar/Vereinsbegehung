import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/verbindungs_lage.dart';

VerbindungsLage _lage({
  bool aktiv = true,
  bool istCloud = false,
  bool verbindet = false,
  String fehler = '',
  String problem = '',
  bool nichtErreichbar = false,
  bool cloudOffline = false,
}) => verbindungsLage(
  aktiv: aktiv,
  istCloud: istCloud,
  verbindet: verbindet,
  fehler: fehler,
  problem: problem,
  ordnerNichtErreichbar: nichtErreichbar,
  cloudOffline: cloudOffline,
);

void main() {
  test('Ohne Speicherort: nur auf dem Gerät, egal was sonst gesetzt ist', () {
    expect(_lage(aktiv: false), VerbindungsLage.geraet);
    expect(
      _lage(aktiv: false, verbindet: true, fehler: 'x', nichtErreichbar: true),
      VerbindungsLage.geraet,
    );
  });

  test('Alles in Ordnung', () {
    expect(_lage(), VerbindungsLage.verbunden);
    expect(_lage(istCloud: true), VerbindungsLage.verbunden);
  });

  test('Während der Suche wird nichts anderes gemeldet', () {
    expect(
      _lage(verbindet: true, fehler: 'x', problem: 'y', nichtErreichbar: true),
      VerbindungsLage.verbindet,
    );
  });

  test('Fehlermeldung geht vor Problem und vor „nicht erreichbar“', () {
    expect(
      _lage(fehler: 'Zugriff verweigert', problem: 'Anderer Verein', nichtErreichbar: true),
      VerbindungsLage.fehlerMeldung,
    );
  });

  test('Problem mit dem Speicherort geht vor „nicht erreichbar“', () {
    expect(
      _lage(problem: 'Anderer Verein', nichtErreichbar: true),
      VerbindungsLage.speicherortProblem,
    );
  });

  test('Ordner nicht erreichbar ist grau und kein Fehler', () {
    expect(_lage(nichtErreichbar: true), VerbindungsLage.nichtErreichbar);
    expect(
      _lage(istCloud: true, nichtErreichbar: true),
      VerbindungsLage.nichtErreichbar,
    );
  });

  test('SVGCloud offline zählt nur bei der Cloud', () {
    expect(
      _lage(istCloud: true, cloudOffline: true),
      VerbindungsLage.cloudOffline,
    );
    expect(_lage(cloudOffline: true), VerbindungsLage.verbunden);
  });
}

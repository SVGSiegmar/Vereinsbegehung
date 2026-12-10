/// In welcher Lage ist die Anbindung an den Speicherort? Eine Entscheidung
/// für Marke, Band und Statuszeile, damit alle dasselbe anzeigen.
/// Aus main.dart ausgelagert; reine Entscheidung ohne Zustand.
enum VerbindungsLage {
  /// Kein gemeinsamer Speicherort: die Daten liegen nur auf dem Gerät.
  geraet,

  /// Die Suche nach dem Ordner bzw. der SVGCloud läuft noch.
  verbindet,

  /// Fehlermeldung der Anbindung (rot).
  fehlerMeldung,

  /// Echtes Problem mit dem Speicherort, z. B. „Anderer Verein“ (rot).
  speicherortProblem,

  /// Gemeinsamer Ordner gerade nicht erreichbar (grau, kein Fehler).
  nichtErreichbar,

  /// SVGCloud nicht erreichbar, die App arbeitet mit dem letzten Stand weiter
  /// (grau, kein Fehler).
  cloudOffline,

  /// Alles in Ordnung.
  verbunden,
}

/// Die Reihenfolge der Prüfung ist festgelegt: Fehler gehen vor „nicht
/// erreichbar“, und solange die Suche läuft, wird nichts anderes gemeldet.
VerbindungsLage verbindungsLage({
  required bool aktiv,
  required bool istCloud,
  required bool verbindet,
  required String fehler,
  required String problem,
  required bool ordnerNichtErreichbar,
  required bool cloudOffline,
}) {
  if (!aktiv) return VerbindungsLage.geraet;
  if (verbindet) return VerbindungsLage.verbindet;
  if (fehler.isNotEmpty) return VerbindungsLage.fehlerMeldung;
  if (problem.isNotEmpty) return VerbindungsLage.speicherortProblem;
  if (ordnerNichtErreichbar) return VerbindungsLage.nichtErreichbar;
  if (istCloud && cloudOffline) return VerbindungsLage.cloudOffline;
  return VerbindungsLage.verbunden;
}

// Vereinsbegehung (13.12.2026): Gartenübersicht als Kacheln.
//
// Der Verband kennt je Verein nur die Zahl der Parzellen, nicht die
// Gartennummern. Deshalb gibt es je Parzelle eine Kachel mit laufender Nummer
// (lfd. Nr.); bei der Begehung wird ihr die Gartennummer vor Ort zugeordnet
// (auch über der Parzellenzahl, z. B. „62“ oder „58A“). Jede Kachel kann einem
// der Tabletts (1 bis 4) zugeteilt werden; aufgeteilt wird nach den örtlichen
// Gegebenheiten. Ohne Oberfläche, damit testbar.
//
// Vorbereitet für einen späteren Lageplan: Eine Kachel kann eine Position auf
// dem Plan tragen (x/y zwischen 0 und 1), bisher ungenutzt.

import 'gartennummern.dart';

class Kachel {
  Kachel(this.lfd, {this.garten = '', this.tablet = 0, this.x, this.y});

  /// Laufende Nummer, ab 1.
  final int lfd;

  /// Zugeordnete Gartennummer (einheitliche Schreibweise), leer = noch offen.
  String garten;

  /// Tablet 1 bis 4, 0 = nicht zugeteilt.
  int tablet;

  /// Position auf einem späteren Lageplan (0 bis 1), noch ungenutzt.
  double? x;
  double? y;

  Map<String, dynamic> toJson() => {
        'lfd': lfd,
        if (garten.isNotEmpty) 'garten': garten,
        if (tablet != 0) 'tablet': tablet,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
      };

  static Kachel? fromJson(dynamic j) {
    if (j is! Map) return null;
    final lfd = j['lfd'] is int ? j['lfd'] as int : int.tryParse('${j['lfd']}');
    if (lfd == null || lfd < 1) return null;
    final t = j['tablet'] is int ? j['tablet'] as int : int.tryParse('${j['tablet']}') ?? 0;
    double? zahl(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
    return Kachel(
      lfd,
      garten: gartennummerEinheitlich((j['garten'] ?? '').toString()),
      tablet: t.clamp(0, 4),
      x: j['x'] == null ? null : zahl(j['x']),
      y: j['y'] == null ? null : zahl(j['y']),
    );
  }
}

class Kachelplan {
  List<Kachel> kacheln = [];

  static Kachelplan ausJson(dynamic liste) {
    final p = Kachelplan();
    if (liste is List) {
      final gesehen = <int>{};
      for (final e in liste) {
        final k = Kachel.fromJson(e);
        if (k != null && gesehen.add(k.lfd)) p.kacheln.add(k);
      }
      p.kacheln.sort((a, b) => a.lfd.compareTo(b.lfd));
    }
    return p;
  }

  List<Map<String, dynamic>> toJson() => [for (final k in kacheln) k.toJson()];

  int get anzahl => kacheln.length;
  int get naechsteLfd =>
      kacheln.isEmpty ? 1 : kacheln.map((k) => k.lfd).reduce((a, b) => a > b ? a : b) + 1;

  /// Ergänzt Kacheln bis zur Zahl [n] (z. B. Parzellenzahl). Vorhandene
  /// Kacheln werden nie entfernt. Gibt true zurück, wenn sich etwas änderte.
  bool anzahlSicherstellen(int n) {
    var geaendert = false;
    while (kacheln.length < n) {
      kacheln.add(Kachel(naechsteLfd));
      geaendert = true;
    }
    return geaendert;
  }

  /// Hängt eine Kachel an (z. B. geteilte Parzelle) und gibt sie zurück.
  Kachel hinzufuegen() {
    final k = Kachel(naechsteLfd);
    kacheln.add(k);
    return k;
  }

  Kachel? zuLfd(int lfd) {
    for (final k in kacheln) {
      if (k.lfd == lfd) return k;
    }
    return null;
  }

  /// Kachel, der die Gartennummer zugeordnet ist („42 b“ = „42B“).
  Kachel? zuGarten(String nummer) {
    final v = gartennummerVergleich(nummer);
    if (v.isEmpty) return null;
    for (final k in kacheln) {
      if (k.garten.isNotEmpty && gartennummerVergleich(k.garten) == v) return k;
    }
    return null;
  }

  /// Gärten, die (z. B. aus älteren Daten) noch keiner Kachel zugeordnet
  /// sind, bekommen die erste freie Kachel oder eine neue.
  bool fehlendeZuordnen(Iterable<String> nummern) {
    var geaendert = false;
    for (final n in nummern) {
      if (n.trim().isEmpty || zuGarten(n) != null) continue;
      Kachel? frei;
      for (final k in kacheln) {
        if (k.garten.isEmpty) {
          frei = k;
          break;
        }
      }
      (frei ?? hinzufuegen()).garten = gartennummerEinheitlich(n);
      geaendert = true;
    }
    return geaendert;
  }

  /// Sortiert nach lfd. Nummer oder nach Gartennummer (Kacheln ohne
  /// Gartennummer danach, nach lfd. Nummer).
  List<Kachel> sortiert({required bool nachGarten}) {
    final l = List.of(kacheln);
    if (!nachGarten) {
      l.sort((a, b) => a.lfd.compareTo(b.lfd));
      return l;
    }
    l.sort((a, b) {
      if (a.garten.isEmpty && b.garten.isEmpty) return a.lfd.compareTo(b.lfd);
      if (a.garten.isEmpty) return 1;
      if (b.garten.isEmpty) return -1;
      final c = gartennummernVergleichen(a.garten, b.garten);
      return c != 0 ? c : a.lfd.compareTo(b.lfd);
    });
    return l;
  }

  /// Zahl der Kacheln je Tablet (0 = nicht zugeteilt).
  Map<int, int> verteilung() {
    final m = <int, int>{0: 0, 1: 0, 2: 0, 3: 0, 4: 0};
    for (final k in kacheln) {
      m[k.tablet] = (m[k.tablet] ?? 0) + 1;
    }
    return m;
  }

  /// Übernimmt die Aufteilung aus einer Vorlage: Tablet-Zuteilung immer,
  /// Gartennummern nur für eigene, noch offene Kacheln und nur, wenn die
  /// Nummer hier noch nicht vergeben ist.
  void vorlageUebernehmen(Kachelplan vorlage) {
    for (final v in vorlage.kacheln) {
      var k = zuLfd(v.lfd);
      if (k == null) {
        k = Kachel(v.lfd);
        kacheln.add(k);
      }
      k.tablet = v.tablet;
      k.x ??= v.x;
      k.y ??= v.y;
      if (k.garten.isEmpty && v.garten.isNotEmpty && zuGarten(v.garten) == null) {
        k.garten = v.garten;
      }
    }
    kacheln.sort((a, b) => a.lfd.compareTo(b.lfd));
  }
}

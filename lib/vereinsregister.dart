// Vereinsbegehung (13.12.2026): Vereinsregister des Verbands und
// Personenkreis des Stadtverbands. Ohne Oberfläche, damit testbar.
//
// Das Register kommt aus einer Excel-Tabelle (.xlsx) oder CSV-Datei mit den
// Spalten Vereinsname, Vereinsname-Registergericht, SV-Nummer, VR-Nummer,
// Gruendungsjahr, Parzellenanzahl (Reihenfolge egal, Überschrift in Zeile 1).
// Beides liegt getrennt vom Begehungsdatensatz in den Einstellungen und
// übersteht deshalb „Alles zurücksetzen“.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RegisterVerein {
  const RegisterVerein({
    required this.kurzname,
    this.registername = '',
    this.svNummer = '',
    this.vrNummer = '',
    this.gruendungsjahr = '',
    this.parzellen = 0,
  });

  /// Kurzname für die Auswahl in der App.
  final String kurzname;

  /// Name wie beim Registergericht eingetragen; steht im Protokoll.
  final String registername;
  final String svNummer;
  final String vrNummer;
  final String gruendungsjahr;
  final int parzellen;

  /// Name für Protokoll und PDF: der Registername, sonst der Kurzname.
  String get protokollName =>
      registername.trim().isNotEmpty ? registername.trim() : kurzname.trim();

  /// Zeile für den PDF-Kopf, z. B. „SV-Nr. 1 · VR 20078 · gegründet 1947“.
  String get kennzahlen => [
        if (svNummer.isNotEmpty) 'SV-Nr. $svNummer',
        if (vrNummer.isNotEmpty) 'VR $vrNummer',
        if (gruendungsjahr.isNotEmpty) 'gegründet $gruendungsjahr',
      ].join(' · ');

  Map<String, dynamic> toJson() => {
        'kurzname': kurzname,
        'registername': registername,
        'sv': svNummer,
        'vr': vrNummer,
        'gruendung': gruendungsjahr,
        'parzellen': parzellen,
      };

  factory RegisterVerein.fromJson(Map<String, dynamic> j) => RegisterVerein(
        kurzname: (j['kurzname'] ?? '').toString(),
        registername: (j['registername'] ?? '').toString(),
        svNummer: (j['sv'] ?? '').toString(),
        vrNummer: (j['vr'] ?? '').toString(),
        gruendungsjahr: (j['gruendung'] ?? '').toString(),
        parzellen: j['parzellen'] is int
            ? j['parzellen'] as int
            : int.tryParse('${j['parzellen']}') ?? 0,
      );
}

class Vereinsregister {
  Vereinsregister(this.schluessel);

  /// Schlüssel in SharedPreferences, z. B. `vereinsbegehung_data_vereinsregister`.
  final String schluessel;
  List<RegisterVerein> vereine = [];

  Future<void> laden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final roh = prefs.getString(schluessel);
      if (roh == null || roh.isEmpty) return;
      vereine = [
        for (final e in jsonDecode(roh) as List)
          RegisterVerein.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      vereine = [];
    }
  }

  Future<void> speichern() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      schluessel,
      jsonEncode([for (final v in vereine) v.toJson()]),
    );
  }

  /// Verein, dessen Protokoll- oder Kurzname genau [name] ist (für den
  /// PDF-Kopf), sonst null.
  RegisterVerein? zuName(String name) {
    final n = name.trim();
    if (n.isEmpty) return null;
    for (final v in vereine) {
      if (v.protokollName == n || v.kurzname.trim() == n) return v;
    }
    return null;
  }

  /// Suche für die Auswahl: Kurzname, Registername oder SV-Nummer.
  List<RegisterVerein> suchen(String text) {
    final t = text.trim().toLowerCase();
    if (t.isEmpty) return List.of(vereine);
    return vereine
        .where((v) =>
            v.kurzname.toLowerCase().contains(t) ||
            v.registername.toLowerCase().contains(t) ||
            v.svNummer == t)
        .toList();
  }

  /// Liest eine .xlsx- oder CSV-Datei. Wirft [FormatException], wenn keine
  /// Spalte für den Vereinsnamen gefunden wird.
  static List<RegisterVerein> ausDatei(List<int> bytes, String dateiname) {
    final zeilen = dateiname.toLowerCase().endsWith('.csv')
        ? csvZeilen(_text(bytes))
        : xlsxZeilen(bytes);
    return ausZeilen(zeilen);
  }

  /// Wandelt Tabellenzeilen (erste Zeile = Überschriften) in Vereine um.
  static List<RegisterVerein> ausZeilen(List<List<String>> zeilen) {
    if (zeilen.isEmpty) throw const FormatException('Die Datei ist leer.');
    final kopf = [for (final k in zeilen.first) _norm(k)];
    int spalte(List<String> namen) {
      for (final n in namen) {
        final i = kopf.indexOf(n);
        if (i >= 0) return i;
      }
      return -1;
    }

    final iKurz = spalte(['vereinsname', 'name', 'verein', 'kurzname']);
    final iReg = spalte([
      'vereinsnameregistergericht',
      'registername',
      'nameregistergericht',
    ]);
    final iSv = spalte(['svnummer', 'svnr', 'sv']);
    final iVr = spalte(['vrnummer', 'vrnr', 'vr']);
    final iGr = spalte(['gruendungsjahr', 'gründungsjahr', 'gruendung']);
    final iPz = spalte([
      'parzellenanzahl',
      'parzellen',
      'anzahlparzellen',
      'gaerten',
      'gärten',
    ]);
    if (iKurz < 0 && iReg < 0) {
      throw const FormatException(
        'Keine Spalte „Vereinsname“ gefunden. Die erste Zeile muss die '
        'Überschriften enthalten.',
      );
    }
    String feld(List<String> z, int i) =>
        i >= 0 && i < z.length ? z[i].trim() : '';

    final ergebnis = <RegisterVerein>[];
    for (final z in zeilen.skip(1)) {
      final kurz = feld(z, iKurz);
      final reg = feld(z, iReg);
      if (kurz.isEmpty && reg.isEmpty) continue;
      ergebnis.add(RegisterVerein(
        kurzname: kurz.isNotEmpty ? kurz : reg,
        registername: reg,
        svNummer: _ganzzahlText(feld(z, iSv)),
        vrNummer: _ganzzahlText(feld(z, iVr)),
        gruendungsjahr: _ganzzahlText(feld(z, iGr)),
        parzellen: int.tryParse(_ganzzahlText(feld(z, iPz))) ?? 0,
      ));
    }
    ergebnis.sort((a, b) {
      final x = int.tryParse(a.svNummer), y = int.tryParse(b.svNummer);
      if (x != null && y != null) return x.compareTo(y);
      return a.kurzname.toLowerCase().compareTo(b.kurzname.toLowerCase());
    });
    return ergebnis;
  }

  /// „20078.0“ aus Excel wird „20078“.
  static String _ganzzahlText(String s) {
    final t = s.trim();
    final m = RegExp(r'^(\d+)\.0+$').firstMatch(t);
    return m != null ? m.group(1)! : t;
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  static String _text(List<int> bytes) {
    try {
      var t = utf8.decode(bytes);
      if (t.startsWith('﻿')) t = t.substring(1);
      return t;
    } catch (_) {
      return latin1.decode(bytes);
    }
  }

  /// CSV mit Semikolon, Komma oder Tab; Felder in Anführungszeichen erlaubt.
  static List<List<String>> csvZeilen(String text) {
    final ersteZeile = text.split('\n').first;
    final trenner = [';', '\t', ',']
        .reduce((a, b) => a.allMatches(ersteZeile).length >=
                b.allMatches(ersteZeile).length
            ? a
            : b);
    final zeilen = <List<String>>[];
    var feld = StringBuffer();
    var zeile = <String>[];
    var inQuote = false;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (inQuote) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            feld.write('"');
            i++;
          } else {
            inQuote = false;
          }
        } else {
          feld.write(c);
        }
      } else if (c == '"' && feld.isEmpty) {
        inQuote = true;
      } else if (c == trenner) {
        zeile.add(feld.toString());
        feld = StringBuffer();
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        zeile.add(feld.toString());
        feld = StringBuffer();
        if (zeile.any((f) => f.trim().isNotEmpty)) zeilen.add(zeile);
        zeile = <String>[];
      } else {
        feld.write(c);
      }
    }
    zeile.add(feld.toString());
    if (zeile.any((f) => f.trim().isNotEmpty)) zeilen.add(zeile);
    return zeilen;
  }

  /// Liest das erste Tabellenblatt einer .xlsx-Datei (ohne Zusatzpaket:
  /// eine .xlsx ist ein ZIP mit XML-Dateien).
  static List<List<String>> xlsxZeilen(List<int> bytes) {
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException(
        'Die Datei ist keine Excel-Datei (.xlsx). Bitte als .xlsx oder .csv speichern.',
      );
    }
    String? lies(String name) {
      for (final f in zip) {
        if (f.isFile && f.name == name) {
          return utf8.decode(f.content as List<int>, allowMalformed: true);
        }
      }
      return null;
    }

    final geteilt = <String>[];
    final ss = lies('xl/sharedStrings.xml');
    if (ss != null) {
      for (final si in RegExp(r'<si\b[^>]*>(.*?)</si>', dotAll: true)
          .allMatches(ss)) {
        final teile = RegExp(r'<t\b[^>]*>(.*?)</t>', dotAll: true)
            .allMatches(si.group(1)!)
            .map((m) => m.group(1)!)
            .join();
        geteilt.add(_xmlText(teile));
      }
    }

    final blaetter = [
      for (final f in zip)
        if (f.isFile &&
            RegExp(r'^xl/worksheets/sheet\d+\.xml$').hasMatch(f.name))
          f.name,
    ]..sort((a, b) {
        int n(String s) =>
            int.parse(RegExp(r'sheet(\d+)').firstMatch(s)!.group(1)!);
        return n(a).compareTo(n(b));
      });
    if (blaetter.isEmpty) {
      throw const FormatException('Die Excel-Datei enthält kein Tabellenblatt.');
    }
    final blatt = lies(blaetter.first)!;

    final zeilen = <List<String>>[];
    for (final row in RegExp(r'<row\b[^>]*>(.*?)</row>', dotAll: true)
        .allMatches(blatt)) {
      final zeile = <String>[];
      for (final c in RegExp(
        r'<c\b([^>]*?)(?:/>|>(.*?)</c>)',
        dotAll: true,
      ).allMatches(row.group(1)!)) {
        final attr = c.group(1) ?? '';
        final inhalt = c.group(2) ?? '';
        final ref = RegExp(r'\br="([A-Z]+)\d+"').firstMatch(attr)?.group(1);
        final typ = RegExp(r'\bt="(\w+)"').firstMatch(attr)?.group(1) ?? '';
        String wert;
        if (typ == 's') {
          final v = RegExp(r'<v>(.*?)</v>').firstMatch(inhalt)?.group(1);
          final i = int.tryParse(v ?? '');
          wert = i != null && i < geteilt.length ? geteilt[i] : '';
        } else if (typ == 'inlineStr') {
          wert = _xmlText(RegExp(r'<t\b[^>]*>(.*?)</t>', dotAll: true)
              .allMatches(inhalt)
              .map((m) => m.group(1)!)
              .join());
        } else {
          wert = _xmlText(
              RegExp(r'<v>(.*?)</v>').firstMatch(inhalt)?.group(1) ?? '');
        }
        final spalte = ref == null ? zeile.length : _spaltenIndex(ref);
        while (zeile.length < spalte) {
          zeile.add('');
        }
        if (zeile.length == spalte) {
          zeile.add(wert);
        } else {
          zeile[spalte] = wert;
        }
      }
      if (zeile.any((f) => f.trim().isNotEmpty)) zeilen.add(zeile);
    }
    return zeilen;
  }

  static int _spaltenIndex(String buchstaben) {
    var n = 0;
    for (final c in buchstaben.codeUnits) {
      n = n * 26 + (c - 64);
    }
    return n - 1;
  }

  static String _xmlText(String s) => s
      .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)))
      .replaceAllMapped(RegExp(r'&#(\d+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!)))
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}

/// Person aus dem Personenkreis des Stadtverbands.
class Person {
  const Person(this.name, [this.funktion = '']);
  final String name;
  final String funktion;

  /// „Name (Funktion)“ bzw. nur der Name.
  String get anzeige =>
      funktion.trim().isEmpty ? name.trim() : '${name.trim()} (${funktion.trim()})';

  Map<String, dynamic> toJson() => {'name': name, 'funktion': funktion};
  factory Person.fromJson(Map<String, dynamic> j) =>
      Person((j['name'] ?? '').toString(), (j['funktion'] ?? '').toString());
}

/// Personenkreis des Stadtverbands (beliebig viele Personen). Bei der
/// Begehung wird angekreuzt, wer dabei ist.
class Personenkreis {
  Personenkreis(this.schluessel);
  final String schluessel;
  List<Person> personen = [];

  Future<void> laden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final roh = prefs.getString(schluessel);
      if (roh == null || roh.isEmpty) return;
      personen = [
        for (final e in jsonDecode(roh) as List)
          Person.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      personen = [];
    }
  }

  Future<void> speichern() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      schluessel,
      jsonEncode([for (final p in personen) p.toJson()]),
    );
  }

  /// Text für das Feld „Teilnehmer“: die gewählten Personen, getrennt durch
  /// Komma, in der Reihenfolge des Personenkreises.
  String teilnehmerText(Set<String> gewaehlteNamen) => [
        for (final p in personen)
          if (gewaehlteNamen.contains(p.name.trim())) p.anzeige,
      ].join(', ');

  /// Welche Personen im Teilnehmer-Text schon vorkommen (für die
  /// Vorauswahl im Dialog).
  Set<String> imText(String text) => {
        for (final p in personen)
          if (p.name.trim().isNotEmpty && text.contains(p.name.trim()))
            p.name.trim(),
      };
}

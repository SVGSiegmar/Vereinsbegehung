import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:svg_datenordner/svg_datenordner.dart';

/// Gerätezugang der SVGCloud (Verbindungsadresse, Benutzername, Passwort,
/// gewählter Ordner als JSON) im sicheren Speicher des Systems:
/// Schlüsselbund (iPad, iPhone, Mac), Keystore (Android), Anmeldeinformationen
/// (Windows). Das Passwort steht nie in den Einstellungen oder Vereinsdaten.
class SicherheitsTokenSpeicher implements SvgCloudTokenSpeicher {
  SicherheitsTokenSpeicher({FlutterSecureStorage? speicher})
      : _speicher =
            speicher ??
            // macOS: klassischer Schlüsselbund wie in Kassenbuch und
            // Kleingartenverwaltung. Er braucht kein keychain-access-groups-
            // Entitlement (sonst Fehler -34018 in Testbuilds); Android und iOS
            // bleiben unverändert. Parametername ab flutter_secure_storage 11:
            // usesDataProtectionKeychain (in Version 9: ...KeyChain).
            const FlutterSecureStorage(
              mOptions: MacOsOptions(usesDataProtectionKeychain: false),
            );

  static const String _schluessel = 'svgcloud_geraetezugang_gartenbegehung';
  final FlutterSecureStorage _speicher;

  @override
  Future<String?> lesen() async {
    try {
      return await _speicher.read(key: _schluessel);
    } catch (e) {
      throw SvgCloudFehler(
        'Der sichere Speicher dieses Geräts ist nicht erreichbar ($e).',
      );
    }
  }

  @override
  Future<void> speichern(String token) async {
    try {
      await _speicher.write(key: _schluessel, value: token);
    } catch (e) {
      throw SvgCloudFehler(
        'Der Zugang konnte nicht im sicheren Speicher dieses Geräts '
        'abgelegt werden ($e).',
      );
    }
  }

  @override
  Future<void> loeschen() async {
    try {
      await _speicher.delete(key: _schluessel);
    } catch (_) {}
  }
}

/// Verständlicher Text für einen Fehler der SVGCloud oder des Speichers.
String cloudFehlerText(Object e) {
  if (e is SvgCloudFehler) return e.meldung;
  if (e is DatenWurdenGeaendert) {
    return 'Die Daten wurden inzwischen auf einem anderen Gerät geändert.';
  }
  return e.toString().replaceFirst('Bad state: ', '');
}

/// Die SVGCloud als Speicherort der Gartenbegehung (svg_datenordner 0.10.4):
/// das WebDAV-Laufwerk des Vereins mit einem Gerätezugang (svgcloud.de ›
/// Cloud-Zugänge); ein Unterordner des Laufwerks dient als Datenordner.
///
/// Dateien und Pfade sind dieselben wie im gemeinsamen Datenordner:
/// `daten/app_daten.json` und `daten/verein.json` (nur lesen bzw. einmal
/// anlegen), `dokumente/Begehung/Parzelle <Nr>/…` und
/// `backups/gartenbegehung/…` (eigener Bereich dieser App).
class SvgCloudAnbindung {
  SvgCloudAnbindung({required this.app, SvgCloudTokenSpeicher? tokenSpeicher})
      : verbindung = SvgWebDavVerbindung(
          zugangSpeicher: tokenSpeicher ?? SicherheitsTokenSpeicher(),
        );

  final String app;
  final SvgWebDavVerbindung verbindung;

  /// Standard-Verbindungsadresse im Dialog „Gerätezugang“.
  static const String adressVorgabe = 'https://svgcloud.de/webdav/club-';

  /// Name des gewählten Datenordners im Vereinslaufwerk (leer = noch keiner).
  /// Wird von [gekoppelt], [anmelden] und [ordnerWaehlen] nachgeführt.
  String ordnerName = '';

  static const String datenPfad = 'daten/app_daten.json';
  static const String vereinPfad = 'daten/verein.json';
  static const String kategorie = 'Begehung';
  static const String sicherungsPfad = 'backups/gartenbegehung';

  /// Gemeinsame Dateien, für die [nachholen] ausstehende Änderungen prüft.
  static const List<String> gemeinsamePfade = [datenPfad, vereinPfad];

  /// true, wenn der letzte Lesezugriff ohne Netz aus dem Zwischenspeicher kam.
  bool offline = false;

  /// Zeitpunkt des Standes, der gerade angezeigt wird.
  DateTime? stand;

  /// true, wenn ein Gerätezugang gespeichert und ein Datenordner gewählt ist.
  Future<bool> gekoppelt() async {
    final z = await verbindung.zugang();
    ordnerName = z?.ordner ?? '';
    return z != null && z.ordner.isNotEmpty;
  }

  /// Lokaler Zwischenspeicher nur für diese App:
  /// `<App-Datenbereich>/svgcloud/<Laufwerk>_<Ordner>`. Jeder Datenordner hat
  /// seinen eigenen, damit nach einem Ordnerwechsel kein fremder Stand erscheint.
  Future<Directory> zwischenspeicher() async {
    final docs = await getApplicationDocumentsDirectory();
    final z = await verbindung.zugang();
    final kennung = z == null
        ? 'ohne'
        : Datenordner.dateinameSicher(
            '${z.adresse.pathSegments.where((s) => s.isNotEmpty).join('_')}_${z.ordner}',
          );
    return Directory(
      '${docs.path}${Platform.pathSeparator}svgcloud${Platform.pathSeparator}$kennung',
    );
  }

  Future<CloudGemeinsameDaten> daten(String pfad) async => CloudGemeinsameDaten(
        verbindung,
        pfad: pfad,
        zwischenspeicher: await zwischenspeicher(),
      );

  // ------------------------------------------------------- Verbindung

  /// Meldet das Gerät mit dem Gerätezugang an (prüft ihn am Server und
  /// speichert ihn bei Erfolg im sicheren Speicher). Falsche Angaben →
  /// [SvgCloudFehler] mit verständlichem Satz; dann bleibt nichts gespeichert.
  Future<void> anmelden({
    required String adresse,
    required String benutzer,
    required String passwort,
  }) async {
    final text = adresse.trim();
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw SvgCloudFehler('Bitte die Verbindungsadresse vollständig eingeben, '
          'z. B. ${adressVorgabe}38/.');
    }
    await verbindung.anmelden(
      SvgWebDavZugang(adresse: uri, benutzer: benutzer, passwort: passwort),
    );
    ordnerName = '';
  }

  /// Unterordner des Vereinslaufwerks zur Auswahl des Datenordners.
  Future<List<WebDavOrdner>> ordnerListe() => verbindung.ordnerListe();

  /// Legt einen neuen Datenordner im Vereinslaufwerk an.
  Future<void> ordnerAnlegen(String name) => verbindung.ordnerAnlegen(name);

  /// Wählt den Datenordner (merkt ihn im sicheren Speicher).
  Future<void> ordnerWaehlen(String name) async {
    await verbindung.ordnerWaehlen(name);
    ordnerName = name.trim();
  }

  /// Meldet dieses Gerät ab: löscht den Zugang und den lokalen
  /// Zwischenspeicher. In der SVGCloud wird nichts gelöscht.
  Future<void> entkoppeln() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final z = Directory('${docs.path}${Platform.pathSeparator}svgcloud');
      if (await z.exists()) await z.delete(recursive: true);
    } catch (_) {}
    await verbindung.abmelden();
    ordnerName = '';
    offline = false;
    stand = null;
  }

  /// Inhalt einer Datei im Datenordner (z. B. ein abgelegtes Protokoll).
  Future<List<int>> dateiBytes(String pfad) async {
    final d = await verbindung.datei(pfad);
    if (d == null) {
      throw SvgCloudFehler('„$pfad“ gibt es in der SVGCloud/WebDAV nicht mehr.');
    }
    return verbindung.herunterladen(d);
  }

  // ------------------------------------------------------- Daten lesen

  Future<DateTime?> _standZeit(String pfad) async {
    try {
      final z = await zwischenspeicher();
      final f = File('${z.path}${Platform.pathSeparator}'
          '${SvgCloudVerbindung.pfadNormal(pfad).replaceAll('/', '__')}.stand.json');
      if (await f.exists()) return await f.lastModified();
    } catch (_) {}
    return null;
  }

  /// Liest `daten/app_daten.json`. null = die Verwaltung hat noch nichts
  /// abgelegt. Ohne Netz kommt der zuletzt geladene Stand ([offline] = true).
  Future<KgvDaten?> kgvLesen() async {
    final d = await daten(datenPfad);
    DatenStand? s;
    try {
      s = await d.lesen();
    } on SvgCloudOffline {
      offline = true;
      stand = await _standZeit(datenPfad);
      rethrow;
    }
    offline = d.offline;
    stand = offline ? await _standZeit(datenPfad) : DateTime.now();
    return s == null ? null : KgvDaten(s.daten);
  }

  // ------------------------------------------------- Vereinsprüfung

  /// `daten/verein.json` (ohne Netz: zuletzt geladener Stand). null, wenn es
  /// sie noch nicht gibt oder sie unlesbar ist.
  Future<Vereinskennung?> vereinLesen() async {
    try {
      final s = await (await daten(vereinPfad)).lesen();
      return s == null ? null : Vereinskennung.fromJson(s.daten);
    } on FormatException {
      return null;
    }
  }

  Future<bool> _hatDaten() async {
    final liste = (await verbindung.dateiliste()).map((d) => d.pfad).toSet();
    return liste.contains(datenPfad) ||
        liste.contains('daten/kassenbuch.json') ||
        liste.contains('daten/gartenvergabe.json');
  }

  Future<String> _nameAusVerwaltung() async {
    try {
      final k = await kgvLesen();
      return k?.vereinsname.trim() ?? '';
    } on SvgCloudOffline {
      rethrow;
    } catch (_) {
      return '';
    }
  }

  /// Wie `VereinsPruefung.pruefen`, nur für die SVGCloud.
  Future<VereinsErgebnis> vereinPruefen({
    required String eigenerVereinsname,
    String eigeneKennung = '',
  }) async {
    final kennung = await vereinLesen();
    if (kennung != null) {
      final gleich = eigeneKennung.trim().isNotEmpty
          ? eigeneKennung.trim() == kennung.kennung
          : VereinsPruefung.gleicherName(eigenerVereinsname, kennung.name);
      return VereinsErgebnis(
        gleich ? VereinsStatus.gleicherVerein : VereinsStatus.andererVerein,
        imOrdner: kennung,
        nameImOrdner: kennung.name,
      );
    }
    if (!await _hatDaten()) return VereinsErgebnis(VereinsStatus.ordnerLeer);
    final name = await _nameAusVerwaltung();
    if (name.isEmpty || eigenerVereinsname.trim().isEmpty) {
      return VereinsErgebnis(VereinsStatus.unklar, nameImOrdner: name);
    }
    return VereinsErgebnis(
      VereinsPruefung.gleicherName(eigenerVereinsname, name)
          ? VereinsStatus.gleicherVerein
          : VereinsStatus.andererVerein,
      nameImOrdner: name,
    );
  }

  /// Legt `daten/verein.json` an, falls sie fehlt. Eine vorhandene Kennung
  /// wird nie überschrieben, sondern zurückgegeben.
  Future<Vereinskennung> vereinAnlegen({
    required String vereinsname,
  }) async {
    final vorhanden = await vereinLesen();
    if (vorhanden != null) return vorhanden;
    final neu = Vereinskennung(
      name: vereinsname.trim(),
      kennung: Vereinskennung.neueKennung(),
      angelegtAm: DateTime.now(),
      angelegtVon: app,
    );
    try {
      await verbindung.speichern(
        vereinPfad,
        utf8.encode(const JsonEncoder.withIndent('  ').convert(neu.toJson())),
        erwarteteFassung: '',
      );
    } on SvgCloudVersionKonflikt {
      // ein anderes Gerät war schneller: dessen Kennung gilt
      return (await vereinLesen()) ?? neu;
    }
    return neu;
  }

  // ------------------------------------------------- ausstehende Änderungen

  /// Zahl der Dateien, die der letzte Aufruf von [nachholen] übertragen hat.
  int zuletztUebertragen = 0;

  /// Zahl der Dateien mit Änderungen, die ohne Netz gespeichert wurden und
  /// noch hochgeladen werden müssen.
  Future<int> ausstehendeAnzahl() async {
    var n = 0;
    for (final p in gemeinsamePfade) {
      if (await (await daten(p)).hatAusstehendes()) n++;
    }
    return n;
  }

  /// Gibt es Änderungen, die ohne Netz gespeichert wurden und noch
  /// hochgeladen werden müssen?
  Future<bool> hatAusstehendes() async {
    for (final p in gemeinsamePfade) {
      if (await (await daten(p)).hatAusstehendes()) return true;
    }
    return false;
  }

  /// Lädt ohne Netz gemerkte Änderungen hoch. Liefert die Pfade, bei denen
  /// inzwischen ein anderes Gerät gespeichert hat (Rückfrage nötig).
  /// Ohne Netz oder ohne Kopplung passiert nichts.
  Future<List<String>> nachholen() async {
    final konflikte = <String>[];
    zuletztUebertragen = 0;
    for (final p in gemeinsamePfade) {
      final d = await daten(p);
      if (!await d.hatAusstehendes()) continue;
      try {
        await d.nachholen();
        zuletztUebertragen++;
      } on DatenWurdenGeaendert {
        konflikte.add(p);
      }
    }
    return konflikte;
  }

  /// Die ausstehende Fassung eines Konflikts (für „Meine Fassung“).
  Future<Map<String, dynamic>?> ausstehendeFassung(String pfad) async =>
      (await daten(pfad)).ausstehendeFassung();

  /// „Neu laden“: die ausstehende Fassung verwerfen, der Stand der Cloud gilt.
  Future<void> ausstehendVerwerfen(String pfad) async =>
      (await daten(pfad)).ausstehendVerwerfen();

  /// „Meine Fassung“: die ausstehende Fassung über den neuen Stand der Cloud
  /// schreiben.
  Future<void> meineFassungSpeichern(String pfad) async {
    final d = await daten(pfad);
    final meine = await d.ausstehendeFassung();
    if (meine == null) return;
    await d.aendern((neu) {
      neu
        ..clear()
        ..addAll(meine);
    });
    await d.ausstehendVerwerfen();
  }

  // ----------------------------------------------------- Dokumente

  /// Pfad wie im Datenordner: `dokumente/<Kategorie>/Parzelle <Nr>/<Name>`.
  static String dokumentPfad(String kategorie, String parzelle, String name) {
    final roh = parzelle.trim();
    final klein = roh.toLowerCase();
    final ordner = roh.isEmpty
        ? 'Ohne Parzelle'
        : (klein.startsWith('mitglied ') || klein.startsWith('ohne parzelle'))
            ? Datenordner.dateinameSicher(roh)
            : 'Parzelle ${Datenordner.dateinameSicher(roh)}';
    return 'dokumente/${Datenordner.dateinameSicher(kategorie)}/$ordner/'
        '${Datenordner.dateinameSicher(name)}';
  }

  /// Legt ein Dokument ab, ohne etwas zu überschreiben (gleicher Name →
  /// „(2)“, „(3)“ …). Wirft [SvgCloudFehler], wenn die SVGCloud es ablehnt.
  Future<CloudDatei> dokumentAblegen(
    String kategorie,
    String parzelle,
    String name,
    List<int> bytes,
  ) =>
      cloudDokumentAblegen(
        verbindung,
        dokumentPfad(kategorie, parzelle, name),
        bytes,
      );

  /// Alle Protokolle unter `dokumente/Begehung/`, neueste zuerst.
  Future<List<CloudDatei>> protokolle() async {
    final liste = (await verbindung.dateiliste()).where((d) {
      final p = d.pfad.toLowerCase();
      return p.startsWith('dokumente/${kategorie.toLowerCase()}/') &&
          p.endsWith('.pdf');
    }).toList();
    liste.sort((a, b) =>
        (b.geaendert ?? DateTime(2000)).compareTo(a.geaendert ?? DateTime(2000)));
    return liste;
  }

  /// Alle Sicherungen unter `backups/gartenbegehung/`, neueste zuerst (für
  /// „Aus dem Datenordner wählen“).
  Future<List<CloudDatei>> sicherungen() async {
    final liste = (await verbindung.dateiliste())
        .where((d) => d.pfad.toLowerCase().startsWith('$sicherungsPfad/'))
        .toList();
    liste.sort((a, b) =>
        (b.geaendert ?? DateTime(2000)).compareTo(a.geaendert ?? DateTime(2000)));
    return liste;
  }

  /// Inhalt einer Datei aus dem Datenordner.
  Future<Uint8List> dateiLaden(CloudDatei datei) async =>
      Uint8List.fromList(await verbindung.herunterladen(datei));

  /// Sicherung als Kopie unter `backups/gartenbegehung/` mit dem Namen der
  /// Sicherung, Endung unverändert (`.svgsicherung`, verschlüsselt mit dem
  /// Passwort der Sicherung; seit 1.12.2026 nimmt die SVGCloud sie bis 100 MB
  /// an). Alte Kopien „….svgsicherung.zip“ bleiben einspielbar.
  Future<CloudDatei> sicherungAblegen(List<int> bytes, String name) =>
      cloudDokumentAblegen(
        verbindung,
        '$sicherungsPfad/${Datenordner.dateinameSicher(name)}',
        bytes,
      );

  // ----------------------------------------------------------- Logo

  /// Bild aus `logos/` (bevorzugt „vereinslogo.*“). Ohne Netz: das zuletzt
  /// geladene Logo aus dem Zwischenspeicher.
  Future<Uint8List?> logoLaden() async {
    final z = await zwischenspeicher();
    final gemerkt = File('${z.path}${Platform.pathSeparator}logo.bin');
    try {
      final bilder = (await verbindung.dateiliste()).where((d) {
        final p = d.pfad.toLowerCase();
        return p.startsWith('logos/') &&
            (p.endsWith('.png') || p.endsWith('.jpg') || p.endsWith('.jpeg'));
      }).toList();
      if (bilder.isEmpty) {
        if (await gemerkt.exists()) await gemerkt.delete();
        return null;
      }
      bilder.sort((a, b) {
        int rang(CloudDatei d) =>
            d.pfad.split('/').last.toLowerCase().startsWith('vereinslogo') ? 0 : 1;
        final r = rang(a).compareTo(rang(b));
        return r != 0 ? r : a.pfad.compareTo(b.pfad);
      });
      final bytes = Uint8List.fromList(await verbindung.herunterladen(bilder.first));
      await z.create(recursive: true);
      await gemerkt.writeAsBytes(bytes, flush: true);
      return bytes;
    } on SvgCloudOffline {
      if (await gemerkt.exists()) return gemerkt.readAsBytes();
      return null;
    }
  }

  // ------------------------------------------- Umzug Ordner → SVGCloud

  /// Überträgt den eigenen Bereich dieser App aus einem bisherigen
  /// Datenordner: `dokumente/Begehung/**` und `backups/gartenbegehung/**`.
  /// Nichts wird überschrieben: Gibt es eine Datei in der Cloud schon, wird
  /// sie gemeldet und bleibt unverändert. Der Ordner bleibt unverändert.
  Future<CloudUmzugErgebnis> ordnerUebertragen(
    Datenordner alt, {
    void Function(int erledigt, int gesamt)? fortschritt,
  }) async {
    final ergebnis = CloudUmzugErgebnis();
    final quellen = <(Directory, String)>[
      (Directory(alt.pfad(['dokumente', kategorie])), 'dokumente/$kategorie'),
      (Directory(alt.pfad(['backups', 'gartenbegehung'])), sicherungsPfad),
    ];
    final dateien = <(File, String)>[];
    for (final (ordner, ziel) in quellen) {
      if (!await ordner.exists()) continue;
      await for (final e in ordner.list(recursive: true, followLinks: false)) {
        if (e is! File) continue;
        var rel = e.path.substring(ordner.path.length).replaceAll('\\', '/');
        rel = SvgCloudVerbindung.pfadNormal(rel);
        if (rel.isEmpty || rel.split('/').last.startsWith('.')) continue;
        var pfad = '$ziel/$rel';
        if (pfad.toLowerCase().endsWith('.svgsicherung')) pfad = '$pfad.zip';
        dateien.add((e, pfad));
      }
    }
    final vorhanden =
        (await verbindung.dateiliste()).map((d) => d.pfad).toSet();
    var erledigt = 0;
    for (final (datei, pfad) in dateien) {
      fortschritt?.call(erledigt, dateien.length);
      erledigt++;
      if (vorhanden.contains(pfad)) {
        ergebnis.schonVorhanden.add(pfad);
        continue;
      }
      final endung = pfad.contains('.') ? pfad.split('.').last.toLowerCase() : '';
      if (!SvgCloudVerbindung.erlaubteEndungen.contains(endung)) {
        ergebnis.nichtErlaubt.add(pfad);
        continue;
      }
      final groesse = await datei.length();
      if (groesse > SvgCloudVerbindung.hoechstGroesseFuer(pfad)) {
        ergebnis.zuGross.add(pfad);
        continue;
      }
      try {
        await verbindung.speichern(pfad, await datei.readAsBytes(),
            erwarteteFassung: '');
        ergebnis.hochgeladen.add(pfad);
      } on SvgCloudVersionKonflikt {
        ergebnis.schonVorhanden.add(pfad);
      } on SvgCloudKeinSchreibrecht catch (e) {
        ergebnis.fehler.add(e.meldung);
        break;
      } on SvgCloudOffline {
        rethrow;
      } on SvgCloudFehler catch (e) {
        ergebnis.fehler.add('$pfad: ${e.meldung}');
      }
    }
    fortschritt?.call(dateien.length, dateien.length);
    return ergebnis;
  }
}

class CloudUmzugErgebnis {
  final List<String> hochgeladen = [];
  final List<String> schonVorhanden = [];
  final List<String> nichtErlaubt = [];
  final List<String> zuGross = [];
  final List<String> fehler = [];

  bool get fehlerfrei =>
      fehler.isEmpty && nichtErlaubt.isEmpty && zuGross.isEmpty;

  String get text {
    final z = <String>[
      '${hochgeladen.length} Dateien in die SVGCloud/WebDAV übertragen.',
      if (schonVorhanden.isNotEmpty)
        '${schonVorhanden.length} Dateien gab es dort schon; sie bleiben '
            'unverändert (nicht überschrieben):',
      ...schonVorhanden.take(5).map((p) => '  • $p'),
      if (schonVorhanden.length > 5) '  • …',
      if (nichtErlaubt.isNotEmpty)
        '${nichtErlaubt.length} Dateien haben einen Dateityp, den die '
            'SVGCloud nicht annimmt.',
      if (zuGross.isNotEmpty)
        '${zuGross.length} Dateien sind für die SVGCloud/WebDAV zu groß.',
      ...fehler.take(5),
    ];
    return z.join('\n');
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, TextInputFormatter, rootBundle;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:svg_datenordner/svg_datenordner.dart';
import 'package:svg_oberflaeche/svg_oberflaeche.dart'
    show SvgSeitenleiste, SvgSeitenleistenEintrag, SvgKopfzeile, zeigeVereinsdatenAbgleich, SvgEinstellungenSeite, SvgEinstellungsBereich, SvgVerbindung, SvgVerbindungsArt, SvgVerbindungsZustand, SvgVerbindungsMarke, SvgVerbindungsBand, SvgVerbindungsAktion;
import 'package:url_launcher/url_launcher.dart';

import 'app_config.dart';
import 'begehung_ablage.dart';
import 'dialog_ordner.dart';
import 'kgv_anbindung.dart';
import 'svgcloud_anbindung.dart';
import 'handbuch_seite.dart';
import 'nutzungsbedingungen.dart';
import 'programm_stand.dart';
import 'photo_support.dart';
import 'update_pruefung.dart';
import 'app_version.dart' as ver;

/// Schriftgröße der Oberfläche (Faktor; nur auf diesem Gerät gespeichert,
/// bleibt bei „Alles zurücksetzen“ erhalten). Wie in den anderen Apps.
final ValueNotifier<double> _schriftFaktor = ValueNotifier<double>(
  Platform.isMacOS ? 1.1 : 1.0,
);

// ---- Betriebsart (gemeinsame Festlegung aller Apps, 26.11.2026) ----
// 'svgcloud' = gemeinsamer Datenordner beim Stadtverband (SVGCloud), 'ordner' =
// eigener gemeinsamer Ordner (NAS, FRITZ!Box, Cloud-Ordner), 'lokal' = nur auf
// diesem Gerät. Die Datenbank-Lösung folgt später.
const String kSvgCloudAdresse = 'https://svgcloud.de';

Future<String> betriebsartLesen() async {
  try {
    return (await SharedPreferences.getInstance()).getString('betriebsart') ??
        '';
  } catch (_) {
    return '';
  }
}

Future<void> betriebsartSpeichern(String art) async {
  try {
    await (await SharedPreferences.getInstance()).setString('betriebsart', art);
  } catch (_) {}
}

/// Die Kacheln der Betriebsart. [aktiv]: 'svgcloud', 'ordner', 'lokal' oder ''.
class BetriebsartKacheln extends StatelessWidget {
  const BetriebsartKacheln({
    super.key,
    required this.aktiv,
    required this.onWahl,
  });

  final String aktiv;
  final ValueChanged<String> onWahl;

  Widget _kachel({
    required String art,
    required IconData icon,
    required String titel,
    required String text,
    bool gesperrt = false,
  }) {
    final gewaehlt = art == aktiv;
    return SizedBox(
      width: 230,
      child: Opacity(
        opacity: gesperrt ? 0.5 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: gesperrt ? null : () => onWahl(art),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: gewaehlt ? const Color(0xFFEAF2FD) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: gewaehlt ? _akzentBlau : const Color(0xFFD6DEE9),
                width: gewaehlt ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: gesperrt ? Colors.black38 : _akzentBlau),
                    const Spacer(),
                    if (gewaehlt)
                      const Icon(
                        Icons.check_circle,
                        color: _akzentBlau,
                        size: 18,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(titel, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _kachel(
          art: 'svgcloud',
          icon: Icons.cloud_outlined,
          titel: 'SVGCloud',
          text:
              'Gemeinsamer Datenordner beim Stadtverband – für Vereine ohne eigene NAS. Mit dem Gerätezugang des Vereins (svgcloud.de › Cloud-Zugänge).',
        ),
        _kachel(
          art: 'ordner',
          icon: Icons.folder_shared_outlined,
          titel: 'Gemeinsamer Ordner (NAS, FRITZ!Box, Cloud-Ordner)',
          text: 'Eigener Ordner des Vereins, den mehrere Geräte nutzen.',
        ),
        _kachel(
          art: 'lokal',
          icon: Icons.computer_outlined,
          titel: 'Nur auf diesem Gerät',
          text: 'Einzelplatz, die Daten bleiben auf diesem Gerät.',
        ),
        _kachel(
          art: 'datenbank',
          icon: Icons.storage_outlined,
          titel: 'Datenbank',
          text: 'in Vorbereitung',
          gesperrt: true,
        ),
      ],
    );
  }
}

/// Textstil für PDFs: die gewählte Schriftgröße (70–140 %) gilt auch dort.
pw.TextStyle _pdfStil({double fontSize = 12, pw.FontWeight? fontWeight}) {
  return pw.TextStyle(
    fontSize: fontSize * _schriftFaktor.value,
    fontWeight: fontWeight,
  );
}

/// Grundstil für alle PDF-Texte ohne eigene Größe.
pw.ThemeData _pdfTheme() {
  return pw.ThemeData(
    defaultTextStyle: pw.TextStyle(fontSize: 12 * _schriftFaktor.value),
  );
}

Future<void> _schriftFaktorSetzen(double faktor) async {
  _schriftFaktor.value = faktor.clamp(0.7, 1.4);
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('schriftFaktor', faktor);
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ver.loadAppVersion();
  try {
    final prefs = await SharedPreferences.getInstance();
    _schriftFaktor.value =
        (prefs.getDouble('schriftFaktor') ?? _schriftFaktor.value).clamp(
          0.7,
          1.4,
        );
  } catch (_) {}
  runApp(const GartenbegehungApp());
}

/// Akzentfarbe wie in der Kleingartenverwaltung.
const Color _akzentBlau = Color(0xFF2F80ED);

class GartenbegehungApp extends StatelessWidget {
  const GartenbegehungApp({super.key});

  static String get appTitle => AppConfig.current.appTitle;
  // Version kommt automatisch aus pubspec.yaml (siehe app_version.dart).
  static String get appVersion => ver.appVersion;
  static String get storageKey => AppConfig.current.storageKey;
  static String get organizationName => AppConfig.current.organizationName;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _schriftFaktor,
      builder: (context, faktor, _) => _appMitFaktor(faktor),
    );
  }

  Widget _appMitFaktor(double faktor) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: appTitle,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(faktor),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
      theme: ThemeData(
        // Optik und Farben wie die Kleingartenverwaltung (Referenz für alle
        // Apps): weiß, kühle Hellgrau-Flächen, dünne Rahmen, flache Karten,
        // blaue Akzentfarbe. Hell, damit die App im Freien gut ablesbar ist.
        // Den Blauton bei Bedarf hier an die Kleingartenverwaltung anpassen.
        colorScheme: ColorScheme.fromSeed(seedColor: _akzentBlau).copyWith(
          primary: _akzentBlau,
          onPrimary: Colors.white,
          surface: Colors.white,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFF7F9FB),
          surfaceContainer: const Color(0xFFF2F5F8),
          surfaceContainerHigh: const Color(0xFFEEF2F6),
          surfaceContainerHighest: const Color(0xFFE9EEF3),
          outlineVariant: const Color(0xFFE1E6EC),
          surfaceTint: Colors.transparent,
        ),
        scaffoldBackgroundColor: Colors.white,
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE1E6EC)),
          ),
        ),
        useMaterial3: true,
      ),
      home: const BegehungPage(),
    );
  }
}

/// Seiten der Seitenleiste.
enum _Seite {
  begehung,
  protokoll,
  uebersicht,
  dokumente,
  einstellungen,
  handbuch,
  nutzungsbedingungen,
}

class BegehungPage extends StatefulWidget {
  const BegehungPage({super.key});

  @override
  State<BegehungPage> createState() => _BegehungPageState();
}

class _BegehungPageState extends State<BegehungPage>
    with WidgetsBindingObserver {
  // Aktuelle Seite der Seitenleiste.
  _Seite _seite = _Seite.begehung;
  // Wird erhöht, um die Liste unter „Dokumente“ neu einzulesen.
  int _dokumenteStand = 0;
  // Liste „Backups auf diesem Gerät“ (Einstellungen): Neuladen und Auswahl.
  int _backupListeStand = 0;
  final Set<String> _backupAuswahl = {};

  final TextEditingController _vereinController = TextEditingController();
  final TextEditingController _teilnehmerController = TextEditingController();
  final TextEditingController _gesamtGaertenController =
      TextEditingController();
  // Zuschaltbare, frei beschreibbare Felder (Grunddaten des Vereins).
  final List<CustomField> _customFields = [];
  final TextEditingController _newFieldController = TextEditingController();
  bool _newFieldIsDefault = false;
  bool _showNewFieldEditor = false;
  static String get _customFieldDefaultsKey =>
      '${GartenbegehungApp.storageKey}_vereinsfelder';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _gardenInputController = TextEditingController();

  // 4.2.0: gemeinsamer Datenordner der Kleingartenverwaltung (pro Gerät)
  final KgvAnbindung _kgv = KgvAnbindung(app: 'Gartenbegehung');
  String _kgvVereinsname = '';
  String _kgvFehler = '';

  /// SVGCloud nicht erreichbar: grau statt rot, mit dem Zeitpunkt des Standes,
  /// mit dem die App weiterarbeitet.
  bool _kgvOffline = false;
  DateTime? _kgvStand;

  /// Gemeinsamer Ordner gerade nicht erreichbar (kein Fehler: grau).
  bool _ordnerNichtErreichbar = false;

  /// Start: Die Suche nach dem Ordner läuft im Hintergrund (Marke grau mit
  /// Drehsymbol, „wird verbunden …“, höchstens ca. 10 Sekunden).
  bool _kgvVerbindet = true;
  Future<void>? _statusLauf;

  /// Technischer Text des letzten Fehlers (zweite Zeile im Hinweis der Marke).
  String _kgvFehlerTechnik = '';

  /// Grund, warum die macOS-Freigabe des Ordners nicht eingelöst werden konnte
  /// (leer = in Ordnung). Nur im Speicher, wird bei jedem Verbinden neu ermittelt.
  String _macZugriffInfo = '';

  /// Zeitpunkt des letzten erfolgreichen Lesens des Ordners (diese Sitzung).
  DateTime? _ordnerLetzterStand;
  Timer? _verbindungsTimer;

  /// Verbindungsadresse der SVGCloud (ohne Zugangsdaten) für den Hinweistext
  /// der Marke in der Titelleiste.
  String _cloudAdresse = '';

  /// Echtes Problem mit dem Speicherort (z. B. „Anderer Verein“), zusammen mit
  /// der Kennung des Speicherorts, für den es festgestellt wurde.
  String _speicherortProblem = '';
  String _speicherortProblemKennung = '';
  /// Zähler: jede Erhöhung öffnet in den Einstellungen die Ordnerwahl.
  int _speicherortSprung = 0;
  final TextEditingController _ordnerPfadController = TextEditingController();

  /// „Mein Name auf diesem Gerät“: nur hier gespeichert (keine Anmeldung).
  /// Später kann der Anmeldename aus svg_datenordner (daten/benutzer.json)
  /// diesen Wert ersetzen – alle Stellen lesen nur [_meinName].
  final TextEditingController _meinNameController = TextEditingController();
  final TextEditingController _geraeteNameController = TextEditingController();
  String _meinName = '';
  static const String _meinNameSchluessel = 'mein_name_v1';
  static const String _meinNameGefragtSchluessel = 'mein_name_gefragt_v1';

  /// Zeitpunkt der letzten Speicherung der Begehungsdaten auf diesem Gerät
  /// (für die Statuszeile unter „Speicherort und Datensicherung“).
  final ValueNotifier<DateTime?> _zuletztGespeichert =
      ValueNotifier<DateTime?>(null);
  static const String _zuletztGespeichertSchluessel = 'zuletzt_gespeichert_ms';
  Uint8List? _vereinslogo;

  /// Logo des Stadtverbands (für die Seitenleiste, wenn „Stadtverband“
  /// gewählt ist).
  Uint8List? _verbandLogo;

  /// Woher das Vereinslogo stammt: 'eigene' (in den Einstellungen gewählt),
  /// 'datenordner' (Ordner „logos“) oder null (keins vorhanden).
  String? _vereinslogoQuelle;

  /// true: PDFs tragen das Vereinslogo; false: Logo des Stadtverbands
  /// (Platzhalter). Nur auf diesem Gerät gespeichert.
  bool _pdfLogoVerein = true;

  /// true = das Logo aus dem Ordner „logos“ im Datenordner wird bewusst nicht
  /// verwendet (die Datei dort gehört der Verwaltung und wird nie gelöscht).
  bool _datenordnerLogoAus = false;
  bool _kgvBusy = false;

  /// true, sobald „Gerät leeren“ ausgeführt wurde: bis zum Neustart wird nichts
  /// mehr gespeichert oder abgelegt (sonst käme der Stand zurück).
  bool _geraetGeleert = false;
  String _betriebsart = '';

  DateTime _datum = DateTime.now();
  String _selectedGarden = '';
  Uint8List? _vereinSignatureBytes;
  String _vereinSignatureName = '';
  DateTime? _vereinSignatureDate;

  Uint8List? _prueferSignatureBytes;
  String _prueferSignatureName = '';
  DateTime? _prueferSignatureDate;

  final Map<String, GardenReview> _reviews = {};
  bool _isLoadingData = false;

  // 4.2.3: Protokolle fertiger Gärten sicher im Datenordner ablegen.
  static const String _protokollAbgelegtSchluessel = 'protokoll_abgelegt_v1';

  /// Garten → Fingerabdruck des zuletzt im Datenordner abgelegten Protokolls
  /// (gilt nur für den Ordner [_protokollAbgelegtOrdner]).
  final Map<String, String> _protokollAbgelegt = {};
  String _protokollAbgelegtOrdner = '';

  // ------------------------------------------------------------------
  // Begehungen im Datenordner (ab 4.3.2)
  // ------------------------------------------------------------------
  static const String _begehungAbgelegtSchluessel = 'begehung_abgelegt_v2';
  static const String _begehungOrtSchluessel = 'begehung_ort_v2';
  static const String _geraeteNameAbgelegtSchluessel = 'geraete_name_abgelegt_v1';
  static const String _geraeteIdSchluessel = 'geraete_id_v1';
  static const String _geraeteNameSchluessel = 'geraete_name_v1';
  static const String _einstellungenAbgelegtSchluessel =
      'einstellungen_abgelegt_v1';

  /// Kennung dieser App-Installation (einmal vergeben, bleibt). Steckt in der
  /// Kennung jeder hier angelegten Begehung.
  String _geraeteId = '';
  String _geraeteName = '';

  /// Begehungs-Kennung → Fingerabdruck der zuletzt abgelegten Fassung (gilt nur
  /// für den Ordner [_begehungAbgelegtOrdner]); dazu die abgelegten Fotos.
  final Map<String, String> _begehungAbgelegt = {};
  final Set<String> _fotosAbgelegt = {};
  String _begehungAbgelegtOrdner = '';
  int _begehungenOffen = 0;

  /// Dateien mit Änderungen, die auf die SVGCloud warten.
  int _cloudWartend = 0;

  /// Der Speicherort war nicht erreichbar: nach dem Wiederverbinden Kurzmeldung
  /// „n Änderungen übertragen“.
  bool _nachOffline = false;
  int _offlineUebertragen = 0;
  String _begehungAblageFehler = '';
  bool _begehungAbgleichLaeuft = false;
  DateTime? _geraetAbgleichZeit;
  String _logoAbgelegtMarke = '';
  Timer? _begehungZaehlTimer;
  Timer? _begehungAblageTimer;

  // ------------------------------------------------------------------
  // Begehungsjahr (10.12.2026): Jahreswechsel und „im Vorjahr nicht begangen“
  // ------------------------------------------------------------------
  static const String _begehungsjahrSeitSchluessel = 'begehungsjahr_seit_v1';
  static const String _begangenJeJahrSchluessel = 'begangen_je_jahr_v1';
  static const String _vorjahrOrdnerSchluessel = 'vorjahr_ordner_v1';

  /// Jahr → Gartennummern (ohne Leerzeichen, groß), die in diesem Jahr
  /// begangen (gespeichert) wurden. Wird beim Knopf „Neues Begehungsjahr
  /// beginnen“ auf diesem Gerät gemerkt.
  final Map<int, Set<String>> _begangenJeJahr = {};

  /// Begonnen am (UTC, `yyyyMMddHHmmss`): Begehungen aus der Zeit davor werden
  /// nicht mehr aus dem Datenordner übernommen.
  String _begehungsjahrSeit = '';

  /// Aus dem Datenordner gelesen: die im Vorjahr gespeicherten Gärten.
  Set<String>? _vorjahrOrdnerBegangen;
  int _vorjahrOrdnerJahr = 0;
  int _vorjahrOrdnerAm = 0;
  bool _vorjahrLaeuft = false;
  bool _nurVorjahrNichtBegangen = false;

  Future<void> _geraeteKennungLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var id = prefs.getString(_geraeteIdSchluessel) ?? '';
      if (id.isEmpty) {
        id = _zufallsKennung();
        await prefs.setString(_geraeteIdSchluessel, id);
      }
      _geraeteId = id;
      var name = (prefs.getString(_geraeteNameSchluessel) ?? '').trim();
      if (name.isEmpty) {
        try {
          name = Platform.localHostname.trim();
        } catch (_) {}
        if (name.isEmpty || name.toLowerCase() == 'localhost') {
          name = '$_geraetWort ${id.substring(id.length - 4)}';
        }
        await prefs.setString(_geraeteNameSchluessel, name);
      }
      _geraeteName = name;
      _geraeteNameController.text = name;
      final docs = await getApplicationDocumentsDirectory();
      final d = Directory('${docs.path}${Platform.pathSeparator}Datenordner');
      if (!await d.exists()) await d.create(recursive: true);
      _lokalDatenordner = Datenordner(d.path);
      unawaited(_standNeuBewerten());
    } catch (_) {
      if (_geraeteId.isEmpty) _geraeteId = _zufallsKennung();
      if (_geraeteName.isEmpty) _geraeteName = _geraetWort;
    }
  }

  /// Gerätename ändern (steht in der Gesamtsicherung unter „Letzter Abgleich
  /// der Geräte“). Vorgabe: Systemname.
  Future<void> _geraeteNameSetzen(String eingabe) async {
    var name = eingabe.trim();
    if (name.isEmpty) {
      try {
        name = Platform.localHostname.trim();
      } catch (_) {}
      if (name.isEmpty || name.toLowerCase() == 'localhost') {
        name = '$_geraetWort ${_geraeteId.substring(_geraeteId.length - 4)}';
      }
    }
    if (name == _geraeteName) {
      _geraeteNameController.text = name;
      return;
    }
    _geraeteName = name;
    _geraeteNameController.text = name;
    _geraetAbgleichZeit = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_geraeteNameSchluessel, name);
    } catch (_) {}
    if (mounted) setState(() {});
    if (_begehungOrtDa && !_verbindungGestoert) _protokolleAutomatischAblegen();
  }

  static String _zufallsKennung() {
    final r = Random.secure();
    final t = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final z = r.nextInt(1 << 30).toRadixString(36).padLeft(5, '0');
    return '$t$z';
  }

  /// Neue Kennung einer Begehung: <Geräte-Kennung>-<Zeit UTC>-<Zufall>.
  String _neueBegehungsId() {
    final z = DateFormat('yyyyMMddHHmmss').format(DateTime.now().toUtc());
    final r = Random.secure().nextInt(1 << 20).toRadixString(36);
    return '$_geraeteId-$z-$r';
  }

  /// true, wenn diese Begehung auf diesem Gerät angelegt wurde. Nur dann
  /// schreibt dieses Gerät ihre Datei im Datenordner neu.
  bool _begehungIstMeine(GardenReview r) => r.id.startsWith('$_geraeteId-');

  /// Vergibt Kennungen an Begehungen aus früheren Fassungen.
  Future<void> _begehungsIdsSicherstellen() async {
    if (_geraeteId.isEmpty) return;
    var geaendert = false;
    for (final r in _reviews.values) {
      if (r.id.isEmpty) {
        r.id = _neueBegehungsId();
        geaendert = true;
      }
    }
    if (geaendert) await _saveData();
  }

  List<GardenReview> get _begehungenMitInhalt =>
      _reviews.values.where((r) => r.hasContent && r.id.isNotEmpty).toList()
        ..sort((a, b) => _compareGardenNumbers(a.number, b.number));

  /// Was im Datenordner steht: die Begehung mit Fotos als Dateinamen (nicht
  /// als Pfade des Geräts).
  Map<String, dynamic> _begehungDokument(GardenReview r) {
    final json = r.toJson();
    json['photos'] = r.photos
        .map((p) => _isDataImage(p) ? p : p.split(RegExp(r'[\\/]')).last)
        .toList();
    return {
      'schema': BegehungAblage.schema,
      'id': r.id,
      'geraetId': r.id.contains('-') ? r.id.split('-').first : _geraeteId,
      'begehung': json,
    };
  }

  String _begehungFingerabdruck(GardenReview r) {
    final text = jsonEncode(_begehungDokument(r));
    return '${_fnv(text, 0x811c9dc5)}${_fnv(text, 0x01234567)}${text.length}';
  }

  bool _begehungImOrdner(GardenReview r) =>
      _begehungOrtDa &&
      _begehungAbgelegtOrdner == _begehungOrtKennung &&
      _begehungAbgelegt[r.id] == _begehungFingerabdruck(r);

  /// Lokaler Datenordner der App für die Betriebsart „Nur auf diesem Gerät“
  /// (gleicher Aufbau wie der gemeinsame Datenordner: begehungen/, logos/ …).
  Datenordner? _lokalDatenordner;

  /// Der lokale Datenordner, solange er benutzt werden darf (nie nach dem
  /// Umzug in einen gemeinsamen Ordner, auch nicht als Rückfall ohne Verbindung).
  Datenordner? get _lokalNutzbar => _lokalerOrdnerErlaubt ? _lokalDatenordner : null;

  /// true, wenn die Begehungen irgendwo im Datenordner abgelegt werden
  /// können: gemeinsamer Ordner, SVGCloud oder lokaler Datenordner.
  bool get _begehungOrtDa => _kgv.aktiv || _lokalNutzbar != null;

  String get _begehungOrtKennung => _kgv.aktiv
      ? _kgv.ablageKennung
      : 'lokal:${_lokalNutzbar?.wurzel ?? ''}';

  Future<bool> _begehungOrtBereit({bool schreiben = true}) async {
    if (_geraetGeleert) return false;
    if (_kgv.aktiv) return _ablageBereit(schreiben: schreiben);
    final o = _lokalNutzbar;
    return o != null && await o.erreichbar();
  }

  /// Ordner für die Gesamtsicherung (null bei SVGCloud: der Baustein braucht
  /// einen Ordner im Dateisystem).
  Datenordner? get _gesamtsicherungOrdner =>
      _kgv.aktiv ? (_kgv.istCloud ? null : _kgv.ordner) : _lokalNutzbar;

  BegehungAblage? _begehungAblage() {
    if (!_kgv.aktiv) {
      final l = _lokalNutzbar;
      return l == null ? null : BegehungAblage.ordner(l);
    }
    if (_kgv.istCloud) return BegehungAblage.cloud(_kgv.cloud);
    final o = _kgv.ordner;
    return o == null ? null : BegehungAblage.ordner(o);
  }

  /// Zählt, wie viele Begehungen noch nicht im Datenordner liegen.
  void _begehungenZaehlen() {
    if (!mounted) return;
    final n = !_begehungOrtDa
        ? 0
        : _begehungenMitInhalt.where((r) => !_begehungImOrdner(r)).length;
    if (n != _begehungenOffen) setState(() => _begehungenOffen = n);
    if (_kgv.istCloud) unawaited(_cloudWartendAktualisieren());
  }

  Future<void> _cloudWartendAktualisieren() async {
    try {
      final n = await _kgv.cloud.ausstehendeAnzahl();
      if (mounted && n != _cloudWartend) setState(() => _cloudWartend = n);
    } catch (_) {}
  }

  /// Alles, was ohne Verbindung auf diesem Gerät wartet: Begehungen und
  /// Protokolle, die noch nicht im Datenordner liegen, und Dateien mit
  /// Änderungen, die auf die SVGCloud warten.
  int get _wartendGesamt =>
      _begehungenOffen +
      (_kgv.aktiv
          ? _fertigeGaerten.where((r) => !_protokollImDatenordner(r)).length
          : 0) +
      _cloudWartend;

  /// Nach jedem Speichern: kurz danach zählen, etwas später ablegen (wenn der
  /// Datenordner da ist). Offline wird einfach weiter lokal gearbeitet.
  void _begehungenVerzoegert() {
    _begehungZaehlTimer?.cancel();
    _begehungZaehlTimer = Timer(const Duration(seconds: 1), _begehungenZaehlen);
    _begehungAblageTimer?.cancel();
    _begehungAblageTimer = Timer(const Duration(seconds: 20), () {
      if (mounted && _begehungOrtDa && !_verbindungGestoert) {
        _protokolleAutomatischAblegen();
      }
    });
  }

  Future<void> _begehungAbgelegtLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_begehungAbgelegtSchluessel);
      if (text == null || text.isEmpty) return;
      final m = jsonDecode(text) as Map<String, dynamic>;
      _begehungAbgelegtOrdner = (m['ordner'] ?? '').toString();
      _begehungAbgelegt.clear();
      for (final e in (m['begehungen'] as Map? ?? {}).entries) {
        _begehungAbgelegt[e.key.toString()] = e.value.toString();
      }
      _fotosAbgelegt
        ..clear()
        ..addAll((m['fotos'] as List? ?? []).map((e) => e.toString()));
    } catch (_) {}
  }

  Future<void> _begehungAbgelegtSpeichern() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _begehungAbgelegtSchluessel,
        jsonEncode({
          'ordner': _begehungAbgelegtOrdner,
          'begehungen': _begehungAbgelegt,
          'fotos': _fotosAbgelegt.toList(),
        }),
      );
    } catch (_) {}
  }

  /// Prüfsumme der Begehungsdatei (steht als `pruefsumme` in jeder Fassung).
  String _fassungPruefsumme(Map<String, dynamic> dok) {
    final text = jsonEncode(dok);
    return '${_fnv(text, 0x811c9dc5)}${_fnv(text, 0x01234567)}${text.length}';
  }

  /// true, wenn im Ordner einer Begehung schon eine Fassung mit genau diesem
  /// Inhalt liegt (von welchem Gerät auch immer).
  Future<bool> _fassungMitPruefsummeDa(
    BegehungAblage ablage,
    List<String> ordnerListe,
    String id,
    String pruefsumme,
  ) async {
    for (final p in ordnerListe) {
      final f = BegehungAblage.fassungAusPfad(p);
      if (f == null || f.id != id) continue;
      try {
        final bytes = await ablage.lesen(p);
        if (bytes == null) continue;
        final m = jsonDecode(utf8.decode(bytes));
        if (m is Map && (m['pruefsumme'] ?? '') == pruefsumme) return true;
      } catch (_) {}
    }
    return false;
  }

  /// Einmal je Ordner: Dateien der ersten Fassung (daten/gartenbegehung/…)
  /// an die abgestimmten Orte verschieben, ohne etwas zu überschreiben.
  Future<void> _begehungenAltesVerschieben(BegehungAblage ablage) async {
    final prefs = await SharedPreferences.getInstance();
    final kennung = _begehungOrtKennung;
    if (prefs.getString(_begehungOrtSchluessel) == kennung) return;
    for (final p in await ablage.liste(BegehungAblage.altBegehungen)) {
      final name = p.split('/').last;
      if (!name.toLowerCase().endsWith('.json')) continue;
      final id = name.substring(0, name.length - 5);
      final ersteller = id.split('-').first;
      await ablage.verschieben(p, BegehungAblage.fassungPfad(id, ersteller));
    }
    final fotoVorsatz = '${BegehungAblage.altFotos}/';
    for (final p in await ablage.liste(BegehungAblage.altFotos)) {
      if (!p.startsWith(fotoVorsatz)) continue;
      final rest = p.substring(fotoVorsatz.length).split('/');
      if (rest.length < 2) continue;
      final id = rest.first;
      await ablage.verschieben(
        p,
        BegehungAblage.fotoPfad(id, rest.skip(1).join('/')),
      );
    }
    for (final p in await ablage.liste(BegehungAblage.altGeraete)) {
      await ablage.loeschen(p);
    }
    await prefs.setString(_begehungOrtSchluessel, kennung);
  }

  /// Ein Durchgang: neue und geänderte Begehungen samt Fotos in den
  /// Datenordner schreiben, dazu Gerätedatei, Standardfelder und Vereinslogo.
  /// Rückgabe: Anzahl abgelegter Begehungen. Ohne erreichbaren Datenordner
  /// passiert nichts (die Begehungen bleiben auf dem Gerät und werden beim
  /// nächsten Zugriff nachgeholt).
  ///
  /// Jedes Gerät schreibt nur seine eigene Fassung
  /// (`begehung_<Geräte-Kennung>.json`). Eine Begehung, die auf einem anderen
  /// Gerät entstanden ist, wird nur geschrieben, wenn sie hier geändert wurde
  /// (kein Treffer unter den vorhandenen Fassungen); die Fassung des anderen
  /// Geräts bleibt unberührt.
  Future<int> _begehungenEinmalAbgleichen() async {
    if (_begehungAbgleichLaeuft) return 0;
    if (!_begehungOrtDa || _isLoadingData || !mounted || _geraeteId.isEmpty) {
      _begehungenZaehlen();
      return 0;
    }
    _begehungAbgleichLaeuft = true;
    var anzahl = 0;
    String? fehler;
    try {
      await _begehungsIdsSicherstellen();
      if (_begehungAbgelegtOrdner != _begehungOrtKennung) {
        _begehungAbgelegt.clear();
        _fotosAbgelegt.clear();
        _begehungAbgelegtOrdner = _begehungOrtKennung;
        _logoAbgelegtMarke = '';
      }
      final alle = _begehungenMitInhalt;
      final offen = alle
          .where((r) => _begehungAbgelegt[r.id] != _begehungFingerabdruck(r))
          .toList();
      final geraetFaellig =
          _geraetAbgleichZeit == null ||
          DateTime.now().difference(_geraetAbgleichZeit!) >
              const Duration(minutes: 10);
      if (!await _begehungOrtBereit()) {
        _begehungAblageFehler = '';
        return 0;
      }
      final ablage = _begehungAblage();
      if (ablage == null) return 0;

      try {
        await _begehungenAltesVerschieben(ablage);
      } catch (e) {
        fehler = _kgv.istCloud ? cloudFehlerText(e) : _fehlerKlartext(e);
      }

      List<String>? ordnerListe;
      for (final r in offen) {
        try {
          final dok = _begehungDokument(r);
          final pruefsumme = _fassungPruefsumme(dok);
          final fp = _begehungFingerabdruck(r);
          if (!_begehungIstMeine(r)) {
            ordnerListe ??= await ablage.liste(BegehungAblage.begehungen);
            if (await _fassungMitPruefsummeDa(
              ablage,
              ordnerListe,
              r.id,
              pruefsumme,
            )) {
              _begehungAbgelegt[r.id] = fp;
              continue;
            }
          }
          for (final p in r.photos) {
            if (_isDataImage(p)) continue;
            final name = p.split(RegExp(r'[\\/]')).last;
            final schluessel = '${r.id}/$name';
            if (_fotosAbgelegt.contains(schluessel)) continue;
            final ziel = BegehungAblage.fotoPfad(r.id, name);
            if (!await ablage.gibtEs(ziel)) {
              final datei = File(p);
              if (!await datei.exists()) continue; // Foto fehlt auf dem Gerät
              await ablage.schreiben(ziel, await datei.readAsBytes());
            }
            _fotosAbgelegt.add(schluessel);
          }
          dok['pruefsumme'] = pruefsumme;
          dok['fassungVon'] = _geraeteId;
          dok['abgelegtAm'] = DateTime.now().toIso8601String();
          dok['geraet'] = {'id': _geraeteId, 'name': _geraeteName};
          await ablage.schreiben(
            BegehungAblage.fassungPfad(r.id, _geraeteId),
            utf8.encode(jsonEncode(dok)),
          );
          _begehungAbgelegt[r.id] = fp;
          anzahl++;
        } catch (e) {
          fehler = _kgv.istCloud ? cloudFehlerText(e) : _fehlerKlartext(e);
        }
      }

      try {
        await _einstellungenAbgleichen(ablage);
      } catch (e) {
        fehler ??= _kgv.istCloud ? cloudFehlerText(e) : _fehlerKlartext(e);
      }
      try {
        await _logoAbgleichen(ablage);
      } catch (_) {}

      if (geraetFaellig || anzahl > 0) {
        try {
          final jetzt = DateTime.now();
          final imOrdner = alle
              .where((r) => _begehungAbgelegt[r.id] == _begehungFingerabdruck(r))
              .length;
          final prefs = await SharedPreferences.getInstance();
          final merke = '${_begehungOrtKennung}|$_geraeteName';
          final alt = prefs.getString(_geraeteNameAbgelegtSchluessel) ?? '';
          final kennungVorsatz = '${_begehungOrtKennung}|';
          if (alt.startsWith(kennungVorsatz) && alt != merke) {
            await ablage.loeschen(
              BegehungAblage.geraeteDatei(alt.substring(kennungVorsatz.length)),
            );
          }
          await ablage.geraeteAbgleichSchreiben(
            geraet: _geraeteName,
            anzahl: imOrdner,
            nochNichtImOrdner: alle.length - imOrdner,
            zeitpunkt: jetzt,
          );
          await prefs.setString(_geraeteNameAbgelegtSchluessel, merke);
          _geraetAbgleichZeit = jetzt;
        } catch (e) {
          fehler ??= _kgv.istCloud ? cloudFehlerText(e) : _fehlerKlartext(e);
        }
      }
    } catch (e) {
      fehler = _kgv.istCloud ? cloudFehlerText(e) : _fehlerKlartext(e);
    } finally {
      _begehungAbgleichLaeuft = false;
      _begehungAblageFehler = fehler ?? '';
      await _begehungAbgelegtSpeichern();
      _begehungenZaehlen();
      if (mounted) setState(() {});
    }
    return anzahl;
  }

  /// Standardfelder des Vereins: beim ersten Kontakt mit einem Ordner werden
  /// fehlende Felder von dort übernommen; danach wird bei jeder Änderung
  /// geschrieben.
  Future<void> _einstellungenAbgleichen(BegehungAblage ablage) async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, String>> lokal() => _customFields
        .where((f) => f.isDefault && f.label.isNotEmpty)
        .map((f) => {'id': f.id, 'label': f.label})
        .toList();
    final gemerkt = prefs.getString(_einstellungenAbgelegtSchluessel);
    final kennung = _begehungOrtKennung;
    final ersterKontakt = gemerkt == null || !gemerkt.startsWith('$kennung|');
    if (ersterKontakt) {
      final bytes = await ablage.lesen(BegehungAblage.einstellungen);
      if (bytes != null) {
        final m = jsonDecode(utf8.decode(bytes));
        var neu = 0;
        for (final e in (m is Map ? (m['standardfelder'] as List? ?? []) : [])) {
          if (e is! Map) continue;
          final label = (e['label'] ?? '').toString().trim();
          if (label.isEmpty || _customFields.any((f) => f.label == label)) {
            continue;
          }
          _customFields.add(
            CustomField(
              id: (e['id'] ?? label).toString(),
              label: label,
              isDefault: true,
            ),
          );
          neu++;
        }
        if (neu > 0) {
          if (mounted) setState(() {});
          await _saveCustomFieldDefaults();
          await _saveData();
        }
      }
    }
    final marke = '$kennung|${jsonEncode(lokal())}';
    if (gemerkt == marke) return;
    if (lokal().isNotEmpty || !ersterKontakt) {
      await ablage.schreiben(
        BegehungAblage.einstellungen,
        utf8.encode(
          jsonEncode({
            'schema': BegehungAblage.schema,
            'standardfelder': lokal(),
            'geaendertVon': _geraeteName,
            'geaendertAm': DateTime.now().toIso8601String(),
          }),
        ),
      );
    }
    await prefs.setString(_einstellungenAbgelegtSchluessel, marke);
  }

  /// Eigenes Vereinslogo nach logos/vereinslogo.png|jpg – nur anlegen, ein
  /// dort schon liegendes Logo (z. B. von der Kleingartenverwaltung) wird nie
  /// überschrieben.
  Future<void> _logoAbgleichen(BegehungAblage ablage) async {
    for (final e in _logoEndungen) {
      final datei = await _eigenesLogoDatei(e);
      if (!await datei.exists()) continue;
      final marke = '${_begehungOrtKennung}|${await datei.length()}';
      if (_logoAbgelegtMarke == marke) return;
      if (!await ablage.vereinslogoVorhanden()) {
        await ablage.schreiben(
          '${BegehungAblage.logoOrdner}/vereinslogo${e == '.jpeg' ? '.jpg' : e}',
          await datei.readAsBytes(),
        );
      }
      _logoAbgelegtMarke = marke;
      return;
    }
  }

  /// Von Hand: jetzt abgleichen.
  Future<void> _begehungenJetztAbgleichen() async {
    if (!_begehungOrtDa) return;
    setState(() => _kgvBusy = true);
    try {
      if (!await _begehungOrtBereit()) {
        _showMessage(
          _lokaleKopieSperre.isNotEmpty
              ? _lokaleKopieSperre
              : '${_speicherortName()} ist gerade nicht erreichbar. Die '
                    'Begehungen bleiben auf diesem Gerät und werden nachgeholt.',
        );
        return;
      }
      final n = await _begehungenEinmalAbgleichen();
      _showMessage(
        _begehungAblageFehler.isNotEmpty
            ? 'Abgleich unvollständig: $_begehungAblageFehler'
            : n == 0
            ? 'Alle Begehungen liegen schon $_ablageWort.'
            : n == 1
            ? '1 Begehung $_ablageWort abgelegt.'
            : '$n Begehungen $_ablageWort abgelegt.',
      );
    } finally {
      if (mounted) setState(() => _kgvBusy = false);
    }
  }

  /// Begehungen aus dem Datenordner auf dieses Gerät holen (neues Gerät,
  /// Neuinstallation, nach „Gesamtsicherung zurückspielen“): übernommen
  /// werden nur Begehungen, die hier noch nicht vorkommen und deren
  /// Gartennummer hier noch leer ist. Gibt es mehrere Fassungen (mehrere
  /// Geräte), gilt die zuletzt abgelegte. Vorhandenes wird nie überschrieben.
  /// Rückgabe: der Meldungstext (bei [still] ohne Anzeige).
  Future<String> _begehungenAusOrdnerUebernehmen({bool still = false}) async {
    if (!_begehungOrtDa) return '';
    setState(() => _kgvBusy = true);
    String text = '';
    try {
      if (!await _begehungOrtBereit(schreiben: false)) {
        text = '${_speicherortName()} ist gerade nicht erreichbar.';
        if (!still) _showMessage(text);
        return text;
      }
      final ablage = _begehungAblage();
      if (ablage == null) return '';
      await _begehungenAltesVerschieben(ablage);
      final alle = await ablage.liste(BegehungAblage.begehungen);
      final fassungen = <String, List<String>>{};
      for (final p in alle) {
        final f = BegehungAblage.fassungAusPfad(p);
        if (f != null) (fassungen[f.id] ??= []).add(p);
      }
      final docs = await getApplicationDocumentsDirectory();
      final t = Platform.pathSeparator;
      final fotoOrdner = Directory('${docs.path}${t}garden_photos');
      if (!await fotoOrdner.exists()) await fotoOrdner.create(recursive: true);
      if (_begehungAbgelegtOrdner != _begehungOrtKennung) {
        _begehungAbgelegt.clear();
        _fotosAbgelegt.clear();
        _begehungAbgelegtOrdner = _begehungOrtKennung;
      }
      var neu = 0, schonDa = 0, belegt = 0, fehlerhaft = 0, fruehere = 0;
      for (final eintrag in fassungen.entries) {
        final id = eintrag.key;
        try {
          if (_reviews.values.any((r) => r.id == id)) {
            schonDa++;
            continue;
          }
          // Begehungen aus früheren Jahren bleiben im Datenordner als Nachweis
          // und werden nicht in das laufende Jahr übernommen.
          if (!_begehungImLaufendenJahr(id)) {
            fruehere++;
            continue;
          }
          // neueste Fassung wählen
          Map<String, dynamic>? beste;
          var besteZeit = '';
          for (final p in eintrag.value) {
            try {
              final bytes = await ablage.lesen(p);
              if (bytes == null) continue;
              final m = jsonDecode(utf8.decode(bytes));
              if (m is! Map || m['begehung'] is! Map) continue;
              final zeit = (m['abgelegtAm'] ?? '').toString();
              if (beste == null || zeit.compareTo(besteZeit) > 0) {
                beste = Map<String, dynamic>.from(m);
                besteZeit = zeit;
              }
            } catch (_) {}
          }
          if (beste == null) {
            fehlerhaft++;
            continue;
          }
          final b = Map<String, dynamic>.from(beste['begehung'] as Map);
          final nummer = _normalizeGardenNumber((b['number'] ?? '').toString());
          if (nummer.isEmpty) continue;
          final lokal = _reviews[nummer];
          if (lokal != null && lokal.hasContent) {
            belegt++;
            continue;
          }
          final lokalePfade = <String>[];
          for (final n in ((b['photos'] as List?) ?? []).map((e) => e.toString())) {
            if (_isDataImage(n)) {
              lokalePfade.add(n);
              continue;
            }
            final ziel = File('${fotoOrdner.path}$t$n');
            if (!await ziel.exists()) {
              final fb = await ablage.lesen(BegehungAblage.fotoPfad(id, n));
              if (fb == null) continue;
              await ziel.writeAsBytes(fb, flush: true);
            }
            lokalePfade.add(ziel.path);
            _fotosAbgelegt.add('$id/$n');
          }
          b['photos'] = lokalePfade;
          final review = GardenReview.fromJson(b)..id = id;
          if (lokal != null) lokal.remarkController.dispose();
          _reviews[review.number] = review;
          _ensureReview(review.number);
          _begehungAbgelegt[id] = _begehungFingerabdruck(review);
          neu++;
        } catch (_) {
          fehlerhaft++;
        }
      }
      if (neu > 0) {
        await _saveData();
        await _begehungAbgelegtSpeichern();
      }
      _begehungenZaehlen();
      if (mounted) setState(() {});
      text = [
        neu == 1 ? '1 Begehung übernommen' : '$neu Begehungen übernommen',
        if (schonDa > 0) '$schonDa schon vorhanden',
        if (belegt > 0) '$belegt übersprungen (Garten hier schon erfasst)',
        if (fehlerhaft > 0) '$fehlerhaft nicht lesbar',
        if (fruehere > 0) '$fruehere aus früheren Jahren nicht übernommen',
      ].join(', ') + '.';
      if (!still) _showMessage(text);
    } catch (e) {
      text = _kgv.istCloud
          ? 'Übernahme fehlgeschlagen: ${cloudFehlerText(e)}'
          : 'Übernahme fehlgeschlagen: $e';
      if (!still) _showMessage(text);
    } finally {
      if (mounted) setState(() => _kgvBusy = false);
    }
    return text;
  }

  // ------------------------------------------------------------------
  // Gesamtsicherung (svg_datenordner ab 0.11.0)
  // ------------------------------------------------------------------

  Gesamtsicherung _gesamtsicherung() => Gesamtsicherung(
    _gesamtsicherungOrdner!,
    app: 'Gartenbegehung',
    appVersion: GartenbegehungApp.appVersion,
    benutzer: _meinName,
    vereinsname: _vereinController.text.trim(),
    geraet: _geraeteName,
  );

  Future<bool> _gesamtsicherungFrage({
    required String titel,
    required String text,
    required String ja,
    bool hervorheben = false,
    bool rot = false,
    bool nurOk = false,
    String abbrechenText = GesamtsicherungTexte.abbrechen,
  }) async {
    final antwort = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titel),
        content: SingleChildScrollView(
          child: hervorheben
              ? Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange.shade700),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(text),
                )
              : Text(text),
        ),
        actions: [
          if (!nurOk)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(abbrechenText),
            ),
          FilledButton(
            style: rot
                ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ja),
          ),
        ],
      ),
    );
    return antwort == true;
  }

  /// Wartedialog mit „n von m“ und Abbrechen, solange [arbeit] läuft.
  Future<T> _gesamtsicherungMitFortschritt<T>(
    String text,
    Future<T> Function(
      void Function(int erledigt, int gesamt) fortschritt,
      bool Function() abgebrochen,
    )
    arbeit, {
    bool abbrechbar = true,
  }) async {
    final stand = ValueNotifier<(int, int)>((0, 0));
    final abbrechenWunsch = ValueNotifier<bool>(false);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: ValueListenableBuilder<(int, int)>(
            valueListenable: stand,
            builder: (context, v, child) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text),
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: v.$2 <= 0 ? null : v.$1 / v.$2,
                ),
                if (v.$2 > 0) ...[
                  const SizedBox(height: 6),
                  Text('${v.$1} von ${v.$2}'),
                ],
              ],
            ),
          ),
          actions: [
            if (abbrechbar)
            ValueListenableBuilder<bool>(
              valueListenable: abbrechenWunsch,
              builder: (context, wunsch, child) => TextButton(
                onPressed: wunsch ? null : () => abbrechenWunsch.value = true,
                child: Text(
                  wunsch ? 'Wird abgebrochen …' : GesamtsicherungTexte.abbrechen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    try {
      return await arbeit(
        (erledigt, gesamt) => stand.value = (erledigt, gesamt),
        () => abbrechenWunsch.value,
      );
    } finally {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      stand.dispose();
      abbrechenWunsch.dispose();
    }
  }

  /// „Gesamtsicherung erstellen …“: Bericht (mit dem letzten Abgleich je
  /// Gerät), Ziel wählen, packen, Prüfsummen vergleichen.
  Future<void> _gesamtsicherungErstellen() async {
    if (_gesamtsicherungOrdner == null) return;
    setState(() => _kgvBusy = true);
    try {
      // Vorher die eigenen Begehungen ablegen, damit nichts fehlt.
      await _begehungenEinmalAbgleichen();
      final g = _gesamtsicherung();
      final bericht = await g.bericht();
      final offen = _begehungenOffen;
      if (!await _gesamtsicherungFrage(
        titel: GesamtsicherungTexte.erstellen,
        text: [
          bericht.text,
          if (offen > 0)
            '$offen ${offen == 1 ? 'Begehung dieses Geräts liegt' : 'Begehungen dieses Geräts liegen'} '
                'noch nicht im Datenordner und ${offen == 1 ? 'fehlt' : 'fehlen'} in der Sicherung.',
        ].join('\n\n'),
        ja: 'Weiter',
        hervorheben: bericht.hatHinweise || offen > 0,
      )) {
        return;
      }
      final mobil = Platform.isIOS || Platform.isAndroid;
      late final String ziel;
      if (mobil) {
        // Auf iPad/iPhone/Android in den Zwischenordner packen und danach
        // über „Teilen“ speichern (Dateien-App, USB-Stick …).
        final tmp = await getTemporaryDirectory();
        final d = Directory('${tmp.path}${Platform.pathSeparator}gesamtsicherung');
        if (!await d.exists()) await d.create(recursive: true);
        ziel = d.path;
      } else {
        final w = await FilePicker.getDirectoryPath(
          dialogTitle: GesamtsicherungTexte.zielWaehlen,
          initialDirectory: await dialogStartOrdner('gesamtsicherung'),
        );
        if (w == null || !mounted) return;
        await dialogOrdnerMerken('gesamtsicherung', w, istOrdner: true);
        ziel = w;
      }
      var imDatenordner = false;
      if (!mobil && g.liegtImDatenordner(ziel)) {
        if (!await _gesamtsicherungFrage(
          titel: GesamtsicherungTexte.erstellen,
          text: GesamtsicherungTexte.zielImDatenordner,
          ja: 'Ja, dort speichern',
        )) {
          return;
        }
        imDatenordner = true;
      }
      final ergebnis = await _gesamtsicherungMitFortschritt(
        GesamtsicherungTexte.sicherungLaeuft,
        (fortschritt, abgebrochen) => g.erstellen(
          ziel,
          imDatenordnerBestaetigt: imDatenordner,
          fortschritt: fortschritt,
          abbrechen: abgebrochen,
        ),
      );
      if (mobil) {
        await _dateiTeilen(ergebnis.datei, mime: 'application/zip');
      }
      if (!mounted) return;
      await _gesamtsicherungFrage(
        titel: GesamtsicherungTexte.fertig,
        text: ergebnis.text,
        ja: 'OK',
        nurOk: true,
      );
    } on GesamtsicherungFehler catch (e) {
      _showMessage(e.text);
    } on SchreibsperreBelegt catch (e) {
      _showMessage('${e.beschreibung} Bitte gleich noch einmal versuchen.');
    } catch (e) {
      _showMessage('Gesamtsicherung fehlgeschlagen: ${_fehlerKlartext(e)}');
    } finally {
      if (mounted) setState(() => _kgvBusy = false);
    }
  }

  // ------------------------------------------------------------------
  // Gerät leeren (svg_datenordner ab 0.13.0, Einstellungen › Sicherungen)
  // ------------------------------------------------------------------

  /// Datenbereich dieser App auf diesem Gerät. iPad, iPhone, Android und Mac
  /// (Sandbox): Application Support und Dokumente der App. Windows und Linux:
  /// Dokumente sind der Benutzerordner – dort nur die eigenen Unterordner.
  Future<GeraetLeeren> _geraetLeerenBauen() async {
    final prefs = await SharedPreferences.getInstance();
    final docs = await getApplicationDocumentsDirectory();
    final t = Platform.pathSeparator;
    final eigenerDokumenteOrdner =
        Platform.isIOS || Platform.isAndroid || Platform.isMacOS;
    return GeraetLeeren(
      app: 'Gartenbegehung',
      appVersion: GartenbegehungApp.appVersion,
      datenbereich: [
        await getApplicationSupportDirectory(),
        if (eigenerDokumenteOrdner)
          docs
        else
          for (final n in const [
            'garden_photos',
            'PDFs',
            'Backups',
            'Vereinslogo',
            'Datenordner',
            'svgcloud',
            'backup_merge_photos',
            'backup_restore_photos',
          ])
            Directory('${docs.path}$t$n'),
      ],
      einstellungen: {for (final k in prefs.getKeys()) k: prefs.get(k)},
      einstellungenLeeren: () async {
        // SVGCloud-Zugang im sicheren Speicher (Schlüsselbund) und Zwischenspeicher
        try {
          await _kgv.cloud.entkoppeln();
        } catch (_) {}
        try {
          await SicherheitsTokenSpeicher().loeschen();
        } catch (_) {}
        // gemerkte Ordnerfreigaben (Mac)
        await ordnerFreigabenVergessen();
        await prefs.clear();
      },
      geschuetzt: [
        if (_kgv.aktiv && !_kgv.istCloud && _kgv.pfad.isNotEmpty) _kgv.pfad,
      ],
      lokalerDatenordner: _kgv.aktiv ? null : _lokalDatenordner?.wurzel,
      geraet: _geraeteName.trim().isEmpty ? null : _geraeteName.trim(),
    );
  }

  /// Ziel der Sicherung vor dem Leeren. Mobil: Zwischenordner (danach über
  /// „Teilen“ speichern). Sonst Ordnerwahl; ein Ordner im Datenbereich der App
  /// wird abgelehnt, weil die Sicherung dort mit gelöscht würde.
  Future<String?> _geraetLeerenZiel(GeraetLeeren g) async {
    if (Platform.isIOS || Platform.isAndroid) {
      final tmp = await getTemporaryDirectory();
      final d = Directory('${tmp.path}${Platform.pathSeparator}geraet_leeren');
      if (!await d.exists()) await d.create(recursive: true);
      return d.path;
    }
    while (true) {
      final w = await FilePicker.getDirectoryPath(
        dialogTitle: GeraetLeerenTexte.zielWaehlen,
        initialDirectory: await dialogStartOrdner('gesamtsicherung'),
      );
      if (w == null || !mounted) return null;
      if (!g.liegtImDatenbereich(w)) return w;
      await _gesamtsicherungFrage(
        titel: 'Gerät leeren',
        text:
            'Dieser Ordner liegt im Datenbereich der App und würde mit geleert. '
            'Bitte einen anderen Ort wählen, am besten einen USB-Stick oder „Downloads“.',
        ja: 'OK',
        nurOk: true,
      );
      if (!mounted) return null;
    }
  }

  /// „Gerät leeren …“: Bericht und Rückfrage, Ziel wählen, Sicherung anlegen
  /// und prüfen, dann Datenbereich und Einstellungen entfernen. Danach sind
  /// keine Aktionen mehr möglich, bis die App neu gestartet ist.
  Future<void> _geraetLeeren() async {
    if (_geraetGeleert || _kgvBusy) return;
    setState(() => _kgvBusy = true);
    var gesperrt = false;
    try {
      final g = await _geraetLeerenBauen();
      final bericht = await g.pruefen();
      if (!mounted) return;
      if (!await _gesamtsicherungFrage(
        titel: 'Gerät leeren',
        text: [
          bericht.text,
          if (_wartendGesamt > 0)
            'Achtung: $_wartendGesamt ${_wartendGesamt == 1 ? 'Begehung oder Protokoll liegt' : 'Begehungen und Protokolle liegen'} '
                'noch nicht im Datenordner und ${_wartendGesamt == 1 ? 'steckt' : 'stecken'} danach nur in der Sicherung. '
                'Besser erst die Verbindung herstellen und übertragen lassen.',
          GeraetLeerenTexte.rueckfrage,
        ].join('\n\n'),
        ja: GeraetLeerenTexte.bestaetigen,
        abbrechenText: GeraetLeerenTexte.abbrechen,
        hervorheben: true,
        rot: true,
      )) {
        return;
      }
      final ziel = await _geraetLeerenZiel(g);
      if (ziel == null || !mounted) return;

      // Ab hier schreibt die App nichts mehr (Speichern, Ablage, Abgleich).
      _geraetGeleert = true;
      gesperrt = true;
      _begehungAblageTimer?.cancel();
      _begehungZaehlTimer?.cancel();
      final e = await _gesamtsicherungMitFortschritt(
        GeraetLeerenTexte.laeuft,
        (fortschritt, abgebrochen) =>
            g.ausfuehren(ziel, bestaetigt: true, fortschritt: fortschritt),
        abbrechbar: false,
      );
      gesperrt = false;
      _verbindungsTimer?.cancel();
      final mobil = Platform.isIOS || Platform.isAndroid;
      if (mobil) await _dateiTeilen(e.sicherung, mime: 'application/zip');
      if (!mounted) return;
      // Kein Schließen: die App muss neu gestartet werden.
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: const Text('Gerät geleert'),
              content: SingleChildScrollView(child: Text(e.text)),
              actions: [
                if (mobil)
                  TextButton(
                    onPressed: () =>
                        _dateiTeilen(e.sicherung, mime: 'application/zip'),
                    child: const Text('Sicherung speichern …'),
                  ),
              ],
            ),
          ),
        ),
      );
    } on GeraetLeerenFehler catch (f) {
      if (gesperrt) _geraetGeleert = false;
      if (mounted) {
        await _gesamtsicherungFrage(
          titel: 'Gerät leeren',
          text: f.text,
          ja: 'OK',
          nurOk: true,
        );
      }
    } catch (e) {
      if (gesperrt) _geraetGeleert = false;
      _showMessage('Gerät leeren fehlgeschlagen: ${_fehlerKlartext(e)}');
    } finally {
      if (mounted && !_geraetGeleert) setState(() => _kgvBusy = false);
    }
  }

  /// „Gesamtsicherung zurückspielen …“: Datei prüfen, Bericht zeigen, nach
  /// Bestätigung zurückspielen, dann neu laden.
  Future<void> _gesamtsicherungZurueckspielen() async {
    if (_gesamtsicherungOrdner == null) return;
    setState(() => _kgvBusy = true);
    var geschafft = false;
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.any,
        dialogTitle: GesamtsicherungTexte.zurueckspielen,
        initialDirectory: await dialogStartOrdner('gesamtsicherung'),
      );
      if (picked.isEmpty || !mounted) return;
      final pfad = picked.single.path;
      if (pfad == null || pfad.isEmpty) return;
      await dialogOrdnerMerken('gesamtsicherung', pfad);
      final prefs = await SharedPreferences.getInstance();
      final kennung = prefs.getString(_vereinKennungSchluessel) ?? '';
      final g = _gesamtsicherung();
      final datei = File(pfad);
      final bericht = await _gesamtsicherungMitFortschritt(
        'Gesamtsicherung wird geprüft …',
        (fortschritt, abgebrochen) => g.zurueckspielenPruefen(
          datei,
          eigeneKennung: kennung,
          fortschritt: fortschritt,
        ),
      );
      if (!bericht.darfWeiter && !bericht.brauchtRueckfrage) {
        await _gesamtsicherungFrage(
          titel: GesamtsicherungTexte.zurueckspielen,
          text: bericht.text,
          ja: 'OK',
          nurOk: true,
        );
        return;
      }
      if (!await _gesamtsicherungFrage(
        titel: GesamtsicherungTexte.zurueckspielen,
        text: '${bericht.text}\n\n${GesamtsicherungTexte.zurueckspielenWarnung}',
        ja: GesamtsicherungTexte.zurueckspielenKnopf,
        rot: true,
      )) {
        return;
      }
      var zweiteBestaetigung = false;
      if (bericht.brauchtRueckfrage) {
        if (!await _gesamtsicherungFrage(
          titel: GesamtsicherungTexte.zurueckspielen,
          text: Gesamtsicherung.rueckfrageText(bericht.verein),
          ja: GesamtsicherungTexte.zurueckspielenKnopf,
          rot: true,
        )) {
          return;
        }
        zweiteBestaetigung = true;
      }
      final ergebnis = await _gesamtsicherungMitFortschritt(
        GesamtsicherungTexte.zurueckspielenLaeuft,
        (fortschritt, abgebrochen) => g.zurueckspielen(
          datei,
          bestaetigt: true,
          rueckfrageBestaetigt: zweiteBestaetigung,
          eigeneKennung: kennung,
          fortschritt: fortschritt,
          abbrechen: abgebrochen,
        ),
      );
      geschafft = true;
      if (ergebnis.vereinskennung.isNotEmpty) {
        await prefs.setString(_vereinKennungSchluessel, ergebnis.vereinskennung);
      }
      // Was im Ordner liegt, hat sich geändert: Ablage-Stand verwerfen. Die
      // Begehungen dieses Geräts werden beim nächsten Abgleich neu abgelegt,
      // Begehungen aus der Sicherung, die hier fehlen, werden übernommen.
      _begehungAbgelegt.clear();
      _fotosAbgelegt.clear();
      await _begehungAbgelegtSpeichern();
      if (mounted) setState(() => _kgvBusy = false);
      if (_kgv.aktiv) await _jetztNeuLaden();
      final uebernommen = await _begehungenAusOrdnerUebernehmen(still: true);
      if (!mounted) return;
      await _gesamtsicherungFrage(
        titel: 'Gesamtsicherung zurückgespielt',
        text: [
          ergebnis.text,
          if (uebernommen.isNotEmpty) 'Begehungen: $uebernommen',
        ].join('\n\n'),
        ja: 'OK',
        nurOk: true,
      );
    } on GesamtsicherungFehler catch (e) {
      _showMessage(e.text);
    } on SchreibsperreBelegt catch (e) {
      _showMessage('${e.beschreibung} Bitte gleich noch einmal versuchen.');
    } catch (e) {
      _showMessage('Zurückspielen fehlgeschlagen: ${_fehlerKlartext(e)}');
    } finally {
      if (!geschafft && mounted) setState(() => _kgvBusy = false);
    }
  }

  /// Zeile unter der Statuszeile: „n Begehungen noch nicht im Datenordner“.
  Widget _buildBegehungenZeile() {
    final hinweis =
        _lokaleKopieSperre.isNotEmpty ? _lokaleKopieSperre : _standHinweis;
    if (!_begehungOrtDa && hinweis.isEmpty) return const SizedBox.shrink();
    final gesamt = _begehungenMitInhalt.length;
    if (hinweis.isNotEmpty) {
      final farbe = Colors.orange.shade800;
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.block, size: 20, color: farbe),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hinweis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: farbe,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (gesamt == 0) return const SizedBox.shrink();
    final offen = _begehungenOffen;
    final text = offen > 0
        ? (offen == 1
              ? '1 Begehung noch nicht $_ablageWort'
              : '$offen Begehungen noch nicht $_ablageWort')
        : (gesamt == 1
              ? 'Die Begehung liegt $_ablageWort'
              : 'Alle $gesamt Begehungen liegen $_ablageWort');
    final farbe = offen > 0 ? Colors.orange.shade800 : const Color(0xFF2E7D32);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(
            offen > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
            size: 20,
            color: farbe,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _begehungAblageFehler.isEmpty
                  ? text
                  : '$text – $_begehungAblageFehler',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: farbe,
              ),
            ),
          ),
        ],
      ),
    );
  }
  bool _protokollAblageLaeuft = false;
  bool _protokollNochmal = false;

  final List<ProtocolSection> _protocolSections = [
    ProtocolSection(
      title: '1. Gesamteindruck der Anlage (Außenbereich)',
      maxPoints: 5,
      items: [
        ProtocolItem(
          label:
              'Eingangsbereich, Vereinsname, Schaukästen und Einfriedung (Außenzaun und/oder Außenhecke)',
          maxPoints: 5,
        ),
      ],
    ),
    ProtocolSection(
      title: '2. Gesamteindruck der Anlage (Innenbereich)',
      maxPoints: 25,
      items: [
        ProtocolItem(
          label:
              'Wegezustand, Begeh- und Befahrbarkeit, Pflegezustand, Gemeinschaftsflächen',
          maxPoints: 5,
        ),
        ProtocolItem(
          label: 'Bänke, Vereinsheim und Vereinslauben',
          maxPoints: 5,
        ),
        ProtocolItem(
          label: 'Einfriedung der Parzellen, Hecken und/oder Zäune',
          maxPoints: 10,
        ),
        ProtocolItem(
          label: 'Lageplan der Gartenanlage vorhanden',
          maxPoints: 5,
        ),
      ],
    ),
    ProtocolSection(
      title: '3. Kleingärtnerische Nutzung gemäß Bundeskleingartengesetz',
      maxPoints: 40,
      items: [
        ProtocolItem(
          label: 'Verwirklichung der Drittelwirtschaft',
          maxPoints: 10,
        ),
        ProtocolItem(label: 'Pflegezustand der Gärten', maxPoints: 10),
        ProtocolItem(
          label: 'Pflegezustand der Gärten bei Leerstand',
          maxPoints: 10,
        ),
        ProtocolItem(
          label: 'Keine Waldbäume und gartenfremde Gehölze in den Parzellen',
          maxPoints: 10,
        ),
      ],
    ),
    ProtocolSection(
      title: '4. Vorstandsarbeit und Vereinsaktivitäten',
      maxPoints: 30,
      items: [
        ProtocolItem(
          label:
              'Teilnahme an SVG-Veranstaltungen innerhalb der letzten 2 Jahre',
          maxPoints: 5,
        ),
        ProtocolItem(
          label:
              'Zahlungsmoral, Termintreue und Meldung innerhalb der letzten 2 Jahre',
          maxPoints: 5,
        ),
        ProtocolItem(
          label: 'Mitgliederversammlungen innerhalb der letzten 2 Jahre',
          maxPoints: 5,
        ),
        ProtocolItem(label: 'Ordnung bei Pachtverträgen', maxPoints: 5),
        ProtocolItem(
          label:
              'Öffentliche Zugängigkeit während der Tagesstunden in der Saison',
          maxPoints: 10,
        ),
      ],
    ),
  ];

  final List<String> _defectFields = const [
    '1/3 Wirtschaft fehlt',
    'Zu hohe Hecke am Weg',
    'Zu hohe Innenhecke',
    'Beete fehlen',
    'Obstbäume fehlen',
    'Waldbäume/ Koniferen vorhanden',
    'Bäume zu hoch',
    'Außenrabatte verwildert',
    'Swimmingpool eingelassen',
    'Rasenfläche zu groß',
    'Garten verwildert',
    'herumliegendes Fallobst vom letzten Jahr',
    'herumliegendes Schnittgut/organische Reste',
    'kein erfolgter Rasenschnitt (kniehoch)',
    'flächige Verunkrautung',
    'Überwuchs von Pflanzen/ Bäume zur Nachbarparzelle',
    'Vermüllung der Parzelle',
    'unzulässige Bebauung und Versiegelung von Flächen',
    'Laubenanbau neu',
    'Solaranlage vorhanden',
    'Invasive Pflanzen vorhanden',
    'flächig mit Wurzelunkräutern verkrautete Gemüsebeete',
    'verkrautete Flächen vor der Parzelle',
    'keine Bewirtschaftung von Gemüsebeeten',
    'blühende und aussamende Wildvegetation (z.B. Baumsämlinge, Wildpflanzen, Unkräuter,….)',
  ];

  @override
  void initState() {
    super.initState();
    _vereinController.addListener(_kopfGeaendert);
    _teilnehmerController.addListener(_kopfGeaendert);
    _teilnehmerController.addListener(() {
      if (!_kopfOhneStempel) _kopfTag = _tagText(DateTime.now());
    });
    _gesamtGaertenController.addListener(_saveData);
    WidgetsBinding.instance.addObserver(this);
    // Fehlt der Datenordner (z. B. VPN aus), schaut die App alle 30 Sekunden
    // selbst nach – ohne dass der Ordner neu gewählt werden muss.
    _verbindungsTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _verbindungNachsehen(),
    );
    final datenGeladen = _meinNameLaden()
        .then((_) => _geraeteKennungLaden())
        .then((_) => _loadSavedData());
    final kgvGeladen = _kgv.laden().then((_) async {
      await _standNeuBewerten();
      await _zuletztGespeichertLaden();
      await _protokollAbgelegtLaden();
      await _begehungAbgelegtLaden();
      await _begehungsjahrLaden();
      await _cloudNachholen();
      await _kgvStatusAktualisieren();
      await _betriebsartPruefen();
    });
    // Sobald Daten und Datenordner bekannt sind: Protokolle fertiger Gärten
    // selbst im Datenordner ablegen (nur neue oder geänderte).
    Future.wait<void>([datenGeladen, kgvGeladen]).then((_) {
      if (mounted) _protokolleAutomatischAblegen();
    });
    _logoEinstellungLaden();
    // Update-Prüfung (nur Android und Windows, höchstens einmal in 24
    // Stunden, im Hintergrund; verzögert den Start nie).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdatePruefung.automatischPruefen(context);
    });
  }

  @override
  void dispose() {
    _verbindungsTimer?.cancel();
    _begehungZaehlTimer?.cancel();
    _begehungAblageTimer?.cancel();
    _vereinController.dispose();
    _teilnehmerController.dispose();
    _gesamtGaertenController.dispose();
    _searchController.dispose();
    _gardenInputController.dispose();
    for (final review in _reviews.values) {
      review.remarkController.dispose();
    }
    _newFieldController.dispose();
    _ordnerPfadController.dispose();
    _meinNameController.dispose();
    _geraeteNameController.dispose();
    _zuletztGespeichert.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Rückkehr in die App: Datenordner oder SVGCloud sind vielleicht wieder
    // erreichbar.
    if (state == AppLifecycleState.resumed) {
      if (!_isLoadingData) _kopfTagespruefung();
      _nachRueckkehr();
    }
  }

  Future<void> _nachRueckkehr() async {
    if (_kgv.aktiv && !_kgvBusy) {
      await _verbindungWiederHerstellen();
    }
    if (mounted) _protokolleAutomatischAblegen();
  }

  GardenReview _ensureReview(String number) {
    final cleaned = _normalizeGardenNumber(number);
    final review = _reviews.putIfAbsent(
      cleaned,
      () => GardenReview(number: cleaned)
        ..id = _geraeteId.isEmpty ? '' : _neueBegehungsId(),
    );
    review.remarkController.removeListener(_saveData);
    review.remarkController.addListener(_saveData);
    return review;
  }

  String _normalizeGardenNumber(String value) {
    return value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  List<String> get _gardenNumbers {
    final list = _reviews.keys.toList();
    list.sort(_compareGardenNumbers);
    return list;
  }

  List<String> get _filteredGardenNumbers {
    final query = _searchController.text.trim().toUpperCase();
    var list = _gardenNumbers;
    if (_nurVorjahrNichtBegangen && _vorjahrDatenDa) {
      list = list.where(_nichtImVorjahrBegangen).toList();
    }
    if (query.isEmpty) return list;
    return list.where((g) => g.contains(query)).toList();
  }

  int get _completedCount => _reviews.values
      .where((review) => review.status == GardenStatus.finished)
      .length;

  List<GardenReview> get _fertigeGaerten =>
      _reviews.values
          .where((review) => review.status == GardenStatus.finished)
          .toList()
        ..sort((a, b) => _compareGardenNumbers(a.number, b.number));

  int get _photoCount =>
      _reviews.values.fold(0, (sum, review) => sum + review.photos.length);

  int get _protocolTotal =>
      _protocolSections.fold(0, (sum, section) => sum + section.totalPoints);

  int get _totalGardensCount {
    final value = int.tryParse(_gesamtGaertenController.text.trim()) ?? 0;
    return value.clamp(0, 700);
  }

  int get _gardensWithDefects => _reviews.values
      .where((review) => review.defects.values.any((v) => v))
      .length;

  int get _gardensWithoutDefects => _reviews.values
      .where((review) => review.checkedWithoutDefects && !review.hasDefects)
      .length;

  double get _defectPercent => _totalGardensCount == 0
      ? 0
      : (_gardensWithDefects / _totalGardensCount) * 100;

  double get _withoutDefectsPercent => _totalGardensCount == 0
      ? 0
      : (_gardensWithoutDefects / _totalGardensCount) * 100;

  /// Prozent mit einer Nachkommastelle und deutschem Komma (06.12.2026,
  /// nach einer Tiefenprüfung). „ohne Mängel“ ergänzt die gerundeten „mit
  /// Mängeln“ genau auf 100 %, wenn jeder Garten in einer der beiden zählt.
  static double _rund1(double v) => (v * 10 + 1e-7).round() / 10;
  String _prozentDe(double v) => _rund1(v).toStringAsFixed(1).replaceAll('.', ',');
  double get _ohneMaengelAnzeige =>
      _totalGardensCount > 0 && _gardensWithDefects + _gardensWithoutDefects == _totalGardensCount
          ? 100 - _rund1(_defectPercent)
          : _withoutDefectsPercent;

  List<String> get _allDefectLabels => [
    ..._defectFields,
    ..._customFields.map((f) => f.label),
  ];

  Map<String, int> get _defectStats {
    final stats = {for (final key in _allDefectLabels) key: 0};
    for (final review in _reviews.values) {
      review.defects.forEach((key, value) {
        if (value && stats.containsKey(key)) {
          stats[key] = (stats[key] ?? 0) + 1;
        }
      });
    }
    return stats;
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Color _statusColor(GardenStatus status) {
    switch (status) {
      case GardenStatus.open:
        return Colors.grey;
      case GardenStatus.inProgress:
        return Colors.orange;
      case GardenStatus.finished:
        return Colors.green;
    }
  }

  String _statusLabel(GardenStatus status) {
    switch (status) {
      case GardenStatus.open:
        return 'offen';
      case GardenStatus.inProgress:
        return 'in Bearbeitung';
      case GardenStatus.finished:
        return 'fertig';
    }
  }

  Widget _buildStatusChip(GardenStatus status) {
    return Chip(
      label: Text(
        _statusLabel(status),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: _statusColor(status),
    );
  }

  int _compareGardenNumbers(String a, String b) {
    final pa = _parseGardenNumber(a);
    final pb = _parseGardenNumber(b);

    final numCompare = pa.number.compareTo(pb.number);
    if (numCompare != 0) return numCompare;

    final suffixCompare = pa.suffix.compareTo(pb.suffix);
    if (suffixCompare != 0) return suffixCompare;

    return a.compareTo(b);
  }

  _GardenNumberParts _parseGardenNumber(String input) {
    final value = _normalizeGardenNumber(input);
    final match = RegExp(r'^(\d+)\s*([A-ZÄÖÜ]*)$').firstMatch(value);

    if (match != null) {
      return _GardenNumberParts(
        number: int.tryParse(match.group(1) ?? '') ?? 999999,
        suffix: match.group(2) ?? '',
      );
    }

    final fallback = RegExp(r'(\d+)').firstMatch(value);
    if (fallback != null) {
      return _GardenNumberParts(
        number: int.tryParse(fallback.group(1) ?? '') ?? 999999,
        suffix: value.replaceAll(RegExp(r'\d'), '').trim(),
      );
    }

    return _GardenNumberParts(number: 999999, suffix: value);
  }

  void _addOrSelectGarden() {
    final input = _normalizeGardenNumber(_gardenInputController.text);
    if (input.isEmpty) return;

    setState(() {
      _selectedGarden = input;
      _ensureReview(input);
      _gardenInputController.clear();
    });
    _saveData();
  }

  Future<void> _loadSavedData() async {
    _isLoadingData = true;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(GartenbegehungApp.storageKey);

    if (raw == null || raw.isEmpty) {
      await _applyDefaultCustomFields(prefs);
      _isLoadingData = false;
      if (mounted) setState(() {});
      return;
    }

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _applyBackupData(data, clearFirst: true);
      if (!data.containsKey('customFields')) {
        await _applyDefaultCustomFields(prefs);
      }
    } catch (e) {
      await prefs.remove(GartenbegehungApp.storageKey);
      if (mounted) {
        setState(() {
          _selectedGarden = '';
        });
      }
      _showMessage('Alte oder fehlerhafte App-Daten wurden zurückgesetzt.');
    } finally {
      _isLoadingData = false;
    }
    await _fotoPfadeReparieren();
    await _begehungsIdsSicherstellen();
    _begehungenVerzoegert();
    _kopfTagespruefung();
  }

  /// Fotos werden mit vollem Pfad gespeichert („…/Documents/garden_photos/…“).
  /// Ändert sich der Pfad des App-Ordners (zum Beispiel auf dem iPad nach einem
  /// Update oder einer Neuinstallation, die den Datenbereich verschiebt), zeigen
  /// die gespeicherten Pfade ins Leere, obwohl die Dateien im neuen App-Ordner
  /// liegen. Hier werden sie über den Dateinamen im aktuellen App-Ordner
  /// wiedergefunden und neu verknüpft. Es wird nichts kopiert oder gelöscht.
  Future<void> _fotoPfadeReparieren() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final t = Platform.pathSeparator;
      final suchordner = <String>[
        '${docs.path}${t}garden_photos',
        '${docs.path}${t}backup_restore_photos',
        '${docs.path}${t}backup_merge_photos',
      ];
      var verknuepft = 0;
      var fehlend = 0;
      for (final review in _reviews.values) {
        for (var i = 0; i < review.photos.length; i++) {
          final pfad = review.photos[i];
          if (_isDataImage(pfad)) continue;
          if (await File(pfad).exists()) continue;
          final name = pfad.split(RegExp(r'[\\/]')).last;
          String? neu;
          for (final ordner in suchordner) {
            final kandidat = '$ordner$t$name';
            if (await File(kandidat).exists()) {
              neu = kandidat;
              break;
            }
          }
          if (neu != null) {
            review.photos[i] = neu;
            verknuepft++;
          } else {
            fehlend++;
          }
        }
      }
      if (verknuepft > 0) {
        await _saveData();
        if (mounted) setState(() {});
      }
      if (verknuepft > 0 || fehlend > 0) {
        _showMessage(
          [
            if (verknuepft > 0) '$verknuepft Foto(s) wieder verknüpft.',
            if (fehlend > 0)
              '$fehlend Foto(s) wurden im App-Ordner nicht gefunden '
                  '(${docs.path}${t}garden_photos).',
          ].join(' '),
        );
      }
    } catch (_) {
      // Die Reparatur ist nur eine Hilfe; der Start darf nie daran scheitern.
    }
  }

  // Standardfelder des Vereins: werden getrennt von den Begehungsdaten
  // gespeichert und überstehen deshalb "Alles zurücksetzen".
  Future<void> _applyDefaultCustomFields(SharedPreferences prefs) async {
    _customFields.clear();
    final raw = prefs.getString(_customFieldDefaultsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final entry in list) {
        final map = entry as Map<String, dynamic>;
        final label = (map['label'] ?? '').toString().trim();
        if (label.isEmpty) continue;
        _customFields.add(
          CustomField(
            id: (map['id'] ?? label).toString(),
            label: label,
            isDefault: true,
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _saveCustomFieldDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    final defaults = _customFields
        .where((f) => f.isDefault && f.label.isNotEmpty)
        .map((f) => {'id': f.id, 'label': f.label})
        .toList();
    await prefs.setString(_customFieldDefaultsKey, jsonEncode(defaults));
  }

  Future<void> _saveData() async {
    if (_isLoadingData || _geraetGeleert) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      GartenbegehungApp.storageKey,
      jsonEncode(_buildBackupData()),
    );
    final jetzt = DateTime.now();
    await prefs.setInt(
      _zuletztGespeichertSchluessel,
      jetzt.millisecondsSinceEpoch,
    );
    if (mounted) {
      _zuletztGespeichert.value = jetzt;
      _begehungenVerzoegert();
    }
  }

  Map<String, dynamic> _buildBackupData({
    Map<String, List<String>>? photoNamesByGarden,
  }) {
    _begehungStempeln();
    return {
      'app': AppConfig.current.sicherungsKennung,
      'datum': _datum.toIso8601String(),
      'verein': _vereinController.text,
      'teilnehmer': _teilnehmerController.text,
      'gesamtGaerten': _totalGardensCount,
      'customFields': _customFields.map((f) => f.toJson()).toList(),
      'selectedGarden': _selectedGarden,
      'kopfTag': _kopfTag,
      'vereinSignatureName': _vereinSignatureName,
      'vereinSignatureDate': _vereinSignatureDate?.toIso8601String(),
      'vereinSignaturePngBase64': _vereinSignatureBytes == null
          ? null
          : base64Encode(_vereinSignatureBytes!),
      'prueferSignatureName': _prueferSignatureName,
      'prueferSignatureDate': _prueferSignatureDate?.toIso8601String(),
      'prueferSignaturePngBase64': _prueferSignatureBytes == null
          ? null
          : base64Encode(_prueferSignatureBytes!),
      'protocolSections': _protocolSections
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
      'reviews': _reviews.values.map((review) {
        final json = review.toJson();
        if (photoNamesByGarden != null) {
          json['photos'] = photoNamesByGarden[review.number] ?? <String>[];
        }
        return json;
      }).toList(),
    };
  }

  void _applyBackupData(Map<String, dynamic> data, {required bool clearFirst}) {
    if (clearFirst) {
      for (final review in _reviews.values) {
        review.remarkController.dispose();
      }
      _reviews.clear();
      _customFields.clear();
    }

    for (final entry in (data['customFields'] as List<dynamic>? ?? [])) {
      final field = CustomField.fromJson(entry as Map<String, dynamic>);
      if (field.label.isEmpty) continue;
      if (_customFields.any((f) => f.label == field.label)) continue;
      _customFields.add(field);
    }

    // Bereits erfasste Begehungen behalten ihre Angaben, bevor die Werte
    // oben durch die der Sicherung ersetzt werden.
    _begehungStempeln(
      verein: _vereinAlt,
      teilnehmer: _teilnehmerAlt,
      datum: _datumAlt,
    );
    _kopfOhneStempel = true;
    _vereinController.text = (data['verein'] as String?) ?? '';
    _teilnehmerController.text = (data['teilnehmer'] as String?) ?? '';
    _kopfOhneStempel = false;

    final gesamtGaertenRaw = data['gesamtGaerten'];
    final gesamtGaerten =
        (int.tryParse(gesamtGaertenRaw?.toString() ?? '') ?? 0).clamp(0, 700);
    _gesamtGaertenController.text = gesamtGaerten == 0 ? '' : '$gesamtGaerten';

    final savedDate = data['datum'] as String?;
    if (savedDate != null && savedDate.isNotEmpty) {
      _datum = DateTime.tryParse(savedDate) ?? _datum;
    }
    _vereinAlt = _vereinController.text.trim();
    _teilnehmerAlt = _teilnehmerController.text.trim();
    _datumAlt = _datum;
    _kopfTag = (data['kopfTag'] as String?) ?? '';

    final rawSelectedGarden = data['selectedGarden'];
    _selectedGarden = _normalizeGardenNumber(
      rawSelectedGarden == null ? '' : rawSelectedGarden.toString(),
    );

    _vereinSignatureName = (data['vereinSignatureName'] as String?) ?? '';
    final vereinSignatureDateRaw = data['vereinSignatureDate'] as String?;
    _vereinSignatureDate =
        vereinSignatureDateRaw == null || vereinSignatureDateRaw.isEmpty
        ? null
        : DateTime.tryParse(vereinSignatureDateRaw);
    final vereinSignatureBase64 = data['vereinSignaturePngBase64'] as String?;
    if (vereinSignatureBase64 == null || vereinSignatureBase64.isEmpty) {
      _vereinSignatureBytes = null;
    } else {
      try {
        _vereinSignatureBytes = base64Decode(vereinSignatureBase64);
      } catch (_) {
        _vereinSignatureBytes = null;
      }
    }

    _prueferSignatureName = (data['prueferSignatureName'] as String?) ?? '';
    final prueferSignatureDateRaw = data['prueferSignatureDate'] as String?;
    _prueferSignatureDate =
        prueferSignatureDateRaw == null || prueferSignatureDateRaw.isEmpty
        ? null
        : DateTime.tryParse(prueferSignatureDateRaw);
    final prueferSignatureBase64 = data['prueferSignaturePngBase64'] as String?;
    if (prueferSignatureBase64 == null || prueferSignatureBase64.isEmpty) {
      _prueferSignatureBytes = null;
    } else {
      try {
        _prueferSignatureBytes = base64Decode(prueferSignatureBase64);
      } catch (_) {
        _prueferSignatureBytes = null;
      }
    }

    // Rückwärtskompatibilität zu alten Backups mit nur einer Unterschrift.
    final oldSignatureBase64 = data['signaturePngBase64'] as String?;
    if (_prueferSignatureBytes == null &&
        oldSignatureBase64 != null &&
        oldSignatureBase64.isNotEmpty) {
      try {
        _prueferSignatureBytes = base64Decode(oldSignatureBase64);
        _prueferSignatureName = (data['signatureName'] as String?) ?? '';
        final oldSignatureDateRaw = data['signatureDate'] as String?;
        _prueferSignatureDate =
            oldSignatureDateRaw == null || oldSignatureDateRaw.isEmpty
            ? null
            : DateTime.tryParse(oldSignatureDateRaw);
      } catch (_) {}
    }

    final protocolData = (data['protocolSections'] as List<dynamic>?) ?? [];
    for (var s = 0; s < _protocolSections.length; s++) {
      if (s >= protocolData.length) break;
      final sectionMap = protocolData[s] as Map<String, dynamic>;
      final itemData = (sectionMap['items'] as List<dynamic>?) ?? [];
      for (var i = 0; i < _protocolSections[s].items.length; i++) {
        if (i >= itemData.length) break;
        final itemMap = itemData[i] as Map<String, dynamic>;
        _protocolSections[s].items[i].currentPoints =
            (itemMap['currentPoints'] as num?)?.toInt() ?? 0;
      }
    }

    final reviewsData = (data['reviews'] as List<dynamic>?) ?? [];
    for (final entry in reviewsData) {
      final review = GardenReview.fromJson(entry as Map<String, dynamic>);
      review.remarkController.addListener(_saveData);
      _reviews[review.number] = review;
    }

    // Ältere Daten ohne eigenes Datum: Begehungen mit Inhalt bekommen das
    // gespeicherte Datum und den gespeicherten Prüfer (wie bisher angezeigt).
    _begehungStempeln();

    if (_selectedGarden.isEmpty && _reviews.isNotEmpty) {
      _selectedGarden = _gardenNumbers.first;
    }

    _syncCustomFieldsFromReviews();
    if (mounted) setState(() {});
  }

  // Zusätzliche Felder, die in importierten Gärten angehakt sind, aber in der
  // Feldliste fehlen, werden ergänzt (so geht beim Einlesen oder
  // Zusammenführen von Backups nichts verloren).
  void _syncCustomFieldsFromReviews() {
    for (final review in _reviews.values) {
      for (final key in review.defects.keys) {
        if (_defectFields.contains(key)) continue;
        if (_customFields.any((f) => f.label == key)) continue;
        _customFields.add(
          CustomField(
            id: '${DateTime.now().microsecondsSinceEpoch}_${_customFields.length}',
            label: key,
          ),
        );
      }
    }
  }

  Future<String?> _askFileName({
    required String initialName,
    required String title,
  }) async {
    final controller = TextEditingController(text: initialName);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Dateiname',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  String _extensionFromPath(String path) => imageExtension(path);

  String _safeFilePart(String value) {
    return value.trim().replaceAll(RegExp(r'[^A-Z0-9a-z_-]+'), '_');
  }

  bool _isDataImage(String value) => isDataImage(value);

  Uint8List? _bytesFromDataImage(String value) => bytesFromDataImage(value);

  Future<Uint8List?> _createBackupZipBytes({
    required Map<String, List<String>> photoNamesByGarden,
  }) async {
    final archive = Archive();

    for (final review in _reviews.values) {
      final names = <String>[];
      var index = 1;

      for (final path in review.photos) {
        Uint8List? bytes;

        if (_isDataImage(path)) {
          bytes = _bytesFromDataImage(path);
        } else {
          try {
            final file = File(path);
            if (!await file.exists()) continue;
            bytes = await file.readAsBytes();
          } catch (_) {
            continue;
          }
        }

        if (bytes == null) continue;

        final ext = _extensionFromPath(path);
        final relativeName =
            'photos/garden_${_safeFilePart(review.number)}_$index$ext';
        archive.addFile(ArchiveFile(relativeName, bytes.length, bytes));
        names.add(relativeName);
        index++;
      }

      photoNamesByGarden[review.number] = names;
    }

    final backupJson = const JsonEncoder.withIndent(
      '  ',
    ).convert(_buildBackupData(photoNamesByGarden: photoNamesByGarden));
    final backupBytes = utf8.encode(backupJson);
    archive.addFile(
      ArchiveFile('backup.json', backupBytes.length, backupBytes),
    );

    final zipped = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipped);
  }

  /// Ordner „Backups“ in den Dokumenten der App: Jedes mit der App erstellte
  /// Backup wird dort zusätzlich abgelegt, damit es in der Liste unter
  /// „Einstellungen“ steht und sich teilen oder zusammenführen lässt. Der
  /// Ordner bleibt auch bei „Alles zurücksetzen“ erhalten.
  Future<Directory> _backupOrdner() async {
    final docs = await getApplicationDocumentsDirectory();
    final ordner = Directory('${docs.path}${Platform.pathSeparator}Backups');
    if (!await ordner.exists()) await ordner.create(recursive: true);
    return ordner;
  }

  /// Neue Sicherungen enden auf „.svgsicherung“ (verschlüsselt, gemeinsames
  /// Verfahren aller Apps); ältere Sicherungen (ZIP) bleiben les- und
  /// einspielbar.
  static bool _istSicherungsDatei(String pfad) {
    final p = pfad.toLowerCase();
    return p.endsWith('.svgsicherung') || p.endsWith('.zip');
  }

  Future<List<File>> _backupsLaden() async {
    final ordner = await _backupOrdner();
    final dateien = <File>[];
    await for (final e in ordner.list(followLinks: false)) {
      if (e is File && _istSicherungsDatei(e.path)) dateien.add(e);
    }
    dateien.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return dateien;
  }

  static String _dateiName(File datei) =>
      datei.path.split(Platform.pathSeparator).last;

  static String _groesseText(int bytes) {
    if (bytes < 1024) return '$bytes Byte';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  /// Legt die Sicherung im App-Ordner ab; gibt es den Namen schon, wird „_2“,
  /// „_3“ … angehängt (nie überschreiben).
  Future<File> _backupAblegen(Uint8List bytes, String name) async {
    final ordner = await _backupOrdner();
    return _dateiOhneUeberschreiben(ordner, name, bytes);
  }

  Future<File> _dateiOhneUeberschreiben(
    Directory ordner,
    String name,
    Uint8List bytes,
  ) async {
    final punkt = name.lastIndexOf('.');
    final basis = punkt > 0 ? name.substring(0, punkt) : name;
    final endung = punkt > 0 ? name.substring(punkt) : '';
    var ziel = File('${ordner.path}${Platform.pathSeparator}$basis$endung');
    var nr = 2;
    while (await ziel.exists()) {
      ziel = File('${ordner.path}${Platform.pathSeparator}${basis}_$nr$endung');
      nr++;
    }
    await ziel.writeAsBytes(bytes, flush: true);
    return ziel;
  }

  /// Ist ein Datenordner oder die SVGCloud verbunden, liegt die Sicherung
  /// zusätzlich unter backups/gartenbegehung/, mit demselben Namen und
  /// derselben Endung. Still, ohne Rückfrage: nur wenn der Ordner erreichbar
  /// ist bzw. die SVGCloud antwortet und der Verein stimmt. Rückgabe: [ort]
  /// („Datenordner“ oder „SVGCloud“), wo die Kopie liegt; [grund], warum sie
  /// nicht abgelegt werden konnte (Ablehnung, zu groß, nicht erreichbar).
  /// Ohne verbundenen Speicherort sind beide null.
  Future<({String? ort, String? grund})> _sicherungInDatenordner(
    Uint8List bytes,
    String name,
  ) async {
    if (!_kgv.aktiv) return (ort: null, grund: null);
    final cloud = _kgv.istCloud;
    try {
      if (!await _ablageBereit()) {
        return (
          ort: null,
          grund: _lokaleKopieSperre.isNotEmpty
              ? _lokaleKopieSperre
              : cloud
              ? 'Die SVGCloud ist gerade nicht erreichbar oder gehört zu einem anderen Verein.'
              : 'Der Datenordner ist gerade nicht erreichbar oder gehört zu einem anderen Verein.',
        );
      }
      if (cloud) {
        await _kgv.cloud.sicherungAblegen(bytes, name);
        return (ort: 'SVGCloud', grund: null);
      }
      final ordner = _kgv.ordner!;
      final ziel = Directory(ordner.pfad(['backups', 'gartenbegehung']));
      await ziel.create(recursive: true);
      await _dateiOhneUeberschreiben(ziel, name, bytes);
      return (ort: 'Datenordner', grund: null);
    } catch (e) {
      return (ort: null, grund: cloud ? cloudFehlerText(e) : _fehlerKlartext(e));
    }
  }

  /// Vereinsprüfung ohne Rückfragen (für automatische Abläufe): true nur,
  /// wenn der Ordner leer ist oder zum eigenen Verein gehört.
  ///
  /// Mit [schreiben] (Vorgabe) gilt zusätzlich: Die lokalen Daten dieses
  /// Geräts dürfen nur in den Ordner fließen, wenn ihre Vereinskennung zur
  /// Kennung des Ordners passt ([_lokaleKopieFreigabe]). Zum reinen Lesen
  /// (aus dem Ordner auf dieses Gerät) genügt die Vereinsprüfung.
  Future<bool> _vereinPruefenStill(
    Datenordner ordner, {
    bool schreiben = true,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ergebnis = await VereinsPruefung.pruefen(
        ordner,
        eigenerVereinsname: _vereinController.text.trim(),
        eigeneKennung: prefs.getString(_vereinKennungSchluessel) ?? '',
      );
      if (!ergebnis.darfWeiter) return false;
      return !schreiben || await _lokaleKopieFreigabe(ergebnis);
    } catch (_) {
      return false;
    }
  }

  /// Wie [_vereinPruefenStill], für die SVGCloud.
  Future<bool> _vereinPruefenCloudStill({bool schreiben = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ergebnis = await _kgv.cloud.vereinPruefen(
        eigenerVereinsname: _vereinController.text.trim(),
        eigeneKennung: prefs.getString(_vereinKennungSchluessel) ?? '',
      );
      if (!ergebnis.darfWeiter) return false;
      return !schreiben || await _lokaleKopieFreigabe(ergebnis);
    } catch (_) {
      return false;
    }
  }

  /// true, wenn jetzt Dateien im gemeinsamen Speicherort abgelegt werden
  /// dürfen: Datenordner erreichbar bzw. SVGCloud gekoppelt, und der Verein
  /// stimmt (ohne Rückfragen, für automatische Abläufe).
  ///
  /// [schreiben] = false: nur lesen (z. B. Begehungen aus dem Ordner holen);
  /// dann entfällt die Kennungs-Sperre der lokalen Daten.
  Future<bool> _ablageBereit({bool schreiben = true}) async {
    if (_geraetGeleert) return false;
    try {
      if (_kgv.istCloud) {
        return await _kgv.cloud.gekoppelt() &&
            await _vereinPruefenCloudStill(schreiben: schreiben);
      }
      final o = _kgv.ordner;
      return o != null &&
          await o.erreichbar() &&
          await _vereinPruefenStill(o, schreiben: schreiben);
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------------------------
  // Lokale Daten fließen nie in einen fremden Datenordner (ab 4.3.2)
  // ------------------------------------------------------------------

  static const String _lokaleKennungSchluessel = 'lokale_kopie_kennung_v1';
  static const String _standMigriert = 'lokaler_stand_mig_v1';

  /// Stempel und Lesekopie dieses Geräts (svg_datenordner ab 0.14.0): mit
  /// welchem Ordner und Verein der Stand der App zuletzt abgeglichen wurde.
  LokalerStand? _lokalerStandObj;

  Future<LokalerStand> _stand() async {
    return _lokalerStandObj ??= LokalerStand(
      await getApplicationSupportDirectory(),
      app: 'Gartenbegehung',
    );
  }

  /// Ort des gerade gewählten gemeinsamen Ordners (für Stempel und Vergleich).
  String _standOrt() => _kgv.istCloud
      ? LokalerStand.ortVonCloud(_kgv.cloud.ordnerName)
      : LokalerStand.ortVonOrdner(_kgv.pfad);

  /// Gesetzt, solange lokale Daten wegen fehlender oder abweichender
  /// Vereinskennung nicht in den Ordner geschrieben werden (Hinweis in der
  /// Begehungen-Zeile und in Meldungen).
  String _lokaleKopieSperre = '';

  /// Dauerhafter Hinweis (bis zum Neustart): Stand beiseitegelegt oder
  /// gemeinsamer Betrieb ohne gewählten Ordner.
  String _standHinweis = '';

  /// false, wenn der lokale Datenordner nicht mehr benutzt werden darf (nach
  /// dem Umzug in einen gemeinsamen Ordner: nie Rückfall auf ihn).
  bool _lokalerOrdnerErlaubt = true;

  /// Nach dem Beiseitelegen: der Stand des Ordners muss noch geladen werden,
  /// sobald der Ordner aktiv ist.
  bool _ordnerNeuLadenOffen = false;
  bool _standVerwerfenLaeuft = false;

  static const String _sperreOrdnerLeer =
      'Der Datenordner ist noch leer. Die Begehungen auf diesem Gerät werden '
      'erst abgelegt, wenn Sie unter „Ordner auswählen“ entschieden haben, ob '
      'sie der Erstbestand sein sollen.';

  static const String _grundLeerBeginnen =
      'Beim Verbinden mit dem leeren Datenordner wurde „Nein, leer beginnen“ '
      'gewählt.';

  void _lokaleKopieSperreSetzen(String text) {
    if (_lokaleKopieSperre == text) return;
    _lokaleKopieSperre = text;
    if (mounted) setState(() {});
  }

  /// Einmalig beim ersten Start dieser Version: Ein Gerät, das schon mit einem
  /// Verein verbunden war, bekommt den Stempel aus seiner gemerkten Kennung
  /// (sonst würde sein Stand beim nächsten Schreiben beiseitegelegt). Danach
  /// wird nie wieder aus der gemerkten Kennung gestempelt (ein Beitritt
  /// würde sonst Altlasten freigeben).
  Future<void> _standMigrieren(SharedPreferences prefs) async {
    if (prefs.getBool(_standMigriert) ?? false) return;
    try {
      final stand = await _stand();
      if (await stand.lesen() == null) {
        var alt = (prefs.getString(_lokaleKennungSchluessel) ?? '').trim();
        if (alt.isEmpty) {
          alt = (prefs.getString(_vereinKennungSchluessel) ?? '').trim();
        }
        if (alt.isNotEmpty) {
          await stand.stempeln(
            ort: _kgv.aktiv ? _standOrt() : '',
            kennung: alt,
            verein: _vereinController.text.trim(),
            betriebsart: _kgv.aktiv ? 'gemeinsam' : null,
          );
        }
      }
      await prefs.setBool(_standMigriert, true);
    } catch (_) {
      // beim nächsten Aufruf noch einmal
    }
  }

  /// Betriebsart bewerten: Darf der lokale Ordner benutzt werden? Gilt der
  /// gemeinsame Betrieb, ist aber kein Ordner gewählt (Einstellung verloren),
  /// arbeitet die App nicht stillschweigend lokal weiter. Erfasst werden
  /// Begehungen trotzdem (sie liegen auf dem Gerät und werden nachgereicht).
  Future<void> _standNeuBewerten() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _standMigrieren(prefs);
      final s = await _stand();
      final weise = await s.arbeitsweise(
        gemeinsamGewaehlt: _kgv.aktiv,
        erreichbar: true,
        standVorhanden: false,
      );
      final darf = await s.darfLokalenOrdnerBenutzen(
        _lokalDatenordner?.wurzel ?? '',
      );
      // Gemeinsamer Betrieb vermerkt, aber kein Ordner gewählt: nicht lokal
      // weiterarbeiten (offline kommt hier nur mit gewähltem Ordner vor).
      final ohneOrdner =
          weise == Arbeitsweise.offline || weise == Arbeitsweise.keinStand;
      if (!mounted) return;
      setState(() {
        _lokalerOrdnerErlaubt = darf && !ohneOrdner;
        if (ohneOrdner) {
          _standHinweis = LokalerStandTexte.keinStand;
        } else if (_standHinweis == LokalerStandTexte.keinStand) {
          _standHinweis = '';
        }
      });
    } catch (_) {}
  }

  /// true, wenn auf diesem Gerät nichts liegt, was in einen Ordner fließen
  /// könnte: keine Begehung mit Inhalt, keine zusätzlichen Felder, kein
  /// eigenes Vereinslogo.
  Future<bool> _lokaleKopieLeer() async {
    if (_reviews.values.any((r) => r.hasContent)) return false;
    if (_customFields.isNotEmpty) return false;
    for (final e in _logoEndungen) {
      final f = await _eigenesLogoDatei(e);
      if (await f.exists()) return false;
    }
    return true;
  }

  /// Darf der Stand dieses Geräts in den Ordner mit diesem Prüfergebnis
  /// geschrieben werden? Der Stempel des Geräts ([LokalerStand]) muss zur
  /// Kennung des Ordners passen. Sonst gewinnt der Ordner: nichts wird
  /// geschrieben, der Stand des Geräts bleibt unberührt, bis er unter
  /// „Ordner auswählen“ bewusst übernommen oder beiseitegelegt wird.
  Future<bool> _lokaleKopieFreigabe(VereinsErgebnis erg) async {
    final prefs = await SharedPreferences.getInstance();
    await _standMigrieren(prefs);
    final stand = await _stand();
    final ort = _standOrt();
    final k = (erg.imOrdner?.kennung ?? '').trim();
    final name = _vereinController.text.trim();
    if (await _lokaleKopieLeer()) {
      // Nichts zu schützen: ab jetzt gehört der (leere) Bestand zu diesem Ordner.
      final s = await stand.lesen();
      if (k.isNotEmpty && (s == null || s.kennung != k || s.ort != ort)) {
        await stand.stempeln(
          ort: ort,
          kennung: k,
          verein: name,
          betriebsart: 'gemeinsam',
        );
      }
      _lokaleKopieSperreSetzen('');
      return true;
    }
    final p = await stand.pruefen(
      ort: ort,
      kennungImOrdner: erg.imOrdner,
      ordnerHatDaten: erg.status != VereinsStatus.ordnerLeer,
    );
    switch (p.status) {
      case SchreibStatus.erlaubt:
        if (p.neuStempeln && k.isNotEmpty) {
          await stand.stempeln(ort: ort, kennung: k, verein: name);
        }
        _lokaleKopieSperreSetzen('');
        return true;
      case SchreibStatus.nichtPruefbar:
        _lokaleKopieSperreSetzen('${p.grund} Es wird nichts geschrieben.');
        return false;
      case SchreibStatus.verweigert:
        _lokaleKopieSperreSetzen(
          k.isEmpty && erg.status == VereinsStatus.ordnerLeer
              ? _sperreOrdnerLeer
              : '${p.grund} Nichts wurde in den Datenordner geschrieben. '
                    'Bitte unter „Einstellungen“ › „Ordnerwahl“ den Ordner '
                    'neu verbinden; dort entscheiden Sie, ob die Begehungen '
                    'auf diesem Gerät mitgenommen oder beiseitegelegt werden.',
        );
        return false;
    }
  }

  /// Ordner und Stempel zusammenbringen: Beim ersten Verbinden mit einem
  /// gemeinsamen Ordner gilt der bisherige lokale Datenordner als getrennt
  /// (nie Rückfall), danach genügt das Stempeln.
  Future<void> _standZuordnen(
    LokalerStand stand,
    String ort,
    String kennung,
    String name,
    String anzeigeOrt,
  ) async {
    final alt = await stand.lesen();
    if (alt?.betriebsart != 'gemeinsam') {
      await stand.umzugAbgeschlossen(
        ort: ort,
        kennung: kennung,
        verein: name,
        alterLokalerOrdner: _lokalDatenordner?.wurzel,
        anzeigeOrt: anzeigeOrt,
      );
    } else {
      await stand.stempeln(ort: ort, kennung: kennung, verein: name);
    }
  }

  /// Nach erfolgreicher Vereinsprüfung (mit Rückfragen) und angelegter
  /// Kennung: Der Stand dieses Geräts gehört zum Ordner (leer, Erstbestand
  /// bestätigt, Stempel passt, bewusst mitgenommen) oder wird beiseitegelegt.
  Future<void> _standNachVerbinden({
    required String standOrt,
    required String kennung,
    required VereinsErgebnis ergebnis,
    required bool erstbestand,
    required bool cloud,
  }) async {
    try {
      final stand = await _stand();
      final name = _vereinController.text.trim();
      final anzeige = cloud ? 'der SVGCloud' : 'dem gemeinsamen Datenordner';
      Future<void> zuordnen() =>
          _standZuordnen(stand, standOrt, kennung, name, anzeige);
      Future<void> verwerfen(String grund) => _lokalenStandVerwerfen(
        grund: grund,
        standOrt: standOrt,
        kennung: kennung,
        name: name,
        anzeigeOrt: anzeige,
      );
      if (await _lokaleKopieLeer() || erstbestand) {
        await zuordnen();
        _lokaleKopieSperreSetzen('');
        return;
      }
      if (ergebnis.status == VereinsStatus.ordnerLeer) {
        // „Nein, leer beginnen“: Stand sichern und entfernen.
        await verwerfen(_grundLeerBeginnen);
        return;
      }
      final p = await stand.pruefen(
        ort: standOrt,
        kennungImOrdner: Vereinskennung(
          name: name,
          kennung: kennung,
          angelegtAm: DateTime.now(),
        ),
        ordnerHatDaten: true,
      );
      switch (p.status) {
        case SchreibStatus.erlaubt:
          await zuordnen();
          _lokaleKopieSperreSetzen('');
        case SchreibStatus.nichtPruefbar:
          _lokaleKopieSperreSetzen('${p.grund} Es wird nichts geschrieben.');
        case SchreibStatus.verweigert:
          final alt = await stand.lesen();
          final fremd =
              (alt?.kennung ?? '').trim().isNotEmpty &&
              alt!.kennung.trim() != kennung;
          final wahl = await _standFrage(p.grund, fremd: fremd);
          if (wahl == 'mitnehmen') {
            await zuordnen();
            _lokaleKopieSperreSetzen('');
          } else if (wahl == 'verwerfen') {
            await verwerfen(p.grund);
          } else {
            _lokaleKopieSperreSetzen(
              '${p.grund} Nichts wird in den Datenordner geschrieben, bis '
              'Sie unter „Ordner auswählen“ entscheiden.',
            );
          }
      }
    } catch (_) {
      // Zuordnung nicht möglich: nichts wird geschrieben (kein Stempel).
    }
  }

  /// Rückfrage, wenn der Stand dieses Geräts nicht zum Ordner passt.
  Future<String?> _standFrage(String grund, {required bool fremd}) {
    final anzahl = _reviews.values.where((r) => r.hasContent).length;
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Stand dieses Geräts passt nicht zum Ordner'),
        content: SingleChildScrollView(
          child: Text(
            '$grund\n\n'
            'Auf diesem Gerät liegen $anzahl '
            '${anzahl == 1 ? 'Begehung' : 'Begehungen'} (mit Inhalt), '
            'Standardfelder oder ein eigenes Logo.\n\n'
            '„Beiseitelegen und Ordner laden“ sichert den Stand dieses Geräts '
            'im Datenbereich der App unter backups/verworfene_lokale_kopie/, '
            'leert die Begehungen hier und lädt den Stand des Ordners.'
            '${fremd ? '' : '\n\n„Mitnehmen“ nur, wenn diese Begehungen wirklich zu diesem Verein gehören: Sie werden dann in den Ordner abgelegt.'}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          if (!fremd)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'mitnehmen'),
              child: const Text('Mitnehmen'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'verwerfen'),
            child: const Text('Beiseitelegen und Ordner laden'),
          ),
        ],
      ),
    );
  }

  /// Legt den Stand dieses Geräts beiseite (Sicherung als JSON unter
  /// backups/verworfene_lokale_kopie/), leert Begehungen, Standardfelder und
  /// eigenes Logo, stempelt den Ordner und lädt dessen Stand. Scheitert die
  /// Sicherung, bleibt alles unverändert.
  Future<void> _lokalenStandVerwerfen({
    required String grund,
    required String standOrt,
    required String kennung,
    required String name,
    required String anzeigeOrt,
  }) async {
    if (_standVerwerfenLaeuft) return;
    _standVerwerfenLaeuft = true;
    try {
      final stand = await _stand();
      final File ablage;
      try {
        ablage = await stand.verwerfen(
          utf8.encode(jsonEncode(_buildBackupData())),
          grund: grund,
        );
      } catch (e) {
        _lokaleKopieSperreSetzen(
          'Der Stand dieses Geräts konnte nicht beiseitegelegt werden ($e). '
          'Es wurde nichts geändert und nichts in den Ordner geschrieben.',
        );
        return;
      }
      await _resetAllData();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_customFieldDefaultsKey);
      _customFields.clear();
      for (final e in _logoEndungen) {
        try {
          final f = await _eigenesLogoDatei(e);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
      if (name.isNotEmpty) _vereinController.text = name;
      await _saveData();
      await _standZuordnen(stand, standOrt, kennung, name, anzeigeOrt);
      _ordnerNeuLadenOffen = true;
      _lokaleKopieSperreSetzen('');
      if (mounted) {
        setState(() {
          _standHinweis = LokalerStandTexte.verworfen(
            grund,
            ablage: ablage.path,
            ordnerNeuGeladen: true,
          );
        });
      }
      _showMessage(LokalerStandTexte.kurz);
      if (_kgv.aktiv && _standOrt() == standOrt) await _nachVerbindenNeuLaden();
    } finally {
      _standVerwerfenLaeuft = false;
    }
  }

  /// Nach dem Beiseitelegen: den Stand des (jetzt aktiven) Ordners laden.
  Future<void> _nachVerbindenNeuLaden() async {
    if (!_ordnerNeuLadenOffen || !_kgv.aktiv || !mounted) return;
    _ordnerNeuLadenOffen = false;
    await _begehungenAusOrdnerUebernehmen(still: true);
  }

  /// Ausdrückliche Wahl „Nur auf diesem Gerät“ (oder „Ordner trennen“): ab
  /// jetzt lokaler Betrieb. Die Kennung des früheren Vereins bleibt am Stand
  /// des Geräts, damit er nicht in den Ordner eines anderen Vereins fließt.
  Future<void> _standAufLokalUmstellen({String? kennung}) async {
    try {
      final s = await _stand();
      final alt = await s.lesen();
      await s.aufLokalUmgestellt(
        ort: LokalerStand.ortVonOrdner(_lokalDatenordner?.wurzel ?? ''),
        kennung: kennung ?? alt?.kennung ?? '',
        verein: alt?.verein ?? _vereinController.text.trim(),
      );
    } catch (_) {}
    await _standNeuBewerten();
  }

  /// Passwort für eine neue Sicherung (zweimal, mindestens 8 Zeichen).
  Future<String?> _sicherungPasswortNeu() async {
    final p1 = TextEditingController();
    final p2 = TextEditingController();
    String? fehler;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDlg) => AlertDialog(
          title: const Text('Sicherung erstellen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: p1,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Passwort der Sicherung (mindestens 8 Zeichen)',
                ),
              ),
              TextField(
                controller: p2,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Passwort wiederholen',
                  errorText: fehler,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Die Sicherung wird verschlüsselt. Bitte das Passwort gut '
                'aufbewahren – ohne Passwort lässt sie sich nicht einspielen.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () {
                final a = p1.text.trim();
                final b = p2.text.trim();
                if (a.length < SvgSicherung.mindestLaenge) {
                  setDlg(
                    () => fehler =
                        'Mindestens ${SvgSicherung.mindestLaenge} Zeichen.',
                  );
                  return;
                }
                if (a != b) {
                  setDlg(() => fehler = 'Die Passwörter sind nicht gleich.');
                  return;
                }
                Navigator.of(dialogContext).pop(a);
              },
              child: const Text('Weiter'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _sicherungPasswortFragen(String dateiname) async {
    final pass = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sicherung einspielen'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dateiname.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(dateiname, style: const TextStyle(fontSize: 12)),
              ),
            TextField(
              controller: pass,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Passwort der Sicherung',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(pass.text.trim()),
            child: const Text('Öffnen'),
          ),
        ],
      ),
    );
  }

  /// Öffnet eine Sicherung: verschlüsselte Dateien (SvgSicherung) mit
  /// Passwort, ältere ZIP-Dateien unverändert. null = abgebrochen oder
  /// nicht lesbar.
  Future<Uint8List?> _sicherungOeffnen(Uint8List bytes, {String name = ''}) async {
    if (!SvgSicherung.istSicherung(bytes)) return bytes;
    while (mounted) {
      final pw = await _sicherungPasswortFragen(name);
      if (pw == null) return null;
      try {
        return await SvgSicherung.entschluesseln(bytes, pw);
      } on SicherungPasswortFalsch {
        _showMessage('Das Passwort ist falsch. Bitte noch einmal versuchen.');
      } catch (e) {
        _showMessage('Die Sicherung konnte nicht geöffnet werden: $e');
        return null;
      }
    }
    return null;
  }

  /// Öffnet das Teilen-Fenster des Geräts (AirDrop, Mail, Teams, „In Dateien
  /// sichern“ …).
  Future<void> _backupTeilen(File datei) =>
      _dateiTeilen(datei, mime: 'application/octet-stream');

  /// Teilen für Backups (ZIP) und PDFs.
  Future<void> _dateiTeilen(File datei, {required String mime}) async {
    try {
      final box = context.findRenderObject() as RenderBox?;
      final ursprung = (box != null && box.hasSize)
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(datei.path, mimeType: mime)],
          subject: '${_dateiName(datei)} – ${GartenbegehungApp.appTitle}',
          text: '${_dateiName(datei)} – ${GartenbegehungApp.appTitle}',
          sharePositionOrigin: ursprung,
        ),
      );
    } catch (e) {
      _showMessage(
        'Teilen ist auf diesem Gerät nicht möglich ($e).',
      );
    }
  }

  /// Speichern an einem frei gewählten Ort (Systemdialog).
  Future<void> _backupSpeichernUnter(Uint8List bytes, String name) async {
    try {
      // Android öffnet damit den Systemdialog „Speichern unter“ (z. B.
      // Interner Speicher, Downloads, SD-Karte oder eine Cloud-App).
      // Unter Windows liefert file_picker den ausgewählten Dateipfad zurück;
      // dort muss die Datei anschließend selbst geschrieben werden.
      final selectedPath = await FilePicker.saveFile(
        dialogTitle: 'Sicherung speichern',
        fileName: name,
        type: FileType.any,
        bytes: bytes,
        initialDirectory: await dialogStartOrdner('backup'),
      );

      if (selectedPath == null) return;
      await dialogOrdnerMerkenUri('backup', selectedPath);

      if (!Platform.isAndroid && !Platform.isIOS) {
        await File.fromUri(selectedPath).writeAsBytes(bytes, flush: true);
      }

      _showMessage('Sicherung wurde gespeichert.');
    } catch (e) {
      _showMessage('Fehler beim Speichern: $e');
    }
  }

  Future<void> _exportBackupZip() async {
    try {
      final passwort = await _sicherungPasswortNeu();
      if (passwort == null || !mounted) return;
      final defaultName =
          '${AppConfig.current.backupFilePrefix}_Sicherung_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.svgsicherung';
      final chosenName = await _askFileName(
        initialName: defaultName,
        title: 'Dateiname der Sicherung wählen',
      );
      if (chosenName == null || chosenName.isEmpty) return;

      final safeName = chosenName.toLowerCase().endsWith('.svgsicherung')
          ? chosenName
          : '$chosenName.svgsicherung';

      final photoNamesByGarden = <String, List<String>>{};
      final zipped = await _createBackupZipBytes(
        photoNamesByGarden: photoNamesByGarden,
      );

      if (zipped == null) {
        _showMessage('Sicherung konnte nicht erstellt werden.');
        return;
      }

      // Gemeinsames Verfahren aller Apps (svg_datenordner SvgSicherung):
      // AES-256-GCM, Schlüssel aus dem Passwort.
      final bytes = await SvgSicherung.verschluesseln(
        zipped,
        passwort,
        app: 'Gartenbegehung',
      );
      File? kopie;
      try {
        kopie = await _backupAblegen(bytes, safeName);
      } catch (_) {
        kopie = null;
      }
      if (mounted) setState(() => _backupListeStand++);

      if (kopie == null) {
        // Ablage im App-Ordner nicht möglich: wie bisher „Speichern unter“
        await _backupSpeichernUnter(bytes, safeName);
        return;
      }
      final imDatenordner = await _sicherungInDatenordner(
        bytes,
        _dateiName(kopie),
      );
      if (!mounted) return;
      final ablage = kopie;
      final aktion = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sicherung erstellt'),
          content: Text(
            '„${_dateiName(ablage)}“ (${_groesseText(bytes.length)}) steht jetzt '
            'unter „Einstellungen“ in der Liste „Sicherungen auf diesem Gerät“.'
            '${imDatenordner.ort != null ? '\n\nEine Kopie liegt auch in der Ablage „${imDatenordner.ort}“ (backups › gartenbegehung).' : (imDatenordner.grund != null ? '\n\nSicherung auf diesem Gerät gespeichert, aber nicht ${_kgv.istCloud ? 'in der SVGCloud' : 'im Datenordner'} abgelegt: ${imDatenordner.grund}' : '')}'
            '\n\nMöchtest du sie an ein anderes Gerät senden oder an einem Ort deiner '
            'Wahl speichern?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('fertig'),
              child: const Text('Fertig'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop('speichern'),
              child: const Text('Speichern unter …'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop('teilen'),
              icon: const Icon(Icons.ios_share),
              label: const Text('Teilen'),
            ),
          ],
        ),
      );
      if (aktion == 'teilen') {
        await _backupTeilen(ablage);
      } else if (aktion == 'speichern') {
        await _backupSpeichernUnter(bytes, _dateiName(ablage));
      }
    } catch (e) {
      _showMessage('Fehler bei der Sicherung: $e');
    }
  }

  /// Wählt eine Sicherung zum Einspielen oder Zusammenführen. SVGCloud: erst
  /// die Liste „Aus dem Datenordner wählen“ (backups/gartenbegehung), darunter
  /// „Andere Datei vom Gerät …“. Sonst der Systemdialog, der im zuletzt
  /// benutzten Ordner startet (ohne gemerkten Ordner: <Datenordner>/backups/
  /// gartenbegehung, sonst Downloads).
  Future<({Uint8List bytes, String name})?> _sicherungWaehlen(
    String titel,
  ) async {
    if (_kgv.istCloud) {
      var liste = <CloudDatei>[];
      try {
        liste = await _kgv.cloud.sicherungen().timeout(
          const Duration(seconds: 15),
        );
      } catch (_) {}
      if (!mounted) return null;
      if (liste.isNotEmpty) {
        final df = DateFormat('dd.MM.yyyy HH:mm');
        final wahl = await showDialog<Object>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: const Text('Aus dem Datenordner wählen'),
            children: [
              for (final d in liste)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, d),
                  child: Text(
                    '${d.pfad.split('/').last}'
                    '${d.geaendert == null ? '' : '\n${df.format(d.geaendert!.toLocal())}'}',
                  ),
                ),
              const Divider(),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, 'geraet'),
                child: const Text('Andere Datei vom Gerät …'),
              ),
            ],
          ),
        );
        if (wahl == null) return null;
        if (wahl is CloudDatei) {
          try {
            final b = await _kgv.cloud.dateiLaden(wahl);
            return (bytes: b, name: wahl.pfad.split('/').last);
          } catch (e) {
            _showMessage('Die Sicherung konnte nicht geladen werden ($e).');
            return null;
          }
        }
      }
    }
    final picked = await FilePicker.pickFiles(
      type: FileType.any,
      dialogTitle: titel,
      initialDirectory: await dialogStartOrdner('backup'),
    );
    if (picked.isEmpty) return null;
    final datei = picked.single;
    await dialogOrdnerMerken('backup', datei.path);
    return (bytes: await datei.readAsBytes(), name: datei.name);
  }

  /// [bytes] gesetzt: Sicherung aus der Liste „Sicherungen auf diesem Gerät“,
  /// sonst Dateiauswahl.
  Future<void> _importBackupZip({Uint8List? bytes}) async {
    try {
      Uint8List fileBytes;
      if (bytes != null) {
        fileBytes = bytes;
      } else {
        final wahl = await _sicherungWaehlen('Sicherung auswählen');
        if (wahl == null) return;
        fileBytes = wahl.bytes;
      }

      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sicherung einspielen?'),
          content: const Text(
            'Die aktuellen Daten in der App werden durch den Inhalt der Sicherung ersetzt.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Einspielen'),
            ),
          ],
        ),
      );
      if (confirm != true) return;

      final zipBytes = await _sicherungOeffnen(fileBytes);
      if (zipBytes == null) return;
      final archive = ZipDecoder().decodeBytes(zipBytes);
      ArchiveFile? jsonFile;
      final photoData = <String, Uint8List>{};

      for (final entry in archive) {
        if (!entry.isFile) continue;
        if (entry.name == 'backup.json') {
          jsonFile = entry;
        } else if (entry.name.startsWith('photos/')) {
          photoData[entry.name] = Uint8List.fromList(
            entry.content as List<int>,
          );
        }
      }

      if (jsonFile == null) {
        _showMessage('backup.json wurde in der ZIP-Datei nicht gefunden.');
        return;
      }

      final backupMap =
          jsonDecode(utf8.decode(jsonFile.content as List<int>))
              as Map<String, dynamic>;

      // Sicherung einer anderen Ausgabe (z. B. Vereinsbegehung) nicht
      // einspielen. Ältere Sicherungen ohne Eintrag „app“ gelten als eigene.
      final fremdeApp = backupMap['app'];
      if (fremdeApp is String &&
          fremdeApp.isNotEmpty &&
          fremdeApp != AppConfig.current.sicherungsKennung) {
        _showMessage(
          'Diese Sicherung stammt aus einer anderen App ($fremdeApp) und kann '
          'hier nicht eingespielt werden. Die Daten in dieser App sind '
          'unverändert.',
        );
        return;
      }

      final restoreDocs = await getApplicationDocumentsDirectory();
      final restoreDir = Directory(
        '${restoreDocs.path}${Platform.pathSeparator}backup_restore_photos',
      );
      if (!await restoreDir.exists()) {
        await restoreDir.create(recursive: true);
      }

      final reviews = (backupMap['reviews'] as List<dynamic>?) ?? [];
      for (final entry in reviews) {
        final reviewMap = entry as Map<String, dynamic>;
        final restoredPaths = <String>[];
        final photoNames = (reviewMap['photos'] as List<dynamic>? ?? []).map(
          (e) => e.toString(),
        );
        for (final name in photoNames) {
          final bytes = photoData[name];
          if (bytes == null) continue;
          final filename = name.split('/').last;
          final outFile = File(
            '${restoreDir.path}${Platform.pathSeparator}$filename',
          );
          await outFile.writeAsBytes(bytes, flush: true);
          restoredPaths.add(outFile.path);
        }
        reviewMap['photos'] = restoredPaths;
      }

      _applyBackupData(backupMap, clearFirst: true);
      await _saveData();
      if (backupMap.containsKey('customFields')) {
        await _saveCustomFieldDefaults();
      }
      _showMessage('Sicherung erfolgreich eingespielt.');
    } catch (e) {
      _showMessage('Fehler beim Einspielen der Sicherung: $e');
    }
  }

  /// Frage vor dem Zusammenführen: true = Doppelte überschreiben,
  /// false = überspringen, null = abgebrochen.
  Future<bool?> _doppelteFragen({int anzahl = 1}) {
    return showDialog<bool?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          anzahl == 1 ? 'Sicherung zusammenführen?' : '$anzahl Sicherungen zusammenführen?',
        ),
        content: Text(
          anzahl == 1
              ? 'Die Gärten aus der Sicherung werden zu den vorhandenen Daten hinzugefügt. Wenn eine Gartennummer bereits vorhanden ist, kannst du sie überspringen oder überschreiben.'
              : 'Die Gärten aus den Sicherungen werden nacheinander (älteste zuerst) zu den vorhandenen Daten hinzugefügt. Wenn eine Gartennummer bereits vorhanden ist, kannst du sie überspringen oder überschreiben; beim Überschreiben gilt am Ende die neueste Sicherung.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Doppelte überspringen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Doppelte überschreiben'),
          ),
        ],
      ),
    );
  }

  Future<void> _mergeBackupZip() async {
    try {
      final wahl = await _sicherungWaehlen(
        'Sicherung zum Zusammenführen auswählen',
      );
      if (wahl == null) return;
      final fileBytes = wahl.bytes;

      final overwriteDuplicates = await _doppelteFragen();
      if (overwriteDuplicates == null) return;

      final zipBytes = await _sicherungOeffnen(
        fileBytes,
        name: wahl.name,
      );
      if (zipBytes == null) return;
      final r = await _mergeBackupDaten(zipBytes, overwriteDuplicates);
      _showMessage(
        'Zusammengeführt: ${r.$1} neu, ${r.$2} überschrieben, ${r.$3} übersprungen.',
      );
    } catch (e) {
      _showMessage('Fehler beim Zusammenführen: $e');
    }
  }

  /// Führt mehrere Backups aus der Liste zusammen (älteste zuerst).
  Future<void> _mergeBackupsAusListe(List<File> dateien) async {
    if (dateien.isEmpty) return;
    dateien.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
    final overwriteDuplicates = await _doppelteFragen(anzahl: dateien.length);
    if (overwriteDuplicates == null) return;
    var neu = 0, ueberschrieben = 0, uebersprungen = 0;
    final fehler = <String>[];
    for (final datei in dateien) {
      try {
        final zipBytes = await _sicherungOeffnen(
          await datei.readAsBytes(),
          name: _dateiName(datei),
        );
        if (zipBytes == null) {
          fehler.add('${_dateiName(datei)}: nicht geöffnet');
          continue;
        }
        final r = await _mergeBackupDaten(zipBytes, overwriteDuplicates);
        neu += r.$1;
        ueberschrieben += r.$2;
        uebersprungen += r.$3;
      } catch (e) {
        fehler.add('${_dateiName(datei)}: $e');
      }
    }
    final zusammen = dateien.length - fehler.length;
    _showMessage(
      '$zusammen von ${dateien.length} Sicherungen zusammengeführt: $neu neu, '
      '$ueberschrieben überschrieben, $uebersprungen übersprungen.'
      '${fehler.isEmpty ? '' : ' Fehler: ${fehler.join('; ')}'}',
    );
  }

  /// Übernimmt die Gärten einer Sicherung (Ergebnis: neu, überschrieben,
  /// übersprungen). Wirft bei einer unbrauchbaren Datei.
  Future<(int, int, int)> _mergeBackupDaten(
    Uint8List fileBytes,
    bool overwriteDuplicates,
  ) async {
    final archive = ZipDecoder().decodeBytes(fileBytes);
    ArchiveFile? jsonFile;
    final photoData = <String, Uint8List>{};

    for (final entry in archive) {
      if (!entry.isFile) continue;
      if (entry.name == 'backup.json') {
        jsonFile = entry;
      } else if (entry.name.startsWith('photos/')) {
        photoData[entry.name] = Uint8List.fromList(
          entry.content as List<int>,
        );
      }
    }

    if (jsonFile == null) {
      throw StateError('backup.json wurde in der ZIP-Datei nicht gefunden.');
    }

    final backupMap =
        jsonDecode(utf8.decode(jsonFile.content as List<int>))
            as Map<String, dynamic>;

    final mergeDocs = await getApplicationDocumentsDirectory();
    final restoreDir = Directory(
      '${mergeDocs.path}${Platform.pathSeparator}backup_merge_photos',
    );
    if (!await restoreDir.exists()) {
      await restoreDir.create(recursive: true);
    }

    var added = 0;
    var updated = 0;
    var skipped = 0;
    final reviews = (backupMap['reviews'] as List<dynamic>?) ?? [];

    for (final entry in reviews) {
      final reviewMap = Map<String, dynamic>.from(entry as Map);
      final restoredPaths = <String>[];
      final photoNames = (reviewMap['photos'] as List<dynamic>? ?? []).map(
        (e) => e.toString(),
      );

      for (final name in photoNames) {
        final bytes = photoData[name];
        if (bytes == null) continue;
        final filename =
            'merge_${DateTime.now().microsecondsSinceEpoch}_${name.split('/').last}';
        final outFile = File(
          '${restoreDir.path}${Platform.pathSeparator}$filename',
        );
        await outFile.writeAsBytes(bytes, flush: true);
        restoredPaths.add(outFile.path);
      }
      reviewMap['photos'] = restoredPaths;
      // Sicherungen ohne eigenes Datum: Angaben der Sicherung übernehmen,
      // nicht die dieses Geräts.
      reviewMap['datum'] ??= backupMap['datum'];
      reviewMap['teilnehmer'] ??= backupMap['teilnehmer'];
      reviewMap['verein'] ??= backupMap['verein'];

      final review = GardenReview.fromJson(reviewMap);
      final number = _normalizeGardenNumber(review.number);
      review.number = number;

      if (_reviews.containsKey(number)) {
        if (!overwriteDuplicates) {
          review.remarkController.dispose();
          skipped++;
          continue;
        }
        final lokal = _reviews[number];
        if (lokal != null && lokal.gesperrt && !review.gesperrt) {
          review.remarkController.dispose();
          skipped++;
          continue;
        }
        _reviews[number]?.remarkController.dispose();
        updated++;
      } else {
        added++;
      }

      review.remarkController.addListener(_saveData);
      _reviews[number] = review;
    }

    final currentTotal = _totalGardensCount;
    final backupTotal = int.tryParse('${backupMap['gesamtGaerten']}') ?? 0;
    if (currentTotal == 0 && backupTotal > 0) {
      _gesamtGaertenController.text = '${backupTotal.clamp(0, 700)}';
    }
    if (_selectedGarden.isEmpty && _reviews.isNotEmpty) {
      _selectedGarden = _gardenNumbers.first;
    }

    _syncCustomFieldsFromReviews();
    setState(() {});
    await _saveData();
    return (added, updated, skipped);
  }

  Future<Uint8List> _signaturePointsToPng(List<Offset?> points) async {
    const width = 700.0;
    const height = 260.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final background = Paint()..color = Colors.white;
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), background);

    final borderPaint = Paint()
      ..color = Colors.black26
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), borderPaint);

    final linePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (var i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      if (current != null && next != null) {
        canvas.drawLine(
          Offset(current.dx * width, current.dy * height),
          Offset(next.dx * width, next.dy * height),
          linePaint,
        );
      }
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Zeichenfeld für eine Unterschrift. Gibt das Bild und den Namen zurück,
  /// null bei „Abbrechen“.
  Future<_SignatureResult?> _signaturDialog({
    required bool forVerein,
    required String vorschlag,
  }) async {
    final nameController = TextEditingController(text: vorschlag);
    final points = <Offset?>[];
    final title = forVerein
        ? 'Unterschrift Verein'
        : 'Unterschrift Prüfer / Teilnehmer';

    final result = await showDialog<_SignatureResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final mediaQuery = MediaQuery.of(context);
          return Dialog(
            insetPadding: EdgeInsets.symmetric(
              horizontal: mediaQuery.size.width < 600 ? 8 : 24,
              vertical: 12,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 780,
                maxHeight: mediaQuery.size.height - 24,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'Abbrechen',
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Mit der Unterschrift wird die Kenntnisnahme des Protokolls bestätigt. Diese digitale Unterschrift ersetzt keine qualifizierte elektronische Signatur und keine gesetzlich vorgeschriebene Schriftform.',
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: forVerein
                                    ? 'Name Vertreter Verein'
                                    : 'Name Vertreter Prüfer / Teilnehmer',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Bitte im weißen Feld mit Finger oder Stift unterschreiben.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            AspectRatio(
                              aspectRatio: 700 / 260,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  Offset normalized(Offset position) {
                                    return Offset(
                                      (position.dx / constraints.maxWidth)
                                          .clamp(0.0, 1.0),
                                      (position.dy / constraints.maxHeight)
                                          .clamp(0.0, 1.0),
                                    );
                                  }

                                  return Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(color: Colors.black26),
                                    ),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanStart: (details) {
                                        setDialogState(() {
                                          points.add(
                                            normalized(details.localPosition),
                                          );
                                        });
                                      },
                                      onPanUpdate: (details) {
                                        setDialogState(() {
                                          points.add(
                                            normalized(details.localPosition),
                                          );
                                        });
                                      },
                                      onPanEnd: (_) {
                                        setDialogState(() {
                                          points.add(null);
                                        });
                                      },
                                      child: CustomPaint(
                                        painter: SignaturePainter(points),
                                        child: const SizedBox.expand(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Abbrechen'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            setDialogState(points.clear);
                          },
                          child: const Text('Neu zeichnen'),
                        ),
                        FilledButton(
                          onPressed: points.whereType<Offset>().length < 2
                              ? null
                              : () async {
                                  final bytes = await _signaturePointsToPng(
                                    points,
                                  );
                                  if (!context.mounted) return;
                                  Navigator.of(context).pop(
                                    _SignatureResult(
                                      bytes: bytes,
                                      name: nameController.text.trim(),
                                    ),
                                  );
                                },
                          child: const Text('Übernehmen'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    nameController.dispose();
    return result;
  }

  /// Unterschrift für [ziel] (Begehung oder Nachkontrolle) erfassen. Läuft
  /// nur, solange das Dokument nicht gespeichert ist ([gesperrt] liefert
  /// false).
  Future<void> _unterschriftErfassen(
    Unterschriften ziel, {
    required bool forVerein,
    required String vorschlag,
    required bool Function() gesperrt,
  }) async {
    if (gesperrt()) return;
    final bisher = forVerein ? ziel.vereinName : ziel.prueferName;
    final result = await _signaturDialog(
      forVerein: forVerein,
      vorschlag: bisher.isNotEmpty ? bisher : vorschlag,
    );
    if (result == null || !mounted) return;
    if (gesperrt()) return;
    setState(() {
      if (forVerein) {
        ziel.vereinPng = result.bytes;
        ziel.vereinName = result.name;
        ziel.vereinZeit = DateTime.now();
      } else {
        ziel.prueferPng = result.bytes;
        ziel.prueferName = result.name;
        ziel.prueferZeit = DateTime.now();
      }
    });
    await _saveData();
    _showMessage(
      forVerein
          ? 'Unterschrift Verein wurde übernommen.'
          : 'Unterschrift Prüfer / Teilnehmer wurde übernommen.',
    );
  }

  /// Eine misslungene Unterschrift löschen (nur vor dem Speichern).
  Future<void> _unterschriftLoeschen(
    Unterschriften ziel, {
    required bool forVerein,
    required bool Function() gesperrt,
  }) async {
    if (gesperrt()) return;
    setState(() {
      if (forVerein) {
        ziel.vereinPng = null;
        ziel.vereinName = '';
        ziel.vereinZeit = null;
      } else {
        ziel.prueferPng = null;
        ziel.prueferName = '';
        ziel.prueferZeit = null;
      }
    });
    await _saveData();
    _showMessage(
      forVerein
          ? 'Unterschrift Verein wurde gelöscht.'
          : 'Unterschrift Prüfer / Teilnehmer wurde gelöscht.',
    );
  }

  // ----------------------------------------------- Speichern und Sperren

  /// Fragt vor dem Speichern nach; nennt fehlende Unterschriften.
  Future<bool> _speichernBestaetigen({
    required String titel,
    required String text,
    required Unterschriften unterschriften,
  }) async {
    final fehlt = <String>[
      if (unterschriften.vereinPng == null) 'Verein',
      if (unterschriften.prueferPng == null) 'Prüfer / Teilnehmer',
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titel),
        content: Text(
          fehlt.isEmpty
              ? text
              : '$text\n\nNoch keine Unterschrift von: ${fehlt.join(' und ')}. '
                    'Nach dem Speichern lässt sie sich nicht mehr nachholen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Speichern', maxLines: 1),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  /// „Garten als fertig markieren“ = Begehung speichern: Das Dokument wird
  /// gesperrt (Datum, Prüfer, Verein, Mängel, Bemerkung, Fotos und
  /// Unterschriften sind danach unveränderbar), nur eine Nachkontrolle kann
  /// noch ergänzt werden.
  Future<void> _gartenSpeichern(GardenReview review) async {
    if (review.gesperrt) return;
    if (!review.hasContent) {
      _showMessage(
        'Garten ${review.number} hat noch keinen Inhalt. Bitte Mängel, '
        '„Ohne Mängel“, eine Bemerkung oder ein Foto erfassen.',
      );
      return;
    }
    final ok = await _speichernBestaetigen(
      titel: 'Garten ${review.number} speichern?',
      text:
          'Mit dem Speichern wird die Begehung ein unveränderbares Dokument: '
          'Datum, Prüfer, Verein, Mängel, Bemerkung, Fotos und Unterschriften '
          'lassen sich danach nicht mehr ändern. Möglich bleibt nur eine '
          'Nachkontrolle mit neuer Unterschrift.',
      unterschriften: review.unterschriften,
    );
    if (!ok || review.gesperrt) return;
    setState(() {
      _begehungStempeln();
      review.status = GardenStatus.finished;
      review.gespeichertAm = DateTime.now();
    });
    await _saveData();
    _showMessage('Garten ${review.number} wurde gespeichert.');
    _protokolleAutomatischAblegen();
  }

  void _nachkontrolleBeginnen(GardenReview review) {
    if (!review.gesperrt || review.offeneNachkontrolle != null) return;
    setState(() {
      review.nachkontrollen.add(
        Nachkontrolle(
          datum: DateTime.now(),
          pruefer: _teilnehmerController.text.trim(),
        ),
      );
    });
    _saveData();
  }

  Future<void> _nachkontrolleVerwerfen(GardenReview review) async {
    final nk = review.offeneNachkontrolle;
    if (nk == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nachkontrolle verwerfen?'),
        content: const Text(
          'Die Angaben und Unterschriften dieser noch nicht gespeicherten '
          'Nachkontrolle gehen verloren. Die gespeicherte Begehung bleibt '
          'unverändert.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Verwerfen'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || nk.gespeichert) return;
    setState(() => review.nachkontrollen.remove(nk));
    await _saveData();
  }

  Future<void> _nachkontrolleSpeichern(GardenReview review) async {
    final nk = review.offeneNachkontrolle;
    if (nk == null) return;
    if (nk.pruefer.trim().isEmpty) {
      _showMessage('Bitte den Namen des Prüfers für die Nachkontrolle eintragen.');
      return;
    }
    final ok = await _speichernBestaetigen(
      titel: 'Nachkontrolle speichern?',
      text:
          'Die Nachkontrolle vom ${_datumText(nk.datum)} wird ein '
          'unveränderbarer Eintrag zu Garten ${review.number}. Weitere '
          'Nachkontrollen sind später möglich.',
      unterschriften: nk.unterschriften,
    );
    if (!ok || nk.gespeichert) return;
    setState(() {
      nk.gespeichertAm = DateTime.now();
      review.fixedDefects.addAll(nk.behoben);
      review.recheckEnabled = true;
      review.recheckDate = nk.datum;
    });
    await _saveData();
    _showMessage('Nachkontrolle wurde gespeichert.');
    _protokolleAutomatischAblegen();
  }

  // --------------------------------------------- Anzeige im Garten-Reiter

  /// Datum, Verein und Prüfer der Begehung. „Datum/Prüfer ändern“ steht unter
  /// dem Datum und verschwindet nach dem Speichern.
  Widget _buildBegehungsKopf(GardenReview review) {
    const stil = TextStyle(fontSize: 13, color: Colors.black54);
    final verein = _vereinVon(review);
    final pruefer = _teilnehmerVon(review);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Begehung am ${_datumText(_datumVon(review))}', style: stil),
        if (!review.gesperrt)
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              alignment: Alignment.centerLeft,
            ),
            onPressed: () => _begehungDiesesGartensAendern(review),
            icon: const Icon(Icons.edit_calendar, size: 18),
            label: const Text('Datum/Prüfer ändern'),
          ),
        Text('Verein: ${verein.isEmpty ? '-' : verein}', style: stil),
        Text(
          'Prüfer: ${pruefer.isEmpty ? '-' : pruefer}${_erfasstText(review)}',
          style: stil,
        ),
      ],
    );
  }

  /// Beide Unterschriften nebeneinander, nur zum Ansehen.
  Widget _unterschriftenKompakt(Unterschriften u) {
    Widget feld(String titel, Uint8List? png, String name, DateTime? zeit) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 60,
                width: double.infinity,
                color: Colors.white,
                alignment: Alignment.centerLeft,
                child: png == null
                    ? const Text(
                        'keine Unterschrift',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      )
                    : Image.memory(png),
              ),
              const SizedBox(height: 4),
              Text(name.isEmpty ? '-' : name, style: const TextStyle(fontSize: 12)),
              Text(
                zeit == null ? '-' : DateFormat('dd.MM.yyyy HH:mm').format(zeit),
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        feld('Unterschrift Verein', u.vereinPng, u.vereinName, u.vereinZeit),
        const SizedBox(width: 8),
        feld(
          'Unterschrift Prüfer / Teilnehmer',
          u.prueferPng,
          u.prueferName,
          u.prueferZeit,
        ),
      ],
    );
  }

  /// Unterschriften zum Erfassen (mit Löschen), solange [gesperrt] false ist.
  Widget _unterschriftenBearbeiten(
    Unterschriften u, {
    required String vereinVorschlag,
    required String prueferVorschlag,
    required bool Function() gesperrt,
  }) {
    return Column(
      children: [
        _buildSignaturePreviewCard(
          title: 'Unterschrift Verein',
          role: 'Vertreter Verein',
          bytes: u.vereinPng,
          name: u.vereinName,
          date: u.vereinZeit,
          onCapture: () => _unterschriftErfassen(
            u,
            forVerein: true,
            vorschlag: vereinVorschlag,
            gesperrt: gesperrt,
          ),
          onDelete: u.vereinPng == null
              ? null
              : () => _unterschriftLoeschen(
                  u,
                  forVerein: true,
                  gesperrt: gesperrt,
                ),
        ),
        const SizedBox(height: 12),
        _buildSignaturePreviewCard(
          title: 'Unterschrift Prüfer / Teilnehmer',
          role: 'Vertreter Prüfer / Teilnehmer',
          bytes: u.prueferPng,
          name: u.prueferName,
          date: u.prueferZeit,
          onCapture: () => _unterschriftErfassen(
            u,
            forVerein: false,
            vorschlag: prueferVorschlag,
            gesperrt: gesperrt,
          ),
          onDelete: u.prueferPng == null
              ? null
              : () => _unterschriftLoeschen(
                  u,
                  forVerein: false,
                  gesperrt: gesperrt,
                ),
        ),
      ],
    );
  }

  /// Unterschriften der Begehung eines Gartens.
  Widget _buildGartenUnterschriften(GardenReview review) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Unterschriften / Kenntnisnahme',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          review.gesperrt
              ? 'Die Begehung ist gespeichert. Die Unterschriften lassen sich '
                    'nicht mehr ändern.'
              : 'Die Unterschriften bestätigen die Kenntnisnahme des '
                    'Protokolls. Sie ersetzen keine qualifizierte elektronische '
                    'Signatur und keine gesetzlich vorgeschriebene Schriftform. '
                    'Eine misslungene Unterschrift lässt sich bis zum '
                    'Speichern löschen und neu erfassen.',
        ),
        const SizedBox(height: 12),
        if (review.gesperrt)
          _unterschriftenKompakt(review.unterschriften)
        else
          _unterschriftenBearbeiten(
            review.unterschriften,
            vereinVorschlag: _vereinVon(review),
            prueferVorschlag: _teilnehmerVon(review),
            gesperrt: () => review.gesperrt,
          ),
      ],
    );
  }

  /// Hinweis statt des Speichern-Knopfs, wenn die Begehung gesperrt ist.
  Widget _buildGespeichertHinweis(GardenReview review) {
    final zeit = review.gespeichertAm;
    return Chip(
      avatar: const Icon(Icons.lock, size: 18),
      label: Text(
        zeit == null
            ? 'Gespeichert – unveränderbar'
            : 'Gespeichert am ${DateFormat('dd.MM.yyyy HH:mm').format(zeit)} – unveränderbar',
      ),
    );
  }

  /// Nachkontrollen eines gespeicherten Gartens: bisherige Einträge zum
  /// Ansehen, darunter die laufende Nachkontrolle oder der Knopf für eine
  /// neue.
  Widget _buildNachkontrolleKarte(GardenReview review) {
    final aktive = review.defects.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    final offen = aktive
        .where((d) => !review.fixedDefects.contains(d))
        .toList();
    final nk = review.offeneNachkontrolle;
    final gespeicherte = review.nachkontrollen
        .where((n) => n.gespeichert)
        .toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nachkontrolle', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${aktive.length - offen.length} von ${aktive.length} Mängeln behoben',
            ),
            for (final n in gespeicherte) ...[
              const SizedBox(height: 12),
              Text(
                'Nachkontrolle am ${_datumText(n.datum)} · Prüfer: '
                '${n.pruefer.isEmpty ? '-' : n.pruefer}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                n.behoben.isEmpty
                    ? 'Dabei wurde nichts als behoben abgehakt.'
                    : 'Behoben: ${n.behoben.join(', ')}',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 6),
              _unterschriftenKompakt(n.unterschriften),
            ],
            if (nk != null) ...[
              const Divider(height: 24),
              Text(
                'Nachkontrolle vom ${_datumText(nk.datum)} (noch nicht gespeichert)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: ValueKey('nk_pruefer_${review.number}_${review.nachkontrollen.length}'),
                initialValue: nk.pruefer,
                decoration: const InputDecoration(
                  labelText: 'Prüfer dieser Nachkontrolle',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  nk.pruefer = v.trim();
                  _saveData();
                },
              ),
              const SizedBox(height: 8),
              for (final defect in offen)
                CheckboxListTile(
                  value: nk.behoben.contains(defect),
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        nk.behoben.add(defect);
                      } else {
                        nk.behoben.remove(defect);
                      }
                    });
                    _saveData();
                  },
                  title: Text(defect),
                  subtitle: Text(nk.behoben.contains(defect) ? 'behoben' : 'offen'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              const SizedBox(height: 8),
              _unterschriftenBearbeiten(
                nk.unterschriften,
                vereinVorschlag: _vereinVon(review),
                prueferVorschlag: nk.pruefer,
                gesperrt: () => nk.gespeichert,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => _nachkontrolleSpeichern(review),
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Nachkontrolle speichern'),
                  ),
                  TextButton(
                    onPressed: () => _nachkontrolleVerwerfen(review),
                    child: const Text('Verwerfen'),
                  ),
                ],
              ),
            ] else if (offen.isNotEmpty) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => _nachkontrolleBeginnen(review),
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Nachkontrolle durchführen'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmResetAllData() async {
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alles zurücksetzen?'),
        content: const Text(
          'Möchtest du wirklich alle Eingaben, Fotos und Bewertungen löschen und die Felder zurücksetzen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.warning_amber_rounded),
            label: const Text('Weiter'),
          ),
        ],
      ),
    );

    if (firstConfirm != true) return;

    // Fertige Protokolle, die nur auf diesem Gerät liegen: erst ablegen oder
    // deutlich warnen.
    if (!await _protokolleVorResetPruefen()) return;
    if (!mounted) return;

    final exportBackup = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sicherung vorher erstellen?'),
        content: const Text(
          'Vor dem Zurücksetzen kannst du die aktuellen Daten als Sicherung speichern.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Ohne Sicherung weiter'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sicherung erstellen'),
          ),
        ],
      ),
    );

    if (exportBackup == true) {
      await _exportBackupZip();
    }

    final secondConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wirklich endgültig löschen?'),
        content: const Text(
          'Dieser Schritt löscht alle Felder, Bewertungen und Fotos in der App.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.delete_forever),
            label: const Text('Endgültig zurücksetzen'),
          ),
        ],
      ),
    );

    if (secondConfirm == true) {
      await _resetAllData();
    }
  }

  Future<void> _resetAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(GartenbegehungApp.storageKey);
    _protokollAbgelegt.clear();
    await prefs.remove(_protokollAbgelegtSchluessel);
    _begehungAbgelegt.clear();
    _fotosAbgelegt.clear();
    await prefs.remove(_begehungAbgelegtSchluessel);
    _begehungenOffen = 0;

    for (final review in _reviews.values) {
      review.remarkController.dispose();
    }

    _reviews.clear();

    for (final section in _protocolSections) {
      for (final item in section.items) {
        item.currentPoints = 0;
      }
    }

    _vereinController.clear();
    _teilnehmerController.clear();
    _gesamtGaertenController.clear();
    await _applyDefaultCustomFields(prefs);
    _searchController.clear();
    _gardenInputController.clear();
    _datum = DateTime.now();
    _datumAlt = _datum;
    _selectedGarden = '';
    _vereinSignatureBytes = null;
    _vereinSignatureName = '';
    _vereinSignatureDate = null;
    _prueferSignatureBytes = null;
    _prueferSignatureName = '';
    _prueferSignatureDate = null;

    if (mounted) setState(() {});
  }

  // ------------------------------------------------------------------
  // Begehungsjahr
  // ------------------------------------------------------------------

  int get _vorjahr => DateTime.now().year - 1;

  /// Vergleichsschreibweise einer Gartennummer: „42 b“ und „42B“ sind gleich.
  static String _vergleichsNummer(String nummer) =>
      nummer.toUpperCase().replaceAll(RegExp(r'\s+'), '');

  Future<void> _begehungsjahrLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _begehungsjahrSeit = prefs.getString(_begehungsjahrSeitSchluessel) ?? '';
      _begangenJeJahr.clear();
      final roh = prefs.getString(_begangenJeJahrSchluessel);
      if (roh != null && roh.isNotEmpty) {
        final m = jsonDecode(roh);
        if (m is Map) {
          for (final e in m.entries) {
            final jahr = int.tryParse(e.key.toString());
            if (jahr == null || e.value is! List) continue;
            _begangenJeJahr[jahr] = {
              for (final n in e.value as List) n.toString(),
            };
          }
        }
      }
      final ordner = prefs.getString(_vorjahrOrdnerSchluessel);
      if (ordner != null && ordner.isNotEmpty) {
        final m = jsonDecode(ordner);
        if (m is Map) {
          _vorjahrOrdnerJahr = (m['jahr'] as num?)?.toInt() ?? 0;
          _vorjahrOrdnerAm = (m['am'] as num?)?.toInt() ?? 0;
          _vorjahrOrdnerBegangen = {
            for (final n in (m['nummern'] as List? ?? const [])) n.toString(),
          };
        }
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _begangenJeJahrSpeichern() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _begangenJeJahrSchluessel,
        jsonEncode({
          for (final e in _begangenJeJahr.entries)
            '${e.key}': (e.value.toList()..sort()),
        }),
      );
    } catch (_) {}
  }

  DateTime? _seitZeit() {
    final z = _begehungsjahrSeit;
    if (!RegExp(r'^\d{14}$').hasMatch(z)) return null;
    return DateTime.utc(
      int.parse(z.substring(0, 4)),
      int.parse(z.substring(4, 6)),
      int.parse(z.substring(6, 8)),
      int.parse(z.substring(8, 10)),
      int.parse(z.substring(10, 12)),
      int.parse(z.substring(12, 14)),
    );
  }

  /// Gehört die Begehung mit dieser Kennung zum laufenden Begehungsjahr? Nur
  /// diese werden aus dem Datenordner übernommen; frühere Jahre bleiben dort
  /// als Nachweis liegen. Die Kennung enthält die Anlegezeit
  /// (`<Gerät>-<JJJJMMTTHHMMSS>-<Zufall>`); ohne lesbare Zeit gilt sie als
  /// zugehörig. Grenze: 1. Januar des laufenden Jahres oder der Zeitpunkt von
  /// „Neues Begehungsjahr beginnen“, je nachdem, was später ist.
  bool _begehungImLaufendenJahr(String id) {
    final t = id.split('-');
    if (t.length < 2 || !RegExp(r'^\d{14}$').hasMatch(t[1])) return true;
    final z = t[1];
    final zeit = DateTime.utc(
      int.parse(z.substring(0, 4)),
      int.parse(z.substring(4, 6)),
      int.parse(z.substring(6, 8)),
      int.parse(z.substring(8, 10)),
      int.parse(z.substring(10, 12)),
      int.parse(z.substring(12, 14)),
    );
    var grenze = DateTime.utc(DateTime.now().year, 1, 1);
    final seit = _seitZeit();
    if (seit != null && seit.isAfter(grenze)) grenze = seit;
    return !zeit.isBefore(grenze);
  }

  /// Gartennummern, die im [jahr] (Jahr der Anlegezeit der Begehung) im
  /// Datenordner als gespeichert liegen. null, wenn der Ordner nicht
  /// erreichbar ist; leer, wenn es für das Jahr nichts gibt.
  Future<Set<String>?> _begangeneAusOrdnerLesen(int jahr) async {
    if (!_begehungOrtDa) return null;
    try {
      if (!await _begehungOrtBereit(schreiben: false)) return null;
      final ablage = _begehungAblage();
      if (ablage == null) return null;
      final dateien = await ablage.liste('${BegehungAblage.begehungen}/$jahr');
      final nummern = <String>{};
      for (final pfad in dateien) {
        if (BegehungAblage.fassungAusPfad(pfad) == null) continue;
        try {
          final bytes = await ablage.lesen(pfad);
          if (bytes == null) continue;
          final m = jsonDecode(utf8.decode(bytes));
          if (m is! Map || m['begehung'] is! Map) continue;
          final b = m['begehung'] as Map;
          final fertig =
              b['status'] == GardenStatus.finished.name ||
              (b['gespeichertAm'] ?? '').toString().isNotEmpty;
          if (!fertig) continue;
          final nr = _vergleichsNummer((b['number'] ?? '').toString());
          if (nr.isNotEmpty) nummern.add(nr);
        } catch (_) {}
      }
      return nummern;
    } catch (_) {
      return null;
    }
  }

  /// Liest im Hintergrund, welche Gärten im Vorjahr begangen wurden (höchstens
  /// alle 20 Stunden, ohne Verbindung gilt der gemerkte Stand).
  Future<void> _vorjahrAktualisieren({bool erzwingen = false}) async {
    if (_vorjahrLaeuft || !_begehungOrtDa) return;
    final jahr = _vorjahr;
    final jetzt = DateTime.now().millisecondsSinceEpoch;
    if (!erzwingen &&
        _vorjahrOrdnerJahr == jahr &&
        jetzt - _vorjahrOrdnerAm < 20 * 3600 * 1000) {
      return;
    }
    _vorjahrLaeuft = true;
    try {
      final nummern = await _begangeneAusOrdnerLesen(jahr);
      if (nummern == null) return;
      _vorjahrOrdnerBegangen = nummern;
      _vorjahrOrdnerJahr = jahr;
      _vorjahrOrdnerAm = jetzt;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _vorjahrOrdnerSchluessel,
        jsonEncode({
          'jahr': jahr,
          'am': jetzt,
          'nummern': nummern.toList()..sort(),
        }),
      );
      if (mounted) setState(() {});
    } catch (_) {
    } finally {
      _vorjahrLaeuft = false;
    }
  }

  /// Im Vorjahr begangene Gärten: gemerkt beim Jahreswechsel, im Datenordner
  /// gefunden oder hier gespeichert.
  Set<String> get _begangenVorjahr {
    final s = <String>{};
    s.addAll(_begangenJeJahr[_vorjahr] ?? const <String>{});
    if (_vorjahrOrdnerJahr == _vorjahr) {
      s.addAll(_vorjahrOrdnerBegangen ?? const <String>{});
    }
    for (final r in _reviews.values) {
      if (r.gesperrt && _datumVon(r).year == _vorjahr) {
        s.add(_vergleichsNummer(r.number));
      }
    }
    return s;
  }

  /// Ob es für das Vorjahr überhaupt Angaben gibt. Ohne sie wird nichts
  /// gekennzeichnet (sonst würde im ersten Jahr jeder Garten markiert).
  bool get _vorjahrDatenDa => _begangenVorjahr.isNotEmpty;

  bool _nichtImVorjahrBegangen(String nummer) {
    final s = _begangenVorjahr;
    return s.isNotEmpty && !s.contains(_vergleichsNummer(nummer));
  }

  int get _vorjahrNichtBegangenAnzahl =>
      _gardenNumbers.where(_nichtImVorjahrBegangen).length;

  Widget _vorjahrLeiste() {
    final n = _vorjahrNichtBegangenAnzahl;
    final unvollstaendig = _gardenNumbers.length < _totalGardensCount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                avatar: const Icon(Icons.history_toggle_off, size: 16),
                label: Text('Im Vorjahr nicht begangen ($n)'),
                selected: _nurVorjahrNichtBegangen,
                onSelected: (v) => setState(() => _nurVorjahrNichtBegangen = v),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history_toggle_off,
                    size: 16,
                    color: Colors.deepOrange.shade700,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Garten im Vorjahr ($_vorjahr) nicht begangen',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          if (unvollstaendig)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Es sind nicht alle Gärten angelegt (${_gardenNumbers.length} '
                'von $_totalGardensCount). Mit „Verein und Gärten laden“ '
                '(Einstellungen › Datenordner) erscheinen alle.',
                style: const TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _vorjahrUebersichtKarte() {
    final liste = _gardenNumbers.where(_nichtImVorjahrBegangen).toList();
    final anzeige = liste.take(60).join(', ');
    return Card(
      child: ListTile(
        leading: const Icon(Icons.history_toggle_off),
        title: Text(
          'Im Vorjahr ($_vorjahr) nicht begangen: ${liste.length} von '
          '${_gardenNumbers.length} Gärten',
        ),
        subtitle: liste.isEmpty
            ? const Text('Alle angelegten Gärten wurden begangen.')
            : Text(
                liste.length > 60
                    ? '$anzeige … (+${liste.length - 60})'
                    : anzeige,
              ),
      ),
    );
  }

  /// Einstellungen › Export und Programm › „Neues Begehungsjahr beginnen“:
  /// legt zuerst alles im Datenordner ab, merkt, welche Gärten begangen
  /// wurden, und leert dann die Gärten auf diesem Gerät. Im Datenordner wird
  /// nichts gelöscht oder überschrieben.
  Future<void> _neuesBegehungsjahrBeginnen() async {
    final fertige = _fertigeGaerten;
    if (fertige.isEmpty) {
      _showMessage(
        'Es gibt noch keine gespeicherten Gärten. Es ist nichts abzuschließen.',
      );
      return;
    }
    var jahr = _datumVon(fertige.first).year;
    for (final r in fertige) {
      final y = _datumVon(r).year;
      if (y > jahr) jahr = y;
    }
    final inArbeit = _reviews.values
        .where((r) => r.hasContent && !r.gesperrt)
        .length;
    final ort = _begehungOrtDa;
    final erste = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Neues Begehungsjahr beginnen?'),
        content: Text(
          'Das Begehungsjahr $jahr wird abgeschlossen '
          '(${fertige.length} gespeicherte ${fertige.length == 1 ? 'Garten' : 'Gärten'}).\n\n'
          '${ort ? 'Zuerst werden alle Begehungen und Protokolle $_ablageWort abgelegt. ' : 'Es ist kein Datenordner verbunden; Sie sollten vorher eine Sicherung erstellen. '}'
          'Danach werden alle Gärten auf diesem $_geraetWort geleert. '
          'Verein, zusätzliche Standardfelder, Logo und Einstellungen bleiben. '
          '${ort ? 'Im Datenordner wird nichts gelöscht; die Protokolle bleiben dort aufrufbar. ' : ''}'
          'Gärten, die $jahr nicht begangen wurden, werden im neuen Jahr '
          'gekennzeichnet.'
          '${inArbeit > 0 ? '\n\nAchtung: ${inArbeit == 1 ? '1 Garten ist' : '$inArbeit Gärten sind'} noch in Bearbeitung (nicht gespeichert) und '
              '${inArbeit == 1 ? 'geht' : 'gehen'} beim Leeren verloren.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Weiter'),
          ),
        ],
      ),
    );
    if (erste != true || !mounted) return;

    if (!await _protokolleVorResetPruefen(neuesJahr: true)) return;
    if (!mounted) return;

    if (ort) {
      if (!await _begehungOrtBereit()) {
        _showMessage(
          '${_speicherortName()} ist gerade nicht erreichbar. Das neue '
          'Begehungsjahr lässt sich beginnen, sobald die Begehungen '
          'abgelegt sind.',
        );
        return;
      }
      await _begehungenEinmalAbgleichen();
      _begehungenZaehlen();
      if (_begehungenOffen > 0) {
        _showMessage(
          '$_begehungenOffen ${_begehungenOffen == 1 ? 'Begehung liegt' : 'Begehungen liegen'} '
          'noch nicht $_ablageWort. Bitte in einem Moment noch einmal '
          'versuchen.',
        );
        return;
      }
    }
    if (!mounted) return;

    final sicherung = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sicherung vorher erstellen?'),
        content: Text(
          ort
              ? 'Die Begehungen liegen $_ablageWort. Eine Sicherung ist '
                    'zusätzlich möglich.'
              : 'Ohne Datenordner liegen die Begehungen nur auf diesem '
                    '$_geraetWort. Bitte zuerst eine Sicherung erstellen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(ort ? 'Ohne Sicherung weiter' : 'Trotzdem weiter'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sicherung erstellen'),
          ),
        ],
      ),
    );
    if (sicherung == null || !mounted) return;
    if (sicherung) await _exportBackupZip();
    if (!mounted) return;

    final endgueltig = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gärten jetzt leeren?'),
        content: Text(
          'Alle Gärten, Fotos und Mängel auf diesem $_geraetWort werden '
          'geleert und das Begehungsjahr $jahr abgeschlossen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.event_repeat),
            label: const Text('Neues Jahr beginnen'),
          ),
        ],
      ),
    );
    if (endgueltig != true || !mounted) return;

    // Gemerkt: welche Gärten im abgeschlossenen Jahr begangen wurden (hier
    // gespeichert und im Datenordner gefunden).
    final begangen = <String>{
      for (final r in _fertigeGaerten)
        if (_datumVon(r).year == jahr) _vergleichsNummer(r.number),
    };
    final ausOrdner = await _begangeneAusOrdnerLesen(jahr);
    if (ausOrdner != null) begangen.addAll(ausOrdner);
    _begangenJeJahr[jahr] = {...?_begangenJeJahr[jahr], ...begangen};
    await _begangenJeJahrSpeichern();

    final prefs = await SharedPreferences.getInstance();
    _begehungsjahrSeit = DateFormat(
      'yyyyMMddHHmmss',
    ).format(DateTime.now().toUtc());
    await prefs.setString(_begehungsjahrSeitSchluessel, _begehungsjahrSeit);

    _protokollAbgelegt.clear();
    await prefs.remove(_protokollAbgelegtSchluessel);
    _begehungAbgelegt.clear();
    _fotosAbgelegt.clear();
    await prefs.remove(_begehungAbgelegtSchluessel);
    _begehungenOffen = 0;
    for (final review in _reviews.values) {
      review.remarkController.dispose();
    }
    _reviews.clear();
    await _applyDefaultCustomFields(prefs);
    _teilnehmerController.clear();
    _searchController.clear();
    _gardenInputController.clear();
    _datum = DateTime.now();
    _datumAlt = _datum;
    _selectedGarden = '';
    _nurVorjahrNichtBegangen = false;
    if (mounted) setState(() {});
    await _saveData();
    unawaited(_vorjahrAktualisieren(erzwingen: true));
    if (mounted) {
      _showMessage(
        'Begehungsjahr $jahr abgeschlossen (${begangen.length} '
        '${begangen.length == 1 ? 'Garten' : 'Gärten'} begangen). '
        'Gärten des Vereins mit „Verein und Gärten laden“ neu anlegen.',
      );
    }
  }

  Future<void> _meinNameLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _meinName = (prefs.getString(_meinNameSchluessel) ?? '').trim();
    } catch (_) {}
    _meinNameController.text = _meinName;
    _kgv.benutzerName = _meinName;
  }

  /// Speichert den Namen (nur auf diesem Gerät). Wird er zum ersten Mal
  /// eingetragen, bekommen die bereits erfassten Begehungen ohne Namen
  /// diesen Namen (das Gerät gehört der Person, die darauf erfasst hat);
  /// später ändert ein anderer Name an bestehenden Einträgen nichts.
  Future<void> _meinNameSetzen(String name) async {
    final neu = name.trim();
    final warLeer = _meinName.isEmpty;
    _meinName = neu;
    _kgv.benutzerName = neu;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_meinNameSchluessel, neu);
      await prefs.setBool(_meinNameGefragtSchluessel, true);
    } catch (_) {}
    if (warLeer && neu.isNotEmpty) {
      for (final review in _reviews.values) {
        if (review.hasContent && (review.erfasstVon ?? '').isEmpty) {
          review.erfasstVon = neu;
        }
      }
    }
    if (mounted) setState(() {});
    await _saveData();
  }

  /// Beim ersten Speichern in den gemeinsamen Speicherort einmal freundlich
  /// nach dem Namen fragen; überspringbar, wird nicht wieder gefragt.
  Future<void> _namenErfragenFallsNoetig() async {
    if (_meinName.isNotEmpty || !mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_meinNameGefragtSchluessel) ?? false) return;
      await prefs.setBool(_meinNameGefragtSchluessel, true);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final eingabe = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Wie heißt du?'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Die App braucht keine Anmeldung. Dein Name wird bei neu '
                'erfassten Gärten als „erfasst von“ vermerkt, damit im Verein '
                'erkennbar ist, wer das Protokoll angelegt hat. Er wird nur '
                'auf diesem Gerät gespeichert. Du kannst das auch '
                'überspringen und später unter „Einstellungen“ eintragen.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: eingabe,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Mein Name',
                ),
                onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Überspringen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, eingabe.text.trim()),
            child: const Text('Speichern', maxLines: 1),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) await _meinNameSetzen(name);
  }

  /// „ · erfasst von <Name>“ für Anzeigen, leer ohne Namen.
  String _erfasstText(GardenReview review) =>
      (review.erfasstVon ?? '').isEmpty ? '' : ' · erfasst von ${review.erfasstVon}';

  /// Datum dieser Begehung (eigenes, sonst das oben eingetragene).
  DateTime _datumVon(GardenReview review) => review.datum ?? _datum;

  /// Teilnehmer/Prüfer dieser Begehung (eigene Angabe, sonst die oben).
  String _teilnehmerVon(GardenReview review) =>
      (review.teilnehmer ?? _teilnehmerController.text).trim();

  static String _datumText(DateTime d) => DateFormat('dd.MM.yyyy').format(d);

  /// Datum für den Kopf des Gesamtprotokolls: ein Tag oder „von – bis“.
  String _datumTextFuer(List<GardenReview> reviews) {
    if (reviews.isEmpty) return _datumText(_datum);
    final tage = reviews.map((r) {
      final d = _datumVon(r);
      return DateTime(d.year, d.month, d.day);
    }).toList()..sort();
    return tage.first == tage.last
        ? _datumText(tage.first)
        : '${_datumText(tage.first)} – ${_datumText(tage.last)}';
  }

  /// Teilnehmer für das Gesamtprotokoll: alle verschiedenen Angaben.
  String _teilnehmerTextFuer(List<GardenReview> reviews) {
    final namen = <String>{
      for (final r in reviews)
        if (_teilnehmerVon(r).isNotEmpty) _teilnehmerVon(r),
    };
    if (namen.isEmpty && reviews.isEmpty) {
      final t = _teilnehmerController.text.trim();
      return t.isEmpty ? '-' : t;
    }
    return namen.isEmpty ? '-' : namen.join('; ');
  }

  /// Hält Datum und Prüfer jeder Begehung mit Inhalt fest. Gärten ohne
  /// Inhalt bekommen keine eigenen Angaben (sie übernehmen später die oben
  /// eingetragenen), damit ein späteres Datum oder ein anderer Prüfer an den
  /// bereits erfassten Begehungen nichts ändert.
  void _begehungStempeln({String? verein, String? teilnehmer, DateTime? datum}) {
    for (final review in _reviews.values) {
      if (review.hasContent || review.status != GardenStatus.open) {
        if (review.datum == null && _meinName.isNotEmpty) {
          review.erfasstVon = _meinName;
        }
        review.datum ??= datum ?? _datum;
        review.teilnehmer ??= teilnehmer ?? _teilnehmerController.text.trim();
        review.verein ??= verein ?? _vereinController.text.trim();
      } else {
        review.datum = null;
        review.teilnehmer = null;
        review.verein = null;
        review.erfasstVon = null;
      }
    }
  }

  // Werte der Kopfzeile (Datum, Verein, Prüfer) vor der letzten Änderung.
  // Sie werden an bereits erfasste Begehungen vergeben, BEVOR die neue
  // Eingabe gilt - sonst bekäme eine noch nicht festgehaltene Begehung schon
  // den neuen Wert.
  String _vereinAlt = '';
  String _teilnehmerAlt = '';
  DateTime? _datumAlt;
  bool _kopfOhneStempel = false;

  /// Tag (JJJJ-MM-TT), an dem Prüfer und Datum oben zuletzt eingetragen
  /// wurden. An einem anderen Tag wird der Prüfer geleert und das Datum auf
  /// heute gesetzt; erfasste Begehungen behalten ihre Angaben.
  String _kopfTag = '';

  static String _tagText(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  void _kopfTagespruefung() {
    final heute = _tagText(DateTime.now());
    if (_kopfTag == heute) return;
    _begehungStempeln();
    _kopfOhneStempel = true;
    _teilnehmerController.clear();
    _kopfOhneStempel = false;
    _teilnehmerAlt = '';
    _datum = DateTime.now();
    _datumAlt = _datum;
    _kopfTag = heute;
    if (mounted) setState(() {});
    _saveData();
  }

  void _kopfGeaendert() {
    if (!_kopfOhneStempel) {
      _begehungStempeln(
        verein: _vereinAlt,
        teilnehmer: _teilnehmerAlt,
        datum: _datumAlt,
      );
    }
    _vereinAlt = _vereinController.text.trim();
    _teilnehmerAlt = _teilnehmerController.text.trim();
    _saveData();
  }

  /// Verein dieser Begehung (eigene Angabe, sonst der oben eingetragene).
  String _vereinVon(GardenReview review) =>
      (review.verein ?? _vereinController.text).trim();

  /// Verein(e) für das Gesamtprotokoll.
  String _vereinTextFuer(List<GardenReview> reviews) {
    final namen = <String>{
      for (final r in reviews)
        if (_vereinVon(r).isNotEmpty) _vereinVon(r),
    };
    if (namen.isEmpty) {
      final v = _vereinController.text.trim();
      return v.isEmpty ? '-' : v;
    }
    return namen.join('; ');
  }

  /// Datum und Prüfer nur dieser einen Begehung ändern.
  Future<void> _begehungDiesesGartensAendern(GardenReview review) async {
    var datum = _datumVon(review);
    final teilnehmer = TextEditingController(text: _teilnehmerVon(review));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Begehung Garten ${review.number}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gilt nur für diesen Garten. Andere Begehungen bleiben '
                  'unverändert.',
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final gewaehlt = await showDatePicker(
                      context: ctx,
                      initialDate: datum,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (gewaehlt != null) setDlg(() => datum = gewaehlt);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Datum der Begehung',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(_datumText(datum)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: teilnehmer,
                  decoration: const InputDecoration(
                    labelText: 'Teilnehmer / Prüfer',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Speichern', maxLines: 1),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      review.datum = datum;
      review.teilnehmer = teilnehmer.text.trim();
    });
    await _saveData();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _datum,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      _begehungStempeln(datum: _datum);
      setState(() => _datum = picked);
      _datumAlt = picked;
      _kopfTag = _tagText(DateTime.now());
      _saveData();
    }
  }

  Future<String?> _persistPickedPhoto(
    XFile image, {
    required String gardenNumber,
  }) async {
    try {
      final extension = _extensionFromPath(
        image.name.isEmpty ? image.path : image.name,
      );
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) return null;

      final documentsDirectory = await getApplicationDocumentsDirectory();
      final photoDirectory = Directory(
        '${documentsDirectory.path}${Platform.pathSeparator}garden_photos',
      );
      if (!await photoDirectory.exists()) {
        await photoDirectory.create(recursive: true);
      }

      final targetName =
          'garden_${_safeFilePart(gardenNumber)}_${DateTime.now().microsecondsSinceEpoch}$extension';
      final targetFile = File(
        '${photoDirectory.path}${Platform.pathSeparator}$targetName',
      );
      await targetFile.writeAsBytes(bytes, flush: true);
      return targetFile.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _capturePhoto() async {
    if (_selectedGarden.isEmpty) {
      _showMessage('Bitte zuerst eine Gartennummer auswählen oder anlegen.');
      return;
    }

    final review = _ensureReview(_selectedGarden);
    if (review.gesperrt) {
      _showMessage('Garten ${review.number} ist gespeichert und lässt sich nicht mehr ändern.');
      return;
    }
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
    );
    if (image == null) return;

    final storedPhoto = await _persistPickedPhoto(
      image,
      gardenNumber: review.number,
    );
    if (storedPhoto == null) {
      _showMessage('Das aufgenommene Foto konnte nicht gespeichert werden.');
      return;
    }

    setState(() {
      review.photos.add(storedPhoto);
      if (review.status != GardenStatus.finished) {
        review.status = GardenStatus.inProgress;
      }
    });
    _saveData();
  }

  Future<void> _renameSelectedGarden() async {
    if (_selectedGarden.isEmpty) return;
    final aktuell = _reviews[_selectedGarden];
    if (aktuell != null && aktuell.gesperrt) {
      _showMessage(
        'Garten $_selectedGarden ist gespeichert, die Nummer lässt sich nicht '
        'mehr ändern.',
      );
      return;
    }

    final controller = TextEditingController(text: _selectedGarden);
    final newNumber = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gartennummer ändern'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Neue Gartennummer',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Ändern'),
          ),
        ],
      ),
    );
    controller.dispose();

    final cleaned = _normalizeGardenNumber(newNumber ?? '');
    if (cleaned.isEmpty || cleaned == _selectedGarden) return;

    if (_reviews.containsKey(cleaned)) {
      _showMessage('Garten $cleaned ist bereits vorhanden.');
      return;
    }

    final review = _reviews.remove(_selectedGarden);
    if (review == null) return;

    setState(() {
      review.number = cleaned;
      _reviews[cleaned] = review;
      _selectedGarden = cleaned;
      _searchController.clear();
    });
    await _saveData();
    _showMessage('Gartennummer wurde geändert.');
  }

  Future<void> _uploadPhotos() async {
    if (_selectedGarden.isEmpty) {
      _showMessage('Bitte zuerst eine Gartennummer auswählen oder anlegen.');
      return;
    }

    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      initialDirectory: await dialogStartOrdner('foto'),
    );
    if (picked.isEmpty) return;
    await dialogOrdnerMerken('foto', picked.first.path);

    final review = _ensureReview(_selectedGarden);
    if (review.gesperrt) {
      _showMessage('Garten ${review.number} ist gespeichert und lässt sich nicht mehr ändern.');
      return;
    }
    final addedPhotos = <String>[];

    final photoDocs = await getApplicationDocumentsDirectory();
    final photoDir = Directory(
      '${photoDocs.path}${Platform.pathSeparator}garden_photos',
    );
    if (!await photoDir.exists()) {
      await photoDir.create(recursive: true);
    }

    for (final file in picked) {
      final ext = _extensionFromPath(file.name);
      final sourcePath = file.path;
      if (sourcePath == null || sourcePath.isEmpty) {
        continue;
      }
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) continue;

      final targetName =
          'garden_${_safeFilePart(_selectedGarden)}_${DateTime.now().microsecondsSinceEpoch}$ext';
      final targetFile = File(
        '${photoDir.path}${Platform.pathSeparator}$targetName',
      );
      await sourceFile.copy(targetFile.path);
      addedPhotos.add(targetFile.path);
    }

    if (addedPhotos.isEmpty) {
      _showMessage('Es wurden keine Fotos übernommen.');
      return;
    }

    setState(() {
      review.photos.addAll(addedPhotos);
      if (review.status != GardenStatus.finished) {
        review.status = GardenStatus.inProgress;
      }
    });
    await _saveData();
    _showMessage('${addedPhotos.length} Foto(s) hinzugefügt.');
  }

  Future<void> _markSelectedGardenWithoutDefects() async {
    if (_selectedGarden.isEmpty) {
      _showMessage('Bitte zuerst eine Gartennummer auswählen oder anlegen.');
      return;
    }

    final review = _ensureReview(_selectedGarden);
    if (review.gesperrt) {
      _showMessage('Garten ${review.number} ist gespeichert und lässt sich nicht mehr ändern.');
      return;
    }
    setState(() {
      for (final key in review.defects.keys.toList()) {
        review.defects[key] = false;
      }
      review.checkedWithoutDefects = true;
      review.recheckEnabled = false;
      review.fixedDefects.clear();
      review.recheckDate = null;
      review.status = GardenStatus.inProgress;
    });
    await _saveData();
    _showMessage(
      'Garten $_selectedGarden ist ohne Mängel erfasst. Bitte unterschreiben '
      'und „Garten als fertig markieren“ wählen.',
    );
  }

  Future<void> _deletePhoto(String path) async {
    if (_selectedGarden.isEmpty) return;
    final review = _ensureReview(_selectedGarden);
    if (review.gesperrt) return;

    setState(() {
      review.photos.remove(path);
      if (!review.hasContent) {
        review.status = GardenStatus.open;
      }
    });

    try {
      if (!_isDataImage(path)) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (_) {}

    _saveData();
  }

  PdfColor _pdfDefectColor(double percent) {
    if (percent > 75) {
      return PdfColor(0.85, 0.2, 0.2);
    }
    if (percent >= 50) {
      return PdfColor(0.95, 0.45, 0.2);
    }
    if (percent >= 30) {
      return PdfColor(0.95, 0.8, 0.2);
    }
    return PdfColor(0.4, 0.73, 0.42);
  }

  pw.Widget _buildDefectChartPdf() {
    if (_totalGardensCount <= 0) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(border: pw.Border.all()),
        child: pw.Text(
          'Kein Diagramm möglich, da keine Gesamtanzahl der Gärten eingetragen ist.',
        ),
      );
    }

    final stats = _defectStats.entries.where((e) => e.value > 0).toList();

    if (stats.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(border: pw.Border.all()),
        child: pw.Text('Keine Mängel für ein Diagramm vorhanden.'),
      );
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all()),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Diagramm der Mängel in Abhängigkeit der Gesamtanzahl der Gärten',
            style: _pdfStil(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Grundlage: $_totalGardensCount Gärten = 100 %',
            style: _pdfStil(fontSize: 9),
          ),
          pw.SizedBox(height: 10),
          ...stats.map((entry) {
            final percent = (entry.value / _totalGardensCount) * 100;
            final barColor = _pdfDefectColor(percent);

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${entry.key}: ${entry.value} von $_totalGardensCount Gärten (${_prozentDe(percent)} %)',
                    style: _pdfStil(fontSize: 9),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Container(
                    height: 14,
                    width: 400,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(width: 0.5),
                    ),
                    child: pw.Row(
                      children: [
                        pw.Container(
                          width: 400 * (percent.clamp(0, 100) / 100),
                          height: 14,
                          color: barColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          pw.SizedBox(height: 6),
          pw.Text(
            'Farblogik: ab 30 % gelb, ab 50 % gelb/rot, über 75 % rot',
            style: _pdfStil(fontSize: 8),
          ),
        ],
      ),
    );
  }

  Future<void> _createPdf() async {
    final pdf = pw.Document(theme: _pdfTheme());
    final reviews =
        _reviews.values.where((review) => review.hasContent).toList()
          ..sort((a, b) => _compareGardenNumbers(a.number, b.number));
    // Jede Begehung behält ihr Datum und ihren Prüfer; im Kopf steht der Tag
    // (oder von – bis) und die Liste der Prüfer.
    final dateText = _datumTextFuer(reviews);
    final teilnehmerText = _teilnehmerTextFuer(reviews);

    final pw.MemoryImage? logoImage = await _loadPdfLogoImage();
    await pdfFotosVorbereiten(
      _reviews.values.expand((r) => r.photos),
    );

    pdf.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 12),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(width: 1)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logoImage != null)
                  pw.Image(logoImage, width: 56, height: 56),
                if (logoImage != null) pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        GartenbegehungApp.appTitle,
                        style: _pdfStil(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        GartenbegehungApp.organizationName,
                        style: _pdfStil(fontSize: 10),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Protokoll zur Gartenbegehung',
                        style: _pdfStil(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: pw.BoxDecoration(border: pw.Border.all()),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Datum',
                        style: _pdfStil(fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(dateText),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Grunddaten',
                  style: _pdfStil(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Table(
                  border: pw.TableBorder.all(),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(5),
                  },
                  children: [
                    _pdfRow('Kleingartenverein', _vereinTextFuer(reviews)),
                    _pdfRow('Teilnehmer / Prüfer', teilnehmerText),
                    _pdfRow('Anzahl bewerteter Gärten', '${reviews.length}'),
                    _pdfRow('Gesamtzahl der Gärten', '$_totalGardensCount'),
                    _pdfRow(
                      'Gärten mit Mängeln',
                      '$_gardensWithDefects (${_prozentDe(_defectPercent)} %)',
                    ),
                    _pdfRow(
                      'Gärten ohne Mängel',
                      '$_gardensWithoutDefects (${_prozentDe(_ohneMaengelAnzeige)} %)',
                    ),
                    if (AppConfig.current.includeClubRating)
                      _pdfRow(
                        'Gesamtpunktzahl Verein',
                        '$_protocolTotal / 100',
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (AppConfig.current.includeClubRating) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Punkteprotokoll Verein',
              style: _pdfStil(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            ..._protocolSections.map((section) {
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 12),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(border: pw.Border.all()),
                      child: pw.Text(
                        section.title,
                        style: _pdfStil(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Table(
                      border: pw.TableBorder.all(),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(6),
                        1: const pw.FlexColumnWidth(1.5),
                        2: const pw.FlexColumnWidth(1.5),
                      },
                      children: [
                        pw.TableRow(
                          children: [
                            _pdfHeaderCell('Bewertungspunkt'),
                            _pdfHeaderCell('Soll'),
                            _pdfHeaderCell('Ist'),
                          ],
                        ),
                        ...section.items.map(
                          (item) => pw.TableRow(
                            children: [
                              _pdfCell(item.label),
                              _pdfCell('0-${item.maxPoints}'),
                              _pdfCell('${item.currentPoints}'),
                            ],
                          ),
                        ),
                        pw.TableRow(
                          children: [
                            _pdfHeaderCell('Abschnittssumme'),
                            _pdfHeaderCell('0-${section.maxPoints}'),
                            _pdfHeaderCell('${section.totalPoints}'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 10),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(border: pw.Border.all()),
              child: pw.Text(
                'Gesamtpunktzahl Verein: $_protocolTotal / 100',
                style: _pdfStil(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
          pw.SizedBox(height: 20),
          pw.Text(
            'Gartenbegehung je Parzelle',
            style: _pdfStil(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Gesamtübersicht der Anlage',
                  style: _pdfStil(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  '$_totalGardensCount Gärten, davon $_gardensWithDefects mit Mängeln (${_prozentDe(_defectPercent)} %) und $_gardensWithoutDefects ohne Mängel (${_prozentDe(_ohneMaengelAnzeige)} %)',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          _buildDefectChartPdf(),
          pw.SizedBox(height: 8),
          ...reviews.map((review) {
            final activeDefects = review.defects.entries
                .where((entry) => entry.value)
                .map((entry) => entry.key)
                .toList();

            final photoWidgets = review.photos
                .map(buildPdfPhotoWidget)
                .whereType<pw.Widget>()
                .toList();

            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 16),
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(border: pw.Border.all()),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Garten ${review.number}',
                        style: _pdfStil(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text('Status: ${review.statusLabel}'),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                  pw.Table(
                    border: pw.TableBorder.all(),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(2),
                      1: const pw.FlexColumnWidth(6),
                    },
                    children: [
                      _pdfRow(
                        'Begehung am',
                        _datumText(_datumVon(review)),
                      ),
                      _pdfRow(
                        'Teilnehmer / Prüfer',
                        _teilnehmerVon(review).isEmpty
                            ? '-'
                            : _teilnehmerVon(review),
                      ),
                      if ((review.erfasstVon ?? '').isNotEmpty)
                        _pdfRow('Erfasst von', review.erfasstVon!),
                      _pdfRow(
                        'Mängel',
                        activeDefects.isEmpty
                            ? (review.checkedWithoutDefects
                                  ? 'ohne Mängel geprüft'
                                  : 'keine Auswahl')
                            : activeDefects.join(', '),
                      ),
                      _pdfRow(
                        'Bemerkung',
                        review.remarkController.text.trim().isEmpty
                            ? '-'
                            : review.remarkController.text.trim(),
                      ),
                      _pdfRow('Anzahl Fotos', '${review.photos.length}'),
                    ],
                  ),
                  if (photoWidgets.isNotEmpty) ...[
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Fotos',
                      style: _pdfStil(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Wrap(spacing: 8, runSpacing: 8, children: photoWidgets),
                  ],
                ],
              ),
            );
          }),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Rechte: Stadtverband der Gartenfreunde Halle/Saale e. V.',
                style: _pdfStil(fontSize: 8),
              ),
              pw.Text(
                'Entwicklung: ${Nutzungsbedingungen.entwicklung} ${GartenbegehungApp.appVersion}',
                style: _pdfStil(fontSize: 8),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Seite ${context.pageNumber} / ${context.pagesCount}',
                style: _pdfStil(fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );

    final pdfBytes = await pdf.save();
    final fileName =
        '${AppConfig.current.backupFilePrefix}_protokoll_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfPreviewPage(
          bytes: pdfBytes,
          fileName: fileName,
        ),
      ),
    );
    if (mounted) setState(() => _dokumenteStand++);
  }

  /// Logo für die PDFs: Vereinslogo, wenn in den Einstellungen gewählt und
  /// vorhanden, sonst das Logo des Stadtverbands (Platzhalter).
  Future<pw.MemoryImage?> _loadPdfLogoImage() async {
    try {
      if (_pdfLogoVerein && _vereinslogo != null) {
        return pw.MemoryImage(_vereinslogo!);
      }
    } catch (_) {}
    try {
      final logoBytes = await rootBundle.load(AppConfig.current.logoAsset);
      return pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  pw.Document _buildGardenPdfDocument(
    GardenReview review, {
    required pw.MemoryImage? logoImage,
    required String dateText,
  }) {
    final pdf = pw.Document(theme: _pdfTheme());
    final activeDefects = review.defects.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    final photoWidgets = review.photos
        .map(buildPdfPhotoWidget)
        .whereType<pw.Widget>()
        .toList();

    pdf.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 12),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(width: 1)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logoImage != null)
                  pw.Image(logoImage, width: 56, height: 56),
                if (logoImage != null) pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        GartenbegehungApp.appTitle,
                        style: _pdfStil(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        GartenbegehungApp.organizationName,
                        style: _pdfStil(fontSize: 10),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Protokoll zur Gartenbegehung - Einzelgarten',
                        style: _pdfStil(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: pw.BoxDecoration(border: pw.Border.all()),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Datum',
                        style: _pdfStil(fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(dateText),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Grunddaten',
                  style: _pdfStil(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Table(
                  border: pw.TableBorder.all(),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(5),
                  },
                  children: [
                    _pdfRow(
                      'Kleingartenverein',
                      _vereinVon(review).isEmpty ? '-' : _vereinVon(review),
                    ),
                    _pdfRow(
                      'Teilnehmer / Prüfer',
                      _teilnehmerVon(review).isEmpty
                          ? '-'
                          : _teilnehmerVon(review),
                    ),
                    if ((review.erfasstVon ?? '').isNotEmpty)
                      _pdfRow('Erfasst von', review.erfasstVon!),
                    _pdfRow('Garten', review.number),
                    _pdfRow('Status', review.statusLabel),
                    if (review.gespeichertAm != null)
                      _pdfRow(
                        'Gespeichert am',
                        DateFormat('dd.MM.yyyy HH:mm').format(review.gespeichertAm!),
                      ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Garten ${review.number}',
                  style: _pdfStil(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Mängel',
                  style: _pdfStil(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                if (activeDefects.isEmpty)
                  pw.Text(
                    review.checkedWithoutDefects
                        ? 'ohne Mängel geprüft'
                        : 'keine Auswahl',
                    style: _pdfStil(fontSize: 10),
                  )
                else
                  pw.Table(
                    border: pw.TableBorder.all(),
                    columnWidths: review.recheckEnabled
                        ? {
                            0: const pw.FlexColumnWidth(6),
                            1: const pw.FlexColumnWidth(2),
                          }
                        : {0: const pw.FlexColumnWidth(1)},
                    children: [
                      if (review.recheckEnabled)
                        pw.TableRow(
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.grey200,
                          ),
                          children: [
                            _pdfHeaderCell('Mangel'),
                            _pdfHeaderCell('Nachkontrolle'),
                          ],
                        ),
                      for (final defect in activeDefects)
                        pw.TableRow(
                          children: [
                            _pdfCell(defect),
                            if (review.recheckEnabled)
                              _pdfCheckCell(
                                review.fixedDefects.contains(defect),
                              ),
                          ],
                        ),
                    ],
                  ),
                if (review.recheckEnabled && review.recheckDate != null) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Letzte Nachkontrolle: ${DateFormat('dd.MM.yyyy').format(review.recheckDate!)}',
                    style: _pdfStil(fontSize: 9),
                  ),
                ],
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(6),
                  },
                  children: [
                    _pdfRow(
                      'Bemerkung',
                      review.remarkController.text.trim().isEmpty
                          ? '-'
                          : review.remarkController.text.trim(),
                    ),
                    _pdfRow('Anzahl Fotos', '${review.photos.length}'),
                  ],
                ),
                if (photoWidgets.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Fotos',
                    style: _pdfStil(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Wrap(spacing: 8, runSpacing: 8, children: photoWidgets),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 24),
          _pdfUnterschriftenBlock(
            'Digitale Kenntnisnahme',
            review.unterschriften,
          ),
          for (final n in review.nachkontrollen.where((n) => n.gespeichert))
            ..._pdfNachkontrolle(review, n),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Rechte: Stadtverband der Gartenfreunde Halle/Saale e. V.',
                style: _pdfStil(fontSize: 8),
              ),
              pw.Text(
                'Entwicklung: ${Nutzungsbedingungen.entwicklung} ${GartenbegehungApp.appVersion}',
                style: _pdfStil(fontSize: 8),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Seite ${context.pageNumber} / ${context.pagesCount}',
                style: _pdfStil(fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );

    return pdf;
  }

  // ------------------------------------------------- Kleingartenverwaltung
  // 4.2.0: Gartennummern und Verein aus dem gemeinsamen Datenordner laden,
  // Begehungsprotokolle dort bei der Parzelle ablegen.

  Future<void> _kgvStatusAktualisieren() {
    // Läuft schon eine Prüfung, auf deren Ergebnis warten statt eine zweite
    // zu starten.
    return _statusLauf ??= _kgvStatusErmitteln().whenComplete(
      () => _statusLauf = null,
    );
  }

  static const Duration _ordnerWartezeit = Duration(seconds: 10);

  /// Ermittelt den Zustand des Speicherorts bei jedem Start und jedem
  /// Verbinden neu. Ein Fehlerzustand wird nie gespeichert.
  /// Ordner: Freigabe (macOS-Lesezeichen) neu auflösen, Erreichbarkeit
  /// prüfen, Verein lesen. Nicht erreichbar (auch ein Lesezeichen, das sich
  /// nicht auflösen lässt) ist grau, ein echter Fehler rot.
  Future<void> _kgvStatusErmitteln() async {
    var name = '';
    var fehler = '';
    var technik = '';
    var offline = false;
    var ordnerWeg = false;
    var adresse = '';
    var macInfo = '';
    DateTime? stand;
    DateTime? ordnerStand;
    final istOrdner = !_kgv.istCloud && _kgv.ordner != null;
    if (_kgv.aktiv) {
      var zugriff = const MacZugriff('ok');
      try {
        if (istOrdner) {
          // Wie in der Kleingartenverwaltung: zuerst die Freigabe ohne
          // Einhängen einlösen, ist der Ordner dann nicht da, ein zweites Mal
          // mit stillem Einhängen (ohne Meldung von macOS).
          String ohneSchraeg(String p) => p.replaceAll(RegExp(r'/+$'), '');
          Future<bool> pruefen() async {
            if (zugriff.ok && zugriff.pfad.isNotEmpty) {
              // Hat sich der Einhängepunkt geändert (z. B. „Cloud 113-1“), gilt
              // der aufgelöste Pfad des Lesezeichens – derselbe Ordner.
              final neu = ohneSchraeg(zugriff.pfad);
              if (neu.isNotEmpty &&
                  neu != ohneSchraeg(_kgv.pfad) &&
                  await Directory(neu).exists()) {
                await _kgv.setzen(neu);
              }
            }
            return _kgv.ordner!.erreichbar().timeout(
              _ordnerWartezeit,
              onTimeout: () => false,
            );
          }

          zugriff = await macOrdnerZugriffHerstellen(
            _kgv.pfad,
            zeit: _ordnerWartezeit,
          );
          var da = await pruefen();
          if (!da && zugriff.status != 'keinLesezeichen') {
            zugriff = await macOrdnerZugriffHerstellen(
              _kgv.pfad,
              einhaengen: true,
              zeit: Duration(seconds: _kgvVerbindet ? 8 : 45),
            );
            da = await pruefen();
          }
          if (!zugriff.ok) {
            macInfo = zugriff.status == 'keinLesezeichen'
                ? 'Für diesen Ordner ist keine macOS-Freigabe gespeichert.'
                : 'Die gespeicherte macOS-Freigabe lässt sich nicht einlösen'
                      '${zugriff.fehler.isEmpty ? '' : ' (${zugriff.fehler})'}.';
          } else if (!da) {
            macInfo =
                'Die macOS-Freigabe ist gültig, der Ordner antwortet aber '
                'nicht (NAS/VPN prüfen).';
          }
          if (!da) ordnerWeg = true;
        }
        if (!ordnerWeg) {
          final k = await _kgv.lesen().timeout(_ordnerWartezeit);
          name = k?.vereinsname ?? '';
          offline = _kgv.offline;
          stand = _kgv.cloudStand;
          if (istOrdner) ordnerStand = DateTime.now();
        }
      } on TimeoutException {
        if (_kgv.istCloud) {
          offline = true;
          stand = _kgv.cloudStand;
        } else {
          ordnerWeg = true;
        }
      } on SvgCloudOffline {
        // SVGCloud ohne Netz und noch nie geladen
        offline = true;
        stand = _kgv.cloudStand;
      } catch (e) {
        var weg = false;
        if (istOrdner) {
          final da = await _kgv.ordner!.erreichbar().timeout(
            _ordnerWartezeit,
            onTimeout: () => false,
          );
          // Ordner weg, oder die Freigabe ließ sich nicht erneuern und der
          // Zugriff wird verweigert: gilt als „nicht erreichbar“, nicht als
          // Fehler.
          weg = !da || (!zugriff.ok && _zugriffVerweigert(e));
        }
        if (weg) {
          ordnerWeg = true;
        } else {
          technik = cloudFehlerText(e);
          fehler = _fehlerKlartext(e);
        }
      }
      if (_kgv.istCloud) {
        try {
          final z = await _kgv.cloud.verbindung.zugang();
          adresse = z == null ? '' : z.adresse.toString();
        } catch (_) {}
      }
    }
    final logo = await _vereinslogoLaden();
    if (mounted) {
      setState(() {
        _kgvVereinsname = name;
        _kgvFehler = fehler;
        _kgvFehlerTechnik = technik;
        _kgvOffline = offline;
        _ordnerNichtErreichbar = ordnerWeg;
        _macZugriffInfo = ordnerWeg || fehler.isNotEmpty ? macInfo : '';
        _cloudAdresse = adresse;
        _kgvStand = stand;
        if (ordnerStand != null) _ordnerLetzterStand = ordnerStand;
        _kgvVerbindet = false;
        dialogDatenordner = (!_kgv.istCloud && _kgv.ordner != null)
            ? _kgv.pfad
            : null;
        _vereinslogo = logo;
        _ordnerPfadController.text = _kgv.ordner != null ? _kgv.pfad : '';
      });
    }
    if (_kgv.aktiv && !ordnerWeg && !offline && fehler.isEmpty) {
      await _vereinsdatenAbgleichen();
    }
  }

  /// Gemeinsame Vereinsdaten (05.12.2026, Baustein svg_datenordner): gleich
  /// in allen vier Apps. Die Gartenbegehung führt davon nur den Vereinsnamen;
  /// das Vereinslogo liest sie ohnehin aus logos/. Eine neu dazugenommene
  /// Gartenbegehung übernimmt den Namen, ohne dass er neu eingetippt wird.
  Future<void> _vereinsdatenAbgleichen() async {
    if (!_kgv.aktiv || !mounted) return;
    try {
      final SvgVereinsdatenOrt ort = _kgv.istCloud
          ? SvgVereinsdatenInDerCloud(
              vereinDatei: await _kgv.cloud.daten('daten/verein.json'),
              speicher: _kgv.cloud.verbindung,
            )
          : SvgVereinsdatenImOrdner(_kgv.ordner!, app: 'Gartenbegehung');
      final prefs = await SharedPreferences.getInstance();
      const schluessel = 'vereinsdaten_abgleich_v1';
      final erledigt = prefs.getString(schluessel) == _kgv.ablageKennung;
      final von = [
        'Gartenbegehung',
        if (_meinName.trim().isNotEmpty) _meinName.trim(),
      ].join(' · ');
      var stand = await SvgVereinsdatenAbgleich.pruefen(
        ort: ort,
        appWerte: {'vereinsname': _vereinController.text.trim()},
        schonAbgeglichen: erledigt,
        geaendertVon: von,
        benutzer: _meinName,
      );
      if (stand.schritt == SvgVereinsdatenSchritt.abgleichNoetig) {
        if (!mounted) return;
        final wahl = await zeigeVereinsdatenAbgleich(
          context,
          appName: 'Gartenbegehung',
          bezeichnung: SvgVereinsdaten.bezeichnung,
          felder: stand.felder,
          gemeinsam: stand.werte,
          app: stand.appWerte,
        );
        if (wahl == null) return;
        stand = await SvgVereinsdatenAbgleich.anwenden(
          ort: ort,
          stand: stand,
          nimmApp: wahl.app,
          geaendertVon: von,
          benutzer: _meinName,
        );
      }
      if (stand.schritt == SvgVereinsdatenSchritt.nichts) return;
      await prefs.setString(schluessel, _kgv.ablageKennung);
      final name = (stand.werte['vereinsname'] ?? '').trim();
      if (name.isNotEmpty && name != _vereinController.text.trim() && mounted) {
        // Ohne Stempel der laufenden Begehung: es ist dieselbe Angabe.
        final vorher = _kopfOhneStempel;
        _kopfOhneStempel = true;
        _vereinController.text = name;
        _kopfOhneStempel = vorher;
        setState(() {});
      }
    } catch (_) {
      // Vereinsdaten sind eine Erleichterung; ein Fehler hier hält nichts auf.
    }
  }

  static bool _zugriffVerweigert(Object e) =>
      e is FileSystemException &&
      (e.osError?.errorCode == 1 || e.osError?.errorCode == 13);

  /// Grund eines echten Fehlers im Klartext (für den Hinweis der Marke).
  String _fehlerKlartext(Object e) {
    if (_kgv.istCloud) return cloudFehlerText(e);
    final ordner = _ordnerKurzname();
    if (e is FileSystemException) {
      final code = e.osError?.errorCode;
      if (code == 1 || code == 13) {
        return Platform.isMacOS
            ? 'Keine Zugriffsrechte auf den Datenordner „$ordner“: Die App '
                  'hat die Freigabe dafür nicht (mehr).'
            : 'Keine Zugriffsrechte auf den Datenordner „$ordner“. Bitte die '
                  'Leserechte des Kontos auf dem Ordner prüfen.';
      }
      if (code == 30) {
        return 'Der Datenordner „$ordner“ ist schreibgeschützt.';
      }
      return 'Der Datenordner „$ordner“ lässt sich nicht lesen: '
          '${e.message}${e.path == null || e.path!.isEmpty ? '' : ' (${e.path})'}.';
    }
    if (e is FormatException) {
      return 'Die gemeinsame Datendatei „daten/app_daten.json“ im Ordner '
          '„$ordner“ ist leer oder beschädigt (${e.message}). Sie wird nicht '
          'verändert.';
    }
    return 'Beim Lesen des Datenordners „$ordner“ ist ein unerwarteter Fehler '
        'aufgetreten: ${cloudFehlerText(e)}';
  }

  /// true = der Speicherort ist eingestellt, aber gerade nicht in Ordnung
  /// (nicht erreichbar oder Fehler).
  bool get _verbindungGestoert =>
      _kgv.aktiv &&
      (_ordnerNichtErreichbar || _kgvOffline || _kgvFehler.isNotEmpty);

  /// Alle 30 Sekunden: Ist der Ordner (oder die SVGCloud) gestört, neu
  /// verbinden – ohne neue Ordnerwahl.
  Future<void> _verbindungNachsehen() async {
    if (!mounted || _kgvBusy || _statusLauf != null) return;
    if (!_verbindungGestoert) return;
    await _verbindungWiederHerstellen();
  }

  /// Freigabe neu auflösen, Zustand und Verein neu einlesen. War der Speicherort
  /// gestört und ist wieder da: kurze Meldung, Protokolle nachholen.
  Future<void> _verbindungWiederHerstellen({bool manuell = false}) async {
    if (_statusLauf != null) return;
    final war = _verbindungGestoert;
    if (war) _nachOffline = true;
    if (_kgv.istCloud) await _cloudNachholen();
    await _kgvStatusAktualisieren();
    if (!mounted) return;
    if (war && !_verbindungGestoert) {
      _showMessage('Wieder verbunden mit ${_speicherortName()}');
      _protokolleAutomatischAblegen();
    } else if (manuell && _verbindungGestoert) {
      _showMessage(
        _kgvFehler.isNotEmpty
            ? _kgvFehler
            : '${_speicherortName()} ist weiterhin nicht erreichbar.',
      );
    }
  }

  /// SVGCloud: ohne Netz gemerkte Änderungen nachholen (App-Start, Rückkehr in
  /// die App, „Jetzt neu laden“). Hat inzwischen ein anderes Gerät gespeichert,
  /// kommt die Rückfrage „Neu laden / Meine Fassung“. Ohne Netz bleibt alles
  /// gemerkt.
  Future<void> _cloudNachholen() async {
    if (!_kgv.istCloud) return;
    try {
      if (!await _kgv.cloud.gekoppelt()) return;
      final konflikte = await _kgv.cloud.nachholen();
      _offlineUebertragen += _kgv.cloud.zuletztUebertragen;
      for (final pfad in konflikte) {
        if (!mounted) return;
        await _cloudKonfliktFragen(pfad);
      }
    } on SvgCloudOffline {
      // bleibt gemerkt, wird beim nächsten Mal nachgeholt
    } catch (e) {
      _showMessage('SVGCloud: ${cloudFehlerText(e)}');
    }
  }

  Future<void> _cloudKonfliktFragen(String pfad) async {
    final name = pfad.split('/').last;
    final meine = await _kgv.cloud.ausstehendeFassung(pfad);
    if (!mounted) return;
    final wahl = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Daten wurden geändert'),
        content: Text('„$name“\n\n${LokalerStandTexte.konflikt}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'neu'),
            child: const Text(LokalerStandTexte.knopfNeuLaden),
          ),
          if (meine != null)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'meine'),
              child: const Text(LokalerStandTexte.knopfMeineFassung),
            ),
        ],
      ),
    );
    try {
      if (wahl == 'meine') {
        await _kgv.cloud.meineFassungSpeichern(pfad);
      } else {
        await _kgv.cloud.ausstehendVerwerfen(pfad);
      }
    } on SvgCloudOffline {
      // bleibt gemerkt
    } catch (e) {
      _showMessage('SVGCloud: ${cloudFehlerText(e)}');
    }
  }

  Future<void> _zuletztGespeichertLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_zuletztGespeichertSchluessel);
      if (ms != null && mounted) {
        _zuletztGespeichert.value = DateTime.fromMillisecondsSinceEpoch(ms);
      }
    } catch (_) {}
  }

  /// „Jetzt neu laden“: Verein, Logo und Erreichbarkeit des Datenordners
  /// neu einlesen.
  Future<void> _jetztNeuLaden() async {
    if (!_kgv.aktiv) return;
    setState(() => _kgvBusy = true);
    try {
      await _cloudNachholen();
      await _kgvStatusAktualisieren();
      _showMessage(
        _kgvFehler.isNotEmpty
            ? _kgvFehler
            : _ordnerNichtErreichbar
            ? 'Der Datenordner ist gerade nicht erreichbar.'
            : _kgvOffline
            ? 'Die SVGCloud ist nicht erreichbar. Es gilt der zuletzt '
                  'geladene Stand.'
            : _kgv.istCloud
            ? 'SVGCloud neu geladen.'
            : 'Datenordner neu geladen.',
      );
    } finally {
      if (mounted) setState(() => _kgvBusy = false);
    }
    if (mounted &&
        _kgvFehler.isEmpty &&
        !_kgvOffline &&
        !_ordnerNichtErreichbar) {
      _protokolleAutomatischAblegen();
    }
  }

  /// „Ordnerpfad speichern“ (nur Windows und Android): getippten Pfad wie
  /// „Ordner auswählen“ prüfen und übernehmen.
  Future<void> _ordnerPfadSpeichern() async {
    final pfad = _ordnerPfadController.text.trim();
    if (pfad.isEmpty) {
      _showMessage('Bitte einen Ordnerpfad eingeben.');
      return;
    }
    if (!await Directory(pfad).exists()) {
      _showMessage('Diesen Ordner gibt es nicht oder er ist nicht erreichbar: $pfad');
      return;
    }
    await _datenordnerUebernehmen(pfad);
  }

  static const List<String> _logoEndungen = ['.png', '.jpg', '.jpeg'];

  Future<File> _eigenesLogoDatei(String endung) async {
    final docs = await getApplicationDocumentsDirectory();
    final ordner = Directory('${docs.path}${Platform.pathSeparator}Vereinslogo');
    if (!await ordner.exists()) await ordner.create(recursive: true);
    return File('${ordner.path}${Platform.pathSeparator}vereinslogo$endung');
  }

  Future<void> _logoEinstellungLaden() async {
    try {
      final b = await rootBundle.load(AppConfig.current.logoAsset);
      _verbandLogo = b.buffer.asUint8List();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      _pdfLogoVerein = prefs.getBool('pdfLogoVerein') ?? true;
      _datenordnerLogoAus = prefs.getBool('logoDatenordnerAus') ?? false;
    } catch (_) {}
    final logo = await _vereinslogoLaden();
    if (mounted) setState(() => _vereinslogo = logo);
  }

  /// Vereinslogo: zuerst die in den Einstellungen gewählte Datei, sonst ein
  /// Bild aus `<Datenordner>/logos/` (bevorzugt „vereinslogo.*“). PDF
  /// unterstützt nur png und jpg. Setzt `_vereinslogoQuelle`.
  Future<Uint8List?> _vereinslogoLaden() async {
    _vereinslogoQuelle = null;
    try {
      for (final e in _logoEndungen) {
        final f = await _eigenesLogoDatei(e);
        if (await f.exists()) {
          final bytes = await f.readAsBytes();
          if (await _bildGueltig(bytes)) {
            _vereinslogoQuelle = 'eigene';
            return bytes;
          }
        }
      }
      if (_datenordnerLogoAus) return null;
      if (_kgv.istCloud) {
        final bytes = await _kgv.cloud.logoLaden();
        if (bytes != null && await _bildGueltig(bytes)) {
          _vereinslogoQuelle = 'datenordner';
          return bytes;
        }
        return null;
      }
      final ordner = _kgv.ordner;
      if (ordner == null) return null;
      final logos = Directory('${ordner.wurzel}${Platform.pathSeparator}logos');
      if (!await logos.exists()) return null;
      final bilder = <File>[];
      await for (final e in logos.list(followLinks: false)) {
        final n = e.path.toLowerCase();
        if (e is File && _logoEndungen.any(n.endsWith)) bilder.add(e);
      }
      if (bilder.isEmpty) return null;
      bilder.sort((a, b) {
        final ka = _dateiName(a).toLowerCase().startsWith('vereinslogo') ? 0 : 1;
        final kb = _dateiName(b).toLowerCase().startsWith('vereinslogo') ? 0 : 1;
        return ka != kb ? ka.compareTo(kb) : a.path.compareTo(b.path);
      });
      for (final bild in bilder) {
        final bytes = await bild.readAsBytes();
        if (await _bildGueltig(bytes)) {
          _vereinslogoQuelle = 'datenordner';
          return bytes;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Ein beschädigtes Bild darf weder die Seitenleiste noch ein PDF stören.
  Future<bool> _bildGueltig(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _datenordnerLogoAusSetzen(bool aus) async {
    _datenordnerLogoAus = aus;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('logoDatenordnerAus', aus);
    } catch (_) {}
    final logo = await _vereinslogoLaden();
    if (mounted) setState(() => _vereinslogo = logo);
  }

  Future<void> _pdfLogoVereinSetzen(bool verein) async {
    setState(() => _pdfLogoVerein = verein);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pdfLogoVerein', verein);
    } catch (_) {}
  }

  Future<void> _eigenesLogoWaehlen() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg'],
        dialogTitle: 'Vereinslogo auswählen',
        initialDirectory: await dialogStartOrdner('logo'),
      );
      if (picked.isEmpty) return;
      await dialogOrdnerMerken('logo', picked.first.path);
      final datei = picked.single;
      final bytes = await datei.readAsBytes();
      final name = datei.name.toLowerCase();
      final endung = name.endsWith('.png') ? '.png' : '.jpg';
      // Bild prüfen, bevor es gespeichert wird.
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      for (final e in _logoEndungen) {
        final alt = await _eigenesLogoDatei(e);
        if (await alt.exists()) await alt.delete();
      }
      final ziel = await _eigenesLogoDatei(endung);
      await ziel.writeAsBytes(bytes, flush: true);
      final logo = await _vereinslogoLaden();
      if (!mounted) return;
      setState(() => _vereinslogo = logo);
      await _pdfLogoVereinSetzen(true);
      _showMessage('Vereinslogo gespeichert. Die PDFs tragen jetzt dieses Logo.');
    } catch (e) {
      _showMessage('Das Logo konnte nicht übernommen werden: $e');
    }
  }

  Future<void> _eigenesLogoEntfernen() async {
    try {
      for (final e in _logoEndungen) {
        final f = await _eigenesLogoDatei(e);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {}
    final logo = await _vereinslogoLaden();
    if (!mounted) return;
    setState(() => _vereinslogo = logo);
    _showMessage(
      logo == null
          ? 'Das Vereinslogo ist entfernt. Die PDFs tragen wieder das Logo '
              'des Stadtverbands.'
          : 'Das gewählte Logo ist entfernt. Jetzt gilt das Logo aus dem '
              'Datenordner.',
    );
  }

  Widget _buildLogoKarte() {
    final quelleText = switch (_vereinslogoQuelle) {
      'eigene' => 'Vereinslogo: in diesen Einstellungen gewählte Datei',
      'datenordner' => 'Vereinslogo: aus dem Ordner „logos“ im Datenordner',
      _ => 'Noch kein Vereinslogo vorhanden.',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welches Logo steht auf den PDFs?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Stadtverband')),
                ButtonSegment(value: true, label: Text('Vereinslogo')),
              ],
              selected: {_pdfLogoVerein},
              onSelectionChanged: (w) => _pdfLogoVereinSetzen(w.first),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE1E6EC)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _vereinslogo != null
                      ? Image.memory(
                          _vereinslogo!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined),
                        )
                      : const Icon(Icons.image_not_supported_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(quelleText)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _pdfLogoVerein && _vereinslogo == null
                  ? 'Es ist noch kein Vereinslogo vorhanden; die PDFs tragen '
                      'deshalb vorerst das Logo des Stadtverbands.'
                  : 'Das Logo des Stadtverbands ist der Platzhalter für das '
                      'Vereinslogo. Mit „Vereinslogo“ tragen alle PDFs das Logo '
                      'deines Vereins.',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _eigenesLogoWaehlen,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Logo auswählen …'),
                ),
                if (_vereinslogoQuelle == 'eigene')
                  OutlinedButton.icon(
                    onPressed: _eigenesLogoEntfernen,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Gewähltes Logo entfernen'),
                  ),
                if (_vereinslogoQuelle == 'datenordner')
                  OutlinedButton.icon(
                    onPressed: () => _datenordnerLogoAusSetzen(true),
                    icon: const Icon(Icons.hide_image_outlined),
                    label: const Text('Logo aus dem Datenordner nicht verwenden'),
                  ),
                if (_datenordnerLogoAus && _vereinslogoQuelle != 'eigene')
                  OutlinedButton.icon(
                    onPressed: () => _datenordnerLogoAusSetzen(false),
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Logo aus dem Datenordner wieder verwenden'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const String _vereinKennungSchluessel = 'verein_kennung_v1';

  /// svg_datenordner 0.5.0: Prüft vor dem Laden oder Schreiben, ob der Ordner
  /// zum eigenen Verein gehört. true = weitermachen. Bei „anderer Verein“
  /// wird nichts geladen und nichts geschrieben; bei „unklar“ wird gefragt.
  /// Danach wird die Vereinskennung angelegt (falls noch keine da ist) und
  /// je Gerät gemerkt.
  Future<bool> _vereinPruefen(Datenordner ordner) => _vereinPruefenMit(
    ort: 'Datenordner',
    istAktiv: _kgv.ordner != null && ordner.wurzel == _kgv.pfad,
    pruefen: (name, kennung) => VereinsPruefung.pruefen(
      ordner,
      eigenerVereinsname: name,
      eigeneKennung: kennung,
    ),
    standOrt: LokalerStand.ortVonOrdner(ordner.wurzel),
    anlegen: (name) async => (await VereinsPruefung.anlegen(
      ordner,
      vereinsname: name,
      app: 'Gartenbegehung',
    )).kennung,
  );

  /// Dieselbe Prüfung für die SVGCloud: `daten/verein.json` aus der Cloud
  /// lesen, Vereinsname und Kennung vergleichen, bei Bedarf anlegen.
  Future<bool> _vereinPruefenCloud() => _vereinPruefenMit(
    ort: 'SVGCloud',
    istAktiv: _kgv.istCloud,
    pruefen: (name, kennung) => _kgv.cloud.vereinPruefen(
      eigenerVereinsname: name,
      eigeneKennung: kennung,
    ),
    standOrt: LokalerStand.ortVonCloud(_kgv.cloud.ordnerName),
    anlegen: (name) async =>
        (await _kgv.cloud.vereinAnlegen(vereinsname: name)).kennung,
  );

  /// Fragt den Namen des Vereins ab (neuer, leerer Ordner).
  Future<String?> _vereinsnameAbfragen() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name des Vereins'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Kleingartenverein',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Weiter', maxLines: 1),
          ),
        ],
      ),
    );
  }

  Future<bool> _vereinPruefenMit({
    required String ort,
    required bool istAktiv,
    required Future<VereinsErgebnis> Function(String name, String kennung)
    pruefen,
    required Future<String> Function(String name) anlegen,
    required String standOrt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await _standMigrieren(prefs);
    final gemerkt = prefs.getString(_vereinKennungSchluessel) ?? '';
    final eigenerName = _vereinController.text.trim();
    var erstbestand = false;
    final VereinsErgebnis ergebnis;
    try {
      ergebnis = await pruefen(eigenerName, gemerkt);
    } catch (e) {
      _showMessage(
        ort == 'SVGCloud'
            ? 'Die SVGCloud konnte nicht geprüft werden: ${cloudFehlerText(e)}'
            : 'Der Datenordner konnte nicht geprüft werden: $e',
      );
      return false;
    }
    if (!mounted) return false;
    if (ergebnis.status == VereinsStatus.andererVerein) {
      if (istAktiv) {
        // Der gerade benutzte Speicherort gehört einem anderen Verein: rote
        // Marke in der Titelleiste, bis eine Prüfung wieder gelingt.
        setState(() {
          _speicherortProblem = 'Anderer Verein';
          _speicherortProblemKennung = _kgv.ablageKennung;
        });
      }
      final text = ort == 'SVGCloud'
          ? 'Dieser Ordner der SVGCloud gehört zu einem anderen Verein'
                '${ergebnis.nameImOrdner.isEmpty ? '' : ' („${ergebnis.nameImOrdner}“)'}. '
                'Es wurde nichts geladen und nichts geschrieben. Bitte einen '
                'Ordner des eigenen Vereins wählen oder den Gerätezugang des '
                'eigenen Vereins eingeben.'
          : ergebnis.text;
      final kannBeitreten = ergebnis.imOrdner != null;
      final nameDort = ergebnis.nameImOrdner.isNotEmpty
          ? ergebnis.nameImOrdner
          : (ergebnis.imOrdner?.name ?? '');
      final beitreten = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Anderer Verein'),
          content: Text(
            '$text\n\n'
            '${kannBeitreten ? 'Gehört dieses Gerät zu diesem Verein, kann es ihm beitreten. '
                    'Die App übernimmt dann Namen und Kennung des Vereins aus dem Ordner. '
                    'Nichts im Ordner wird dabei verändert.\n\n' : ''}'
            'Wird dieses Gerät künftig für einen anderen Verein '
            'genutzt, zuerst unter „Einstellungen“ › „Speicherort und '
            'Datensicherung“ mit „Ordner trennen“ die Verbindung lösen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(kannBeitreten ? 'Abbrechen' : 'OK'),
            ),
            if (kannBeitreten)
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  nameDort.isEmpty
                      ? 'Diesem Verein beitreten'
                      : 'Verein beitreten',
                ),
              ),
          ],
        ),
      );
      if (beitreten != true || !kannBeitreten || !mounted) return false;
      // Zweite Frage nur, wenn auf dem Gerät schon Begehungen oder ein
      // anderer Vereinsname stehen: sie würden künftig diesem Verein gehören.
      final hatBegehungen = _reviews.values.any((r) => r.hasContent);
      final alterName = _vereinController.text.trim();
      final aendertName = alterName.isNotEmpty &&
          nameDort.isNotEmpty &&
          alterName != nameDort;
      if (hatBegehungen || aendertName) {
        final sicher = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              nameDort.isEmpty
                  ? 'Dem Verein beitreten?'
                  : 'Dem Verein „$nameDort“ beitreten?',
            ),
            content: Text(
              '${aendertName ? 'Der Vereinsname auf diesem Gerät („$alterName“) wird durch „$nameDort“ ersetzt. ' : ''}'
              '${hatBegehungen ? 'Die Begehungen, die schon auf diesem Gerät liegen, gehören zu keinem oder zu einem anderen Verein. Sie gelangen nicht ohne Ihre Entscheidung in den Ordner dieses Vereins: Gleich danach fragt die App, ob sie beiseitegelegt (gesichert und hier geleert) oder, nur wenn sie noch zu keinem Verein gehörten, mitgenommen werden. ' : ''}'
              'Das lässt sich später unter „Ordner trennen“ wieder ändern.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Ja, beitreten'),
              ),
            ],
          ),
        );
        if (sicher != true || !mounted) return false;
      }
      if (nameDort.isNotEmpty) {
        _vereinController.text = nameDort;
        await _saveData();
      }
      await prefs.setString(_vereinKennungSchluessel, ergebnis.imOrdner!.kennung);
    }
    if (ergebnis.status == VereinsStatus.unklar) {
      final weiter = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ordner prüfen'),
          content: Text(ergebnis.text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Es ist unser Ordner'),
            ),
          ],
        ),
      );
      if (weiter != true) return false;
    }
    if (ergebnis.status == VereinsStatus.ordnerLeer) {
      // Leerer Ordner: keine Warnung, sondern die Frage, ob hier ein neuer
      // Vereinsordner entstehen soll – danach der Vereinsname.
      final neu = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Leerer Ordner'),
          content: Text(
            '${ort == 'SVGCloud' ? 'Dieser Ordner der SVGCloud ist' : 'Dieser Ordner ist'} '
            'noch leer. Hier einen neuen Vereinsordner anlegen? Die App legt '
            'darin die Vereinskennung, die Begehungen und die Protokolle ab.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hier neu anlegen'),
            ),
          ],
        ),
      );
      if (neu != true || !mounted) return false;
      if (_vereinController.text.trim().isEmpty) {
        final n = await _vereinsnameAbfragen();
        if (n == null || n.isEmpty || !mounted) return false;
        _vereinController.text = n;
        await _saveData();
      }
      // Liegt auf diesem Gerät schon etwas (früherer Test, Altbestand), fließt
      // es nur nach ausdrücklicher Bestätigung in den neuen Ordner.
      if (!await _lokaleKopieLeer()) {
        final mitBegehungen = _reviews.values.where((r) => r.hasContent);
        DateTime? stand;
        for (final r in mitBegehungen) {
          final d = r.gespeichertAm ?? r.datum;
          if (d != null && (stand == null || d.isAfter(stand))) stand = d;
        }
        final anzahl = mitBegehungen.length;
        final ja = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Diesen Bestand als Erstbestand verwenden?'),
            content: Text(
              'Der Datenordner ist noch leer. Auf diesem Gerät liegt eine '
              'lokale Kopie:\n\n'
              '${_vereinController.text.trim().isEmpty ? '(Vereinsname unbekannt)' : _vereinController.text.trim()}\n'
              '$anzahl ${anzahl == 1 ? 'Begehung' : 'Begehungen'}'
              '${stand == null ? '' : '\nStand: ${DateFormat('dd.MM.yyyy').format(stand)}'}\n\n'
              'Im Zweifel „Nein, leer beginnen“: Die Kopie wird dann nicht in '
              'den Ordner geschrieben.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Ja, als Erstbestand verwenden'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Nein, leer beginnen'),
              ),
            ],
          ),
        );
        if (!mounted) return false;
        erstbestand = ja == true;
      }
    }
    if (istAktiv && _speicherortProblem.isNotEmpty) {
      setState(() {
        _speicherortProblem = '';
        _speicherortProblemKennung = '';
      });
    }
    final eigenerNameJetzt = _vereinController.text.trim();
    final name = eigenerNameJetzt.isNotEmpty
        ? eigenerNameJetzt
        : ergebnis.nameImOrdner;
    if (name.isNotEmpty || ergebnis.imOrdner != null) {
      try {
        final kennung = await anlegen(name);
        await prefs.setString(_vereinKennungSchluessel, kennung);
        await _standNachVerbinden(
          standOrt: standOrt,
          kennung: kennung,
          ergebnis: ergebnis,
          erstbestand: erstbestand,
          cloud: ort == 'SVGCloud',
        );
      } catch (_) {
        // nur lesbar (Ordner oder Schreibrecht): Laden ist trotzdem erlaubt.
      }
    }
    return true;
  }

  /// Beim Start: Betriebsart lesen. Wer schon einen Datenordner verbunden hat,
  /// bekommt „Gemeinsamer Ordner“; sonst erscheint beim ersten Start die
  /// Auswahl.
  Future<void> _betriebsartPruefen() async {
    var art = await betriebsartLesen();
    if (art.isEmpty && _kgv.aktiv) {
      art = _kgv.istCloud ? 'svgcloud' : 'ordner';
      await betriebsartSpeichern(art);
    }
    // Bis 4.2.2 hieß „SVGCloud“: ein Ordner im synchronisierten Laufwerk. Er
    // gilt jetzt als „Gemeinsamer Ordner“ und bleibt unverändert in Benutzung.
    if (art == 'svgcloud' && !_kgv.istCloud && _kgv.ordner != null) {
      art = 'ordner';
      await betriebsartSpeichern(art);
    }
    if (!mounted) return;
    setState(() => _betriebsart = art);
    if (art.isEmpty) await _betriebsartErsterStart();
  }

  Future<void> _betriebsartErsterStart() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Wo sollen die Daten liegen?'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Die Wahl lässt sich jederzeit unter Einstellungen › '
                  'Speicherort ändern.',
                ),
                const SizedBox(height: 12),
                BetriebsartKacheln(
                  aktiv: '',
                  onWahl: (art) async {
                    await _betriebsartWechseln(art);
                    if (_betriebsart == art && ctx.mounted) {
                      Navigator.pop(ctx);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Einstellungen › Datenordner: Betriebsart wechseln. Beim Wechsel auf einen
  /// anderen Ordner wird (svg_datenordner OrdnerUmzug) gefragt, ob der Inhalt
  /// des bisherigen Ordners mitgenommen werden soll; nichts wird überschrieben
  /// oder gelöscht.
  Future<void> _betriebsartWechseln(String art) async {
    if (art == 'lokal') {
      if (_kgv.aktiv) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Nur auf diesem Gerät arbeiten?'),
            content: const Text(
              'Dieses Gerät arbeitet danach nur noch mit seinen eigenen '
              'Daten. Im gemeinsamen Ordner wird nichts gelöscht, andere '
              'Geräte sind nicht betroffen.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Umstellen'),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        await _datenordnerTrennen();
      }
      await betriebsartSpeichern('lokal');
      await _standAufLokalUmstellen();
      if (mounted) setState(() => _betriebsart = 'lokal');
      return;
    }
    if (art == 'svgcloud') {
      if (_kgv.istCloud && _kgvFehler.isEmpty) {
        _showMessage('Dieses Gerät ist schon mit der SVGCloud verbunden.');
        return;
      }
      await _svgCloudVerbinden();
      return;
    }
    await _datenordnerWaehlen();
    if (!mounted) return;
    if (_kgv.ordner != null) {
      await betriebsartSpeichern(art);
      setState(() => _betriebsart = art);
    }
  }

  Future<void> _datenordnerWaehlen() async {
    // Start im bisherigen Datenordner, sonst im zuletzt gewählten; nicht
    // erreichbar (VPN aus): still der Standardstart des Systems.
    final aktuell = _kgv.ordner != null ? _kgv.pfad : '';
    String? start;
    if (aktuell.isNotEmpty &&
        await Directory(aktuell).exists().timeout(
          const Duration(seconds: 3),
          onTimeout: () => false,
        )) {
      start = aktuell;
    } else {
      start = await dialogStartOrdner('datenordner');
    }
    final path = await FilePicker.getDirectoryPath(
      dialogTitle: 'Datenordner der Kleingartenverwaltung wählen',
      initialDirectory: start,
    );
    if (path == null || !mounted) return;
    await dialogOrdnerMerken('datenordner', path, istOrdner: true);
    await _datenordnerUebernehmen(path);
  }

  /// Gemeinsamer Ablauf für „Ordner auswählen“ und „Ordnerpfad speichern“:
  /// Vereinsprüfung, Ordner merken, beim Wechsel Umzug anbieten.
  Future<void> _datenordnerUebernehmen(String path) async {
    if (!await _vereinPruefen(Datenordner(path))) return;
    if (!mounted) return;
    final alterPfad = _kgv.ordner != null ? _kgv.pfad : null;
    final warCloud = _kgv.istCloud;
    setState(() => _kgvBusy = true);
    await _kgv.setzen(path);
    // Wechsel von der SVGCloud auf einen Ordner: Zugang auf diesem Gerät löschen.
    if (warCloud) await _kgv.cloud.entkoppeln();
    _datenordnerLogoAus = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('logoDatenordnerAus');
    } catch (_) {}
    await _kgvStatusAktualisieren();
    if (mounted) setState(() => _kgvBusy = false);
    if (alterPfad != null && mounted) {
      await _inhaltMitnehmen(alterPfad, path);
    }
    await _standNeuBewerten();
    await _nachVerbindenNeuLaden();
    if (mounted) _protokolleAutomatischAblegen();
  }

  /// svg_datenordner 0.4.0: Beim Wechsel des Datenordners fragen, ob der
  /// Inhalt des bisherigen Ordners mitgenommen werden soll. Vorhandene
  /// Dateien im neuen Ordner werden nie überschrieben, der alte Ordner
  /// bleibt unverändert.
  Future<void> _inhaltMitnehmen(String alterPfad, String neuerPfad) async {
    final umzug = OrdnerUmzug(Datenordner(alterPfad), Datenordner(neuerPfad));
    UmzugBestand bestand;
    try {
      bestand = await umzug.pruefen();
    } catch (_) {
      // gleicher Ordner, ineinander verschachtelt oder alter Ordner nicht
      // lesbar: dann gibt es nichts mitzunehmen
      return;
    }
    if (bestand.leer || !mounted) return;
    final hinweis = bestand.schonImZiel.isEmpty
        ? ''
        : '\n\n${bestand.schonImZiel.length} Dateien gibt es im neuen Ordner '
            'schon; sie bleiben unverändert.';
    final ja = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inhalt in den neuen Ordner mitnehmen?'),
        content: Text(
          'Im bisherigen Datenordner liegen ${bestand.beschreibung}.\n\n'
          'Sollen sie in den neuen Ordner kopiert werden? Der bisherige '
          'Ordner bleibt unverändert als Sicherung liegen.$hinweis',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Nicht mitnehmen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mitnehmen'),
          ),
        ],
      ),
    );
    if (ja != true || !mounted) return;

    final fortschritt = ValueNotifier<String>('Wird kopiert …');
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Inhalt wird mitgenommen'),
          content: ValueListenableBuilder<String>(
            valueListenable: fortschritt,
            builder: (_, text, __) => Row(
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(text)),
              ],
            ),
          ),
        ),
      ),
    );
    UmzugErgebnis? ergebnis;
    Object? fehler;
    try {
      ergebnis = await umzug.ausfuehren(
        fortschritt: (erledigt, gesamt) =>
            fortschritt.value = '$erledigt von $gesamt Dateien',
      );
    } catch (e) {
      fehler = e;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    fortschritt.dispose();

    final String meldung;
    if (ergebnis == null) {
      meldung = 'Der Umzug ist abgebrochen: $fehler';
    } else {
      final zeilen = <String>[
        '${ergebnis.kopiert.length} Dateien kopiert.',
        if (ergebnis.uebersprungen.isNotEmpty)
          '${ergebnis.uebersprungen.length} Dateien waren schon vorhanden '
              'und bleiben unverändert.',
        if (ergebnis.fehler.isNotEmpty) ...[
          '${ergebnis.fehler.length} Dateien konnten nicht kopiert werden:',
          ...ergebnis.fehler.take(5),
        ],
      ];
      meldung = zeilen.join('\n');
    }
    await _kgvStatusAktualisieren();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ergebnis != null && ergebnis.fehlerfrei
            ? 'Umzug abgeschlossen'
            : 'Umzug mit Problemen'),
        content: Text(meldung),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- SVGCloud

  Future<void> _svgCloudSeiteOeffnen() async {
    try {
      await launchUrl(
        Uri.parse(kSvgCloudAdresse),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      _showMessage('Die Seite svgcloud.de konnte nicht geöffnet werden.');
    }
  }

  /// Dialog „Gerätezugang“: Verbindungsadresse, Benutzername, Passwort.
  /// null = abgebrochen.
  Future<({String adresse, String benutzer, String passwort})?>
  _geraetezugangFragen() {
    final adresse = TextEditingController(text: SvgCloudAnbindung.adressVorgabe);
    final benutzer = TextEditingController();
    final passwort = TextEditingController();
    return showDialog<({String adresse, String benutzer, String passwort})>(
      context: context,
      builder: (ctx) {
        void weiter() => Navigator.pop(ctx, (
          adresse: adresse.text.trim(),
          benutzer: benutzer.text.trim(),
          passwort: passwort.text,
        ));
        return AlertDialog(
          title: const Text('Gerätezugang'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: adresse,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Verbindungsadresse',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: benutzer,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Benutzername',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwort,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Passwort',
                    ),
                    onSubmitted: (_) => weiter(),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Die Angaben stehen auf svgcloud.de unter Cloud-Zugänge. '
                    'Für jedes Gerät einen eigenen Zugang anlegen.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: _svgCloudSeiteOeffnen,
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('svgcloud.de öffnen'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Abbrechen'),
            ),
            FilledButton(onPressed: weiter, child: const Text('Anmelden')),
          ],
        );
      },
    );
  }

  /// Name für einen neuen Ordner im Vereinslaufwerk. null = abgebrochen.
  Future<String?> _neuerOrdnerName() {
    final eingabe = TextEditingController(
      text: _vereinController.text.trim(),
    );
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Neuen Ordner anlegen'),
        content: TextField(
          controller: eingabe,
          autofocus: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Name des Datenordners',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, eingabe.text.trim()),
            child: const Text('Anlegen'),
          ),
        ],
      ),
    );
  }

  /// Auswahl des Datenordners im Vereinslaufwerk, mit „Neuen Ordner
  /// anlegen“. Liefert den gewählten Namen, null = abgebrochen.
  Future<String?> _cloudOrdnerWaehlen(List<WebDavOrdner> ordner) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Datenordner wählen'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ordner.isEmpty
                      ? 'Im Vereinslaufwerk gibt es noch keinen Ordner. Lege '
                            'einen neuen an.'
                      : 'Den Ordner wählen, den alle Geräte des Vereins '
                            'gemeinsam nutzen (derselbe wie in der '
                            'Kleingartenverwaltung).',
                ),
                const SizedBox(height: 8),
                for (final o in ordner)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(o.name),
                    subtitle: o.geaendert == null
                        ? null
                        : Text(
                            'geändert ${DateFormat('dd.MM.yyyy HH:mm').format(o.geaendert!.toLocal())}',
                          ),
                    onTap: () => Navigator.pop(ctx, o.name),
                  ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.create_new_folder_outlined),
                  title: const Text('Neuen Ordner anlegen'),
                  onTap: () async {
                    final name = await _neuerOrdnerName();
                    if (name == null || name.isEmpty) return;
                    try {
                      await _kgv.cloud.ordnerAnlegen(name);
                    } catch (e) {
                      _showMessage(
                        'Der Ordner konnte nicht angelegt werden: ${cloudFehlerText(e)}',
                      );
                      return;
                    }
                    if (ctx.mounted) Navigator.pop(ctx, name);
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
        ],
      ),
    );
  }

  Future<void> _cloudMeldung(String titel, String text) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titel),
        content: Text(text),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Kachel „SVGCloud“: Gerätezugang erfragen und anmelden, Datenordner im
  /// Vereinslaufwerk wählen (oder neu anlegen), Verein prüfen. Danach gilt
  /// die SVGCloud als Speicherort; ein bisheriger Datenordner kann
  /// mitgenommen werden.
  Future<void> _svgCloudVerbinden() async {
    if (_kgvBusy) return;
    final zugang = await _geraetezugangFragen();
    if (zugang == null || !mounted) return;
    final alterOrdner = _kgv.ordner;
    final warCloud = _kgv.istCloud;
    setState(() => _kgvBusy = true);
    var verbunden = false;
    try {
      List<WebDavOrdner> ordner;
      try {
        await _kgv.cloud.anmelden(
          adresse: zugang.adresse,
          benutzer: zugang.benutzer,
          passwort: zugang.passwort,
        );
        ordner = await _kgv.cloud.ordnerListe();
      } catch (e) {
        await _kgv.cloud.entkoppeln();
        if (warCloud) await _kgvStatusAktualisieren();
        await _cloudMeldung('SVGCloud', cloudFehlerText(e));
        return;
      }
      if (!mounted) return;
      final gewaehlt = await _cloudOrdnerWaehlen(ordner);
      if (gewaehlt == null || !mounted) {
        await _kgv.cloud.entkoppeln();
        if (warCloud) await _kgvStatusAktualisieren();
        return;
      }
      try {
        await _kgv.cloud.ordnerWaehlen(gewaehlt);
      } catch (e) {
        await _kgv.cloud.entkoppeln();
        await _cloudMeldung('SVGCloud', cloudFehlerText(e));
        return;
      }
      if (!await _vereinPruefenCloud()) {
        // anderer Verein oder abgebrochen: den neuen Zugang nicht behalten
        await _kgv.cloud.entkoppeln();
        if (warCloud) await _kgvStatusAktualisieren();
        return;
      }
      await _kgv.setzenCloud();
      _datenordnerLogoAus = false;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('logoDatenordnerAus');
      } catch (_) {}
      await betriebsartSpeichern('svgcloud');
      if (mounted) setState(() => _betriebsart = 'svgcloud');
      await _kgvStatusAktualisieren();
      verbunden = true;
      _showMessage(
        _kgvVereinsname.isEmpty
            ? 'Mit der SVGCloud verbunden (${_kgv.cloud.ordnerName}).'
            : 'Mit der SVGCloud verbunden: ${_kgv.cloud.ordnerName} ($_kgvVereinsname).',
      );
    } finally {
      if (mounted) setState(() => _kgvBusy = false);
    }
    if (!verbunden || !mounted) return;
    await _standNeuBewerten();
    await _nachVerbindenNeuLaden();
    if (alterOrdner != null) await _inhaltInCloudMitnehmen(alterOrdner);
    if (mounted) _protokolleAutomatischAblegen();
  }

  /// Anzahl der Dateien im eigenen Bereich dieser App im Datenordner
  /// (dokumente/Begehung und backups/gartenbegehung).
  Future<int> _eigenerBereichDateien(Datenordner alt) async {
    var n = 0;
    for (final ordner in [
      Directory(alt.pfad(['dokumente', SvgCloudAnbindung.kategorie])),
      Directory(alt.pfad(['backups', 'gartenbegehung'])),
    ]) {
      try {
        if (!await ordner.exists()) continue;
        await for (final e in ordner.list(recursive: true, followLinks: false)) {
          if (e is File) n++;
        }
      } catch (_) {}
    }
    return n;
  }

  /// Umzug Ordner → SVGCloud: Begehungsprotokolle und Sicherungen dieser App
  /// aus dem bisherigen Datenordner hochladen. Nichts wird überschrieben, der
  /// bisherige Ordner bleibt unverändert.
  Future<void> _inhaltInCloudMitnehmen(Datenordner alt) async {
    try {
      if (!await alt.erreichbar()) return;
    } catch (_) {
      return;
    }
    final anzahl = await _eigenerBereichDateien(alt);
    if (anzahl == 0 || !mounted) return;
    final ja = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inhalt in die SVGCloud mitnehmen?'),
        content: Text(
          'Im bisherigen Datenordner liegen $anzahl Dateien dieser App '
          '(Begehungsprotokolle und Sicherungen).\n\n'
          'Sollen sie in die SVGCloud kopiert werden? Der bisherige Ordner '
          'bleibt unverändert. Dateien, die es in der SVGCloud schon gibt, '
          'werden nicht überschrieben.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Nicht mitnehmen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mitnehmen'),
          ),
        ],
      ),
    );
    if (ja != true || !mounted) return;

    final fortschritt = ValueNotifier<String>('Wird übertragen …');
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Inhalt wird übertragen'),
          content: ValueListenableBuilder<String>(
            valueListenable: fortschritt,
            builder: (_, text, __) => Row(
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(text)),
              ],
            ),
          ),
        ),
      ),
    );
    CloudUmzugErgebnis? ergebnis;
    Object? fehler;
    try {
      ergebnis = await _kgv.cloud.ordnerUebertragen(
        alt,
        fortschritt: (erledigt, gesamt) =>
            fortschritt.value = '$erledigt von $gesamt Dateien',
      );
    } catch (e) {
      fehler = e;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    fortschritt.dispose();

    // Schon übertragene Protokolle gelten als abgelegt (sonst entstünden
    // beim nächsten automatischen Ablegen Kopien „(2)“).
    if (ergebnis != null &&
        ergebnis.fehlerfrei &&
        _protokollAbgelegtOrdner == alt.wurzel) {
      _protokollAbgelegtOrdner = _kgv.ablageKennung;
      await _protokollAbgelegtSpeichern();
      if (mounted) setState(() {});
    }
    await _cloudMeldung(
      ergebnis != null && ergebnis.fehlerfrei
          ? 'Umzug abgeschlossen'
          : 'Umzug mit Problemen',
      ergebnis == null
          ? 'Der Umzug ist abgebrochen: ${cloudFehlerText(fehler!)}'
          : ergebnis.text,
    );
  }

  Future<void> _datenordnerTrennen() async {
    setState(() => _kgvBusy = true);
    if (_kgv.istCloud) {
      // löscht nur den Zugang auf diesem Gerät, in der SVGCloud bleibt alles
      await _kgv.trennenCloud();
    } else {
      await _kgv.setzen(null);
    }
    var alteKennung = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      alteKennung = (prefs.getString(_vereinKennungSchluessel) ?? '').trim();
      await prefs.remove(_vereinKennungSchluessel);
    } catch (_) {}
    await betriebsartSpeichern('lokal');
    await _standAufLokalUmstellen(kennung: alteKennung.isEmpty ? null : alteKennung);
    await _kgvStatusAktualisieren();
    if (mounted) {
      setState(() {
        _kgvBusy = false;
        _betriebsart = 'lokal';
        _lokaleKopieSperre = '';
      });
    }
  }

  /// Übernimmt Vereinsname, Gesamtzahl und alle Gartennummern. Vorhandene
  /// Gärten mit ihren Mängeln, Fotos und Bemerkungen bleiben unverändert.
  Future<void> _ausKgvLaden() async {
    if (!_kgv.aktiv) return;
    final pruefOrdner = _kgv.ordner;
    final vereinOk = pruefOrdner != null
        ? await _vereinPruefen(pruefOrdner)
        : await _vereinPruefenCloud();
    if (!vereinOk) return;
    KgvDaten? gelesen;
    try {
      gelesen = await _kgv.lesen();
    } catch (e) {
      _showMessage(
        '${_kgv.istCloud ? 'SVGCloud' : 'Datenordner'} nicht lesbar: '
        '${cloudFehlerText(e)}',
      );
      return;
    }
    if (gelesen == null) {
      _showMessage(
        _kgv.istCloud
            ? 'In der SVGCloud liegen noch keine Daten der Kleingartenverwaltung.'
            : 'Im Datenordner liegen noch keine Daten der Kleingartenverwaltung.',
      );
      return;
    }
    final kgv = gelesen;
    final nummern = kgv.parzellennummern();
    final gesamt = kgv.stammdaten['gesamtanzahlGaerten'];
    final anzahl = (gesamt is num && gesamt > 0 ? gesamt.toInt() : nummern.length)
        .clamp(0, 700);
    final vorher = _reviews.length;
    setState(() {
      if (kgv.vereinsname.isNotEmpty) _vereinController.text = kgv.vereinsname;
      _gesamtGaertenController.text = anzahl == 0 ? '' : '$anzahl';
      for (final nummer in nummern) {
        _ensureReview(nummer);
      }
    });
    await _saveData();
    final neu = _reviews.length - vorher;
    _showMessage(
      'Verein übernommen, $neu Gärten neu in die Liste aufgenommen '
      '(insgesamt ${_reviews.length}).',
    );
  }

  /// Fingerabdruck dessen, was im Protokoll eines Gartens steht: ändert sich
  /// etwas (Mängel, Bemerkung, Fotos, Datum, Verein, Unterschriften), gilt das
  /// abgelegte Protokoll als veraltet und wird neu abgelegt.
  String _protokollFingerabdruck(GardenReview review) {
    final text = jsonEncode({
      'g': review.toJson()
        ..remove('datum')
        ..remove('teilnehmer')
        ..remove('verein')
        ..remove('erfasstVon'),
      'd': DateFormat('yyyy-MM-dd').format(_datumVon(review)),
      'v': _vereinVon(review),
      't': _teilnehmerVon(review),
    });
    return '${_fnv(text, 0x811c9dc5)}${_fnv(text, 0x01234567)}${text.length}';
  }

  static String _fnv(String text, int start) {
    var h = start;
    for (final b in utf8.encode(text)) {
      h ^= b;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }

  /// true = das aktuelle Protokoll dieses Gartens liegt im verbundenen
  /// Datenordner.
  bool _protokollImDatenordner(GardenReview review) =>
      _kgv.aktiv &&
      _protokollAbgelegtOrdner == _kgv.ablageKennung &&
      _protokollAbgelegt[review.number] == _protokollFingerabdruck(review);

  /// „im Datenordner“ bzw. „in der SVGCloud“ (für Meldungen).
  String get _ablageWort =>
      _kgv.istCloud ? 'in der SVGCloud' : 'im Datenordner';

  String get _geraetWort =>
      (Platform.isIOS || Platform.isAndroid) ? 'Tablet' : 'Gerät';

  Future<void> _protokollAbgelegtLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_protokollAbgelegtSchluessel);
      if (text == null || text.isEmpty) return;
      final m = jsonDecode(text);
      if (m is Map) {
        _protokollAbgelegtOrdner = (m['ordner'] ?? '').toString();
        final gaerten = m['gaerten'];
        _protokollAbgelegt.clear();
        if (gaerten is Map) {
          for (final e in gaerten.entries) {
            _protokollAbgelegt[e.key.toString()] = e.value.toString();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _protokollAbgelegtSpeichern() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _protokollAbgelegtSchluessel,
        jsonEncode({
          'ordner': _protokollAbgelegtOrdner,
          'gaerten': _protokollAbgelegt,
        }),
      );
    } catch (_) {}
  }

  /// Schreibt die Protokolle [reviews] nach
  /// dokumente/Begehung/Parzelle <Nr>/Begehung_<Nr>_<JJJJ-MM-TT>.pdf (ohne
  /// Datumsordner – die Kleingartenverwaltung zeigt nur Dateien direkt im
  /// Parzellenordner) und merkt sich je Garten den abgelegten Stand. Im
  /// Datenordner ersetzt eine erneute Ablage am selben Begehungstag die Datei
  /// (neuere Fassung desselben Protokolls); in der SVGCloud wird nie
  /// überschrieben, dort entsteht „… (2).pdf“. Rückgabe: Anzahl der
  /// abgelegten Protokolle.
  Future<int> _protokolleSchreiben(List<GardenReview> reviews) async {
    final ordner = _kgv.ordner;
    final cloud = _kgv.istCloud ? _kgv.cloud : null;
    if (ordner == null && cloud == null) return 0;
    await _namenErfragenFallsNoetig();
    KgvDaten? kgv;
    try {
      kgv = await _kgv.lesen();
    } catch (_) {
      // ohne Daten der Verwaltung: Gartennummer wie in der Begehung
    }
    final logoImage = await _loadPdfLogoImage();
    await pdfFotosVorbereiten(
      _reviews.values.expand((r) => r.photos),
    );
    if (_protokollAbgelegtOrdner != _kgv.ablageKennung) {
      _protokollAbgelegt.clear();
      _protokollAbgelegtOrdner = _kgv.ablageKennung;
    }
    var anzahl = 0;
    Object? letzterFehler;
    for (final review in reviews) {
      try {
        // Schreibweise der Kleingartenverwaltung übernehmen (z. B. „12a“),
        // damit der Ordner „Parzelle 12a“ exakt passt.
        final parzelle =
            (kgv?.parzelle(review.number)?['parzelle'] ?? review.number)
                .toString();
        final dateText = _datumText(_datumVon(review));
        final dateiDatum = DateFormat('yyyy-MM-dd').format(_datumVon(review));
        final pdf = _buildGardenPdfDocument(
          review,
          logoImage: logoImage,
          dateText: dateText,
        );
        final bytes = await pdf.save();
        final name = Datenordner.dateinameSicher(
          'Begehung_${parzelle}_$dateiDatum.pdf',
        );
        if (cloud != null) {
          // SVGCloud: nie überschreiben – gibt es den Namen schon, wird „(2)“
          // angehängt.
          await cloud.dokumentAblegen(
            SvgCloudAnbindung.kategorie,
            parzelle,
            name,
            bytes,
          );
        } else {
          final zielOrdner = ordner!.dokumentOrdner('Begehung', parzelle);
          await zielOrdner.create(recursive: true);
          await File(
            '${zielOrdner.path}${Platform.pathSeparator}$name',
          ).writeAsBytes(bytes, flush: true);
        }
        _protokollAbgelegt[review.number] = _protokollFingerabdruck(review);
        anzahl++;
      } catch (e) {
        letzterFehler = e;
      }
    }
    await _protokollAbgelegtSpeichern();
    if (mounted) setState(() {});
    if (anzahl == 0 && letzterFehler != null) throw letzterFehler;
    return anzahl;
  }

  /// Von Hand: „PDFs im Datenordner ablegen“ – alle Gärten mit Daten.
  Future<void> _pdfsImDatenordnerAblegen() async {
    if (!_kgv.aktiv) return;
    final ordner = _kgv.ordner;
    final cloud = _kgv.istCloud;
    final reviews =
        _reviews.values.where((review) => review.hasContent).toList()
          ..sort((a, b) => _compareGardenNumbers(a.number, b.number));
    if (reviews.isEmpty) {
      _showMessage('Es sind noch keine Gärten mit Daten erfasst.');
      return;
    }
    if (!await (ordner != null
        ? _vereinPruefen(ordner)
        : _vereinPruefenCloud())) {
      return;
    }
    if (!mounted) return;
    setState(() => _kgvBusy = true);
    try {
      if (ordner != null && !await ordner.erreichbar()) {
        _showMessage('Datenordner nicht erreichbar: ${ordner.wurzel}');
        return;
      }
      // Lokale Protokolle nur in einen Ordner, zu dem sie gehören.
      if (!await _ablageBereit()) {
        _showMessage(
          _lokaleKopieSperre.isNotEmpty
              ? _lokaleKopieSperre
              : 'Der Ordner ist gerade nicht erreichbar oder gehört zu einem '
                    'anderen Verein.',
        );
        return;
      }
      final anzahl = await _protokolleSchreiben(reviews);
      _showMessage(
        '$anzahl Begehungsprotokolle abgelegt (dokumente › Begehung › Parzelle …).',
      );
    } catch (e) {
      _showMessage(
        cloud
            ? 'Ablage in der SVGCloud fehlgeschlagen: ${cloudFehlerText(e)}'
            : 'Ablage im Datenordner fehlgeschlagen: $e',
      );
    } finally {
      if (mounted) setState(() => _kgvBusy = false);
    }
  }

  /// Automatisch: sobald der Datenordner erreichbar ist (App-Start, Rückkehr
  /// in die App, nach „Garten fertig“, nach dem Verbinden) legt die App die
  /// Protokolle aller fertigen Gärten selbst ab – nur neue oder geänderte.
  Future<void> _protokolleAutomatischAblegen() async {
    if (_protokollAblageLaeuft) {
      _protokollNochmal = true;
      return;
    }
    _protokollAblageLaeuft = true;
    try {
      var uebertragen = 0;
      do {
        _protokollNochmal = false;
        uebertragen += await _begehungenEinmalAbgleichen();
        uebertragen += await _protokolleEinmalAblegen();
      } while (_protokollNochmal && mounted);
      if (_begehungOrtDa && mounted) unawaited(_vorjahrAktualisieren());
      // Nach einem Verbindungsabbruch: Was gewartet hat, ist übertragen.
      if (_nachOffline && !_verbindungGestoert && mounted) {
        uebertragen += _offlineUebertragen;
        if (uebertragen > 0) {
          _showMessage(LokalerStandTexte.uebertragen(uebertragen));
        }
        _nachOffline = false;
        _offlineUebertragen = 0;
      }
    } finally {
      _protokollAblageLaeuft = false;
    }
  }

  /// Ein Durchgang der automatischen Ablage, mit Vereinsprüfung (ohne
  /// Rückfragen). Rückgabe: Anzahl abgelegt; 0 auch, wenn nichts zu tun war
  /// oder der Datenordner nicht erreichbar ist.
  Future<int> _protokolleEinmalAblegen({bool meldung = true}) async {
    if (!_kgv.aktiv || _isLoadingData || !mounted) return 0;
    final offen = _fertigeGaerten
        .where((review) => !_protokollImDatenordner(review))
        .toList();
    if (offen.isEmpty) return 0;
    try {
      if (!await _ablageBereit()) return 0;
      final anzahl = await _protokolleSchreiben(offen);
      if (anzahl > 0 && meldung) {
        _showMessage(
          anzahl == 1
              ? '1 Protokoll $_ablageWort abgelegt'
              : '$anzahl Protokolle $_ablageWort abgelegt',
        );
      }
      return anzahl;
    } catch (_) {
      return 0;
    }
  }

  /// Vor „Alles zurücksetzen“: Liegen fertige Protokolle nur auf diesem
  /// Gerät? Dann zuerst Ablage im Datenordner anbieten, sonst deutlich
  /// warnen. true = weitermachen.
  Future<bool> _protokolleVorResetPruefen({bool neuesJahr = false}) async {
    final vorher = neuesJahr
        ? 'bevor die Gärten für das neue Begehungsjahr geleert werden'
        : 'bevor alles zurückgesetzt wird';
    final beim = neuesJahr ? 'beim Leeren der Gärten' : 'beim Zurücksetzen';
    List<GardenReview> offen() => _fertigeGaerten
        .where((review) => !_protokollImDatenordner(review))
        .toList();
    if (offen().isEmpty) return true;
    final verbunden = _kgv.aktiv;
    var erreichbar = false;
    if (verbunden) erreichbar = await _ablageBereit();
    if (!mounted) return false;
    var teilweise = false;
    if (erreichbar) {
      final n = offen().length;
      final wahl = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            _kgv.istCloud
                ? 'Protokolle noch nicht in der SVGCloud'
                : 'Protokolle noch nicht im Datenordner',
          ),
          content: Text(
            n == 1
                ? '1 fertiges Protokoll liegt noch nicht $_ablageWort. '
                      'Jetzt ablegen, $vorher?'
                : '$n fertige Protokolle liegen noch nicht $_ablageWort. '
                      'Jetzt ablegen, $vorher?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('abbrechen'),
              child: const Text('Abbrechen'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('weiter'),
              child: const Text('Ohne Ablegen weiter'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop('ablegen'),
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _kgv.istCloud
                    ? 'Jetzt in der SVGCloud ablegen'
                    : 'Jetzt im Datenordner ablegen',
              ),
            ),
          ],
        ),
      );
      if (wahl == null || wahl == 'abbrechen') return false;
      if (wahl == 'weiter') return true;
      final abgelegt = await _protokolleEinmalAblegen(meldung: false);
      if (!mounted) return false;
      _showMessage(
        abgelegt == 1
            ? '1 Protokoll $_ablageWort abgelegt'
            : '$abgelegt Protokolle $_ablageWort abgelegt',
      );
      if (offen().isEmpty) return true;
      teilweise = true;
    }
    final rest = offen().length;
    final grund = !verbunden
        ? 'Es ist kein Datenordner und keine SVGCloud verbunden.'
        : teilweise
        ? 'Nicht alle Protokolle konnten $_ablageWort abgelegt werden.'
        : _kgv.istCloud
        ? 'Die SVGCloud ist gerade nicht erreichbar.'
        : 'Der Datenordner ist gerade nicht erreichbar.';
    final weiter = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
        title: const Text('Protokolle gehen verloren'),
        content: Text(
          '${rest == 1 ? '1 Protokoll liegt' : '$rest Protokolle liegen'} nur '
          'auf diesem $_geraetWort und '
          '${rest == 1 ? 'geht' : 'gehen'} $beim verloren.\n\n'
          '$grund Besser zuerst verbinden und ablegen, oder vorher unter '
          '„Einstellungen“ eine Sicherung erstellen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Trotzdem weiter'),
          ),
        ],
      ),
    );
    return weiter == true;
  }

  /// Kleines Zeichen am fertigen Garten in der Übersicht.
  Widget _protokollMarke(GardenReview review, bool ausgewaehlt) {
    final drin = _protokollImDatenordner(review);
    final Color farbe;
    if (ausgewaehlt) {
      farbe = Theme.of(context).colorScheme.onPrimary;
    } else if (drin) {
      farbe = Colors.green.shade700;
    } else {
      farbe = _kgv.aktiv ? Colors.orange.shade800 : Colors.black45;
    }
    return Tooltip(
      message: drin
          ? (_kgv.istCloud ? 'in der SVGCloud' : 'im Datenordner')
          : 'nur auf dem $_geraetWort',
      child: Icon(
        drin ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
        size: 16,
        color: farbe,
      ),
    );
  }

  Widget _protokollLegende() {
    Widget eintrag(IconData icon, Color farbe, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: farbe),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          eintrag(
            Icons.cloud_done_outlined,
            Colors.green.shade700,
            _kgv.istCloud ? 'Protokoll in der SVGCloud' : 'Protokoll im Datenordner',
          ),
          eintrag(
            Icons.cloud_off_outlined,
            _kgv.aktiv ? Colors.orange.shade800 : Colors.black45,
            'Protokoll nur auf dem $_geraetWort',
          ),
        ],
      ),
    );
  }

  Future<List<(String, String)>> _speicherorteGeraetErmitteln() async {
    final docs = await getApplicationDocumentsDirectory();
    final t = Platform.pathSeparator;
    // Mit Datenordner liegen Begehungen und Logo dort; der Datenbereich der
    // App ist nur der Zwischenspeicher für die Arbeit ohne Verbindung.
    final Datenordner? ordner = _kgv.aktiv
        ? (_kgv.istCloud ? null : _kgv.ordner)
        : _lokalNutzbar;
    final imOrdner = _kgv.aktiv || _lokalNutzbar != null;
    String ort(String unter, String lokal) {
      if (!imOrdner) return lokal;
      if (ordner != null) return ordner.pfad([unter]);
      return 'svgcloud.de › $unter/';
    }
    return [
      (
        imOrdner ? 'Zwischenspeicher der App' : 'Datenbereich der App',
        docs.path,
      ),
      ('Begehungen und Fotos', ort('begehungen', '${docs.path}${t}garden_photos')),
      ('PDFs auf diesem Gerät', '${docs.path}${t}PDFs'),
      ('Sicherungen auf diesem Gerät', '${docs.path}${t}Backups'),
      ('Eigenes Vereinslogo', ort('logos', '${docs.path}${t}Vereinslogo')),
    ];
  }

  /// Ordner im Dateimanager öffnen (nur Mac und Windows).
  static bool get _ordnerOeffnenMoeglich =>
      Platform.isMacOS || Platform.isWindows;

  Future<void> _ordnerOeffnen(String pfad) async {
    try {
      await launchUrl(Uri.directory(pfad));
    } catch (_) {
      _showMessage('Der Ordner konnte nicht geöffnet werden.');
    }
  }

  Widget _speicherortZeile(String name, String pfad) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 170,
            child: Text(
              name,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          Expanded(
            child: SelectableText(
              pfad.isEmpty ? '– nicht festgelegt –' : pfad,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          if (pfad.isNotEmpty && _ordnerOeffnenMoeglich)
            IconButton(
              tooltip: 'Ordner öffnen',
              icon: const Icon(Icons.folder_open, size: 18),
              onPressed: () => _ordnerOeffnen(pfad),
            ),
        ],
      ),
    );
  }

  /// „Speicherorte auf diesem Gerät“ – gleiche Bezeichnungen in allen vier
  /// Apps: Datenbereich der App, Gemeinsamer Datenordner, dann die
  /// app-eigenen Ordner.
  Widget _buildSpeicherorteBlock() {
    final verbunden = _kgv.aktiv;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD6DEE9)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Speicherorte auf diesem Gerät',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          FutureBuilder<List<(String, String)>>(
            future: _speicherorteGeraetErmitteln(),
            builder: (context, snap) {
              final zeilen = snap.data ?? const <(String, String)>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (zeilen.isNotEmpty)
                    _speicherortZeile(zeilen.first.$1, zeilen.first.$2),
                  _speicherortZeile(
                    _kgv.istCloud ? 'SVGCloud' : 'Gemeinsamer Datenordner',
                    _kgv.istCloud
                        ? 'svgcloud.de (Vereinsbereich)'
                        : (verbunden ? _kgv.pfad : ''),
                  ),
                  for (final z in zeilen.skip(1)) _speicherortZeile(z.$1, z.$2),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ------------------------------------------- Speicherort in der Titelleiste

  /// Letzter Teil des Ordnerpfads („Cloud 113“, „Musteranlage“).
  String _ordnerKurzname() {
    final p = _kgv.pfad.trim();
    final teile = p
        .split(RegExp(r'[\\/]'))
        .where((t) => t.trim().isNotEmpty)
        .toList();
    return teile.isEmpty ? p : teile.last;
  }

  /// Name des Speicherorts, einheitlich für die Marke in der Titelleiste und
  /// die Statuszeile: Ordnername, „SVGCloud · <Ordner>“ oder
  /// „Nur auf diesem Gerät“.
  String _speicherortName() {
    if (!_kgv.aktiv) return 'Nur auf diesem Gerät';
    if (_kgv.istCloud) {
      final o = _kgv.cloud.ordnerName;
      return o.isEmpty ? 'SVGCloud' : 'SVGCloud · $o';
    }
    return _ordnerKurzname();
  }

  /// Das festgestellte Problem, aber nur für den aktuell eingestellten
  /// Speicherort (nach einem Wechsel verschwindet es).
  String get _speicherortProblemAktuell =>
      _speicherortProblemKennung == _kgv.ablageKennung
      ? _speicherortProblem
      : '';

  void _zuSpeicherortEinstellungen() {
    _seiteWaehlen(_Seite.einstellungen);
    setState(() => _speicherortSprung++);
  }

  /// Stand der Verbindung für Marke und Band (08.12.2026, in allen vier
  /// Apps gleich aus svg_oberflaeche).
  SvgVerbindung _verbindung({DateTime? zuletzt}) {
    final cloud = _kgv.istCloud;
    final problem = _speicherortProblemAktuell;
    final hinweise = <String>[
      if (_kgvFehlerTechnik.isNotEmpty && _kgvFehlerTechnik != _kgvFehler) 'Technisch: $_kgvFehlerTechnik',
      if (_macZugriffInfo.isNotEmpty) _macZugriffInfo,
      if ((cloud ? _kgvStand : _ordnerLetzterStand) != null)
        'Letzter Stand von ${DateFormat('dd.MM.yyyy HH:mm').format((cloud ? _kgvStand : _ordnerLetzterStand)!)}.',
      if (_kgv.aktiv && _begehungenOffen > 0)
        _begehungenOffen == 1
            ? '1 Begehung noch nicht $_ablageWort'
            : '$_begehungenOffen Begehungen noch nicht $_ablageWort',
      'Antippen: Einstellungen › Speicherort und Datensicherung',
    ];
    if (!_kgv.aktiv) {
      return SvgVerbindung(
        art: SvgVerbindungsArt.geraet,
        zustand: SvgVerbindungsZustand.verbunden,
        zuletztGespeichert: zuletzt,
        hinweise: ['Die Daten liegen nur auf diesem Gerät.', ...hinweise],
      );
    }
    final SvgVerbindungsZustand z;
    if (_kgvVerbindet) {
      z = SvgVerbindungsZustand.verbindet;
    } else if (_kgvFehler.isNotEmpty || problem.isNotEmpty) {
      z = SvgVerbindungsZustand.fehler;
    } else if (_ordnerNichtErreichbar || (cloud && _kgvOffline)) {
      z = SvgVerbindungsZustand.ohneVerbindung;
    } else {
      z = SvgVerbindungsZustand.verbunden;
    }
    return SvgVerbindung(
      art: cloud ? SvgVerbindungsArt.cloud : SvgVerbindungsArt.ordner,
      zustand: z,
      name: cloud ? _kgv.cloud.ordnerName : _kgv.pfad,
      pfad: cloud ? _cloudAdresse : _kgv.pfad,
      wartend: _wartendGesamt,
      zuletztGespeichert: zuletzt,
      fehlerKurz: problem.isNotEmpty ? problem : 'Fehler',
      fehlerText: _kgvFehler.isNotEmpty ? _kgvFehler : problem,
      hinweise: hinweise,
    );
  }

  /// Band unter der Kopfzeile (einheitlich): ohne Verbindung gelb mit dem
  /// Zwischenspeicher, rot bei einem echten Fehler. Die Begehung selbst liegt
  /// auf dem Gerät und läuft weiter; nur Ablage und Abgleich warten.
  Widget _buildVerbindungsBand() {
    // „Ordner neu freigeben“ nur, wenn macOS die Freigabe wirklich nicht
    // einlöst – nicht, wenn nur die NAS gerade fehlt.
    final freigeben = _macZugriffInfo.isNotEmpty &&
        !_kgv.istCloud &&
        !SvgVerbindungsFehler.nichtErreichbar(_macZugriffInfo);
    return SvgVerbindungsBand(
      verbindung: _verbindung(zuletzt: _zuletztGespeichert.value),
      onErneutVerbinden: () {
        if (!_kgvBusy) _verbindungWiederHerstellen(manuell: true);
      },
      onEinstellungen: _zuSpeicherortEinstellungen,
      weitere: [
        if (freigeben)
          SvgVerbindungsAktion('Ordner neu freigeben', () {
            if (!_kgvBusy) _ordnerNeuFreigeben();
          }, symbol: Icons.folder_open_outlined),
      ],
    );
  }

  /// Wenn macOS die gespeicherte Freigabe nicht mehr einlöst: die Ordnerwahl
  /// öffnet sich schon im bisherigen Ordner; ein Klick auf „Öffnen“ legt die
  /// Freigabe neu an (Vereinsprüfung, Einstellung und Daten bleiben).
  Future<void> _ordnerNeuFreigeben() async {
    final pfad = await FilePicker.getDirectoryPath(
      dialogTitle: 'Datenordner „${_ordnerKurzname()}“ neu freigeben',
      initialDirectory: _kgv.pfad,
    );
    if (pfad == null || !mounted) return;
    await _datenordnerUebernehmen(pfad);
  }

  /// Marke rechts neben dem Titel (einheitlich aus svg_oberflaeche).
  /// Auf schmalen Bildschirmen nur das Symbol (der Name steht im Hinweis).
  Widget _buildSpeicherortMarke({required bool kompakt}) {
    return ValueListenableBuilder<DateTime?>(
      valueListenable: _zuletztGespeichert,
      builder: (context, zeit, _) => SvgVerbindungsMarke(
        verbindung: _verbindung(zuletzt: zeit),
        onTap: _zuSpeicherortEinstellungen,
        nurSymbol: kompakt,
      ),
    );
  }

  /// Eine Statuszeile, in allen vier Apps gleich aufgebaut:
  /// „Verbunden: <Vereinsname> · zuletzt gespeichert <Datum Uhrzeit>“.
  /// Rot nur bei einem echten Fehler (Ordner nicht erreichbar).
  Widget _buildStatusZeile() {
    const gruen = Color(0xFF2E7D32);
    Widget zeile(IconData icon, Color farbe, String text, {bool fett = true}) {
      return Row(
        children: [
          Icon(icon, size: 20, color: farbe),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: fett ? FontWeight.w600 : FontWeight.normal,
                color: farbe,
              ),
            ),
          ),
        ],
      );
    }

    if (!_kgv.aktiv) {
      return zeile(
        Icons.cloud_off_outlined,
        Colors.black54,
        'Kein gemeinsamer Datenordner eingerichtet. Die Begehung '
        'funktioniert auch ohne.',
        fett: false,
      );
    }
    if (_kgvVerbindet) {
      return zeile(
        Icons.sync,
        Colors.black54,
        '${_speicherortName()} – wird verbunden …',
      );
    }
    if (_kgvFehler.isNotEmpty) {
      return zeile(Icons.error_outline, Colors.red.shade700, _kgvFehler);
    }
    if (_speicherortProblemAktuell.isNotEmpty) {
      return zeile(
        Icons.error_outline,
        Colors.red.shade700,
        '${_speicherortName()} – $_speicherortProblemAktuell',
      );
    }
    if (_ordnerNichtErreichbar) {
      // kein Fehler: grau, die Marke in der Titelleiste ist ebenfalls grau.
      return zeile(
        Icons.cloud_off_outlined,
        Colors.black54,
        '${_speicherortName()} – nicht erreichbar',
      );
    }
    if (_kgv.istCloud && _kgvOffline) {
      // kein Fehler: Die App arbeitet mit dem zuletzt geladenen Stand weiter.
      return zeile(
        Icons.cloud_off_outlined,
        Colors.black54,
        _kgvStand == null
            ? '${_speicherortName()} – nicht erreichbar'
            : '${_speicherortName()} – nicht erreichbar · letzter Stand von '
                  '${DateFormat('dd.MM.yyyy HH:mm').format(_kgvStand!)}',
      );
    }
    return ValueListenableBuilder<DateTime?>(
      valueListenable: _zuletztGespeichert,
      builder: (context, zeit, _) {
        final name = _kgvVereinsname.isNotEmpty
            ? _kgvVereinsname
            : _vereinController.text.trim();
        final teile = <String>[
          _kgv.istCloud
              ? '${_speicherortName()}${name.isEmpty ? '' : ' ($name)'}'
              : (name.isEmpty ? 'Verbunden' : 'Verbunden: $name'),
          if (zeit != null)
            'zuletzt gespeichert ${DateFormat('dd.MM.yyyy HH:mm').format(zeit)}',
        ];
        return zeile(Icons.cloud_done_outlined, gruen, teile.join(' · '));
      },
    );
  }

  /// Gesamtsicherung des ganzen Datenordners (alle Apps).
  Widget _buildGesamtsicherungTeil() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
            const Text(
              GesamtsicherungTexte.menue,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              GesamtsicherungTexte.erklaerung,
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: (_kgvBusy || _gesamtsicherungOrdner == null)
                      ? null
                      : _gesamtsicherungErstellen,
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text(GesamtsicherungTexte.erstellen),
                ),
                OutlinedButton.icon(
                  onPressed: (_kgvBusy || _gesamtsicherungOrdner == null)
                      ? null
                      : _gesamtsicherungZurueckspielen,
                  icon: const Icon(Icons.settings_backup_restore),
                  label: const Text(GesamtsicherungTexte.zurueckspielen),
                ),
              ],
            ),
            if (_gesamtsicherungOrdner == null) ...[
              const SizedBox(height: 4),
              const Text(
                'Gesamtsicherung am Mac oder PC mit verbundenem '
                'Vereinslaufwerk erstellen.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
      ],
    );
  }

  /// teil: 'ordner' (Betriebsart, Ordnerwahl, Abgleich), 'gesamtsicherung'
  /// oder 'speicherorte' – je ein Bereich der einheitlichen Einstellungen.
  Widget _buildKgvKarte({String teil = 'ordner'}) {
    if (teil == 'speicherorte') return _buildSpeicherorteBlock();
    if (teil == 'gesamtsicherung') return _buildGesamtsicherungTeil();
    final verbunden = _kgv.aktiv;
    final lokal = _betriebsart == 'lokal';
    final cloud = _betriebsart == 'svgcloud';
    final pfadFeld = Platform.isWindows || Platform.isAndroid;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BetriebsartKacheln(
              aktiv: _betriebsart,
              onWahl: (art) {
                if (_kgvBusy) return;
                _betriebsartWechseln(art);
              },
            ),
            const SizedBox(height: 10),
            if (pfadFeld && !lokal && !cloud) ...[
              TextField(
                controller: _ordnerPfadController,
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  labelText: Platform.isWindows
                      ? r'Ordnerpfad, z. B. \\NAS\Vereinsordner oder Z:\Vereinsordner'
                      : 'Ordnerpfad',
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (cloud)
                  OutlinedButton.icon(
                    onPressed: _kgvBusy ? null : _svgCloudVerbinden,
                    icon: const Icon(Icons.vpn_key_outlined),
                    label: Text(
                      _kgv.istCloud
                          ? 'Gerätezugang neu eingeben'
                          : 'Gerätezugang eingeben',
                    ),
                  )
                else ...[
                  OutlinedButton.icon(
                    onPressed: (_kgvBusy || lokal) ? null : _datenordnerWaehlen,
                    icon: const Icon(Icons.folder_shared_outlined),
                    label: const Text('Ordner auswählen'),
                  ),
                  if (pfadFeld)
                    OutlinedButton.icon(
                      onPressed: (_kgvBusy || lokal)
                          ? null
                          : _ordnerPfadSpeichern,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Ordnerpfad speichern'),
                    ),
                ],
                OutlinedButton.icon(
                  onPressed: (_kgvBusy || !verbunden) ? null : _jetztNeuLaden,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Jetzt neu laden'),
                ),
                TextButton.icon(
                  onPressed: (_kgvBusy || !verbunden) ? null : _datenordnerTrennen,
                  icon: const Icon(Icons.link_off_outlined),
                  label: const Text('Ordner trennen'),
                ),
                if (cloud)
                  TextButton.icon(
                    onPressed: _svgCloudSeiteOeffnen,
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('svgcloud.de öffnen'),
                    style: TextButton.styleFrom(
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            if (verbunden) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _kgvBusy ? null : _ausKgvLaden,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Verein und Gärten laden'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _kgvBusy ? null : _begehungenJetztAbgleichen,
                    icon: const Icon(Icons.cloud_sync_outlined),
                    label: const Text('Begehungen jetzt abgleichen'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _kgvBusy ? null : _begehungenAusOrdnerUebernehmen,
                    icon: const Icon(Icons.cloud_download_outlined),
                    label: Text(
                      _kgv.istCloud
                          ? 'Begehungen aus der SVGCloud übernehmen'
                          : 'Begehungen aus dem Datenordner übernehmen',
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _kgvBusy ? null : _pdfsImDatenordnerAblegen,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      _kgv.istCloud
                          ? 'PDFs in der SVGCloud ablegen'
                          : 'PDFs im Datenordner ablegen',
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            _buildStatusZeile(),
            _buildBegehungenZeile(),
            const SizedBox(height: 6),
            Text(
              cloud
                  ? 'Die Daten liegen in der SVGCloud (svgcloud.de). Ohne '
                        'Internet arbeitet die App mit dem zuletzt geladenen '
                        'Stand weiter; Protokolle werden abgelegt, sobald die '
                        'Verbindung wieder da ist.'
                  : 'Auf dem Mac den Ordner immer über „Ordner auswählen“ '
                        'festlegen. Auf jedem Gerät darf der Pfad anders lauten '
                        '– entscheidend ist derselbe Vereinsordner.',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createGardenPdf(GardenReview review) async {
    final dateText = _datumText(_datumVon(review));
    final logoImage = await _loadPdfLogoImage();
    await pdfFotosVorbereiten(
      _reviews.values.expand((r) => r.photos),
    );
    final pdf = _buildGardenPdfDocument(
      review,
      logoImage: logoImage,
      dateText: dateText,
    );
    final pdfBytes = await pdf.save();
    final fileName =
        '${AppConfig.current.backupFilePrefix}_garten_${_safeFilePart(review.number)}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfPreviewPage(
          bytes: pdfBytes,
          fileName: fileName,
        ),
      ),
    );
    if (mounted) setState(() => _dokumenteStand++);
  }

  Future<void> _exportAllGardenPdfsZip() async {
    try {
      final reviews =
          _reviews.values.where((review) => review.hasContent).toList()
            ..sort((a, b) => _compareGardenNumbers(a.number, b.number));

      if (reviews.isEmpty) {
        _showMessage('Es sind noch keine Gärten mit Daten erfasst.');
        return;
      }

      final defaultName =
          '${AppConfig.current.backupFilePrefix}_garten_protokolle_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.zip';
      final chosenName = await _askFileName(
        initialName: defaultName,
        title: 'Dateiname für die Garten-PDFs wählen',
      );
      if (chosenName == null || chosenName.isEmpty) return;

      final safeName = chosenName.toLowerCase().endsWith('.zip')
          ? chosenName
          : '$chosenName.zip';

      final logoImage = await _loadPdfLogoImage();
    await pdfFotosVorbereiten(
      _reviews.values.expand((r) => r.photos),
    );

      final archive = Archive();
      for (final review in reviews) {
        final pdf = _buildGardenPdfDocument(
          review,
          logoImage: logoImage,
          dateText: _datumText(_datumVon(review)),
        );
        final bytes = await pdf.save();
        final name = 'Garten_${_safeFilePart(review.number)}.pdf';
        archive.addFile(ArchiveFile(name, bytes.length, bytes));
      }

      final zipped = ZipEncoder().encode(archive);
      final zippedBytes = Uint8List.fromList(zipped);

      final selectedPath = await FilePicker.saveFile(
        dialogTitle: 'Garten-PDFs speichern',
        fileName: safeName,
        type: FileType.custom,
        allowedExtensions: const ['zip'],
        bytes: zippedBytes,
        initialDirectory: await dialogStartOrdner('garten_zip'),
      );

      if (selectedPath == null) return;
      await dialogOrdnerMerkenUri('garten_zip', selectedPath);

      if (!Platform.isAndroid && !Platform.isIOS) {
        await File.fromUri(selectedPath).writeAsBytes(zippedBytes, flush: true);
      }

      _showMessage(
        'Garten-PDFs wurden als ZIP gespeichert (${reviews.length} Gärten).',
      );
    } catch (e) {
      _showMessage('Fehler beim Erstellen der Garten-PDFs: $e');
    }
  }

  pw.TableRow _pdfRow(String label, String value) {
    return pw.TableRow(children: [_pdfHeaderCell(label), _pdfCell(value)]);
  }

  pw.Widget _pdfHeaderCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: _pdfStil(fontWeight: pw.FontWeight.bold, fontSize: 10),
      ),
    );
  }

  pw.Widget _pdfCheckCell(bool checked) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Row(
        children: [
          pw.Container(
            width: 10,
            height: 10,
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: checked
                ? pw.Center(
                    child: pw.Container(
                      width: 6,
                      height: 6,
                      color: PdfColors.black,
                    ),
                  )
                : null,
          ),
          pw.SizedBox(width: 6),
          pw.Text(
            checked ? 'behoben' : 'offen',
            style: _pdfStil(fontSize: 10),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: _pdfStil(fontSize: 10)),
    );
  }

  /// Kasten mit den beiden Unterschriften eines Dokuments.
  pw.Widget _pdfUnterschriftenBlock(String titel, Unterschriften u) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all()),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(titel, style: _pdfStil(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Text(
            'Mit den folgenden Unterschriften wird bestätigt, dass das Protokoll zur Kenntnis genommen wurde. Diese digitalen Unterschriften ersetzen keine qualifizierte elektronische Signatur und keine gesetzlich vorgeschriebene Schriftform.',
            style: _pdfStil(fontSize: 9),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _signatureBox(
                title: 'Unterschrift Verein',
                role: 'Vertreter Verein',
                signatureBytes: u.vereinPng,
                name: u.vereinName,
                date: u.vereinZeit,
              ),
              _signatureBox(
                title: 'Unterschrift Prüfer / Teilnehmer',
                role: 'Vertreter Prüfer / Teilnehmer',
                signatureBytes: u.prueferPng,
                name: u.prueferName,
                date: u.prueferZeit,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Eine gespeicherte Nachkontrolle im Einzelgarten-PDF.
  List<pw.Widget> _pdfNachkontrolle(GardenReview review, Nachkontrolle n) {
    final nummer = review.nachkontrollen.where((x) => x.gespeichert).toList().indexOf(n) + 1;
    return [
      pw.SizedBox(height: 18),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(border: pw.Border.all()),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Nachkontrolle $nummer',
              style: _pdfStil(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(5),
              },
              children: [
                _pdfRow('Datum', _datumText(n.datum)),
                _pdfRow('Prüfer', n.pruefer.isEmpty ? '-' : n.pruefer),
                _pdfRow(
                  'Behoben',
                  n.behoben.isEmpty ? 'nichts als behoben abgehakt' : n.behoben.join(', '),
                ),
                if (n.gespeichertAm != null)
                  _pdfRow(
                    'Gespeichert am',
                    DateFormat('dd.MM.yyyy HH:mm').format(n.gespeichertAm!),
                  ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _signatureBox(
                  title: 'Unterschrift Verein',
                  role: 'Vertreter Verein',
                  signatureBytes: n.unterschriften.vereinPng,
                  name: n.unterschriften.vereinName,
                  date: n.unterschriften.vereinZeit,
                ),
                _signatureBox(
                  title: 'Unterschrift Prüfer / Teilnehmer',
                  role: 'Vertreter Prüfer / Teilnehmer',
                  signatureBytes: n.unterschriften.prueferPng,
                  name: n.unterschriften.prueferName,
                  date: n.unterschriften.prueferZeit,
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  pw.Widget _signatureBox({
    required String title,
    required String role,
    required Uint8List? signatureBytes,
    required String name,
    required DateTime? date,
  }) {
    return pw.SizedBox(
      width: 245,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: _pdfStil(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Container(
            height: 70,
            width: double.infinity,
            alignment: pw.Alignment.bottomLeft,
            child: signatureBytes == null
                ? pw.SizedBox()
                : pw.Image(
                    pw.MemoryImage(signatureBytes),
                    fit: pw.BoxFit.contain,
                  ),
          ),
          pw.Container(
            height: 1,
            color: PdfColors.black,
            width: double.infinity,
          ),
          pw.SizedBox(height: 4),
          pw.Text(role, style: _pdfStil(fontSize: 9)),
          pw.SizedBox(height: 2),
          pw.Text(
            'Name: ${name.isEmpty ? '-' : name}',
            style: _pdfStil(fontSize: 8),
          ),
          pw.Text(
            'Datum/Zeit: ${date == null ? '-' : DateFormat('dd.MM.yyyy HH:mm').format(date)}',
            style: _pdfStil(fontSize: 8),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedReview = _selectedGarden.isEmpty
        ? null
        : _ensureReview(_selectedGarden);
    // Wie im Kassenbuch: schmale oder niedrige Fenster (iPhone, Android,
    // kleines Fenster) zeigen nur die Symbole der Seitenleiste.
    final kompakt = _seitenleisteKompakt(context);

    // Einheitliche Kopfzeile (05.12.2026) aus dem Baustein svg_oberflaeche:
    // rechts neben der Seitenleiste, ohne App-Name (steht in der Seitenleiste).
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSeitenleiste(kompakt: kompakt),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ValueListenableBuilder<double>(
                  valueListenable: _schriftFaktor,
                  builder: (context, faktor, _) => SvgKopfzeile(
                    speicherort: _buildSpeicherortMarke(kompakt: kompakt),
                    schriftFaktor: faktor,
                    onSchriftFaktor: _schriftFaktorSetzen,
                    aktionen: [
                      IconButton(
                        onPressed: _createPdf,
                        icon: const Icon(Icons.picture_as_pdf, color: _akzentBlau),
                        tooltip: 'PDF erstellen',
                      ),
                    ],
                  ),
                ),
                // 08.12.2026: einheitliches Band aus svg_oberflaeche
                _buildVerbindungsBand(),
                Expanded(child: _buildSeiteninhalt(selectedReview)),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton:
          (_seite == _Seite.begehung || _seite == _Seite.uebersicht)
          ? FloatingActionButton.extended(
              onPressed: _createPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('PDF'),
            )
          : null,
    );
  }

  Widget _buildSeiteninhalt(GardenReview? selectedReview) {
    switch (_seite) {
      case _Seite.begehung:
        return _buildGardenTab(selectedReview);
      case _Seite.protokoll:
        return _buildProtocolTab();
      case _Seite.uebersicht:
        return _buildOverviewTab();
      case _Seite.dokumente:
        return _buildDokumenteSeite();
      case _Seite.einstellungen:
        return _buildEinstellungenSeite();
      case _Seite.handbuch:
        return const HandbuchSeite();
      case _Seite.nutzungsbedingungen:
        return NutzungsbedingungenSeite(
          version: GartenbegehungApp.appVersion.replaceFirst(
            RegExp(r'^v\s*'),
            '',
          ),
          programmStand: kProgrammStand,
          onSchliessen: () => _seiteWaehlen(_Seite.begehung),
        );
    }
  }

  /// Schmale oder niedrige Fenster: nur Symbole (wie im Kassenbuch).
  static bool _seitenleisteKompakt(BuildContext context) {
    final g = MediaQuery.sizeOf(context);
    return g.width < 900 || g.height < 560;
  }

  void _seiteWaehlen(_Seite seite) {
    setState(() {
      _seite = seite;
      if (seite == _Seite.dokumente) _dokumenteStand++;
    });
  }

  /// Einheitliche Seitenleiste (05.12.2026): kommt aus dem Baustein
  /// svg_oberflaeche (SvgSeitenleiste) und sieht in allen vier Apps gleich
  /// aus. Hier wird nur das Menü der Gartenbegehung übergeben. Aussehen nicht
  /// hier ändern, sondern im Baustein.
  Widget _buildSeitenleiste({required bool kompakt}) {
    // (Seite, Symbol, Symbol gewählt, Name)
    final eintraege = <(_Seite, IconData, IconData, String)>[
      (_Seite.begehung, Icons.fact_check_outlined, Icons.fact_check, 'Begehung'),
      if (AppConfig.current.includeClubRating)
        (_Seite.protokoll, Icons.rule, Icons.rule, 'Punkteprotokoll'),
      (_Seite.uebersicht, Icons.list_alt_outlined, Icons.list_alt, 'Übersicht'),
      (
        _Seite.dokumente,
        Icons.description_outlined,
        Icons.description,
        'Dokumente',
      ),
      (
        _Seite.einstellungen,
        Icons.settings_outlined,
        Icons.settings,
        'Einstellungen',
      ),
    ];
    final version = GartenbegehungApp.appVersion.replaceFirst(
      RegExp(r'^v\s*'),
      '',
    );
    return SvgSeitenleiste(
      kompakt: kompakt,
      appName: Nutzungsbedingungen.appName,
      appSymbol: Image.asset(
        'assets/branding/app_symbol_d1.png',
        fit: BoxFit.cover,
      ),
      vereinslogo: _pdfLogoVerein ? (_vereinslogo ?? _verbandLogo) : _verbandLogo,
      menue: [
        for (final e in eintraege)
          SvgSeitenleistenEintrag(
            titel: e.$4,
            symbol: e.$2,
            symbolGewaehlt: e.$3,
            gewaehlt: e.$1 == _seite,
            onTap: () => _seiteWaehlen(e.$1),
          ),
      ],
      onHandbuch: () => _seiteWaehlen(_Seite.handbuch),
      handbuchGewaehlt: _seite == _Seite.handbuch,
      onNutzungsbedingungen: () => _seiteWaehlen(_Seite.nutzungsbedingungen),
      nutzungsbedingungenGewaehlt: _seite == _Seite.nutzungsbedingungen,
      benutzerName: _meinName,
      verein: _vereinController.text,
      onBenutzer: () => _seiteWaehlen(_Seite.einstellungen),
      verbandLogo: Image.asset(
        AppConfig.current.logoAsset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
      rechteinhaber: Nutzungsbedingungen.rechteinhaber,
      version: version,
      programmStand: kProgrammStand,
    );
  }

  /// Eingabefeld „Gesamtanzahl der Gärten“ (Begehung und Einstellungen).
  Widget _gesamtGaertenFeld() {
    return TextField(
      controller: _gesamtGaertenController,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
      ],
      onChanged: (value) {
        final parsed = int.tryParse(value) ?? 0;
        final limited = parsed.clamp(0, 700);

        if ('$limited' != value.trim()) {
          _gesamtGaertenController.value = TextEditingValue(
            text: limited == 0 ? '' : '$limited',
            selection: TextSelection.collapsed(
              offset: limited == 0 ? 0 : '$limited'.length,
            ),
          );
        }

        setState(() {});
        _saveData();
      },
      decoration: const InputDecoration(
        labelText: 'Gesamtanzahl der Gärten (max. 700)',
        border: OutlineInputBorder(),
      ),
    );
  }

  /// Vereinsangaben, auch in den Einstellungen einzutragen. Es sind dieselben
  /// Felder wie in der Begehung (gleiche Daten).
  Widget _buildVereinsangabenKarte() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: _vereinController,
              decoration: const InputDecoration(
                labelText: 'Kleingartenverein',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            _gesamtGaertenFeld(),
          ],
        ),
      ),
    );
  }

  Widget _abschnittTitel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
    ),
  );

  /// Alles, was früher verstreut in der App lag: Datenordner, Datensicherung
  /// (Backup erstellen, einlesen, zusammenführen), Export und Zurücksetzen.
  /// Einheitliche Einstellungsseite (05.12.2026, Baustein svg_oberflaeche):
  /// Vereinsdaten (Logo zuerst), Mein Name und Gerät, Export und Programm,
  /// Sicherungen, Ordnerwahl, Speicherorte. Beim ersten Mal alles offen,
  /// danach merkt sich das Gerät, was zu ist.
  Widget _buildEinstellungenSeite() {
    return SvgEinstellungenSeite(
      titel: 'Einstellungen',
      untertitel: 'Verein, Name, Sicherungen und Speicherort an einer Stelle.',
      speicherSchluessel: 'gartenbegehung',
      oeffneBereich: 'ordner',
      sprung: _speicherortSprung,
      bereiche: [
        SvgEinstellungsBereich(
          id: 'verein',
          titel: 'Vereinsdaten',
          untertitel: 'Logo auf den PDFs und Angaben zum Verein',
          symbol: Icons.home_work_outlined,
          inhalt: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLogoKarte(),
              const SizedBox(height: 8),
              _buildVereinsangabenKarte(),
            ],
          ),
        ),
        SvgEinstellungsBereich(
          id: 'name',
          titel: 'Mein Name und Gerät',
          untertitel: 'Name im Protokoll, Gerätename für die Gesamtsicherung',
          symbol: Icons.person_outline,
          kurz: 'Mein Name',
          inhalt: _buildMeinNameKarte(),
        ),
        SvgEinstellungsBereich(
          id: 'export',
          titel: 'Export und Programm',
          untertitel: 'Garten-PDFs als ZIP, Updates, Zurücksetzen',
          symbol: Icons.folder_zip_outlined,
          kurz: 'Export',
          inhalt: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.tonalIcon(
                onPressed: _exportAllGardenPdfsZip,
                icon: const Icon(Icons.folder_zip),
                label: const Text('Garten-PDFs (ZIP) exportieren'),
              ),
              if (UpdatePruefung.verfuegbar)
                FilledButton.tonalIcon(
                  onPressed: () => UpdatePruefung.manuellPruefen(context),
                  icon: const Icon(Icons.system_update_alt),
                  label: const Text('Nach Updates suchen'),
                ),
              FilledButton.tonalIcon(
                onPressed: _neuesBegehungsjahrBeginnen,
                icon: const Icon(Icons.event_repeat),
                label: const Text('Neues Begehungsjahr beginnen'),
              ),
              OutlinedButton.icon(
                onPressed: _confirmResetAllData,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade200),
                ),
                icon: const Icon(Icons.warning_amber_rounded),
                label: const Text('Alles zurücksetzen'),
              ),
            ],
          ),
        ),
        SvgEinstellungsBereich(
          id: 'sicherung',
          titel: 'Sicherungen und Gesamtsicherung',
          untertitel: 'Gesamtsicherung aller Apps, Sicherung der Begehungen',
          symbol: Icons.backup_outlined,
          kurz: 'Sicherungen',
          inhalt: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildKgvKarte(teil: 'gesamtsicherung'),
              const SizedBox(height: 16),
              const Text('Datensicherung',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: _exportBackupZip,
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Sicherung erstellen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _importBackupZip(),
                    icon: const Icon(Icons.restore),
                    label: const Text('Sicherung einspielen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _mergeBackupZip,
                    icon: const Icon(Icons.merge_type),
                    label: const Text('Sicherungen zusammenführen'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildBackupListe(),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: (_kgvBusy || _geraetGeleert) ? null : _geraetLeeren,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade200),
                ),
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text(GeraetLeerenTexte.knopf),
              ),
              const SizedBox(height: 4),
              const Text(
                GeraetLeerenTexte.erklaerung,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],

          ),
        ),
        SvgEinstellungsBereich(
          id: 'ordner',
          titel: 'Ordnerwahl',
          untertitel: 'Betriebsart und Datenordner wählen, laden, abgleichen',
          symbol: Icons.folder_open,
          inhalt: _buildKgvKarte(teil: 'ordner'),
        ),
        SvgEinstellungsBereich(
          id: 'speicherorte',
          titel: 'Speicherorte',
          untertitel: 'Wo die Daten auf diesem Gerät liegen',
          symbol: Icons.storage_outlined,
          inhalt: _buildKgvKarte(teil: 'speicherorte'),
        ),
      ],
    );
  }

  Widget _buildMeinNameKarte() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _meinNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      labelText: 'Mein Name auf diesem Gerät',
                    ),
                    onSubmitted: (v) async {
                      await _meinNameSetzen(v);
                      _showMessage('Name gespeichert.');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () async {
                    await _meinNameSetzen(_meinNameController.text);
                    _showMessage('Name gespeichert.');
                  },
                  child: const Text('Speichern', maxLines: 1),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _geraeteNameController,
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      labelText: 'Gerätename (für die Gesamtsicherung)',
                    ),
                    onSubmitted: (v) async {
                      await _geraeteNameSetzen(v);
                      _showMessage('Gerätename gespeichert.');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () async {
                    await _geraeteNameSetzen(_geraeteNameController.text);
                    _showMessage('Gerätename gespeichert.');
                  },
                  child: const Text('Speichern', maxLines: 1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Unter diesem Namen meldet sich das Gerät im Datenordner mit '
              'dem letzten Abgleich (Ordner geraete). Die Gesamtsicherung '
              'zeigt daran, welches Gerät länger nicht verbunden war. Jedes '
              'Gerät braucht einen eigenen Namen.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 6),
            const Text(
              'Die App braucht keine Anmeldung. Der Name wird nur auf diesem '
              'Gerät gespeichert. Bei neu erfassten Gärten steht er als '
              '„erfasst von“ im Protokoll, zusätzlich zu den Teilnehmern. '
              'Ohne Name bleibt das Feld leer.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _backupLoeschen(File datei) async {
    final ja = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sicherung löschen?'),
        content: Text(
          '„${_dateiName(datei)}“ wird von diesem Gerät gelöscht. '
          'Kopien, die du woanders gespeichert oder verschickt hast, bleiben erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (ja != true) return;
    try {
      await datei.delete();
    } catch (e) {
      _showMessage('Die Sicherung konnte nicht gelöscht werden: $e');
    }
    if (mounted) {
      setState(() {
        _backupAuswahl.remove(datei.path);
        _backupListeStand++;
      });
    }
  }

  /// Alle mit dieser App erstellten Backups auf diesem Gerät: Auswahl für das
  /// Zusammenführen, Teilen, Einlesen, Löschen.
  Widget _buildBackupListe() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.inventory_2_outlined),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Sicherungen auf diesem Gerät',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Liste aktualisieren',
                  onPressed: () => setState(() => _backupListeStand++),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const Text(
              'Alle mit dieser App erstellten Sicherungen. Bei mehreren Geräten: '
              'Sicherungen mit „Teilen“ an ein anderes Gerät senden und dort '
              'zusammenführen.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<File>>(
              key: ValueKey(_backupListeStand),
              future: _backupsLaden(),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Text('Die Liste ist nicht lesbar: ${snapshot.error}');
                }
                final dateien = snapshot.data ?? const <File>[];
                if (dateien.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Noch keine Sicherungen auf diesem Gerät. Sie erscheinen hier, '
                      'sobald du „Sicherung erstellen“ benutzt.',
                    ),
                  );
                }
                final pfade = dateien.map((d) => d.path).toSet();
                final auswahl = _backupAuswahl.where(pfade.contains).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final datei in dateien)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Checkbox(
                          value: _backupAuswahl.contains(datei.path),
                          onChanged: (wert) => setState(() {
                            if (wert ?? false) {
                              _backupAuswahl.add(datei.path);
                            } else {
                              _backupAuswahl.remove(datei.path);
                            }
                          }),
                        ),
                        title: Text(_dateiName(datei)),
                        subtitle: Text(
                          '${DateFormat('dd.MM.yyyy HH:mm').format(datei.lastModifiedSync())}'
                          ' · ${_groesseText(datei.lengthSync())}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Teilen',
                              onPressed: () => _backupTeilen(datei),
                              icon: const Icon(Icons.ios_share),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Weitere',
                              onSelected: (aktion) async {
                                if (aktion == 'merge') {
                                  await _mergeBackupsAusListe([datei]);
                                } else if (aktion == 'einlesen') {
                                  await _importBackupZip(
                                    bytes: await datei.readAsBytes(),
                                  );
                                } else if (aktion == 'loeschen') {
                                  await _backupLoeschen(datei);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'merge',
                                  child: Text('Zusammenführen'),
                                ),
                                PopupMenuItem(
                                  value: 'einlesen',
                                  child: Text('Einspielen (ersetzt alle Daten)'),
                                ),
                                PopupMenuItem(
                                  value: 'loeschen',
                                  child: Text('Löschen'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: auswahl.isEmpty
                              ? null
                              : () async {
                                  await _mergeBackupsAusListe([
                                    for (final p in auswahl) File(p),
                                  ]);
                                },
                          icon: const Icon(Icons.merge_type),
                          label: Text(
                            auswahl.isEmpty
                                ? 'Ausgewählte zusammenführen'
                                : 'Ausgewählte zusammenführen (${auswahl.length})',
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            if (auswahl.length == dateien.length) {
                              _backupAuswahl.clear();
                            } else {
                              _backupAuswahl
                                ..clear()
                                ..addAll(pfade);
                            }
                          }),
                          child: Text(
                            auswahl.length == dateien.length
                                ? 'Auswahl aufheben'
                                : 'Alle auswählen',
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Fertige Begehungsprotokolle, die im Datenordner unter
  /// dokumente › Begehung › Parzelle … abgelegt wurden.
  Future<List<_AblageDokument>> _dokumenteLaden() async {
    if (_kgv.istCloud) {
      if (!await _kgv.cloud.gekoppelt()) throw SvgCloudNichtGekoppelt();
      return [
        for (final d in await _kgv.cloud.protokolle())
          _AblageDokument(
            name: d.pfad.split('/').last,
            ort: d.pfad.split('/').length > 1
                ? d.pfad.split('/')[d.pfad.split('/').length - 2]
                : '',
            zeit: d.geaendert?.toLocal(),
            cloudPfad: d.pfad,
          ),
      ];
    }
    final ordner = _kgv.ordner;
    if (ordner == null) return [];
    final basis = Directory(
      '${ordner.wurzel}${Platform.pathSeparator}dokumente'
      '${Platform.pathSeparator}Begehung',
    );
    if (!await basis.exists()) return [];
    final dateien = <_AblageDokument>[];
    await for (final e in basis.list(recursive: true, followLinks: false)) {
      if (e is File && e.path.toLowerCase().endsWith('.pdf')) {
        dateien.add(
          _AblageDokument(
            name: e.path.split(Platform.pathSeparator).last,
            ort: e.parent.path.split(Platform.pathSeparator).last,
            zeit: e.lastModifiedSync(),
            datei: e,
          ),
        );
      }
    }
    dateien.sort(
      (a, b) => (b.zeit ?? DateTime(2000)).compareTo(a.zeit ?? DateTime(2000)),
    );
    return dateien;
  }

  Future<void> _dokumentOeffnen(_AblageDokument dokument) async {
    try {
      final Uint8List bytes;
      if (dokument.cloudPfad != null) {
        bytes = Uint8List.fromList(
          await _kgv.cloud.dateiBytes(dokument.cloudPfad!),
        );
      } else {
        bytes = await dokument.datei!.readAsBytes();
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PdfPreviewPage(
            bytes: bytes,
            fileName: dokument.name,
            imOrdnerAblegen: false,
          ),
        ),
      );
    } catch (e) {
      _showMessage('Das Dokument konnte nicht geöffnet werden: ${cloudFehlerText(e)}');
    }
  }

  Future<List<File>> _gespeichertePdfsLaden() async {
    final ordner = await pdfAblageOrdner();
    final dateien = <File>[];
    await for (final e in ordner.list(followLinks: false)) {
      if (e is File && e.path.toLowerCase().endsWith('.pdf')) dateien.add(e);
    }
    dateien.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return dateien;
  }

  Future<void> _pdfLoeschen(File datei) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF löschen?'),
        content: Text(
          '„${_dateiName(datei)}“ wird von diesem Gerät gelöscht. '
          'Bereits geteilte oder an anderer Stelle gespeicherte Kopien '
          'bleiben erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await datei.delete();
    } catch (e) {
      _showMessage('Die Datei konnte nicht gelöscht werden: $e');
    }
    if (mounted) setState(() => _dokumenteStand++);
  }

  Widget _buildGespeichertePdfs() {
    return FutureBuilder<List<File>>(
      key: ValueKey('pdfs$_dokumenteStand'),
      future: _gespeichertePdfsLaden(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text('Die Liste ist nicht lesbar: ${snapshot.error}'),
            ),
          );
        }
        final dateien = snapshot.data ?? const <File>[];
        if (dateien.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Noch keine PDFs auf diesem Gerät. In der PDF-Vorschau auf '
                '„Speichern“ tippen – die Datei liegt dann hier und ist auch '
                'ohne Internet und WLAN verfügbar.',
              ),
            ),
          );
        }
        return Column(
          children: [
            for (final datei in dateien)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: Text(_dateiName(datei)),
                  subtitle: Text(
                    '${DateFormat('dd.MM.yyyy HH:mm').format(datei.lastModifiedSync())}'
                    ' · ${_groesseText(datei.lengthSync())}',
                  ),
                  onTap: () => _dokumentOeffnen(
                    _AblageDokument(
                      name: _dateiName(datei),
                      ort: '',
                      datei: datei,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Teilen',
                        onPressed: () =>
                            _dateiTeilen(datei, mime: 'application/pdf'),
                        icon: const Icon(Icons.ios_share),
                      ),
                      IconButton(
                        tooltip: 'Löschen',
                        onPressed: () => _pdfLoeschen(datei),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildDokumenteSeite() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: _createPdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('PDF erstellen'),
          ),
        ),
        _abschnittTitel('Auf diesem Gerät gespeichert'),
        _buildGespeichertePdfs(),
        _abschnittTitel(
          _kgv.istCloud ? 'In der SVGCloud abgelegt' : 'Im Datenordner abgelegt',
        ),
        if (!_kgv.aktiv)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Kein Datenordner und keine SVGCloud verbunden. Unter '
                '„Einstellungen“ den Speicherort wählen; dann erscheinen hier '
                'die dort abgelegten Begehungsprotokolle.',
              ),
            ),
          )
        else
          FutureBuilder<List<_AblageDokument>>(
            key: ValueKey(_dokumenteStand),
            future: _dokumenteLaden(),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      _kgv.istCloud
                          ? 'Die SVGCloud ist nicht lesbar: ${cloudFehlerText(snapshot.error!)}'
                          : 'Der Datenordner ist nicht lesbar: ${snapshot.error}',
                    ),
                  ),
                );
              }
              final dateien = snapshot.data ?? const <_AblageDokument>[];
              if (dateien.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      _kgv.istCloud
                          ? 'In der SVGCloud liegen noch keine Begehungsprotokolle. '
                                'Sie werden mit „PDFs in der SVGCloud ablegen“ unter '
                                '„Einstellungen“ dort gespeichert.'
                          : 'Im Datenordner liegen noch keine Begehungsprotokolle. '
                                'Sie werden mit „PDFs im Datenordner ablegen“ unter '
                                '„Einstellungen“ dort gespeichert.',
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final datei in dateien)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.picture_as_pdf_outlined),
                        title: Text(datei.name),
                        subtitle: Text(
                          datei.zeit == null
                              ? datei.ort
                              : '${datei.ort} · ${DateFormat('dd.MM.yyyy HH:mm').format(datei.zeit!)}',
                        ),
                        onTap: () => _dokumentOeffnen(datei),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  void _addCustomField() {
    final label = _newFieldController.text.trim();
    if (label.isEmpty) return;
    final exists =
        _defectFields.any((f) => f.toLowerCase() == label.toLowerCase()) ||
        _customFields.any((f) => f.label.toLowerCase() == label.toLowerCase());
    if (exists) {
      _showMessage('Dieses Feld gibt es bereits.');
      return;
    }
    setState(() {
      _customFields.add(
        CustomField(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          label: label,
          isDefault: _newFieldIsDefault,
        ),
      );
      _newFieldController.clear();
      _newFieldIsDefault = false;
    });
    _saveData();
    _saveCustomFieldDefaults();
  }

  Future<void> _removeCustomField(CustomField field) async {
    if (_reviews.values.any(
      (r) => r.gesperrt && r.defects[field.label] == true,
    )) {
      _showMessage(
        '„${field.label}“ ist in einem gespeicherten Garten angehakt und '
        'lässt sich nicht entfernen.',
      );
      return;
    }
    final used = _reviews.values.any((r) => r.defects[field.label] == true);
    if (used) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Feld entfernen?'),
          content: Text(
            '„${field.label}" ist in mindestens einem Garten angehakt. '
            'Beim Entfernen verschwindet der Haken in allen Gärten.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Entfernen'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    setState(() {
      _customFields.remove(field);
      for (final review in _reviews.values) {
        review.defects.remove(field.label);
        review.fixedDefects.remove(field.label);
      }
    });
    _saveData();
    _saveCustomFieldDefaults();
  }

  // Zusätzliche Felder: neue Bezeichnung eintragen, optional "Als Standard
  // merken", dann "Zur Liste hinzufügen" - das Feld steht danach als
  // Abhak-Zeile am Ende der Mängelliste, der Editor ist für das nächste Feld
  // bereit.
  Widget _buildCustomFieldsSection() {
    if (!_showNewFieldEditor) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () => setState(() => _showNewFieldEditor = true),
          icon: const Icon(Icons.add),
          label: const Text('Feld hinzufügen'),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Neues Feld (gilt für den ganzen Verein)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newFieldController,
            onSubmitted: (_) => _addCustomField(),
            decoration: const InputDecoration(
              labelText: 'Bezeichnung des Feldes',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          CheckboxListTile(
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            value: _newFieldIsDefault,
            title: const Text('Als Standard für diesen Verein merken'),
            onChanged: (value) =>
                setState(() => _newFieldIsDefault = value ?? false),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _addCustomField,
                icon: const Icon(Icons.playlist_add),
                label: const Text('Zur Liste hinzufügen'),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _showNewFieldEditor = false;
                  _newFieldController.clear();
                  _newFieldIsDefault = false;
                }),
                child: const Text('Fertig'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGardenTab(GardenReview? selectedReview) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _pickDate,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Datum der Begehung',
                                  border: OutlineInputBorder(),
                                  helperText:
                                      'Heute vorbelegt, gilt für neu erfasste Gärten.',
                                  helperMaxLines: 2,
                                ),
                                child: Text(
                                  DateFormat('dd.MM.yyyy').format(_datum),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              children: [
                                TextField(
                                  controller: _vereinController,
                                  readOnly: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Kleingartenverein',
                                    border: OutlineInputBorder(),
                                    helperText:
                                        'Festgelegt unter Einstellungen › Vereinsangaben.',
                                    helperMaxLines: 2,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _teilnehmerController,
                                  decoration: const InputDecoration(
                                    labelText: 'Teilnehmer / Prüfer',
                                    border: OutlineInputBorder(),
                                    helperText:
                                        'Jeden Tag neu eintragen. Gilt für neu erfasste Gärten.',
                                    helperMaxLines: 2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _gesamtGaertenFeld(),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 1100
                              ? 4
                              : constraints.maxWidth >= 600
                              ? 2
                              : 1;
                          final gap = 12.0;
                          final cardWidth = columns == 1
                              ? constraints.maxWidth
                              : (constraints.maxWidth - gap * (columns - 1)) /
                                    columns;

                          Widget metricCard({
                            required String value,
                            required String label,
                            required IconData icon,
                          }) {
                            return SizedBox(
                              width: cardWidth,
                              child: Card(
                                margin: EdgeInsets.zero,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  leading: Icon(icon),
                                  title: Text(
                                    value,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            );
                          }

                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              metricCard(
                                value: '$_totalGardensCount',
                                label: 'Gesamtzahl Anlage',
                                icon: Icons.yard,
                              ),
                              metricCard(
                                value: '$_completedCount',
                                label: 'fertig bewertet',
                                icon: Icons.check_circle_outline,
                              ),
                              metricCard(
                                value: '$_gardensWithoutDefects',
                                label: 'ohne Mängel',
                                icon: Icons.verified_outlined,
                              ),
                              metricCard(
                                value: '$_photoCount',
                                label: 'gespeicherte Fotos',
                                icon: Icons.photo_camera_outlined,
                              ),
                              if (_vorjahrDatenDa)
                                metricCard(
                                  value: '$_vorjahrNichtBegangenAnzahl',
                                  label: 'im Vorjahr nicht begangen',
                                  icon: Icons.history_toggle_off,
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Garten auswählen / neu anlegen',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _gardenInputController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                labelText: 'z. B. 42 oder 42 B',
                                border: OutlineInputBorder(),
                              ),
                              onSubmitted: (_) => _addOrSelectGarden(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _addOrSelectGarden,
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Garten suchen',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_vorjahrDatenDa) _vorjahrLeiste(),
                      if (_completedCount > 0) _protokollLegende(),
                      if (_gardenNumbers.isEmpty)
                        const Text('Noch keine Gärten angelegt.')
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _filteredGardenNumbers.map((number) {
                            final review = _reviews[number];
                            final status = review?.status;
                            final isSelected = _selectedGarden == number;
                            final isFinished =
                                status == GardenStatus.finished;
                            final isInProgress =
                                status == GardenStatus.inProgress;
                            final scheme = Theme.of(context).colorScheme;

                            // Farben je Zustand:
                            // fertig = hellgrün, in Bearbeitung = hellorange,
                            // aktuell ausgewählt = kräftig dunkelgrün.
                            Color? background;
                            Color borderColor = scheme.outlineVariant;
                            Color textColor = scheme.onSurface;
                            if (isFinished) {
                              background = Colors.green.shade100;
                              borderColor = Colors.green.shade600;
                              textColor = Colors.green.shade900;
                            } else if (isInProgress) {
                              background = Colors.orange.shade100;
                              borderColor = Colors.orange.shade600;
                              textColor = Colors.orange.shade900;
                            }
                            if (isSelected) {
                              textColor = scheme.onPrimary;
                              borderColor = scheme.primary;
                            }

                            return ChoiceChip(
                              showCheckmark: false,
                              backgroundColor: background,
                              selectedColor: scheme.primary,
                              side: BorderSide(
                                color: borderColor,
                                width: isSelected
                                    ? 2.5
                                    : (isFinished || isInProgress ? 1.5 : 1),
                              ),
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    number,
                                    style: TextStyle(
                                      color: textColor,
                                      fontWeight: isSelected || isFinished
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  if (!isFinished &&
                                      _nichtImVorjahrBegangen(number)) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.history_toggle_off,
                                      size: 16,
                                      color: isSelected
                                          ? scheme.onPrimary
                                          : Colors.deepOrange.shade700,
                                    ),
                                  ],
                                  if (isFinished) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.check_circle,
                                      size: 16,
                                      color: isSelected
                                          ? scheme.onPrimary
                                          : Colors.green.shade700,
                                    ),
                                    const SizedBox(width: 4),
                                    review == null
                                        ? const SizedBox.shrink()
                                        : _protokollMarke(review, isSelected),
                                  ] else if (review != null) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: _statusColor(review.status),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              selected: _selectedGarden == number,
                              onSelected: (_) {
                                setState(() {
                                  _selectedGarden = number;
                                  _ensureReview(number);
                                });
                                _saveData();
                              },
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (selectedReview == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Bitte zuerst eine Gartennummer eingeben oder auswählen.',
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Bewertung Garten $_selectedGarden',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildStatusChip(selectedReview.status),
                          ],
                        ),
                        if (selectedReview.hasContent) ...[
                          const SizedBox(height: 6),
                          _buildBegehungsKopf(selectedReview),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: selectedReview.gesperrt
                                    ? null
                                    : _renameSelectedGarden,
                                icon: const Icon(Icons.edit),
                                label: const Text('Gartennummer ändern'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: selectedReview.gesperrt
                                    ? null
                                    : _markSelectedGardenWithoutDefects,
                                icon: const Icon(Icons.verified),
                                label: const Text('Ohne Mängel erfassen'),
                              ),
                            ),
                          ],
                        ),
                        if (selectedReview.checkedWithoutDefects &&
                            !selectedReview.hasDefects) ...[
                          const SizedBox(height: 8),
                          const Chip(
                            avatar: Icon(Icons.verified, size: 18),
                            label: Text('ohne Mängel geprüft'),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const SizedBox(height: 8),
                        Column(
                          children: _allDefectLabels.map((field) {
                            final checked =
                                selectedReview.defects[field] ?? false;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: SizedBox(
                                width: double.infinity,
                                child: CheckboxListTile(
                                  value: checked,
                                  onChanged: selectedReview.gesperrt
                                      ? null
                                      : (value) {
                                    setState(() {
                                      final checked = value ?? false;
                                      selectedReview.defects[field] = checked;
                                      if (!checked) {
                                        selectedReview.fixedDefects.remove(
                                          field,
                                        );
                                      }
                                      if (checked) {
                                        selectedReview.checkedWithoutDefects =
                                            false;
                                      }
                                      if (!selectedReview.hasContent) {
                                        selectedReview.status =
                                            GardenStatus.open;
                                      } else if (selectedReview.status !=
                                          GardenStatus.finished) {
                                        selectedReview.status =
                                            GardenStatus.inProgress;
                                      }
                                    });
                                    _saveData();
                                  },
                                  title: Text(field),
                                  secondary:
                                      _customFields.any((f) => f.label == field)
                                      ? IconButton(
                                          tooltip: 'Feld entfernen',
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                          onPressed: () => _removeCustomField(
                                            _customFields.firstWhere(
                                              (f) => f.label == field,
                                            ),
                                          ),
                                        )
                                      : null,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: const BorderSide(
                                      color: Colors.black12,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (!selectedReview.gesperrt) ...[
                          const SizedBox(height: 4),
                          _buildCustomFieldsSection(),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          controller: selectedReview.remarkController,
                          maxLines: 4,
                          readOnly: selectedReview.gesperrt,
                          onChanged: (_) {
                            if (selectedReview.gesperrt) return;
                            setState(() {
                              if (!selectedReview.hasContent) {
                                selectedReview.status = GardenStatus.open;
                              } else if (selectedReview.status !=
                                  GardenStatus.finished) {
                                selectedReview.status = GardenStatus.inProgress;
                              }
                            });
                            _saveData();
                          },
                          decoration: const InputDecoration(
                            labelText: 'Bemerkung',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            FilledButton.icon(
                              onPressed: selectedReview.gesperrt
                                  ? null
                                  : _capturePhoto,
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Foto machen'),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: selectedReview.gesperrt
                                  ? null
                                  : _uploadPhotos,
                              icon: const Icon(Icons.upload_file),
                              label: const Text('Foto Upload'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _createGardenPdf(selectedReview),
                              icon: const Icon(Icons.picture_as_pdf),
                              label: const Text('PDF für diesen Garten'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Fotos zu Garten $_selectedGarden',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (selectedReview.photos.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Noch keine Fotos gespeichert.'),
                            ),
                          )
                        else
                          Column(
                            children: selectedReview.photos.map((path) {
                              final dataImageBytes = _isDataImage(path)
                                  ? _bytesFromDataImage(path)
                                  : null;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (dataImageBytes != null)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.memory(
                                          dataImageBytes,
                                          // Seitenverhältnis des Fotos beibehalten
                                          // (kein Beschnitt); auf großen Fenstern
                                          // auf 640 px Breite begrenzt.
                                          width: 640,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                width: double.infinity,
                                                height: 200,
                                                color: Colors.black12,
                                                alignment: Alignment.center,
                                                child: const Icon(
                                                  Icons.broken_image,
                                                ),
                                              ),
                                        ),
                                      )
                                    else
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(
                                          File(path),
                                          // Seitenverhältnis des Fotos beibehalten
                                          // (kein Beschnitt); auf großen Fenstern
                                          // auf 640 px Breite begrenzt.
                                          width: 640,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                width: double.infinity,
                                                height: 200,
                                                color: Colors.black12,
                                                alignment: Alignment.center,
                                                child: const Icon(
                                                  Icons.broken_image,
                                                ),
                                              ),
                                        ),
                                      ),
                                    if (!selectedReview.gesperrt) ...[
                                      const SizedBox(height: 4),
                                      OutlinedButton.icon(
                                        onPressed: () => _deletePhoto(path),
                                        icon: const Icon(Icons.delete_outline),
                                        label: const Text('Bild löschen'),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        const SizedBox(height: 20),
                        _buildGartenUnterschriften(selectedReview),
                        const SizedBox(height: 16),
                        if (!selectedReview.gesperrt)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _gartenSpeichern(selectedReview),
                              icon: const Icon(Icons.lock_outline),
                              label: const Text('Garten als fertig markieren'),
                            ),
                          )
                        else
                          _buildGespeichertHinweis(selectedReview),
                        if (selectedReview.gesperrt &&
                            selectedReview.hasDefects) ...[
                          const SizedBox(height: 16),
                          _buildNachkontrolleKarte(selectedReview),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProtocolTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: ListTile(
            title: const Text('Gesamtübersicht der Anlage'),
            subtitle: Text(
              '$_totalGardensCount Gärten, davon $_gardensWithDefects mit Mängeln (${_prozentDe(_defectPercent)} %) und $_gardensWithoutDefects ohne Mängel (${_prozentDe(_ohneMaengelAnzeige)} %)',
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mängelstatistik',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text('Ohne Mängel geprüft: $_gardensWithoutDefects'),
                const SizedBox(height: 8),
                ..._defectStats.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('${e.key}: ${e.value}'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._protocolSections.map((section) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              title: Text(section.title),
              subtitle: Text(
                'Abschnittssumme: ${section.totalPoints} / ${section.maxPoints}',
              ),
              children: section.items.map((item) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(flex: 5, child: Text(item.label)),
                      Expanded(
                        child: Text(
                          '0-${item.maxPoints}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: item.currentPoints == 0
                              ? ''
                              : '${item.currentPoints}',
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Ist',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            final parsed = int.tryParse(value) ?? 0;
                            setState(() {
                              item.currentPoints = parsed.clamp(
                                0,
                                item.maxPoints,
                              );
                            });
                            _saveData();
                          },
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          );
        }),
        Card(
          child: ListTile(
            title: const Text('Gesamtpunktzahl Verein'),
            trailing: Text(
              '$_protocolTotal / 100',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSignaturePreviewCard({
    required String title,
    required String role,
    required Uint8List? bytes,
    required String name,
    required DateTime? date,
    required VoidCallback? onCapture,
    required VoidCallback? onDelete,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(role),
          const SizedBox(height: 8),
          Container(
            height: 110,
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black26),
              color: Colors.white,
            ),
            alignment: Alignment.centerLeft,
            child: bytes == null
                ? const Text('Noch keine Unterschrift erfasst.')
                : Image.memory(bytes),
          ),
          const SizedBox(height: 8),
          Text('Name: ${name.isEmpty ? '-' : name}'),
          Text(
            'Datum/Zeit: ${date == null ? '-' : DateFormat('dd.MM.yyyy HH:mm').format(date)}',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onCapture != null)
                FilledButton.icon(
                  onPressed: onCapture,
                  icon: const Icon(Icons.draw),
                  label: Text(
                    bytes == null ? '$title erfassen' : '$title neu erfassen',
                  ),
                ),
              if (onDelete != null)
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Löschen'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    final reviews =
        _reviews.values.where((review) => review.hasContent).toList()
          ..sort((a, b) => _compareGardenNumbers(a.number, b.number));

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      children: [
        Card(
          child: ListTile(
            title: const Text('Datum der aktuellen Begehung'),
            subtitle: Text(DateFormat('dd.MM.yyyy').format(_datum)),
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Kleingartenverein'),
            subtitle: Text(
              _vereinController.text.isEmpty ? '-' : _vereinController.text,
            ),
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Teilnehmer / Prüfer'),
            subtitle: Text(
              _teilnehmerController.text.isEmpty
                  ? '-'
                  : _teilnehmerController.text,
            ),
          ),
        ),
        if (AppConfig.current.includeClubRating)
          Card(
            child: ListTile(
              title: const Text('Gesamtpunktzahl Verein'),
              subtitle: Text('$_protocolTotal / 100'),
            ),
          ),
        const SizedBox(height: 12),
        if (_vorjahrDatenDa) _vorjahrUebersichtKarte(),
        Card(
          child: ListTile(
            title: const Text('Gesamtübersicht der Anlage'),
            subtitle: Text(
              '$_totalGardensCount Gärten, davon $_gardensWithDefects mit Mängeln (${_prozentDe(_defectPercent)} %) und $_gardensWithoutDefects ohne Mängel (${_prozentDe(_ohneMaengelAnzeige)} %)',
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mängelstatistik',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text('Ohne Mängel geprüft: $_gardensWithoutDefects'),
                const SizedBox(height: 8),
                ..._defectStats.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('${e.key}: ${e.value}'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...reviews.map((review) {
          final activeDefects = review.defects.entries
              .where((entry) => entry.value)
              .map((entry) => entry.key)
              .toList();

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Garten ${review.number}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      _buildStatusChip(review.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Begehung am ${_datumText(_datumVon(review))}'
                    '${_teilnehmerVon(review).isEmpty ? '' : ' · ${_teilnehmerVon(review)}'}'
                    '${_erfasstText(review)}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mängel: ${activeDefects.isEmpty ? (review.checkedWithoutDefects ? 'ohne Mängel geprüft' : 'keine Auswahl') : activeDefects.join(', ')}',
                  ),
                  if (review.recheckEnabled && activeDefects.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Nachkontrolle: ${activeDefects.where((d) => review.fixedDefects.contains(d)).length} von ${activeDefects.length} Mängeln behoben',
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'Bemerkung: ${review.remarkController.text.trim().isEmpty ? '-' : review.remarkController.text.trim()}',
                  ),
                  const SizedBox(height: 6),
                  Text('Fotos: ${review.photos.length}'),
                  const SizedBox(height: 6),
                  Text(
                    'Unterschriften: Verein ${review.unterschriften.vereinPng != null ? 'ja' : 'nein'}, '
                    'Prüfer ${review.unterschriften.prueferPng != null ? 'ja' : 'nein'}'
                    '${review.gesperrt ? ' · gespeichert' : ' · noch nicht gespeichert'}'
                    '${review.nachkontrollen.where((n) => n.gespeichert).isEmpty ? '' : ' · ${review.nachkontrollen.where((n) => n.gespeichert).length} Nachkontrolle(n)'}',
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => _createGardenPdf(review),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('PDF für diesen Garten'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: _createPdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('PDF erstellen'),
          ),
        ),
      ],
    );
  }
}

/// Ordner „PDFs“ in den Dokumenten der App: Jedes in der Vorschau mit
/// „Speichern“ abgelegte PDF liegt dort und steht unter „Dokumente“ in der
/// Liste „Auf diesem Gerät gespeichert“ – auch ohne Internet.
Future<Directory> pdfAblageOrdner() async {
  final docs = await getApplicationDocumentsDirectory();
  final ordner = Directory('${docs.path}${Platform.pathSeparator}PDFs');
  if (!await ordner.exists()) await ordner.create(recursive: true);
  return ordner;
}

/// Legt das PDF im App-Ordner ab; gibt es den Namen schon, wird „_2“,
/// „_3“ … angehängt (nie überschreiben).
Future<File> pdfAblegen(Uint8List bytes, String name) async {
  final ordner = await pdfAblageOrdner();
  final basis = name.toLowerCase().endsWith('.pdf')
      ? name.substring(0, name.length - 4)
      : name;
  var ziel = File('${ordner.path}${Platform.pathSeparator}$basis.pdf');
  var nr = 2;
  while (await ziel.exists()) {
    ziel = File('${ordner.path}${Platform.pathSeparator}${basis}_$nr.pdf');
    nr++;
  }
  await ziel.writeAsBytes(bytes, flush: true);
  return ziel;
}

/// Ein Protokoll, das im Datenordner oder in der SVGCloud abgelegt ist.
class _AblageDokument {
  _AblageDokument({
    required this.name,
    required this.ort,
    this.zeit,
    this.datei,
    this.cloudPfad,
  });

  final String name;

  /// Name des Parzellenordners („Parzelle 12“).
  final String ort;
  final DateTime? zeit;

  /// Datenordner: die Datei.
  final File? datei;

  /// SVGCloud: der Pfad im Vereinsbereich.
  final String? cloudPfad;
}

class PdfPreviewPage extends StatefulWidget {
  const PdfPreviewPage({
    super.key,
    required this.bytes,
    required this.fileName,
    this.imOrdnerAblegen = true,
  });

  final Uint8List bytes;
  final String fileName;

  /// true: „Speichern“ legt zuerst eine Kopie im App-Ordner „PDFs“ ab (neu
  /// erzeugte PDFs). false: Die Datei liegt schon in einer Liste (gespeicherte
  /// PDFs, Datenordner) – „Speichern“ fragt nur nach einem Zielort.
  final bool imOrdnerAblegen;

  @override
  State<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

class _PdfPreviewPageState extends State<PdfPreviewPage> {
  Uint8List get bytes => widget.bytes;
  String get fileName => widget.fileName;

  /// Kopie im App-Ordner (einmal je Vorschau, damit „Speichern“ nicht
  /// mehrfach Duplikate erzeugt).
  File? _abgelegt;

  String get _pdfName =>
      fileName.toLowerCase().endsWith('.pdf') ? fileName : '$fileName.pdf';

  /// Speichern: 1. Kopie im App-Ordner (immer verfügbar, ohne Internet),
  /// 2. optional zusätzlich an einem frei gewählten Ort.
  Future<void> _speichern(BuildContext context) async {
    if (!widget.imOrdnerAblegen) {
      await _speichernUnter(context);
      return;
    }
    try {
      _abgelegt ??= await pdfAblegen(bytes, _pdfName);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF konnte nicht gespeichert werden: $e')),
      );
      return;
    }
    if (!context.mounted) return;
    final name = _abgelegt!.path.split(Platform.pathSeparator).last;
    final unter = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF gespeichert'),
        content: Text(
          '„$name“ liegt jetzt auf diesem Gerät, auch ohne Internet. '
          'Zu finden unter Dokumente › Auf diesem Gerät gespeichert. '
          'Dort lässt es sich später teilen oder löschen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Speichern unter …'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Fertig'),
          ),
        ],
      ),
    );
    if (unter == true && context.mounted) await _speichernUnter(context);
  }

  /// Speichert das PDF an einem frei gewählten Ort (iPad „Auf meinem iPad“ /
  /// Dateien, Android Speicher, Mac und Windows Ordner).
  Future<void> _speichernUnter(BuildContext context) async {
    final nachricht = ScaffoldMessenger.of(context);
    try {
      final selectedPath = await FilePicker.saveFile(
        dialogTitle: 'PDF speichern',
        fileName: _pdfName,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
        initialDirectory: await dialogStartOrdner('pdf'),
      );
      if (selectedPath == null) return;
      await dialogOrdnerMerkenUri('pdf', selectedPath);
      if (!Platform.isAndroid && !Platform.isIOS) {
        await File.fromUri(selectedPath).writeAsBytes(bytes, flush: true);
      }
      nachricht.showSnackBar(
        const SnackBar(content: Text('PDF wurde gespeichert.')),
      );
    } catch (e) {
      nachricht.showSnackBar(
        SnackBar(content: Text('PDF konnte nicht gespeichert werden: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Vorschau'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Image.asset(
              AppConfig.current.logoAsset,
              width: 34,
              height: 34,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.picture_as_pdf),
            ),
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) async => bytes,
        pdfFileName: fileName,
        allowPrinting: true,
        allowSharing: true,
        // Zusätzlicher Knopf „Speichern“ (unten neben Drucken und Teilen):
        // legt das PDF lokal ab, auch ohne Internet.
        actions: [
          PdfPreviewAction(
            icon: const Icon(Icons.save_alt),
            onPressed: (context, build, pageFormat) => _speichern(context),
          ),
        ],
        canChangePageFormat: false,
        canChangeOrientation: false,
        maxPageWidth: 820,
        padding: const EdgeInsets.all(12),
        loadingWidget: const Center(child: CircularProgressIndicator()),
        onError: (context, error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'PDF konnte nicht angezeigt werden.\\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

enum GardenStatus { open, inProgress, finished }

class _SignatureResult {
  _SignatureResult({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

class SignaturePainter extends CustomPainter {
  SignaturePainter(this.points);

  final List<Offset?> points;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (var i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      if (current != null && next != null) {
        canvas.drawLine(
          Offset(current.dx * size.width, current.dy * size.height),
          Offset(next.dx * size.width, next.dy * size.height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SignaturePainter oldDelegate) => true;
}

/// Zusätzliches, frei benennbares Feld (wie ein weiterer Mangel mit Haken).
/// Die Bezeichnung gilt für den ganzen Verein; angehakt wird je Garten.
/// [isDefault] = Feld ist bei einer neuen Begehung (z. B. nach "Alles
/// zurücksetzen") wieder in der Liste.
class CustomField {
  CustomField({required this.id, required this.label, this.isDefault = false});

  factory CustomField.fromJson(Map<String, dynamic> json) {
    return CustomField(
      id: (json['id'] ?? DateTime.now().microsecondsSinceEpoch).toString(),
      label: (json['label'] ?? '').toString().trim(),
      isDefault: json['isDefault'] == true,
    );
  }

  final String id;
  final String label;
  bool isDefault;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'isDefault': isDefault,
  };
}

/// Unterschriften von Verein und Prüfer unter einem Dokument (Begehung oder
/// Nachkontrolle). Bis zum Speichern des Dokuments lassen sie sich löschen
/// und neu erfassen, danach nicht mehr.
class Unterschriften {
  Uint8List? vereinPng;
  String vereinName = '';
  DateTime? vereinZeit;
  Uint8List? prueferPng;
  String prueferName = '';
  DateTime? prueferZeit;

  bool get leer => vereinPng == null && prueferPng == null;

  Map<String, dynamic> toJson() => {
    'vereinName': vereinName,
    'vereinZeit': vereinZeit?.toIso8601String(),
    'vereinPng': vereinPng == null ? null : base64Encode(vereinPng!),
    'prueferName': prueferName,
    'prueferZeit': prueferZeit?.toIso8601String(),
    'prueferPng': prueferPng == null ? null : base64Encode(prueferPng!),
  };

  static Uint8List? _bytes(dynamic wert) {
    if (wert is! String || wert.isEmpty) return null;
    try {
      return base64Decode(wert);
    } catch (_) {
      return null;
    }
  }

  static DateTime? _zeit(dynamic wert) =>
      wert is String && wert.isNotEmpty ? DateTime.tryParse(wert) : null;

  static Unterschriften fromJson(dynamic json) {
    final u = Unterschriften();
    if (json is! Map) return u;
    u.vereinPng = _bytes(json['vereinPng']);
    u.vereinName = (json['vereinName'] ?? '').toString();
    u.vereinZeit = _zeit(json['vereinZeit']);
    u.prueferPng = _bytes(json['prueferPng']);
    u.prueferName = (json['prueferName'] ?? '').toString();
    u.prueferZeit = _zeit(json['prueferZeit']);
    return u;
  }
}

/// Eine Nachkontrolle zu einem gespeicherten Garten: eigenes Datum, eigener
/// Prüfer, die dabei als behoben abgehakten Mängel und eigene Unterschriften.
/// Bis zum Speichern kann sie bearbeitet oder verworfen werden, danach ist
/// sie unveränderbar.
class Nachkontrolle {
  Nachkontrolle({required this.datum, this.pruefer = ''});

  DateTime datum;
  String pruefer;
  final Set<String> behoben = {};
  Unterschriften unterschriften = Unterschriften();
  DateTime? gespeichertAm;

  bool get gespeichert => gespeichertAm != null;

  Map<String, dynamic> toJson() => {
    'datum': datum.toIso8601String(),
    'pruefer': pruefer,
    'behoben': behoben.toList(),
    'unterschriften': unterschriften.toJson(),
    'gespeichertAm': gespeichertAm?.toIso8601String(),
  };

  static Nachkontrolle fromJson(Map<String, dynamic> json) {
    final n = Nachkontrolle(
      datum: DateTime.tryParse((json['datum'] ?? '').toString()) ??
          DateTime.now(),
      pruefer: (json['pruefer'] ?? '').toString(),
    );
    n.behoben.addAll(
      ((json['behoben'] as List<dynamic>?) ?? []).map((e) => e.toString()),
    );
    n.unterschriften = Unterschriften.fromJson(json['unterschriften']);
    final zeit = json['gespeichertAm'] as String?;
    n.gespeichertAm = zeit == null || zeit.isEmpty
        ? null
        : DateTime.tryParse(zeit);
    return n;
  }
}

class GardenReview {
  GardenReview({required this.number})
    : defects = {
        for (final key in const [
          '1/3 Wirtschaft fehlt',
          'Zu hohe Hecke am Weg',
          'Zu hohe Innenhecke',
          'Beete fehlen',
          'Obstbäume fehlen',
          'Waldbäume/ Koniferen vorhanden',
          'Bäume zu hoch',
          'Außenrabatte verwildert',
          'Swimmingpool eingelassen',
          'Rasenfläche zu groß',
          'Garten verwildert',
          'herumliegendes Fallobst vom letzten Jahr',
          'herumliegendes Schnittgut/organische Reste',
          'kein erfolgter Rasenschnitt (kniehoch)',
          'flächige Verunkrautung',
          'Überwuchs von Pflanzen/ Bäume zur Nachbarparzelle',
          'Vermüllung der Parzelle',
          'unzulässige Bebauung und Versiegelung von Flächen',
          'Laubenanbau neu',
          'Solaranlage vorhanden',
          'Invasive Pflanzen vorhanden',
          'flächig mit Wurzelunkräutern verkrautete Gemüsebeete',
          'verkrautete Flächen vor der Parzelle',
          'keine Bewirtschaftung von Gemüsebeeten',
          'blühende und aussamende Wildvegetation (z.B. Baumsämlinge, Wildpflanzen, Unkräuter,….)',
        ])
          key: false,
      };

  factory GardenReview.fromJson(Map<String, dynamic> json) {
    final review = GardenReview(
      number: (json['number']?.toString() ?? '').trim().toUpperCase(),
    );
    final defectsJson = (json['defects'] as Map<String, dynamic>? ?? {});
    for (final entry in defectsJson.entries) {
      review.defects[entry.key] = entry.value == true;
    }
    review.id = (json['id'] ?? '').toString();
    review.remarkController.text = (json['remark'] as String?) ?? '';
    review.photos.addAll(
      ((json['photos'] as List<dynamic>?) ?? []).map((e) => e.toString()),
    );
    review.checkedWithoutDefects = json['checkedWithoutDefects'] == true;
    final datumText = json['datum'] as String?;
    review.datum = datumText == null || datumText.isEmpty
        ? null
        : DateTime.tryParse(datumText);
    review.teilnehmer = json['teilnehmer'] as String?;
    review.verein = json['verein'] as String?;
    final erfasst = (json['erfasstVon'] as String?)?.trim();
    review.erfasstVon = erfasst == null || erfasst.isEmpty ? null : erfasst;
    review.recheckEnabled = json['recheckEnabled'] == true;
    review.fixedDefects.addAll(
      ((json['fixedDefects'] as List<dynamic>?) ?? []).map((e) => e.toString()),
    );
    final recheckDateText = json['recheckDate'] as String?;
    review.recheckDate = recheckDateText == null
        ? null
        : DateTime.tryParse(recheckDateText);
    review.unterschriften = Unterschriften.fromJson(json['unterschriften']);
    final gespeichertText = json['gespeichertAm'] as String?;
    review.gespeichertAm = gespeichertText == null || gespeichertText.isEmpty
        ? null
        : DateTime.tryParse(gespeichertText);
    for (final eintrag in (json['nachkontrollen'] as List<dynamic>? ?? [])) {
      if (eintrag is Map) {
        review.nachkontrollen.add(
          Nachkontrolle.fromJson(Map<String, dynamic>.from(eintrag)),
        );
      }
    }
    final statusName = (json['status'] as String?) ?? 'open';
    review.status = GardenStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => GardenStatus.open,
    );
    return review;
  }

  String number;

  /// Kennung dieser Begehung (<Geräte-Kennung>-<Zeit>-<Zufall>); gleich auf
  /// allen Geräten und im Datenordner. Leer = noch nicht vergeben.
  String id = '';

  /// Datum und Teilnehmer/Prüfer dieser Begehung. Werden festgehalten, sobald
  /// der Garten Inhalt bekommt, und ändern sich nicht mehr, wenn oben auf der
  /// Seite „Begehung“ ein anderes Datum oder ein anderer Prüfer eingetragen
  /// wird. null = noch nichts erfasst (es gelten die Angaben oben).
  DateTime? datum;
  String? teilnehmer;
  String? verein;

  /// „erfasst von“: der Name, den die Person auf diesem Gerät eingetragen
  /// hatte, als der Garten Inhalt bekam (zusätzlich zu den Teilnehmern).
  /// null = kein Name eingetragen.
  String? erfasstVon;
  final Map<String, bool> defects;
  final TextEditingController remarkController = TextEditingController();
  final List<String> photos = [];
  bool checkedWithoutDefects = false;
  GardenStatus status = GardenStatus.open;

  // Nachkontrolle (optional): behobene Mängel abhaken.
  bool recheckEnabled = false;
  final Set<String> fixedDefects = {};
  DateTime? recheckDate;

  /// Unterschriften unter dem Dokument dieser Begehung (Verein, Prüfer).
  Unterschriften unterschriften = Unterschriften();

  /// Zeitpunkt des Speicherns („Garten als fertig markieren“). Ab dann ist
  /// das Dokument gesperrt; älteres „fertig“ ohne Zeitpunkt gilt genauso.
  DateTime? gespeichertAm;

  /// Nachkontrollen nach dem Speichern, die letzte darf noch offen sein.
  final List<Nachkontrolle> nachkontrollen = [];

  /// Gespeichert = unveränderbar. Nur eine Nachkontrolle kann ergänzt werden.
  bool get gesperrt => status == GardenStatus.finished;

  Nachkontrolle? get offeneNachkontrolle {
    for (final n in nachkontrollen) {
      if (!n.gespeichert) return n;
    }
    return null;
  }

  bool get hasDefects => defects.values.any((value) => value);

  bool get hasContent =>
      hasDefects ||
      checkedWithoutDefects ||
      remarkController.text.trim().isNotEmpty ||
      photos.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'defects': defects,
      'checkedWithoutDefects': checkedWithoutDefects,
      'remark': remarkController.text,
      'photos': photos,
      'status': status.name,
      'recheckEnabled': recheckEnabled,
      'fixedDefects': fixedDefects.toList(),
      'recheckDate': recheckDate?.toIso8601String(),
      'datum': datum?.toIso8601String(),
      'teilnehmer': teilnehmer,
      'verein': verein,
      'erfasstVon': erfasstVon,
      'unterschriften': unterschriften.leer ? null : unterschriften.toJson(),
      'gespeichertAm': gespeichertAm?.toIso8601String(),
      'nachkontrollen': nachkontrollen.map((n) => n.toJson()).toList(),
    };
  }

  String get statusLabel {
    switch (status) {
      case GardenStatus.finished:
        return 'fertig';
      case GardenStatus.inProgress:
        return 'in Bearbeitung';
      case GardenStatus.open:
        return 'offen';
    }
  }
}

class ProtocolSection {
  ProtocolSection({
    required this.title,
    required this.maxPoints,
    required this.items,
  });

  final String title;
  final int maxPoints;
  final List<ProtocolItem> items;

  int get totalPoints => items.fold(0, (sum, item) => sum + item.currentPoints);
}

class ProtocolItem {
  ProtocolItem({
    required this.label,
    required this.maxPoints,
    this.currentPoints = 0,
  });

  final String label;
  final int maxPoints;
  int currentPoints;
}

class _GardenNumberParts {
  final int number;
  final String suffix;

  _GardenNumberParts({required this.number, required this.suffix});
}

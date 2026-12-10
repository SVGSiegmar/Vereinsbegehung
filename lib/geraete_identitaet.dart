import 'dart:io';
import 'dart:math' show Random;

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modelle.dart';

/// Wer und was dieses Gerät ist: Geräte-Kennung (einmal vergeben, bleibt),
/// Gerätename und „Mein Name auf diesem Gerät“ (keine Anmeldung, nur hier
/// gespeichert). Aus main.dart ausgelagert; ohne Oberfläche.
class GeraeteIdentitaet {
  static const String idSchluessel = 'geraete_id_v1';
  static const String nameSchluessel = 'geraete_name_v1';
  static const String meinNameSchluessel = 'mein_name_v1';
  static const String meinNameGefragtSchluessel = 'mein_name_gefragt_v1';

  /// Kennung dieser App-Installation. Steckt in der Kennung jeder hier
  /// angelegten Begehung.
  String id = '';
  String name = '';

  /// „Mein Name auf diesem Gerät“. Später kann der Anmeldename aus
  /// svg_datenordner diesen Wert ersetzen – alle Stellen lesen nur ihn.
  String meinName = '';

  /// Neue zufällige Kennung (Zeit in Base 36 plus Zufallszahl).
  static String zufallsKennung({DateTime? jetzt, Random? zufall}) {
    final r = zufall ?? Random.secure();
    final t = (jetzt ?? DateTime.now()).millisecondsSinceEpoch.toRadixString(36);
    final z = r.nextInt(1 << 30).toRadixString(36).padLeft(5, '0');
    return '$t$z';
  }

  /// Vorgabe für den Gerätenamen: Systemname, sonst „Tablet/Gerät“ mit den
  /// letzten vier Zeichen der Kennung.
  static String standardName(String id, String geraetWort) {
    var name = '';
    try {
      name = Platform.localHostname.trim();
    } catch (_) {}
    if (name.isEmpty || name.toLowerCase() == 'localhost') {
      name = '$geraetWort ${id.substring(id.length - 4)}';
    }
    return name;
  }

  /// Liest Kennung und Gerätename (und vergibt sie beim ersten Start). Wirft,
  /// wenn die Merker nicht lesbar sind; dann gilt [notfall].
  Future<void> laden(String geraetWort) async {
    final prefs = await SharedPreferences.getInstance();
    var neueId = prefs.getString(idSchluessel) ?? '';
    if (neueId.isEmpty) {
      neueId = zufallsKennung();
      await prefs.setString(idSchluessel, neueId);
    }
    id = neueId;
    var neuerName = (prefs.getString(nameSchluessel) ?? '').trim();
    if (neuerName.isEmpty) {
      neuerName = standardName(neueId, geraetWort);
      await prefs.setString(nameSchluessel, neuerName);
    }
    name = neuerName;
  }

  /// Ohne lesbare Merker: Kennung nur für diese Sitzung, Name „Tablet/Gerät“.
  void notfall(String geraetWort) {
    if (id.isEmpty) id = zufallsKennung();
    if (name.isEmpty) name = geraetWort;
  }

  /// Ändert den Gerätenamen (leer = Vorgabe). Gibt false zurück, wenn sich
  /// nichts geändert hat.
  Future<bool> nameSetzen(String eingabe, String geraetWort) async {
    var neu = eingabe.trim();
    if (neu.isEmpty) neu = standardName(id, geraetWort);
    if (neu == name) return false;
    name = neu;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(nameSchluessel, neu);
    } catch (_) {}
    return true;
  }

  /// Neue Kennung einer Begehung: `<Geräte-Kennung>-<Zeit UTC>-<Zufall>`.
  String neueBegehungsId({DateTime? jetzt, Random? zufall}) {
    final z = DateFormat('yyyyMMddHHmmss').format((jetzt ?? DateTime.now()).toUtc());
    final r = (zufall ?? Random.secure()).nextInt(1 << 20).toRadixString(36);
    return '$id-$z-$r';
  }

  /// true, wenn diese Begehung auf diesem Gerät angelegt wurde. Nur dann
  /// schreibt dieses Gerät ihre Datei im Datenordner neu.
  bool istMeine(GardenReview r) => r.id.startsWith('$id-');

  Future<void> meinNameLaden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      meinName = (prefs.getString(meinNameSchluessel) ?? '').trim();
    } catch (_) {}
  }

  /// Speichert den Namen (und merkt, dass danach gefragt wurde).
  Future<void> meinNameSpeichern(String neu) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(meinNameSchluessel, neu);
      await prefs.setBool(meinNameGefragtSchluessel, true);
    } catch (_) {}
  }

  /// true, wenn jetzt nach dem Namen gefragt werden soll: nur einmal, danach
  /// ist es vermerkt (auch bei „überspringen“). Bei Lesefehlern false.
  Future<bool> nameErstmalsErfragen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(meinNameGefragtSchluessel) ?? false) return false;
      await prefs.setBool(meinNameGefragtSchluessel, true);
      return true;
    } catch (_) {
      return false;
    }
  }
}

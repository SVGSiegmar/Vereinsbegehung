import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_config.dart';

/// Update-Prüfung für die Windows- und die Android-Fassung.
///
/// Fragt öffentlich und ohne Anmeldung die Website des Stadtverbands nach der
/// neuesten Version dieser App ab und zeigt bei einer höheren Version einen
/// Hinweis. iOS und macOS prüfen NICHT (dort aktualisiert der App Store).
///
/// Es werden keine Daten mitgesendet außer App-Nummer und Plattform in der
/// Adresse (keine Geräte-ID, keine Lizenzdaten).
///
/// Zum Testen auf einem anderen System (z. B. Mac) lassen sich zwei
/// Startparameter setzen:
///   flutter run -d macos --dart-define=UPDATE_TEST_PLATFORM=windows
///                        --dart-define=UPDATE_TEST_VERSION=0.0.1
class UpdatePruefung {
  UpdatePruefung._();

  /// Nummer dieser App auf der Website des Stadtverbands.
  static String get appNummer => AppConfig.current.updateAppNummer;

  static const String _basisAdresse =
      'https://sv-gartenfreunde-halle.de/wp-json/svav/v1/version';

  static const String _testPlattform = String.fromEnvironment(
    'UPDATE_TEST_PLATFORM',
  );
  static const String _testVersion = String.fromEnvironment(
    'UPDATE_TEST_VERSION',
  );

  static const String _schluesselLetztePruefung = 'update_letzte_pruefung_ms';
  static const String _schluesselUebersprungen = 'update_uebersprungen';

  static const Duration _intervall = Duration(hours: 24);
  static const Duration _zeitlimit = Duration(seconds: 5);

  /// 'android', 'windows' oder null (= diese Plattform prüft nicht).
  static String? get plattform {
    if (_testPlattform == 'android' || _testPlattform == 'windows') {
      return _testPlattform;
    }
    try {
      if (Platform.isAndroid) return 'android';
      if (Platform.isWindows) return 'windows';
    } catch (_) {}
    return null;
  }

  /// Ob es auf dieser Plattform eine Update-Prüfung (und den Menüpunkt) gibt.
  static bool get verfuegbar => plattform != null && appNummer.isNotEmpty;

  /// Teile einer Versionsnummer: „1.10.0+12“ und „1.2.3-beta“ werden zu
  /// [1, 10, 0] bzw. [1, 2, 3]. Ungültiges ergibt null.
  static List<int>? teile(String version) {
    var text = version.trim();
    if (text.startsWith('v') || text.startsWith('V')) {
      text = text.substring(1).trim();
    }
    final plus = text.indexOf('+');
    if (plus >= 0) text = text.substring(0, plus);
    final strich = text.indexOf('-');
    if (strich >= 0) text = text.substring(0, strich);
    if (text.isEmpty) return null;
    final ergebnis = <int>[];
    for (final t in text.split('.')) {
      final zahl = int.tryParse(t.trim());
      if (zahl == null) return null;
      ergebnis.add(zahl);
    }
    return ergebnis;
  }

  /// Vergleicht Teil für Teil: > 0, wenn [a] höher ist als [b], < 0, wenn
  /// niedriger, 0 bei gleich. Fehlende Teile zählen als 0 (1.2 == 1.2.0).
  static int vergleiche(List<int> a, List<int> b) {
    final n = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < n; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y ? 1 : -1;
    }
    return 0;
  }

  /// Erlaubt als Ziel für „Jetzt laden“ nur https-Adressen der Website des
  /// Stadtverbands.
  static Uri? _sichereAdresse(String? link) {
    if (link == null || link.trim().isEmpty) return null;
    final uri = Uri.tryParse(link.trim());
    if (uri == null || uri.scheme != 'https') return null;
    final host = uri.host.toLowerCase();
    if (host == 'sv-gartenfreunde-halle.de' ||
        host.endsWith('.sv-gartenfreunde-halle.de')) {
      return uri;
    }
    return null;
  }

  static Future<String?> _eigeneVersion() async {
    if (_testVersion.isNotEmpty) return _testVersion;
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return null;
    }
  }

  /// Fragt die Website. null bei jedem Fehler (kein Netz, Zeitüberschreitung,
  /// HTTP-Fehler, unerwartetes JSON). Niemals eine Exception.
  static Future<_Angebot?> _abfragen() async {
    final system = plattform;
    if (system == null) return null;
    HttpClient? client;
    try {
      final adresse = Uri.parse(
        '$_basisAdresse?app=${Uri.encodeQueryComponent(appNummer)}'
        '&plattform=${Uri.encodeQueryComponent(system)}',
      );
      final eigene = await _eigeneVersion();
      client = HttpClient()..connectionTimeout = _zeitlimit;
      final text = await () async {
        final anfrage = await client!.getUrl(adresse);
        // 06.12.2026: eigener Name statt „Dart/… (dart:io)“ – Sicherheits-
        // Plugins der Website blocken sonst gern.
        anfrage.headers.set(
          HttpHeaders.userAgentHeader,
          '${AppConfig.current.appTitle}/${eigene ?? '?'} ($system)',
        );
        anfrage.headers.set(HttpHeaders.acceptHeader, 'application/json');
        final antwort = await anfrage.close();
        if (antwort.statusCode != 200) return null;
        return await antwort.transform(utf8.decoder).join();
      }().timeout(_zeitlimit);
      if (text == null) return null;
      final antwortRoh = jsonDecode(text);
      // 06.12.2026: Die Website liefert (derzeit) die Liste aller Apps statt
      // nur des angefragten Eintrags – dann den eigenen Eintrag über die
      // Kennung (id 6381) heraussuchen. Ein einzelner Eintrag geht weiter.
      Object? roh = antwortRoh;
      if (roh is Map && roh['apps'] is List) roh = roh['apps'];
      if (roh is List) {
        Object? gefunden;
        for (final e in roh) {
          if (e is Map && '${e['id']}' == appNummer) {
            gefunden = e;
            break;
          }
        }
        roh = gefunden;
      }
      if (roh is! Map) return null;
      final plattformen = roh['plattformen'];
      if (plattformen is! Map) return null;
      final eintrag = plattformen[system];
      if (eintrag is! Map) return null;
      final version = eintrag['version'];
      if (version is! String || teile(version) == null) return null;
      final name = roh['name'];
      final link = eintrag['link'];
      return _Angebot(
        version: version.trim(),
        name: name is String && name.trim().isNotEmpty
            ? name.trim()
            : AppConfig.current.appTitle,
        pausiert: eintrag['pausiert'] == true,
        link: link is String ? link : null,
      );
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }

  /// Beim App-Start im Hintergrund, höchstens einmal in 24 Stunden. Wartet
  /// nie auf Netz; Fehler werden still ignoriert.
  static Future<void> automatischPruefen(BuildContext context) async {
    try {
      if (!verfuegbar) return;
      final prefs = await SharedPreferences.getInstance();
      final letzte = prefs.getInt(_schluesselLetztePruefung) ?? 0;
      final jetzt = DateTime.now().millisecondsSinceEpoch;
      if (letzte > 0 &&
          jetzt >= letzte &&
          jetzt - letzte < _intervall.inMilliseconds) {
        return;
      }
      // Zeitpunkt sofort merken, auch wenn die Abfrage scheitert.
      await prefs.setInt(_schluesselLetztePruefung, jetzt);
      final angebot = await _abfragen();
      if (angebot == null || angebot.pausiert) return;
      final eigene = await _eigeneVersion();
      final alt = eigene == null ? null : teile(eigene);
      final neu = teile(angebot.version);
      if (alt == null || neu == null || vergleiche(neu, alt) <= 0) return;
      final uebersprungen = teile(prefs.getString(_schluesselUebersprungen) ?? '');
      if (uebersprungen != null && vergleiche(neu, uebersprungen) <= 0) return;
      if (!context.mounted) return;
      await _hinweisZeigen(context, angebot, eigene!);
    } catch (_) {
      // Nie stören: die Prüfung ist nur eine Hilfe.
    }
  }

  /// Menüpunkt „Nach Updates suchen“: prüft sofort und meldet auch
  /// „Sie haben die neueste Version“. Ein früheres „Überspringen“ gilt hier
  /// nicht.
  static Future<void> manuellPruefen(BuildContext context) async {
    if (!verfuegbar) return;
    final nachricht = ScaffoldMessenger.of(context);
    nachricht.showSnackBar(
      const SnackBar(
        content: Text('Suche nach Updates …'),
        duration: Duration(seconds: 2),
      ),
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _schluesselLetztePruefung,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {}
    final angebot = await _abfragen();
    final eigene = await _eigeneVersion();
    nachricht.hideCurrentSnackBar();
    if (!context.mounted) return;
    if (angebot == null || eigene == null) {
      nachricht.showSnackBar(
        const SnackBar(
          content: Text(
            'Die Prüfung ist gerade nicht möglich. Bitte die '
            'Internetverbindung prüfen und später noch einmal versuchen.',
          ),
        ),
      );
      return;
    }
    final alt = teile(eigene);
    final neu = teile(angebot.version);
    if (alt == null || neu == null || vergleiche(neu, alt) <= 0 || angebot.pausiert) {
      nachricht.showSnackBar(
        const SnackBar(content: Text('Sie haben die neueste Version.')),
      );
      return;
    }
    await _hinweisZeigen(context, angebot, eigene);
  }

  static Future<void> _hinweisZeigen(
    BuildContext context,
    _Angebot angebot,
    String installiert,
  ) async {
    final aktion = await showDialog<_Aktion>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Neue Version verfügbar'),
        content: Text(
          'Version ${angebot.version} von ${angebot.name} ist verfügbar '
          '(installiert: $installiert). Die neue Version wird über die '
          'vorhandene installiert, Ihre Daten bleiben erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, _Aktion.spaeter),
            child: const Text('Später'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _Aktion.ueberspringen),
            child: const Text('Diese Version überspringen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, _Aktion.laden),
            child: const Text('Jetzt laden'),
          ),
        ],
      ),
    );
    if (aktion == _Aktion.ueberspringen) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_schluesselUebersprungen, angebot.version);
      } catch (_) {}
    } else if (aktion == _Aktion.laden) {
      final uri = _sichereAdresse(angebot.link);
      if (uri != null) {
        try {
          // Im externen Standardbrowser, nicht in einer WebView: Auf der
          // Website ist eine Anmeldung nötig.
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {}
      }
    }
  }
}

enum _Aktion { spaeter, ueberspringen, laden }

class _Angebot {
  const _Angebot({
    required this.version,
    required this.name,
    required this.pausiert,
    required this.link,
  });

  final String version;
  final String name;
  final bool pausiert;
  final String? link;
}

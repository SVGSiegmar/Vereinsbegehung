// Vereinsbegehung (13.12.2026): eine Begehungsakte je Verein.
//
// Die geöffnete Begehung liegt wie bisher im Hauptdatensatz der App. Wird ein
// anderer Verein gewählt, wird die geöffnete Begehung als Datei „geparkt“
// (Dokumente/akten/<kennung>.json, Inhalt wie `backup.json`) und die Akte des
// gewählten Vereins geöffnet. So lässt sich eine Begehung unterbrechen und
// später fortsetzen, auch wenn andere Vereine dazwischenkommen. Fotos bleiben,
// wo sie sind (die Akte enthält ihre Pfade).

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'modelle.dart';

/// Kurzangaben zu einer geparkten Akte (für die Liste „Offene Begehungen“).
class AktenInfo {
  AktenInfo({
    required this.kennung,
    required this.verein,
    required this.gesamt,
    required this.begangen,
    required this.fertig,
    required this.punkte,
    required this.geaendert,
  });

  final String kennung;
  final String verein;
  final int gesamt;
  final int begangen;
  final int fertig;
  final int punkte;
  final DateTime geaendert;

  static AktenInfo aus(String kennung, Map<String, dynamic> d, DateTime geaendert) {
    var begangen = 0;
    var fertig = 0;
    for (final e in (d['reviews'] as List<dynamic>? ?? const [])) {
      try {
        final r = GardenReview.fromJson(Map<String, dynamic>.from(e as Map));
        if (r.hasContent) begangen++;
        if (r.status == GardenStatus.finished) fertig++;
        r.remarkController.dispose();
      } catch (_) {}
    }
    var punkte = 0;
    for (final s in (d['protocolSections'] as List<dynamic>? ?? const [])) {
      for (final i in ((s as Map)['items'] as List<dynamic>? ?? const [])) {
        final p = (i as Map)['currentPoints'];
        punkte += p is int ? p : int.tryParse('$p') ?? 0;
      }
    }
    final g = d['gesamtGaerten'];
    return AktenInfo(
      kennung: kennung,
      verein: (d['verein'] ?? '').toString().trim(),
      gesamt: g is int ? g : int.tryParse('$g') ?? 0,
      begangen: begangen,
      fertig: fertig,
      punkte: punkte,
      geaendert: geaendert,
    );
  }
}

class BegehungsAkten {
  BegehungsAkten({this.basisOrdner});

  /// Für Tests ein fester Ordner, sonst „akten“ in den Dokumenten der App.
  final Directory? basisOrdner;

  /// Kennung einer Akte: „sv<Nummer>“ bei Vereinen aus dem Register, sonst
  /// aus dem Namen gebildet („name-kgv-sonnenblume“). Leer ohne Angaben.
  static String kennungFuer({String sv = '', String verein = ''}) {
    final nr = sv.trim();
    if (nr.isNotEmpty) {
      return 'sv${nr.replaceAll(RegExp(r'[^0-9A-Za-z]'), '')}';
    }
    final s = verein
        .trim()
        .toLowerCase()
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll('ß', 'ss')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (s.isEmpty) return '';
    return 'name-${s.length > 60 ? s.substring(0, 60) : s}';
  }

  Future<Directory> _ordner() async {
    final basis = basisOrdner ??
        Directory(
          '${(await getApplicationDocumentsDirectory()).path}'
          '${Platform.pathSeparator}akten',
        );
    if (!await basis.exists()) await basis.create(recursive: true);
    return basis;
  }

  Future<File> _datei(String kennung) async =>
      File('${(await _ordner()).path}${Platform.pathSeparator}$kennung.json');

  /// Legt die Daten einer Begehung unter [kennung] ab (überschreibt).
  Future<void> parken(String kennung, Map<String, dynamic> daten) async {
    if (kennung.isEmpty) return;
    final ziel = await _datei(kennung);
    final neu = File('${ziel.path}.neu');
    await neu.writeAsString(jsonEncode(daten), flush: true);
    if (await ziel.exists()) await ziel.delete();
    await neu.rename(ziel.path);
  }

  /// Daten der Akte oder null, wenn es sie nicht gibt oder sie unlesbar ist.
  Future<Map<String, dynamic>?> laden(String kennung) async {
    if (kennung.isEmpty) return null;
    try {
      final f = await _datei(kennung);
      if (!await f.exists()) return null;
      return Map<String, dynamic>.from(jsonDecode(await f.readAsString()) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> entfernen(String kennung) async {
    if (kennung.isEmpty) return;
    final f = await _datei(kennung);
    if (await f.exists()) await f.delete();
  }

  /// Alle geparkten Akten, die zuletzt geänderte zuerst.
  Future<List<AktenInfo>> liste() async {
    final ergebnis = <AktenInfo>[];
    try {
      final ordner = await _ordner();
      await for (final e in ordner.list()) {
        if (e is! File || !e.path.endsWith('.json')) continue;
        final name = e.uri.pathSegments.last;
        final kennung = name.substring(0, name.length - 5);
        try {
          final d = Map<String, dynamic>.from(
            jsonDecode(await e.readAsString()) as Map,
          );
          ergebnis.add(AktenInfo.aus(kennung, d, await e.lastModified()));
        } catch (_) {}
      }
    } catch (_) {}
    ergebnis.sort((a, b) => b.geaendert.compareTo(a.geaendert));
    return ergebnis;
  }
}

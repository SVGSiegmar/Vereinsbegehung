import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';

import 'modelle.dart';
import 'photo_support.dart';

// Dateien und ZIP-Inhalt der Sicherung (ohne Oberfläche und ohne Zustand der
// Seite). Aus main.dart ausgelagert; Verhalten unverändert.

/// Teil eines Dateinamens ohne Sonderzeichen (Gartennummer in Fotonamen).
String sicheresDateiTeil(String value) {
  return value.trim().replaceAll(RegExp(r'[^A-Z0-9a-z_-]+'), '_');
}

/// Dateiname ohne Verzeichnis.
String dateiNameVon(File datei) => datei.path.split(Platform.pathSeparator).last;

/// Dateigröße für die Anzeige („12 KB“, „1,4 MB“).
String groesseTextVon(int bytes) {
  if (bytes < 1024) return '$bytes Byte';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
}

/// Ordner „Backups“ in den Dokumenten der App: Jedes mit der App erstellte
/// Backup wird dort zusätzlich abgelegt, damit es in der Liste unter
/// „Einstellungen“ steht und sich teilen oder zusammenführen lässt. Der
/// Ordner bleibt auch bei „Alles zurücksetzen“ erhalten.
Future<Directory> sicherungsOrdner() async {
  final docs = await getApplicationDocumentsDirectory();
  final ordner = Directory('${docs.path}${Platform.pathSeparator}Backups');
  if (!await ordner.exists()) await ordner.create(recursive: true);
  return ordner;
}

/// Neue Sicherungen enden auf „.svgsicherung“ (verschlüsselt, gemeinsames
/// Verfahren aller Apps); ältere Sicherungen (ZIP) bleiben les- und
/// einspielbar.
bool istSicherungsDatei(String pfad) {
  final p = pfad.toLowerCase();
  return p.endsWith('.svgsicherung') || p.endsWith('.zip');
}

/// Sicherungen im App-Ordner, neueste zuerst.
Future<List<File>> sicherungenLaden() async {
  final ordner = await sicherungsOrdner();
  final dateien = <File>[];
  await for (final e in ordner.list(followLinks: false)) {
    if (e is File && istSicherungsDatei(e.path)) dateien.add(e);
  }
  dateien.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  return dateien;
}

/// Legt die Sicherung im App-Ordner ab; gibt es den Namen schon, wird „_2“,
/// „_3“ … angehängt (nie überschreiben).
Future<File> sicherungImAppOrdnerAblegen(Uint8List bytes, String name) async {
  final ordner = await sicherungsOrdner();
  return dateiOhneUeberschreiben(ordner, name, bytes);
}

Future<File> dateiOhneUeberschreiben(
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

/// Baut das ZIP einer Sicherung: alle Fotos unter `photos/` und die Daten als
/// `backup.json`. [fotoNamen] wird je Garten mit den Namen im ZIP gefüllt;
/// [daten] liefert danach den Inhalt von `backup.json` (und liest [fotoNamen]).
Future<Uint8List> sicherungZipBauen({
  required Iterable<GardenReview> reviews,
  required Map<String, List<String>> fotoNamen,
  required Map<String, dynamic> Function() daten,
}) async {
  final archive = Archive();

  for (final review in reviews) {
    final names = <String>[];
    var index = 1;

    for (final path in review.photos) {
      Uint8List? bytes;

      if (isDataImage(path)) {
        bytes = bytesFromDataImage(path);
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

      final ext = imageExtension(path);
      final relativeName =
          'photos/garden_${sicheresDateiTeil(review.number)}_$index$ext';
      archive.addFile(ArchiveFile(relativeName, bytes.length, bytes));
      names.add(relativeName);
      index++;
    }

    fotoNamen[review.number] = names;
  }

  final backupJson = const JsonEncoder.withIndent('  ').convert(daten());
  final backupBytes = utf8.encode(backupJson);
  archive.addFile(ArchiveFile('backup.json', backupBytes.length, backupBytes));

  final zipped = ZipEncoder().encode(archive);
  return Uint8List.fromList(zipped);
}

/// Inhalt eines gelesenen Sicherungs-ZIPs.
class SicherungZipInhalt {
  SicherungZipInhalt(this.daten, this.fotos);

  /// Inhalt von `backup.json`.
  final Map<String, dynamic> daten;

  /// Fotos: Name im ZIP (`photos/…`) → Bytes.
  final Map<String, Uint8List> fotos;
}

/// Liest ein entschlüsseltes Sicherungs-ZIP. Ohne `backup.json` kommt null
/// zurück; ist die Datei kein lesbares ZIP oder JSON, wird geworfen.
SicherungZipInhalt? sicherungZipLesen(Uint8List zipBytes) {
  final archive = ZipDecoder().decodeBytes(zipBytes);
  ArchiveFile? jsonFile;
  final fotos = <String, Uint8List>{};

  for (final entry in archive) {
    if (!entry.isFile) continue;
    if (entry.name == 'backup.json') {
      jsonFile = entry;
    } else if (entry.name.startsWith('photos/')) {
      fotos[entry.name] = Uint8List.fromList(entry.content as List<int>);
    }
  }

  if (jsonFile == null) return null;

  final daten =
      jsonDecode(utf8.decode(jsonFile.content as List<int>))
          as Map<String, dynamic>;
  return SicherungZipInhalt(daten, fotos);
}

/// Ordner in den Dokumenten der App für wiederhergestellte Fotos (wird
/// angelegt, wenn er fehlt).
Future<Directory> fotoZielordner(String name) async {
  final docs = await getApplicationDocumentsDirectory();
  final ordner = Directory('${docs.path}${Platform.pathSeparator}$name');
  if (!await ordner.exists()) await ordner.create(recursive: true);
  return ordner;
}

/// Schreibt die Fotos einer gesicherten Begehung in [ordner] und ersetzt
/// `photos` in [reviewMap] durch die neuen Dateipfade. Fotos, die im ZIP
/// fehlen, entfallen. Mit [mitZeitstempel] bekommt jede Datei einen Vorsatz
/// (beim Zusammenführen, damit nichts mit vorhandenen Dateien kollidiert).
Future<void> fotosEintragen(
  Map<String, dynamic> reviewMap,
  Map<String, Uint8List> fotos,
  Directory ordner, {
  bool mitZeitstempel = false,
}) async {
  final restoredPaths = <String>[];
  final photoNames = (reviewMap['photos'] as List<dynamic>? ?? []).map(
    (e) => e.toString(),
  );

  for (final name in photoNames) {
    final bytes = fotos[name];
    if (bytes == null) continue;
    final kurz = name.split('/').last;
    final filename = mitZeitstempel
        ? 'merge_${DateTime.now().microsecondsSinceEpoch}_$kurz'
        : kurz;
    final outFile = File('${ordner.path}${Platform.pathSeparator}$filename');
    await outFile.writeAsBytes(bytes, flush: true);
    restoredPaths.add(outFile.path);
  }
  reviewMap['photos'] = restoredPaths;
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:gartenbegehung_app/sicherung_dateien.dart';

void main() {
  test('Sicherungsdateien werden an der Endung erkannt', () {
    expect(istSicherungsDatei('/x/gartenbegehung_Sicherung.svgsicherung'), isTrue);
    expect(istSicherungsDatei('/x/Alt.ZIP'), isTrue);
    expect(istSicherungsDatei('/x/foto.jpg'), isFalse);
  });

  test('Größe und Dateiname werden lesbar angezeigt', () {
    expect(groesseTextVon(512), '512 Byte');
    expect(groesseTextVon(2048), '2 KB');
    expect(groesseTextVon(1572864), '1,5 MB');
    expect(sicheresDateiTeil(' 42 B/1 '), '42_B_1');
  });

  test('Datei wird nie überschrieben, sondern nummeriert', () async {
    final ordner = await Directory.systemTemp.createTemp('sicherung_test');
    addTearDown(() => ordner.delete(recursive: true));

    final a = await dateiOhneUeberschreiben(
      ordner,
      'Sicherung.svgsicherung',
      Uint8List.fromList([1]),
    );
    final b = await dateiOhneUeberschreiben(
      ordner,
      'Sicherung.svgsicherung',
      Uint8List.fromList([2]),
    );

    expect(dateiNameVon(a), 'Sicherung.svgsicherung');
    expect(dateiNameVon(b), 'Sicherung_2.svgsicherung');
    expect(await a.readAsBytes(), [1]);
    expect(await b.readAsBytes(), [2]);
  });

  test('ZIP mit Foto und Daten wird gebaut und wieder gelesen', () async {
    final garten = GardenReview(number: '42 B');
    garten.defects['Garten verwildert'] = true;
    garten.photos.add(
      'data:image/jpeg;base64,${base64Encode([1, 2, 3, 4])}',
    );
    final fotoNamen = <String, List<String>>{};

    final zip = await sicherungZipBauen(
      reviews: [garten],
      fotoNamen: fotoNamen,
      daten: () => {
        'app': 'gartenbegehung',
        'reviews': [
          {'number': garten.number, 'photos': fotoNamen[garten.number]},
        ],
      },
    );
    final inhalt = sicherungZipLesen(zip);

    expect(inhalt, isNotNull);
    expect(inhalt!.daten['app'], 'gartenbegehung');
    expect(fotoNamen['42 B'], hasLength(1));
    expect(fotoNamen['42 B']!.single, startsWith('photos/garden_42_B_1'));
    expect(inhalt.fotos.keys.single, fotoNamen['42 B']!.single);
    expect(inhalt.fotos.values.single, [1, 2, 3, 4]);
    garten.remarkController.dispose();
  });

  test('Fotos aus der Sicherung werden in den Ordner geschrieben und eingetragen', () async {
    final ordner = await Directory.systemTemp.createTemp('fotos_test');
    addTearDown(() => ordner.delete(recursive: true));
    final reviewMap = <String, dynamic>{
      'photos': ['photos/garden_42_B_1.jpg', 'photos/fehlt.jpg'],
    };

    await fotosEintragen(reviewMap, {
      'photos/garden_42_B_1.jpg': Uint8List.fromList([7, 8, 9]),
    }, ordner);

    final pfade = reviewMap['photos'] as List<String>;
    expect(pfade, hasLength(1));
    expect(dateiNameVon(File(pfade.single)), 'garden_42_B_1.jpg');
    expect(await File(pfade.single).readAsBytes(), [7, 8, 9]);
  });

  test('Beim Zusammenführen bekommen die Fotodateien einen Vorsatz', () async {
    final ordner = await Directory.systemTemp.createTemp('fotos_merge_test');
    addTearDown(() => ordner.delete(recursive: true));
    final reviewMap = <String, dynamic>{
      'photos': ['photos/a.jpg'],
    };

    await fotosEintragen(reviewMap, {
      'photos/a.jpg': Uint8List.fromList([1]),
    }, ordner, mitZeitstempel: true);

    final pfade = reviewMap['photos'] as List<String>;
    expect(dateiNameVon(File(pfade.single)), startsWith('merge_'));
    expect(dateiNameVon(File(pfade.single)), endsWith('_a.jpg'));
  });

  test('ZIP ohne backup.json wird als solches erkannt', () {
    final archive = Archive()
      ..addFile(ArchiveFile('photos/a.jpg', 1, [1]));
    final zip = Uint8List.fromList(ZipEncoder().encode(archive));

    expect(sicherungZipLesen(zip), isNull);
  });
}

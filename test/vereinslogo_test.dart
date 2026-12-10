import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/app_config.dart';
import 'package:gartenbegehung_app/vereinslogo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ein gültiges 1×1-PNG.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Anzeige: Vereinslogo, sonst Stadtverband; ohne Vereinsauswahl immer Stadtverband', () {
    final logo = Vereinslogo()
      ..verband = Uint8List.fromList([1])
      ..bytes = Uint8List.fromList([2])
      ..pdfVerein = true;

    expect(logo.anzeige, [2]);
    logo.bytes = null;
    expect(logo.anzeige, [1]);
    logo.bytes = Uint8List.fromList([2]);
    logo.pdfVerein = false;
    expect(logo.anzeige, [1]);
  });

  test('Ein beschädigtes Bild wird abgelehnt, ein gültiges angenommen', () async {
    expect(await Vereinslogo.bildGueltig(_png), isTrue);
    expect(await Vereinslogo.bildGueltig(Uint8List.fromList([1, 2, 3])), isFalse);
  });

  test('Einstellungen werden gespeichert und wieder gelesen', () async {
    final logo = Vereinslogo();
    await logo.pdfVereinSpeichern(false);
    await logo.datenordnerAusSpeichern(true);

    final neu = Vereinslogo();
    await neu.einstellungenLaden();

    expect(neu.pdfVerein, isFalse);
    expect(neu.datenordnerAus, isTrue);
  });

  test('Ohne gespeicherte Einstellungen: Gartenbegehung mit Vereinslogo, Vereinsbegehung immer mit Verbandslogo', () async {
    final logo = Vereinslogo();
    await logo.einstellungenLaden();

    expect(logo.pdfVerein, !AppConfig.current.verbandsAusgabe);
    expect(logo.datenordnerAus, isFalse);
  });

  test('Unterstützt werden nur png und jpg', () {
    expect(Vereinslogo.endungen, ['.png', '.jpg', '.jpeg']);
  });
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:gartenbegehung_app/punkte_eingabe.dart';

TextEditingValue _wert(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

void main() {
  test('punkteBegrenzen hält die Punkte zwischen 0 und der Höchstzahl', () {
    expect(punkteBegrenzen(-2, 10), 0);
    expect(punkteBegrenzen(0, 10), 0);
    expect(punkteBegrenzen(7, 10), 7);
    expect(punkteBegrenzen(10, 10), 10);
    expect(punkteBegrenzen(11, 10), 10);
  });

  group('PunkteGrenzeFormatter', () {
    const f = PunkteGrenzeFormatter(10);

    test('erlaubt leere Eingabe und Werte bis zur Höchstzahl', () {
      expect(f.formatEditUpdate(_wert('5'), _wert('')).text, '');
      expect(f.formatEditUpdate(_wert(''), _wert('7')).text, '7');
      expect(f.formatEditUpdate(_wert('1'), _wert('10')).text, '10');
    });

    test('lehnt Werte über der Höchstzahl ab und behält den alten', () {
      expect(f.formatEditUpdate(_wert('1'), _wert('11')).text, '1');
      expect(f.formatEditUpdate(_wert('5'), _wert('55')).text, '5');
    });

    test('lehnt Kommazahlen und Buchstaben ab', () {
      expect(f.formatEditUpdate(_wert('7'), _wert('7,5')).text, '7');
      expect(f.formatEditUpdate(_wert('7'), _wert('7.5')).text, '7');
      expect(f.formatEditUpdate(_wert('7'), _wert('7a')).text, '7');
    });

    test('kürzt führende Nullen', () {
      expect(f.formatEditUpdate(_wert('0'), _wert('07')).text, '7');
    });
  });

  test('Standard-Mängel: 25 verschiedene Einträge, jeder Garten hat alle', () {
    expect(kStandardMaengel, hasLength(25));
    expect(kStandardMaengel.toSet(), hasLength(25));
    expect(
      GardenReview(number: '1').defects.keys.toList(),
      kStandardMaengel,
    );
  });
}

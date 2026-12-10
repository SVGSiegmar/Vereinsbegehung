import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/gartennummern.dart';

void main() {
  test('Schreibweise: ohne Rand-Leerzeichen, groß, ein Leerzeichen', () {
    expect(gartennummerNormalisieren(' 42  b '), '42 B');
    expect(gartennummerNormalisieren('7'), '7');
    expect(gartennummerNormalisieren('10a'), '10A');
    expect(gartennummerNormalisieren(''), '');
  });

  test('Vergleichsschreibweise: „42 b“ und „42B“ sind gleich', () {
    expect(gartennummerVergleich('42 b'), gartennummerVergleich('42B'));
    expect(gartennummerVergleich(' 7 '), '7');
    expect(gartennummerVergleich('42 b'), isNot(gartennummerVergleich('42C')));
  });

  List<String> sortiert(List<String> nummern) =>
      [...nummern]..sort(gartennummernVergleichen);

  test('Reihenfolge: erst die Zahl, dann der Buchstabe', () {
    expect(
      sortiert(['10', '2', '10B', '1', '10A', '9']),
      ['1', '2', '9', '10', '10A', '10B'],
    );
  });

  test('Nummern mit Leerzeichen und führenden Nullen werden als Zahl gelesen', () {
    expect(sortiert(['12 A', '12', '007', '8']), ['007', '8', '12', '12 A']);
  });

  test('Nummern ohne Zahl stehen am Ende', () {
    expect(sortiert(['Laube', '3', '1']), ['1', '3', 'Laube']);
  });

  test('Umlaute als Zusatz werden erkannt', () {
    expect(sortiert(['5Ä', '5', '5A']), ['5', '5A', '5Ä']);
  });
}

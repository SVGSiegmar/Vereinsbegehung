import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:gartenbegehung_app/protokoll_pdf.dart';
import 'package:gartenbegehung_app/schriftgroesse.dart';

void main() {
  test('Einzelgarten-PDF mit Mangel wird erzeugt', () async {
    final garten = GardenReview(number: '42 B');
    garten.defects['Garten verwildert'] = true;
    garten.remarkController.text = 'Bauschutt hinter der Laube';
    garten.datum = DateTime(2026, 12, 10);

    final pdf = einzelgartenPdf(
      garten,
      logoImage: null,
      dateText: '10.12.2026',
      verein: 'Am Stadtpark',
      teilnehmer: 'Erika Muster',
    );
    final bytes = await pdf.save();

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
    garten.remarkController.dispose();
  });

  test('Einzelgarten-PDF ohne Mängel und ohne Vereinsangabe wird erzeugt', () async {
    final garten = GardenReview(number: '7')..checkedWithoutDefects = true;

    final pdf = einzelgartenPdf(
      garten,
      logoImage: null,
      dateText: '10.12.2026',
      verein: '',
      teilnehmer: '',
    );
    final bytes = await pdf.save();

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    garten.remarkController.dispose();
  });

  test('die gewählte Schriftgröße gilt auch im PDF', () {
    final vorher = schriftFaktor.value;
    addTearDown(() => schriftFaktor.value = vorher);

    schriftFaktor.value = 1.0;
    expect(pdfStil(fontSize: 10).fontSize, 10);
    schriftFaktor.value = 1.4;
    expect(pdfStil(fontSize: 10).fontSize, closeTo(14, 0.0001));
  });
}

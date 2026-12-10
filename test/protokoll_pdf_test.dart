import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/modelle.dart';
import 'package:gartenbegehung_app/protokoll_pdf.dart';
import 'package:gartenbegehung_app/schriftgroesse.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('Gesamtprotokoll mit Diagramm wird erzeugt', () async {
    final a = GardenReview(number: '1');
    a.defects['Garten verwildert'] = true;
    final b = GardenReview(number: '2')..checkedWithoutDefects = true;

    final daten = GesamtprotokollDaten(
      reviews: [a, b],
      dateText: '10.12.2026',
      vereinText: 'Am Stadtpark',
      teilnehmerText: 'Erika Muster',
      logoImage: null,
      gesamtzahl: 4,
      mitMaengeln: 1,
      ohneMaengel: 1,
      mitMaengelProzent: 25,
      ohneMaengelProzent: 25,
      maengelStatistik: {'Garten verwildert': 1},
      punkteAbschnitte: const [],
      punkteGesamt: 0,
      prozentDe: (v) => v.toStringAsFixed(1).replaceAll('.', ','),
      datumVon: (_) => DateTime(2026, 12, 10),
      teilnehmerVon: (_) => 'Erika Muster',
    );
    final bytes = await gesamtprotokollPdf(daten).save();

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
    a.remarkController.dispose();
    b.remarkController.dispose();
  });

  test('Gesamtprotokoll ohne Gesamtzahl der Gärten bricht nicht ab', () async {
    final daten = GesamtprotokollDaten(
      reviews: const [],
      dateText: '',
      vereinText: '-',
      teilnehmerText: '-',
      logoImage: null,
      gesamtzahl: 0,
      mitMaengeln: 0,
      ohneMaengel: 0,
      mitMaengelProzent: 0,
      ohneMaengelProzent: 0,
      maengelStatistik: const {},
      punkteAbschnitte: const [],
      punkteGesamt: 0,
      prozentDe: (v) => '$v',
      datumVon: (_) => DateTime(2026, 12, 10),
      teilnehmerVon: (_) => '',
    );
    final bytes = await gesamtprotokollPdf(daten).save();

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('mit eingebetteter Schrift erscheinen „ “ und – ohne Kästchen', () async {
    await pdfSchriftenLaden();
    final garten = GardenReview(number: '5')..checkedWithoutDefects = true;
    garten.remarkController.text = 'Laube – neu gestrichen, Kosten 120 €';

    final pdf = einzelgartenPdf(
      garten,
      logoImage: null,
      dateText: '13.06.2026',
      verein: 'KGV „Sonnenblume“ e. V.',
      teilnehmer: 'Heike Sommer',
    );
    final bytes = await pdf.save();
    final text = String.fromCharCodes(bytes);

    expect(text.startsWith('%PDF-'), isTrue);
    // Die Schrift steckt im PDF (Name aus der Schriftdatei).
    expect(text.contains('LiberationSans'), isTrue);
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

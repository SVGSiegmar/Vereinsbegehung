import 'package:flutter_test/flutter_test.dart';
import 'package:gartenbegehung_app/kacheln.dart';

void main() {
  test('Kacheln bis zur Parzellenzahl, nie weniger', () {
    final p = Kachelplan();
    expect(p.anzahlSicherstellen(3), isTrue);
    expect(p.kacheln.map((k) => k.lfd), [1, 2, 3]);
    p.kacheln[1].garten = '62';
    expect(p.anzahlSicherstellen(2), isFalse);
    expect(p.anzahl, 3);
    expect(p.hinzufuegen().lfd, 4);
  });

  test('Gartennummern auch über der Parzellenzahl, Suche ohne Leerzeichen', () {
    final p = Kachelplan()..anzahlSicherstellen(58);
    p.zuLfd(1)!.garten = '62';
    p.zuLfd(2)!.garten = '58A';
    expect(p.zuGarten('58 a')?.lfd, 2);
    expect(p.zuGarten('62')?.lfd, 1);
    expect(p.zuGarten('7'), isNull);
  });

  test('Sortierung nach Gartennummer, offene Kacheln am Ende', () {
    final p = Kachelplan()..anzahlSicherstellen(4);
    p.zuLfd(1)!.garten = '58A';
    p.zuLfd(3)!.garten = '58';
    p.zuLfd(4)!.garten = '10';
    expect(
      p.sortiert(nachGarten: true).map((k) => k.garten.isEmpty ? '#${k.lfd}' : k.garten),
      ['10', '58', '58A', '#2'],
    );
    expect(p.sortiert(nachGarten: false).map((k) => k.lfd), [1, 2, 3, 4]);
  });

  test('Ältere Gärten ohne Kachel bekommen freie Kacheln', () {
    final p = Kachelplan()..anzahlSicherstellen(2);
    p.zuLfd(1)!.garten = '5';
    expect(p.fehlendeZuordnen(['5', '7', '9']), isTrue);
    expect(p.zuGarten('7')?.lfd, 2);
    expect(p.zuGarten('9')?.lfd, 3);
  });

  test('Speichern und Lesen, Vorlage übernimmt die Aufteilung', () {
    final p = Kachelplan()..anzahlSicherstellen(3);
    p.zuLfd(1)!.tablet = 2;
    p.zuLfd(2)!.garten = '14';
    final wieder = Kachelplan.ausJson(p.toJson());
    expect(wieder.zuLfd(1)!.tablet, 2);
    expect(wieder.zuGarten('14')?.lfd, 2);

    final eigen = Kachelplan()..anzahlSicherstellen(3);
    eigen.zuLfd(3)!.garten = '14'; // hier schon vergeben
    eigen.vorlageUebernehmen(wieder);
    expect(eigen.zuLfd(1)!.tablet, 2);
    expect(eigen.zuLfd(2)!.garten, ''); // 14 ist schon Kachel 3
    expect(eigen.verteilung()[2], 1);
    expect(eigen.verteilung()[0], 2);
  });
}

// Datenmodell der Gartenbegehung: Garten (Begehung), Mängel, Unterschriften,
// Nachkontrollen, zusätzliche Felder, Punkteprotokoll.
//
// Am 10.12.2026 unverändert aus main.dart herausgenommen. Diese Datei braucht
// nur Dart und Flutter, nichts aus der Oberfläche, und kann deshalb getrennt
// geprüft und von einer zweiten Ausgabe der App (Vereinsbegehung) mitbenutzt
// werden.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

enum GardenStatus { open, inProgress, finished }

/// Zusätzliches, frei benennbares Feld (wie ein weiterer Mangel mit Haken).
/// Die Bezeichnung gilt für den ganzen Verein; angehakt wird je Garten.
/// [isDefault] = Feld ist bei einer neuen Begehung (z. B. nach "Alles
/// zurücksetzen") wieder in der Liste.
class CustomField {
  CustomField({required this.id, required this.label, this.isDefault = false});

  factory CustomField.fromJson(Map<String, dynamic> json) {
    return CustomField(
      id: (json['id'] ?? DateTime.now().microsecondsSinceEpoch).toString(),
      label: (json['label'] ?? '').toString().trim(),
      isDefault: json['isDefault'] == true,
    );
  }

  final String id;
  final String label;
  bool isDefault;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'isDefault': isDefault,
  };
}

/// Unterschriften von Verein und Prüfer unter einem Dokument (Begehung oder
/// Nachkontrolle). Bis zum Speichern des Dokuments lassen sie sich löschen
/// und neu erfassen, danach nicht mehr.
class Unterschriften {
  Uint8List? vereinPng;
  String vereinName = '';
  DateTime? vereinZeit;
  Uint8List? prueferPng;
  String prueferName = '';
  DateTime? prueferZeit;

  bool get leer => vereinPng == null && prueferPng == null;

  Map<String, dynamic> toJson() => {
    'vereinName': vereinName,
    'vereinZeit': vereinZeit?.toIso8601String(),
    'vereinPng': vereinPng == null ? null : base64Encode(vereinPng!),
    'prueferName': prueferName,
    'prueferZeit': prueferZeit?.toIso8601String(),
    'prueferPng': prueferPng == null ? null : base64Encode(prueferPng!),
  };

  static Uint8List? _bytes(dynamic wert) {
    if (wert is! String || wert.isEmpty) return null;
    try {
      return base64Decode(wert);
    } catch (_) {
      return null;
    }
  }

  static DateTime? _zeit(dynamic wert) =>
      wert is String && wert.isNotEmpty ? DateTime.tryParse(wert) : null;

  static Unterschriften fromJson(dynamic json) {
    final u = Unterschriften();
    if (json is! Map) return u;
    u.vereinPng = _bytes(json['vereinPng']);
    u.vereinName = (json['vereinName'] ?? '').toString();
    u.vereinZeit = _zeit(json['vereinZeit']);
    u.prueferPng = _bytes(json['prueferPng']);
    u.prueferName = (json['prueferName'] ?? '').toString();
    u.prueferZeit = _zeit(json['prueferZeit']);
    return u;
  }
}

/// Eine Nachkontrolle zu einem gespeicherten Garten: eigenes Datum, eigener
/// Prüfer, die dabei als behoben abgehakten Mängel und eigene Unterschriften.
/// Bis zum Speichern kann sie bearbeitet oder verworfen werden, danach ist
/// sie unveränderbar.
class Nachkontrolle {
  Nachkontrolle({required this.datum, this.pruefer = ''});

  DateTime datum;
  String pruefer;
  final Set<String> behoben = {};
  Unterschriften unterschriften = Unterschriften();
  DateTime? gespeichertAm;

  bool get gespeichert => gespeichertAm != null;

  Map<String, dynamic> toJson() => {
    'datum': datum.toIso8601String(),
    'pruefer': pruefer,
    'behoben': behoben.toList(),
    'unterschriften': unterschriften.toJson(),
    'gespeichertAm': gespeichertAm?.toIso8601String(),
  };

  static Nachkontrolle fromJson(Map<String, dynamic> json) {
    // Neu gespeicherte Nachkontrollen haben immer ein lesbares Datum; ein
    // unlesbares gibt es nur im Altbestand. Dann gilt der Zeitpunkt des
    // Speicherns, ersatzweise heute.
    final zeit = (json['gespeichertAm'] ?? '').toString();
    final n = Nachkontrolle(
      datum: DateTime.tryParse((json['datum'] ?? '').toString()) ??
          DateTime.tryParse(zeit) ??
          DateTime.now(),
      pruefer: (json['pruefer'] ?? '').toString(),
    );
    n.behoben.addAll(
      ((json['behoben'] as List<dynamic>?) ?? []).map((e) => e.toString()),
    );
    n.unterschriften = Unterschriften.fromJson(json['unterschriften']);
    n.gespeichertAm = zeit.isEmpty ? null : DateTime.tryParse(zeit);
    return n;
  }
}

/// Die festen Mängel der Gartenbegehung (Reihenfolge = Reihenfolge in Liste
/// und PDF). Wird von den Gartenbewertungen und der Oberfläche gemeinsam
/// benutzt, damit die beiden Listen nie auseinanderlaufen.
const List<String> kStandardMaengel = [
  '1/3 Wirtschaft fehlt',
  'Zu hohe Hecke am Weg',
  'Zu hohe Innenhecke',
  'Beete fehlen',
  'Obstbäume fehlen',
  'Waldbäume/ Koniferen vorhanden',
  'Bäume zu hoch',
  'Außenrabatte verwildert',
  'Swimmingpool eingelassen',
  'Rasenfläche zu groß',
  'Garten verwildert',
  'herumliegendes Fallobst vom letzten Jahr',
  'herumliegendes Schnittgut/organische Reste',
  'kein erfolgter Rasenschnitt (kniehoch)',
  'flächige Verunkrautung',
  'Überwuchs von Pflanzen/ Bäume zur Nachbarparzelle',
  'Vermüllung der Parzelle',
  'unzulässige Bebauung und Versiegelung von Flächen',
  'Laubenanbau neu',
  'Solaranlage vorhanden',
  'Invasive Pflanzen vorhanden',
  'flächig mit Wurzelunkräutern verkrautete Gemüsebeete',
  'verkrautete Flächen vor der Parzelle',
  'keine Bewirtschaftung von Gemüsebeeten',
  'blühende und aussamende Wildvegetation (z.B. Baumsämlinge, Wildpflanzen, Unkräuter,….)',
];

class GardenReview {
  GardenReview({required this.number})
    : defects = {
        for (final key in kStandardMaengel) key: false,
      };

  factory GardenReview.fromJson(Map<String, dynamic> json) {
    final review = GardenReview(
      number: (json['number']?.toString() ?? '').trim().toUpperCase(),
    );
    final defectsJson = (json['defects'] as Map<String, dynamic>? ?? {});
    for (final entry in defectsJson.entries) {
      review.defects[entry.key] = entry.value == true;
    }
    review.id = (json['id'] ?? '').toString();
    review.remarkController.text = (json['remark'] as String?) ?? '';
    review.photos.addAll(
      ((json['photos'] as List<dynamic>?) ?? []).map((e) => e.toString()),
    );
    review.checkedWithoutDefects = json['checkedWithoutDefects'] == true;
    final datumText = json['datum'] as String?;
    review.datum = datumText == null || datumText.isEmpty
        ? null
        : DateTime.tryParse(datumText);
    review.teilnehmer = json['teilnehmer'] as String?;
    review.verein = json['verein'] as String?;
    final erfasst = (json['erfasstVon'] as String?)?.trim();
    review.erfasstVon = erfasst == null || erfasst.isEmpty ? null : erfasst;
    review.recheckEnabled = json['recheckEnabled'] == true;
    review.fixedDefects.addAll(
      ((json['fixedDefects'] as List<dynamic>?) ?? []).map((e) => e.toString()),
    );
    final recheckDateText = json['recheckDate'] as String?;
    review.recheckDate = recheckDateText == null
        ? null
        : DateTime.tryParse(recheckDateText);
    review.unterschriften = Unterschriften.fromJson(json['unterschriften']);
    final gespeichertText = json['gespeichertAm'] as String?;
    review.gespeichertAm = gespeichertText == null || gespeichertText.isEmpty
        ? null
        : DateTime.tryParse(gespeichertText);
    for (final eintrag in (json['nachkontrollen'] as List<dynamic>? ?? [])) {
      if (eintrag is Map) {
        review.nachkontrollen.add(
          Nachkontrolle.fromJson(Map<String, dynamic>.from(eintrag)),
        );
      }
    }
    final statusName = (json['status'] as String?) ?? 'open';
    review.status = GardenStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => GardenStatus.open,
    );
    return review;
  }

  String number;

  /// Kennung dieser Begehung (<Geräte-Kennung>-<Zeit>-<Zufall>); gleich auf
  /// allen Geräten und im Datenordner. Leer = noch nicht vergeben.
  String id = '';

  /// Datum und Teilnehmer/Prüfer dieser Begehung. Werden festgehalten, sobald
  /// der Garten Inhalt bekommt, und ändern sich nicht mehr, wenn oben auf der
  /// Seite „Begehung“ ein anderes Datum oder ein anderer Prüfer eingetragen
  /// wird. null = noch nichts erfasst (es gelten die Angaben oben).
  DateTime? datum;
  String? teilnehmer;
  String? verein;

  /// „erfasst von“: der Name, den die Person auf diesem Gerät eingetragen
  /// hatte, als der Garten Inhalt bekam (zusätzlich zu den Teilnehmern).
  /// null = kein Name eingetragen.
  String? erfasstVon;
  final Map<String, bool> defects;
  final TextEditingController remarkController = TextEditingController();
  final List<String> photos = [];
  bool checkedWithoutDefects = false;
  GardenStatus status = GardenStatus.open;

  // Nachkontrolle (optional): behobene Mängel abhaken.
  bool recheckEnabled = false;
  final Set<String> fixedDefects = {};
  DateTime? recheckDate;

  /// Unterschriften unter dem Dokument dieser Begehung (Verein, Prüfer).
  Unterschriften unterschriften = Unterschriften();

  /// Zeitpunkt des Speicherns („Garten als fertig markieren“). Ab dann ist
  /// das Dokument gesperrt; älteres „fertig“ ohne Zeitpunkt gilt genauso.
  DateTime? gespeichertAm;

  /// Nachkontrollen nach dem Speichern, die letzte darf noch offen sein.
  final List<Nachkontrolle> nachkontrollen = [];

  /// Gespeichert = unveränderbar. Nur eine Nachkontrolle kann ergänzt werden.
  bool get gesperrt => status == GardenStatus.finished;

  Nachkontrolle? get offeneNachkontrolle {
    for (final n in nachkontrollen) {
      if (!n.gespeichert) return n;
    }
    return null;
  }

  bool get hasDefects => defects.values.any((value) => value);

  bool get hasContent =>
      hasDefects ||
      checkedWithoutDefects ||
      remarkController.text.trim().isNotEmpty ||
      photos.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'defects': defects,
      'checkedWithoutDefects': checkedWithoutDefects,
      'remark': remarkController.text,
      'photos': photos,
      'status': status.name,
      'recheckEnabled': recheckEnabled,
      'fixedDefects': fixedDefects.toList(),
      'recheckDate': recheckDate?.toIso8601String(),
      'datum': datum?.toIso8601String(),
      'teilnehmer': teilnehmer,
      'verein': verein,
      'erfasstVon': erfasstVon,
      'unterschriften': unterschriften.leer ? null : unterschriften.toJson(),
      'gespeichertAm': gespeichertAm?.toIso8601String(),
      'nachkontrollen': nachkontrollen.map((n) => n.toJson()).toList(),
    };
  }

  String get statusLabel {
    switch (status) {
      case GardenStatus.finished:
        return 'fertig';
      case GardenStatus.inProgress:
        return 'in Bearbeitung';
      case GardenStatus.open:
        return 'offen';
    }
  }
}

class ProtocolSection {
  ProtocolSection({
    required this.title,
    required this.maxPoints,
    required this.items,
  });

  final String title;
  final int maxPoints;
  final List<ProtocolItem> items;

  int get totalPoints => items.fold(0, (sum, item) => sum + item.currentPoints);
}

class ProtocolItem {
  ProtocolItem({
    required this.label,
    required this.maxPoints,
    this.currentPoints = 0,
  });

  final String label;
  final int maxPoints;
  int currentPoints;
}

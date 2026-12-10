import 'dart:convert';
import 'dart:typed_data';

/// Die beiden Unterschriften des Kopfbereichs (Verein und Prüfer), wie sie in
/// der Sicherung der App-Daten stehen. Aus main.dart ausgelagert; die Namen der
/// Schlüssel in der Sicherung sind unverändert („vereinSignatureName“ usw.),
/// damit ältere und neuere Sicherungen sich gegenseitig lesen können.
///
/// Nicht zu verwechseln mit [Unterschriften] aus modelle.dart: die gehören zu
/// einem einzelnen Garten bzw. einer Nachkontrolle.
class KopfUnterschriften {
  Uint8List? vereinPng;
  String vereinName = '';
  DateTime? vereinZeit;

  Uint8List? prueferPng;
  String prueferName = '';
  DateTime? prueferZeit;

  /// Die Einträge für die Sicherung (werden in die Sicherungsdaten
  /// eingefügt).
  Map<String, dynamic> zuSicherung() => {
    'vereinSignatureName': vereinName,
    'vereinSignatureDate': vereinZeit?.toIso8601String(),
    'vereinSignaturePngBase64': vereinPng == null
        ? null
        : base64Encode(vereinPng!),
    'prueferSignatureName': prueferName,
    'prueferSignatureDate': prueferZeit?.toIso8601String(),
    'prueferSignaturePngBase64': prueferPng == null
        ? null
        : base64Encode(prueferPng!),
  };

  /// Liest die Unterschriften aus den Sicherungsdaten und ersetzt dabei alles,
  /// was bisher gemerkt war. Auch Sicherungen mit nur einer Unterschrift
  /// („signaturePngBase64“) werden gelesen; sie zählt dann als Prüfer.
  void ausSicherung(Map<String, dynamic> data) {
    vereinName = (data['vereinSignatureName'] as String?) ?? '';
    vereinZeit = _zeit(data['vereinSignatureDate'] as String?);
    vereinPng = _bytes(data['vereinSignaturePngBase64'] as String?);

    prueferName = (data['prueferSignatureName'] as String?) ?? '';
    prueferZeit = _zeit(data['prueferSignatureDate'] as String?);
    prueferPng = _bytes(data['prueferSignaturePngBase64'] as String?);

    // Rückwärtskompatibilität zu alten Backups mit nur einer Unterschrift.
    final alt = data['signaturePngBase64'] as String?;
    if (prueferPng == null && alt != null && alt.isNotEmpty) {
      try {
        prueferPng = base64Decode(alt);
        prueferName = (data['signatureName'] as String?) ?? '';
        prueferZeit = _zeit(data['signatureDate'] as String?);
      } catch (_) {}
    }
  }

  /// Alles vergessen („Alles zurücksetzen“).
  void leeren() {
    vereinPng = null;
    vereinName = '';
    vereinZeit = null;
    prueferPng = null;
    prueferName = '';
    prueferZeit = null;
  }

  static DateTime? _zeit(String? roh) =>
      roh == null || roh.isEmpty ? null : DateTime.tryParse(roh);

  static Uint8List? _bytes(String? base64) {
    if (base64 == null || base64.isEmpty) return null;
    try {
      return base64Decode(base64);
    } catch (_) {
      return null;
    }
  }
}

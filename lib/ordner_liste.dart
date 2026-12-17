import 'dart:io';

import 'package:flutter/services.dart';
import 'package:svg_datenordner/svg_datenordner.dart';

/// In allen vier Apps gleich (17.12.2026).
///
/// iPad/iPhone: Auf einer SMB-Freigabe aus der Dateien-App verweigert iOS das
/// Auflisten eines Ordners aus Dart („Directory listing failed … Operation not
/// permitted“), obwohl Lesen und Schreiben gehen. Dann listet iOS selbst
/// (ios/Runner/AppDelegate.swift, Kanal „svg/ordner“, Methode „liste“).
/// Einmal beim Start vor runApp aufrufen.
void ordnerListeAnmelden({void Function()? geaendert}) {
  if (!Platform.isIOS) return;
  const kanal = MethodChannel('svg/ordner');
  SvgOrdnerListe.ersatz = (pfad, rekursiv) async {
    final r = await kanal.invokeMapMethod<String, dynamic>('liste', {
      'pfad': pfad,
      'rekursiv': rekursiv,
    });
    final dateien = r?['dateien'];
    final ordner = r?['ordner'];
    if (dateien is! List) {
      throw FileSystemException('${r?['fehler'] ?? 'keine Antwort von iOS'}', pfad);
    }
    return SvgOrdnerInhalt(
      dateien: [for (final d in dateien) '$d'],
      ordner: [if (ordner is List) for (final o in ordner) '$o'],
    );
  };
  if (geaendert != null) SvgOrdnerListe.geaendert = geaendert;
}

/// Alle Dateien in [ordner]; auf iOS notfalls über das System aufgelistet.
Future<List<File>> dateienImOrdner(Directory ordner, {bool rekursiv = true}) =>
    SvgOrdnerListe.dateien(ordner, rekursiv: rekursiv);

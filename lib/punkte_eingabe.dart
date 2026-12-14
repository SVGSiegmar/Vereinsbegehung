import 'package:flutter/services.dart';

/// Begrenzt eine Punktzahl auf 0 bis [maximum].
int punkteBegrenzen(int punkte, int maximum) => punkte.clamp(0, maximum);

/// Eingabe im Punkteprotokoll: nur Ziffern, und nie mehr als die erlaubte
/// Höchstzahl. Wer mehr tippt, sieht den alten Wert stehen bleiben – so zeigt
/// das Feld immer genau das, was gespeichert und im PDF gerechnet wird.
class PunkteGrenzeFormatter extends TextInputFormatter {
  const PunkteGrenzeFormatter(this.maximum);

  final int maximum;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) return oldValue;
    final zahl = int.tryParse(text);
    if (zahl == null || zahl > maximum) return oldValue;
    // Führende Nullen ("07") kürzen, damit Anzeige und Wert gleich aussehen.
    final sauber = zahl.toString();
    if (sauber == text) return newValue;
    return TextEditingValue(
      text: sauber,
      selection: TextSelection.collapsed(offset: sauber.length),
    );
  }
}

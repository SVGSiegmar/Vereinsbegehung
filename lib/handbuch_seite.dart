import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Seite „Handbuch“: zeigt `assets/handbuch/handbuch.md` in der App an (fest
/// eingebaut, funktioniert ohne Netz).
///
/// Unterstützt nur eine einfache Auszeichnung: `# ` Titel, `## ` Überschrift,
/// `- ` Aufzählung, `1. ` Nummerierung, `**fett**`. Zeilen mit dem Anfang
/// `[WA] ` erscheinen nur auf Windows und Android, Zeilen mit `[AP] ` nur
/// auf iPad und Mac. So nennt die Apple-Fassung keine anderen Plattformen.
class HandbuchSeite extends StatefulWidget {
  const HandbuchSeite({super.key});

  static const String asset = 'assets/handbuch/handbuch.md';

  @override
  State<HandbuchSeite> createState() => _HandbuchSeiteState();
}

class _HandbuchSeiteState extends State<HandbuchSeite> {
  final ScrollController _scroll = ScrollController();
  late final Future<String> _text = rootBundle.loadString(HandbuchSeite.asset);

  static bool get _apple {
    try {
      return Platform.isIOS || Platform.isMacOS;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// `**fett**` als fette Textstücke, Rückwärts-Apostrophe entfernen.
  InlineSpan _spans(String text, TextStyle? basis) {
    final teile = text.replaceAll('`', '').split('**');
    return TextSpan(
      style: basis,
      children: [
        for (var i = 0; i < teile.length; i++)
          TextSpan(
            text: teile[i],
            style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
      ],
    );
  }

  List<Widget> _bauen(String markdown) {
    final theme = Theme.of(context);
    final widgets = <Widget>[];
    final nummer = RegExp(r'^(\d+)\.\s+(.*)$');
    final bildZeile = RegExp(r'^!\[(.*?)\]\((.+?)\)$');
    for (var zeile in const LineSplitter().convert(markdown)) {
      if (zeile.startsWith('[WA] ')) {
        if (_apple) continue;
        zeile = zeile.substring(5);
      } else if (zeile.startsWith('[AP] ')) {
        if (!_apple) continue;
        zeile = zeile.substring(5);
      }
      final text = zeile.trimRight();
      if (text.trim().isEmpty) continue;
      final bild = bildZeile.firstMatch(text.trim());
      if (bild != null) {
        widgets.add(_bild(bild.group(1) ?? '', bild.group(2) ?? ''));
        continue;
      }
      if (text.startsWith('# ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              text.substring(2),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      } else if (text.startsWith('## ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 6),
            child: Text(
              text.substring(3),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      } else if (text.startsWith('- ')) {
        widgets.add(_zeile('•', text.substring(2)));
      } else if (nummer.hasMatch(text)) {
        final m = nummer.firstMatch(text)!;
        widgets.add(_zeile('${m.group(1)}.', m.group(2) ?? ''));
      } else {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text.rich(
              _spans(text, const TextStyle(height: 1.4)),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  /// Bildschirmfoto aus `assets/handbuch/` mit Unterschrift darunter.
  Widget _bild(String unterschrift, String datei) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFD6DEE9)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Image.asset(
                  'assets/handbuch/$datei',
                  fit: BoxFit.contain,
                  errorBuilder: (_, fehler, __) {
                    // Im Debug-Modus sichtbar machen statt still nichts zu
                    // zeigen (fehlende Datei, falscher Name, nicht in
                    // pubspec.yaml unter assets eingetragen).
                    if (kDebugMode) {
                      debugPrint('Handbuch: Bild „$datei“ nicht geladen: $fehler');
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        color: const Color(0xFFFDECEA),
                        child: Text(
                          'Bild nicht geladen: assets/handbuch/$datei\n$fehler',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB71C1C),
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
          if (unterschrift.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                unterschrift,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
        ],
      ),
    );
  }

  Widget _zeile(String marke, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 24, child: Text(marke)),
          Expanded(
            child: Text.rich(_spans(text, const TextStyle(height: 1.4))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _text,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || snapshot.data == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Das Handbuch konnte nicht geladen werden.'),
            ),
          );
        }
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ..._bauen(snapshot.data!),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

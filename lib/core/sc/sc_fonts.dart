import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Fonts bundled with the app for drawing Supercell text fields.
///
/// The `.sc` format stores a free-form font name, so different documents refer
/// to the same family in different ways (`Pusia`, `Pusia-Bold`,
/// `fonts/Pusia-Bold.otf`, ...). [familyFor] normalizes those references to one
/// of the families registered from `assets/fonts`.
abstract final class ScFonts {
  static const String koBrawlGothic = 'KoBrawl Gothic TT';
  static const String lilitaOne = 'Lilita One';
  static const String pusia = 'Pusia';
  static const String notoNaskhArabic = 'Noto Naskh Arabic';

  /// Family used when a document references a font that is not bundled.
  static const String defaultFamily = pusia;

  /// Registered families in the order they are offered to the user.
  static const List<String> families = <String>[
    pusia,
    lilitaOne,
    koBrawlGothic,
    notoNaskhArabic,
  ];

  /// Fallbacks so Arabic text stays readable inside a Latin-only family.
  static const List<String> fallbackFamilies = <String>[notoNaskhArabic, pusia];

  static const Map<String, String> _assets = <String, String>{
    koBrawlGothic: 'assets/fonts/KoBrawlGothicTTBold.ttf',
    lilitaOne: 'assets/fonts/LilitaOne-Regular.ttf',
    pusia: 'assets/fonts/Pusia-Bold.otf',
    notoNaskhArabic: 'assets/fonts/NotoNaskhArabic-Bold.ttf',
  };

  static bool _loaded = false;

  /// Registers the bundled fonts so CustomPainters can use them immediately.
  static Future<void> preload() async {
    if (_loaded) return;
    _loaded = true;
    await Future.wait(
      _assets.entries.map((entry) async {
        try {
          final data = await rootBundle.load(entry.value);
          final loader = FontLoader(entry.key)
            ..addFont(Future<ByteData>.value(data));
          await loader.load();
        } catch (error) {
          debugPrint('Could not load SC font ${entry.key}: $error');
        }
      }),
    );
  }

  /// Returns the bundled family for [fontName], or `null` when it is unknown.
  static String? familyFor(String fontName, {String? typographyFile}) {
    for (final candidate in <String>[fontName, typographyFile ?? '']) {
      final family = _familyForKey(_normalize(candidate));
      if (family != null) return family;
    }
    return null;
  }

  /// Family that should be used to draw [fontName], never `null`.
  static String resolveFamily(String fontName, {String? typographyFile}) =>
      familyFor(fontName, typographyFile: typographyFile) ?? defaultFamily;

  static String? _familyForKey(String? key) {
    if (key == null) return null;
    if (key.contains('lilita')) return lilitaOne;
    if (key.contains('pusia')) return pusia;
    if (key.contains('kobrawl') || key.contains('brawlgothic')) {
      return koBrawlGothic;
    }
    if (key.contains('naskh') || key.contains('arabic')) return notoNaskhArabic;
    return null;
  }

  /// Reduces `fonts/Pusia-Bold.otf` to `pusiabold`.
  static String? _normalize(String value) {
    var name = value.trim().toLowerCase();
    if (name.isEmpty) return null;
    final separator = name.lastIndexOf(RegExp(r'[/\\]'));
    if (separator >= 0) name = name.substring(separator + 1);
    for (final extension in const <String>[
      '.ttf',
      '.otf',
      '.fnt',
      '.png',
      '.xml',
    ]) {
      if (name.endsWith(extension)) {
        name = name.substring(0, name.length - extension.length);
        break;
      }
    }
    final key = StringBuffer();
    for (final code in name.codeUnits) {
      final isDigit = code >= 0x30 && code <= 0x39;
      final isLetter = code >= 0x61 && code <= 0x7A;
      if (isDigit || isLetter) key.writeCharCode(code);
    }
    return key.isEmpty ? null : key.toString();
  }
}

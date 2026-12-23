import 'dart:convert';

import '../studio_brand.dart';
import '../theme/tokens.dart';
import '../theme/ui_style.dart';

/// A whole look: the theme and its colours.
typedef Look = ({UiStyle style, String accent, String? accentDark});

/// Turns a look into a short text and back, to send it to someone or use it in
/// another app that has Theme Studio.
abstract final class LookCode {
  static const _mark = 'TS2-';

  static String encode(Look l) {
    // Only what differs from the plain style, so the code stays short.
    final plain = const UiStyle().toJson();
    final m = {
      for (final e in l.style.toJson().entries)
        if (plain[e.key] != e.value) e.key: e.value,
      'a': _portable(l.accent),
      if (l.accentDark != null) 'd': _portable(l.accentDark!),
    };
    return '$_mark${base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '')}';
  }

  /// Another app does not know this brand's colour names, only the colours.
  static String _portable(String name) => StudioBrand.current.colors.containsKey(name) ? AppTokens.hexOf(AppTokens.colorFor(name)) : name;

  /// Null when [text] holds no look. Words around the code do not matter.
  static Look? decode(String text) {
    final code = RegExp('$_mark([A-Za-z0-9_-]+)').firstMatch(text)?[1];
    if (code == null || code.length > 8000) return null;
    try {
      final m = Map<String, dynamic>.from(jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(code)))) as Map);
      // A colour name from another app's brand is not known here.
      String? color(Object? v) => v is String && (AppTokens.parseHex(v) != null || AppTokens.accents.containsKey(v)) ? v : null;
      return (style: UiStyle.fromJson(m), accent: color(m['a']) ?? AppTokens.accents.keys.first, accentDark: color(m['d']));
    } catch (_) {
      return null;
    }
  }
}

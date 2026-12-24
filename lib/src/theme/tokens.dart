import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../studio_brand.dart';
import 'palettes.dart';
import 'ui_style.dart';

/// Every colour, radius and spacing value in the app comes from here.
/// Change the palette in one place (or pick a new accent in Settings).
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.line,
    required this.credit,
    required this.debit,
    required this.transfer,
    required this.warning,
  });

  final Color accent;
  final Color accentDeep;
  final Color onAccent;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color muted;
  final Color line;
  final Color credit;
  final Color debit;
  final Color transfer;
  final Color warning;

  // Shape & spacing scale
  // Corner radii follow the theme (Appearance → Theme → Corners).
  static double get rSm => UiStyle.current.corners.sm;
  static double get rMd => UiStyle.current.corners.md;
  static double get rLg => UiStyle.current.corners.lg;
  static double get rXl => UiStyle.current.corners.xl;
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;

  /// Accent choices offered in Settings. The first is the brand default.
  static Map<String, Color> get accents => {...StudioBrand.current.colors, ..._common};

  static const _common = <String, Color>{
    'Crimson': Color(0xFFC8102E),
    'Ruby': Color(0xFF9F1239),
    'Coral': Color(0xFFE5484D),
    'Saffron': Color(0xFFD97706),
    'Emerald': Color(0xFF047857),
    'Teal': Color(0xFF0F766E),
    'Royal': Color(0xFF1D4ED8),
    'Indigo': Color(0xFF4338CA),
    'Plum': Color(0xFF7E22CE),
    'Graphite': Color(0xFF374151),
    // Added in 1.3.2
    'Rose': Color(0xFFE11D48),
    'Pink': Color(0xFFDB2777),
    'Magenta': Color(0xFFC026D3),
    'Violet': Color(0xFF6D28D9),
    'Navy': Color(0xFF1E3A8A),
    'Sky': Color(0xFF0284C7),
    'Cyan': Color(0xFF0891B2),
    'Mint': Color(0xFF10B981),
    'Lime': Color(0xFF65A30D),
    'Olive': Color(0xFF4D7C0F),
    'Amber': Color(0xFFF59E0B),
    'Tangerine': Color(0xFFEA580C),
    'Gold': Color(0xFFB8860B),
    'Brown': Color(0xFF92400E),
    'Wine': Color(0xFF7F1D1D),
    'Slate': Color(0xFF475569),
    // Monochrome: Black goes with Light mode, White with Dark mode. Either one
    // shows as black on light screens and white on dark screens.
    'Black': black,
    'White': white,
  };

  /// A preset name or your own colour as '#RRGGBB'.
  static Color colorFor(String? name) {
    if (name == null) return accents.values.first;
    final hex = parseHex(name);
    return hex ?? accents[name] ?? accents.values.first;
  }

  /// '#C8102E', 'C8102E' or '#C10' → a colour (null if it isn't one).
  static Color? parseHex(String s) {
    var h = s.trim().replaceFirst('#', '').toUpperCase();
    if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
    if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(h)) return null;
    return Color(int.parse('FF$h', radix: 16));
  }

  /// '#RRGGBB' for a colour.
  static String hexOf(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// How to show an accent choice: its name, or its hex code.
  static String labelFor(String name) => parseHex(name) != null ? name.toUpperCase() : name;

  static const black = Color(0xFF111111);
  static const white = Color(0xFFF4F4F5);
  static bool isMono(Color c) => c == black || c == white;

  /// White, unless it would be hard to read on [c] (contrast under 3, like on gold).
  static Color onColor(Color c) => c.computeLuminance() <= .30 ? Colors.white : const Color(0xFF111111);

  /// The colours of a whole [style] for Light or Dark mode.
  static AppTokens forStyle(UiStyle style, Brightness b, Color accent, {bool amoled = false}) {
    var t = of(style.palette, b, accent, amoled: amoled);
    if (style.wash > 0) {
      Color mix(Color c, double most) => Color.alphaBlend(t.accent.withValues(alpha: most * style.wash), c);
      t = t._with(bg: amoled && b == Brightness.dark ? t.bg : mix(t.bg, .12), surface: mix(t.surface, .08), surfaceAlt: mix(t.surfaceAlt, .16), line: mix(t.line, .25), muted: Color.lerp(t.muted, t.ink, .25 * style.wash));
    }
    if (style.highContrast) t = t._with(muted: Color.lerp(t.muted, t.ink, .55), line: Color.lerp(t.line, t.ink, .35));
    return t;
  }

  /// The colours of [palette] for Light or Dark mode.
  static AppTokens of(ColorPalette palette, Brightness b, Color accent, {bool amoled = false}) => sharedPalettes.containsKey(palette)
      ? _shared(b == Brightness.light ? sharedPalettes[palette]!.light : sharedPalettes[palette]!.dark, b, accent, amoled, exact: palette == ColorPalette.blackGold)
      : switch ((palette, b)) {
        (ColorPalette.shadcn, Brightness.light) => _zincLight(accent),
        (ColorPalette.shadcn, Brightness.dark) => _zincDark(accent, amoled),
        (_, Brightness.light) => light(accent, brand: palette == ColorPalette.brand),
        (_, Brightness.dark) => dark(accent, amoled: amoled, brand: palette == ColorPalette.brand),
      };

  /// With [exact], a colour that is light enough for the night stays as it is.
  static AppTokens _shared(BrandPalette p, Brightness b, Color accent, bool amoled, {bool exact = false}) {
    final night = b == Brightness.dark, mono = isMono(accent);
    final a = mono ? (night ? white : black) : (night && !(exact && accent.computeLuminance() > .3) ? _night(accent) : accent);
    return AppTokens(
      accent: a,
      accentDeep: mono ? (night ? const Color(0xFFA1A1AA) : const Color(0xFF3A3A3C)) : _darken(accent, onColor(a) == Colors.white ? .16 : .08),
      onAccent: mono ? (night ? black : Colors.white) : onColor(a),
      bg: night && amoled ? Colors.black : p.bg,
      surface: night && amoled ? Color.lerp(p.surface, Colors.black, .55)! : p.surface,
      surfaceAlt: night && amoled ? Color.lerp(p.surfaceAlt, Colors.black, .4)! : p.surfaceAlt,
      ink: p.ink,
      muted: p.muted,
      line: p.line,
      credit: p.good,
      debit: p.bad,
      transfer: p.info,
      warning: p.warning,
    );
  }

  // shadcn/ui's zinc theme.
  static AppTokens _zincLight(Color accent) {
    final mono = isMono(accent);
    return AppTokens(
      accent: mono ? const Color(0xFF18181B) : accent,
      accentDeep: mono ? const Color(0xFF3F3F46) : _darken(accent, .10),
      onAccent: mono ? const Color(0xFFFAFAFA) : onColor(accent),
      bg: Colors.white,
      surface: Colors.white,
      surfaceAlt: const Color(0xFFF4F4F5),
      ink: const Color(0xFF09090B),
      muted: const Color(0xFF71717A),
      line: const Color(0xFFE4E4E7),
      credit: const Color(0xFF15803D),
      debit: const Color(0xFFDC2626),
      transfer: const Color(0xFF2563EB),
      warning: const Color(0xFFB45309),
    );
  }

  static AppTokens _zincDark(Color accent, bool amoled) {
    final mono = isMono(accent);
    final a = mono ? const Color(0xFFFAFAFA) : _night(accent);
    return AppTokens(
      accent: a,
      accentDeep: mono ? const Color(0xFFD4D4D8) : _darken(accent, .10),
      onAccent: mono ? const Color(0xFF18181B) : onColor(a),
      bg: amoled ? Colors.black : const Color(0xFF09090B),
      surface: amoled ? const Color(0xFF09090B) : const Color(0xFF111113),
      surfaceAlt: amoled ? const Color(0xFF18181B) : const Color(0xFF27272A),
      ink: const Color(0xFFFAFAFA),
      muted: const Color(0xFFA1A1AA),
      line: const Color(0xFF27272A),
      credit: const Color(0xFF4ADE80),
      debit: const Color(0xFFF87171),
      transfer: const Color(0xFF60A5FA),
      warning: const Color(0xFFFBBF24),
    );
  }

  static AppTokens light(Color accent, {bool brand = false}) => brand
      ? AppTokens(
          accent: isMono(accent) ? black : accent,
          accentDeep: isMono(accent) ? const Color(0xFF3A3A3C) : _darken(accent, .12),
          onAccent: isMono(accent) ? Colors.white : onColor(accent),
          bg: StudioBrand.current.light.bg,
          surface: StudioBrand.current.light.surface,
          surfaceAlt: StudioBrand.current.light.surfaceAlt,
          ink: StudioBrand.current.light.ink,
          muted: StudioBrand.current.light.muted,
          line: StudioBrand.current.light.line,
          credit: StudioBrand.current.light.good,
          debit: StudioBrand.current.light.bad,
          transfer: StudioBrand.current.light.info,
          warning: StudioBrand.current.light.warning,
        )
      : AppTokens(
        accent: isMono(accent) ? black : accent,
        accentDeep: isMono(accent) ? const Color(0xFF3A3A3C) : _darken(accent, onColor(accent) == Colors.white ? .22 : .10),
        onAccent: isMono(accent) ? Colors.white : onColor(accent),
        bg: const Color(0xFFF7F5F2),
        surface: Colors.white,
        surfaceAlt: const Color(0xFFF0ECE6),
        ink: const Color(0xFF16181B),
        muted: const Color(0xFF6B6F76),
        line: const Color(0xFFE8E3DC),
        credit: const Color(0xFF0F8A5F),
        debit: const Color(0xFFD9480F),
        transfer: const Color(0xFF3B5BDB),
        warning: const Color(0xFFE0A100),
      );

  /// [amoled]: pure black, for OLED screens.
  static AppTokens dark(Color accent, {bool amoled = false, bool brand = false}) => brand
      ? AppTokens(
          accent: isMono(accent) ? white : _night(accent),
          accentDeep: isMono(accent) ? const Color(0xFFA1A1AA) : _darken(accent, .25),
          onAccent: isMono(accent) ? const Color(0xFF111111) : onColor(_night(accent)),
          bg: amoled ? Colors.black : StudioBrand.current.dark.bg,
          surface: amoled ? const Color(0xFF110D0C) : StudioBrand.current.dark.surface,
          surfaceAlt: amoled ? const Color(0xFF1C1615) : StudioBrand.current.dark.surfaceAlt,
          ink: StudioBrand.current.dark.ink,
          muted: StudioBrand.current.dark.muted,
          line: amoled ? const Color(0xFF261E1D) : StudioBrand.current.dark.line,
          credit: StudioBrand.current.dark.good,
          debit: StudioBrand.current.dark.bad,
          transfer: StudioBrand.current.dark.info,
          warning: StudioBrand.current.dark.warning,
        )
      : AppTokens(
        accent: isMono(accent) ? white : _night(accent),
        // With dark words on it, it can't get as dark.
        accentDeep: isMono(accent) ? const Color(0xFFA1A1AA) : _darken(accent, onColor(_night(accent)) == Colors.white ? .30 : .10),
        onAccent: isMono(accent) ? const Color(0xFF111111) : onColor(_night(accent)),
        bg: amoled ? Colors.black : const Color(0xFF0D0E10),
        surface: amoled ? const Color(0xFF0B0B0C) : const Color(0xFF16181B),
        surfaceAlt: amoled ? const Color(0xFF151618) : const Color(0xFF1F2226),
        ink: const Color(0xFFF2F0ED),
        muted: const Color(0xFF9BA0A7),
        line: amoled ? const Color(0xFF1E2023) : const Color(0xFF2A2D32),
        credit: const Color(0xFF34C38F),
        debit: const Color(0xFFFF8A4C),
        transfer: const Color(0xFF7C9CFF),
        warning: const Color(0xFFF5C044),
      );

  /// The accent at night: a touch lighter, and very dark accents (Maroon,
  /// Burgundy, Navy…) lifted enough to read on a dark screen.
  static Color _night(Color c) {
    final h = HSLColor.fromColor(c);
    final l = c.computeLuminance() < .07 ? math.max(h.lightness + .08, .46) : h.lightness + .08;
    return h.withLightness(l.clamp(0.0, 1.0)).toColor();
  }

  static Color _darken(Color c, double amount) {
    final h = HSLColor.fromColor(c);
    return h.withLightness((h.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  /// Liquid Glass: every surface becomes see-through glass over the colour
  /// glow (white tint + bright edges), so custom boxes everywhere turn glass.
  AppTokens glassy() {
    final dark = bg.computeLuminance() < .3;
    return AppTokens(
      accent: accent,
      accentDeep: accentDeep,
      onAccent: onAccent,
      bg: bg,
      surface: Colors.white.withValues(alpha: dark ? .09 : .52),
      surfaceAlt: Colors.white.withValues(alpha: dark ? .07 : .34),
      ink: ink,
      muted: muted,
      line: Colors.white.withValues(alpha: dark ? .16 : .62),
      credit: credit,
      debit: debit,
      transfer: transfer,
      warning: warning,
    );
  }

  /// The same palette with a different outline colour.
  AppTokens withLine(Color c) => _with(line: c);

  AppTokens _with({Color? bg, Color? surface, Color? surfaceAlt, Color? muted, Color? line}) => AppTokens(
        accent: accent,
        accentDeep: accentDeep,
        onAccent: onAccent,
        bg: bg ?? this.bg,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        ink: ink,
        muted: muted ?? this.muted,
        line: line ?? this.line,
        credit: credit,
        debit: debit,
        transfer: transfer,
        warning: warning,
      );

  @override
  AppTokens copyWith({Color? accent}) =>
      accent == null ? this : (bg.computeLuminance() > .5 ? light(accent) : dark(accent, amoled: bg == Colors.black));

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      accent: l(accent, other.accent),
      accentDeep: l(accentDeep, other.accentDeep),
      onAccent: l(onAccent, other.onAccent),
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      line: l(line, other.line),
      credit: l(credit, other.credit),
      debit: l(debit, other.debit),
      transfer: l(transfer, other.transfer),
      warning: l(warning, other.warning),
    );
  }
}

extension TokensX on BuildContext {
  AppTokens get t => Theme.of(this).extension<AppTokens>()!;
  TextTheme get text => Theme.of(this).textTheme;
}

/// Icon colours follow the accent unless the theme has Colourful icons on.
/// Money (in / out / transfer) and warning colours always keep their meaning.
Color iconTint(AppTokens t, Color c) {
  if (UiStyle.current.colorfulIcons) return c;
  if (c == t.credit || c == t.debit || c == t.transfer || c == t.warning || c == t.accent || c == t.accentDeep) return c;
  if (c.a < 1 || AppTokens.isMono(c)) return c;
  return t.accent;
}

/// [c], lightened or darkened until it stands out on [bg] (icons and text in
/// a dark accent on a dark screen, or a pale accent on a light one).
Color readableOn(Color c, Color bg) {
  final darkBg = bg.computeLuminance() < .3;
  final h = HSLColor.fromColor(c);
  if (darkBg && c.computeLuminance() < .12) return h.withLightness((h.lightness + .32).clamp(0.0, .78)).toColor();
  if (!darkBg && c.computeLuminance() > .6) return h.withLightness((h.lightness - .3).clamp(.2, 1.0)).toColor();
  return c;
}

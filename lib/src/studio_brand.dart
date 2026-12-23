import 'package:flutter/material.dart';

import 'branding/logo.dart';
import 'theme/ui_style.dart';

/// Page, card and text colours of a brand, for Light or for Dark mode.
@immutable
class BrandPalette {
  const BrandPalette({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.line,
    this.good = const Color(0xFF2F6B3A),
    this.bad = const Color(0xFFA8322A),
    this.info = const Color(0xFF44607A),
    this.warning = const Color(0xFFA67C38),
  });
  final Color bg, surface, surfaceAlt, ink, muted, line, good, bad, info, warning;
}

/// Everything that makes an app *this* app: its name, colours, fonts and logo.
/// Each app gives one of these to `ThemeStudio.start`; the rest is shared.
@immutable
class StudioBrand {
  const StudioBrand({
    required this.appName,
    required this.colors,
    this.themeName,
    this.themeNote = 'Our own colours and fonts',
    String? accent,
    this.darkAccent,
    this.light = const BrandPalette(
      bg: Color(0xFFF7F5F2),
      surface: Colors.white,
      surfaceAlt: Color(0xFFF0ECE6),
      ink: Color(0xFF16181B),
      muted: Color(0xFF6B6F76),
      line: Color(0xFFE8E3DC),
    ),
    this.dark = const BrandPalette(
      bg: Color(0xFF0D0E10),
      surface: Color(0xFF16181B),
      surfaceAlt: Color(0xFF1F2226),
      ink: Color(0xFFF2F0ED),
      muted: Color(0xFF9BA0A7),
      line: Color(0xFF2A2D32),
      good: Color(0xFF34C38F),
      bad: Color(0xFFFF8A4C),
      info: Color(0xFF7C9CFF),
      warning: Color(0xFFF5C044),
    ),
    this.headingFont,
    this.bodyFont,
    this.fontName = 'Brand font',
    this.style = const UiStyle(preset: 'brand', palette: ColorPalette.brand),
    this.bands,
    this.logo,
    this.logoFull,
    this.logoFullFor = const {},
    this.logoOnDark = const Color(0xFFF7F5F2),
    this.logoOnLight = const Color(0xFF16181B),
    this.logoWays = const [],
    this.iconAliasPrefix = 'Icon_',
    // ignore: prefer_initializing_formals
  }) : _accent = accent;

  /// Shown under the icon and in Appearance.
  final String appName;

  /// The brand's own colours by name. They come first in the colour picker.
  final Map<String, Color> colors;

  /// Name of the brand's theme in Theme Studio (default: [appName]).
  final String? themeName;
  final String themeNote;

  /// Default colour in Light mode: a name in [colors] (default: the first).
  final String? _accent;
  String get accent => _accent ?? colors.keys.first;

  /// Default colour in Dark mode (null = the same colour).
  final String? darkAccent;

  final BrandPalette light, dark;

  /// Google Fonts to use, e.g. `GoogleFonts.playfairDisplay`.
  final TextStyle Function({TextStyle? textStyle})? headingFont, bodyFont;

  /// How the brand font is called in the font list.
  final String fontName;

  /// The brand's look. Keep `preset: 'brand'`.
  final UiStyle style;

  /// Gradients of the large top cards (null = the accent colour).
  final BrandBands? bands;

  /// One-colour logo on a transparent background (it is recoloured), e.g.
  /// 'assets/brand/logo_white.png'. Null: the first letter of [appName].
  final String? logo;

  /// The logo in its own shading, used by [LogoWay.realGold] and on the
  /// colours named in [logoFullFor].
  final String? logoFull;
  final Set<String> logoFullFor;

  /// Logo colour on a dark and on a light accent.
  final Color logoOnDark, logoOnLight;

  /// Launcher icons the person can pick from. Each needs an activity-alias in
  /// AndroidManifest.xml (README, "App icons"). Empty: that page is hidden.
  final List<LogoWay> logoWays;
  final String iconAliasPrefix;

  String get name => themeName ?? appName;
  bool get hasIcons => logo != null && logoWays.isNotEmpty;

  /// The brand of the running app.
  static StudioBrand current = const StudioBrand(appName: 'App', colors: {'Blue': Color(0xFF1D4ED8)});
}

/// Gradients for the large top cards, with a fine rim.
@immutable
class BrandBands {
  const BrandBands({required this.onLightText, required this.onDarkText, required this.rimLight, required this.rimDark});

  /// Used when the text on the card is light, and when it is dark.
  final List<Color> onLightText, onDarkText;
  final Color rimLight, rimDark;
}

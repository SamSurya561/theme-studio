import 'package:flutter/material.dart';

import '../studio_brand.dart';


/// A colour combination of the logo: logo colour on a background colour.
/// Those in [StudioBrand.logoWays] are real app icons.
@immutable
class LogoWay {
  const LogoWay(this.id, this.name, this.fgValue, this.bgValue, {this.realGold = false, this.accent = false, this.shortName});
  final String id;
  final String name;

  /// Shown under the icon when [name] is long.
  final String? shortName;
  final int fgValue, bgValue;

  /// Drawn with the original gold shading (not a flat colour).
  final bool realGold;

  /// Made from an accent colour (not one of the brand colourways).
  final bool accent;

  Color get fg => Color(fgValue);
  Color get bg => Color(bgValue);

  static LogoWay? byId(String id) => all.where((w) => w.id == id).firstOrNull;

  static List<LogoWay> get all => StudioBrand.current.logoWays;

  /// The icon the app is installed with: the first one listed.
  static String get primary => all.isEmpty ? '' : all.first.id;

  /// The built-in colourway made from accent colour [name] (e.g. 'Ruby').
  static LogoWay? forAccent(String name) => byId('a_${name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '')}');

  /// The built-in accent colourway closest to [c] (for your own colours).
  static LogoWay? closestAccent(Color c) {
    double d(Color a) => (a.r - c.r) * (a.r - c.r) + (a.g - c.g) * (a.g - c.g) + (a.b - c.b) * (a.b - c.b);
    final list = all.where((w) => w.accent).toList()..sort((a, b) => d(a.bg).compareTo(d(b.bg)));
    return list.firstOrNull;
  }
}

/// The logo in [fg] on a round [bg] (no background when [bg] is null).
/// [realGold] uses the logo in its own shading.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, required this.size, required this.fg, this.bg, this.realGold = false, this.shadow = false});
  final double size;
  final Color fg;
  final Color? bg;
  final bool realGold;
  final bool shadow;

  factory LogoMark.way(LogoWay w, {Key? key, required double size, bool shadow = false}) =>
      LogoMark(key: key, size: size, fg: w.fg, bg: w.bg, realGold: w.realGold, shadow: shadow);

  @override
  Widget build(BuildContext context) {
    final brand = StudioBrand.current;
    // No logo picture: the first letter of the app's name.
    final Widget art = brand.logo == null
        ? FittedBox(child: Text(brand.appName.characters.first.toUpperCase(), style: TextStyle(color: fg, fontWeight: FontWeight.w900)))
        : realGold && brand.logoFull != null
        ? Image.asset(brand.logoFull!, filterQuality: FilterQuality.medium)
        : ColorFiltered(
            colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),
            child: Image.asset(brand.logo!, filterQuality: FilterQuality.medium),
          );
    if (bg == null) return SizedBox.square(dimension: size, child: art);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .1),
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: shadow ? [BoxShadow(color: bg!.withValues(alpha: .45), blurRadius: size * .3, offset: Offset(0, size * .1))] : null,
      ),
      child: art,
    );
  }
}

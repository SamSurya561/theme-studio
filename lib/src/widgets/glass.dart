import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/tokens.dart';
import '../theme/ui_style.dart';

// ───────────────────────── Liquid Glass ─────────────────────────
// Built on liquid_glass_widgets: real Apple-style refraction, frost, rim light
// and jelly indicators. Depth, blur, frost, tint, refraction and reflections
// come from Appearance → Theme → Mix and match.

/// The theme's glass, as overrides on Apple's iOS 27 "regular" glass.
GlassThemeSettings _themeSettings({required bool dark}) {
  final s = UiStyle.current;
  return GlassThemeSettings(
    thickness: 8 + s.depth * 40,
    blur: .2 + s.blur * 9,
    frost: s.frost * 16,
    // Words passing under the bar melt away instead of mixing with its own.
    frostOpacity: .5 + s.frost * .45,
    glassColor: dark
        ? Colors.white.withValues(alpha: .03 + s.tint * .28)
        : const Color(0xFFF8F8F8).withValues(alpha: .15 + s.tint * .7),
    refractiveIndex: s.refraction ? 1.1 + s.depth * .3 : 1.0,
    rimLight: s.reflections ? (dark ? 1.15 : 1) : 0,
    rimShade: s.reflections ? 1 : 0,
    lightIntensity: s.reflections ? .35 : 0,
    chromaticAberration: s.reflections && s.refraction ? .006 : 0,
  );
}

/// Glass settings for package widgets everywhere (tab bar, switches, sliders,
/// segmented buttons, text fields). Put above the app.
GlassThemeData appGlassTheme() {
  final s = UiStyle.current;
  final q = s.refraction ? GlassQuality.premium : GlassQuality.standard;
  return GlassThemeData(
    light: GlassThemeVariant.ios27Light.copyWith(settings: _themeSettings(dark: false), quality: q),
    dark: GlassThemeVariant.ios27Dark.copyWith(settings: _themeSettings(dark: true), quality: q),
  );
}

/// Full settings for one glass surface.
///
/// [readable]: pop-ups with text on them (menus, sheets, dialogs). They use
/// your depth, blur, frost and tint too, but never get so clear that the
/// words underneath show through.
LiquidGlassSettings glassSettings(AppTokens t, {bool strong = false, bool readable = false}) {
  final s = UiStyle.current;
  final dark = t.bg.computeLuminance() < .3;
  final base = dark ? LiquidGlassSettings.ios27Dark : LiquidGlassSettings.ios27Light;
  double floor(double v, double min) => readable ? math.max(v, min) : v;
  return base.copyWith(
    thickness: (strong ? 12 : 4) + s.depth * (strong ? 40 : 16),
    blur: floor(.2 + s.blur * (strong ? 9 : 12), 16 + s.blur * 12),
    frost: floor(s.frost * 16, 8 + s.frost * 8),
    // Even frost on pop-ups, so nothing bright behind them shows as a blot.
    frostOpacity: readable ? 1 : (strong ? .5 + s.frost * .45 : null),
    glassColor: dark
        ? Colors.white.withValues(alpha: floor(.03 + s.tint * .28, .08 + s.tint * .2))
        : const Color(0xFFF8F8F8).withValues(alpha: floor(.15 + s.tint * .7, .55 + s.tint * .3)),
    refractiveIndex: s.refraction ? 1.1 + s.depth * .3 : 1.0,
    rimLight: s.reflections ? (dark ? 1.15 : 1) : 0,
    rimShade: s.reflections ? 1 : 0,
    lightIntensity: s.reflections ? .35 : 0,
    chromaticAberration: s.reflections && s.refraction ? .006 : 0,
  );
}

/// A surface made of glass. With "Refraction" on, it really bends what's
/// behind it like Apple's Liquid Glass; otherwise it's frosted glass.
class GlassSurface extends StatelessWidget {
  const GlassSurface({super.key, required this.child, required this.radius, this.strong = false, this.padding, this.shadow = true, this.readable = false});

  /// Text-heavy pop-up glass (see [glassSettings]).
  final bool readable;
  final Widget child;
  final double radius;

  /// A big, important surface (bars, top cards): deeper glass, best quality.
  final bool strong;
  final EdgeInsetsGeometry? padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = UiStyle.current;
    final glass = GlassContainer(
      useOwnLayer: true,
      settings: glassSettings(t, strong: strong, readable: readable),
      quality: s.refraction && strong ? GlassQuality.premium : GlassQuality.standard,
      shape: LiquidRoundedSuperellipse(borderRadius: math.max(0, radius)),
      padding: padding,
      // Keep what's inside (tints, ink) within the glass shape.
      clipBehavior: Clip.antiAlias,
      // Room for the springy pop of menus, sheets and dialogs, which grow a
      // little past their size; without it the glass is cut at the top.
      clipExpansion: strong ? const EdgeInsets.all(32) : EdgeInsets.zero,
      child: Material(type: MaterialType.transparency, child: child),
    );
    if (!shadow) return glass;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: glass,
    );
  }
}

// ───────────────────────── Ambient background ─────────────────────────

/// A soft, colourful backdrop behind screens so glass has something to
/// refract: big blurred blobs of the accent and its neighbours. With the
/// Beta "Living background" they slowly drift and breathe.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({super.key, required this.child, this.style, this.still = false});
  final Widget child;

  /// The glow does not drift (for small previews).
  final bool still;

  /// For previews; otherwise the theme's (Plain draws the glow, for glass).
  final BackdropStyle? style;

  /// Set from the business's Beta features.
  static bool living = false;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  void _sync() {
    final want = AmbientBackground.living && !widget.still && !UiStyle.current.noMotion;
    if (want && _c == null) {
      _c = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
    } else if (!want && _c != null) {
      _c!.dispose();
      _c = null;
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _sync();
    final t = context.t;
    final dark = t.bg.computeLuminance() < .3;
    final look = widget.style ?? UiStyle.current.backdrop;
    if (look != BackdropStyle.plain && look != BackdropStyle.glow) {
      return DecoratedBox(
        decoration: BoxDecoration(color: t.bg),
        child: CustomPaint(painter: _Pattern(look, t.accent, t.ink, dark: dark), child: widget.child),
      );
    }
    Widget paint(double phase) => CustomPaint(painter: _Blobs(t.accent, dark: dark, phase: phase), child: widget.child);
    return DecoratedBox(
      decoration: BoxDecoration(color: t.bg),
      child: _c == null ? paint(0) : AnimatedBuilder(animation: _c!, builder: (_, _) => paint(_c!.value), child: widget.child),
    );
  }
}

class _Blobs extends CustomPainter {
  _Blobs(this.accent, {required this.dark, this.phase = 0});
  final Color accent;
  final bool dark;

  /// 0…1 around a slow loop (living background).
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final h = HSLColor.fromColor(accent);
    Color hue(double shift, double light) =>
        h.withHue((h.hue + shift) % 360).withSaturation(math.min(1, h.saturation * .9 + .1)).withLightness(light).toColor();
    // Soft and close in hue to the accent (Apple-like), not a rainbow.
    final a = dark ? .38 : .34;
    final blobs = [
      (Offset(size.width * .05, size.height * .06), size.width * .9, hue(0, dark ? .42 : .64)),
      (Offset(size.width * 1.0, size.height * .32), size.width * .8, hue(28, dark ? .40 : .70)),
      (Offset(size.width * .10, size.height * .68), size.width * .85, hue(-26, dark ? .36 : .72)),
      (Offset(size.width * .85, size.height * .98), size.width * .75, hue(200, dark ? .34 : .76)),
    ];
    final a2 = phase * 2 * math.pi;
    for (final (k, (c0, r0, col)) in blobs.indexed) {
      // Each blob drifts on its own little orbit and gently breathes.
      final c = phase == 0 ? c0 : c0 + Offset(math.cos(a2 + k * 1.7), math.sin(a2 * (k.isEven ? 1 : -1) + k)) * size.width * .08;
      final r = phase == 0 ? r0 : r0 * (1 + .06 * math.sin(a2 * 2 + k));
      canvas.drawCircle(
        c,
        r,
        Paint()..shader = ui.Gradient.radial(c, r, [col.withValues(alpha: a), col.withValues(alpha: 0)]),
      );
    }
  }

  @override
  bool shouldRepaint(_Blobs old) => old.accent != accent || old.dark != dark || old.phase != phase;
}

/// The drawn backdrops: paper, lines and fades, always quiet enough to read on.
class _Pattern extends CustomPainter {
  const _Pattern(this.style, this.accent, this.ink, {required this.dark});
  final BackdropStyle style;
  final Color accent, ink;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final pen = Paint()
      ..color = ink.withValues(alpha: dark ? .075 : .06)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    switch (style) {
      case BackdropStyle.gradient:
        canvas.drawRect(
          Offset.zero & size,
          Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(w * .3, h * .7), [accent.withValues(alpha: dark ? .30 : .22), accent.withValues(alpha: 0)]),
        );
      case BackdropStyle.dots:
        final dots = [for (var y = 10.0; y < h; y += 20) for (var x = 10.0; x < w; x += 20) Offset(x, y)];
        canvas.drawPoints(
          ui.PointMode.points,
          dots,
          Paint()
            ..color = ink.withValues(alpha: dark ? .16 : .13)
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round,
        );
      case BackdropStyle.grid:
        for (var x = 0.0; x < w; x += 24) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), pen);
        }
        for (var y = 0.0; y < h; y += 24) {
          canvas.drawLine(Offset(0, y), Offset(w, y), pen);
        }
      case BackdropStyle.stripes:
        for (var x = -h; x < w; x += 16) {
          canvas.drawLine(Offset(x, h), Offset(x + h, 0), pen);
        }
      case BackdropStyle.waves:
        pen
          ..color = accent.withValues(alpha: dark ? .16 : .11)
          ..strokeWidth = 1.4;
        for (var y = 20.0; y < h + 20; y += 34) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x < w; x += 80) {
            path
              ..quadraticBezierTo(x + 20, y - 12, x + 40, y)
              ..quadraticBezierTo(x + 60, y + 12, x + 80, y);
          }
          canvas.drawPath(path, pen);
        }
      case BackdropStyle.rings:
        pen
          ..color = accent.withValues(alpha: dark ? .16 : .11)
          ..strokeWidth = 1.4;
        for (var r = 40.0; r < h; r += 46) {
          canvas.drawCircle(Offset(w, 0), r, pen);
        }
      case BackdropStyle.plain || BackdropStyle.glow:
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pattern o) => o.style != style || o.accent != accent || o.ink != ink || o.dark != dark;
}

/// Puts [child] on the colour glow when the theme uses glass (for screens
/// opened with custom routes, which skip the theme's page transitions).
Widget withAmbient(Widget child) => UiStyle.current.hasBackdrop ? AmbientBackground(child: child) : child;

// ───────────────────────── Page transitions ─────────────────────────

/// Wraps a page transition so every screen sits on the ambient background
/// (glass themes), which keeps screens opaque while they slide.
class AmbientPageTransitions extends PageTransitionsBuilder {
  const AmbientPageTransitions(this.inner, {required this.ambient});
  final PageTransitionsBuilder inner;
  final bool ambient;

  @override
  DelegatedTransitionBuilder? get delegatedTransition => inner.delegatedTransition;
  @override
  Duration get transitionDuration => inner.transitionDuration;
  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      inner.buildTransitions(route, context, animation, secondaryAnimation, ambient ? AmbientBackground(child: child) : child);
}

/// No animation at all (Animations: Off).
class NoPageTransitions extends PageTransitionsBuilder {
  const NoPageTransitions();
  @override
  Duration get transitionDuration => Duration.zero;
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) => child;
}

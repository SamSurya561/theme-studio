import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../motion/motion.dart';
import '../studio_brand.dart';
import '../theme/ui_style.dart';
import 'glass.dart';

/// Material 3 Expressive pieces Flutter doesn't ship yet:
/// spring curves, the shape-morphing loading indicator, the wavy progress
/// bar, and borders that change shape when pressed or selected.

// ───────────────────────── Springs ─────────────────────────

/// A damped spring from 0 to 1, as a [Curve]. [damping] below 1 overshoots
/// a little and settles (Expressive "spatial" motion); 1 never overshoots.
/// The shape depends only on [damping]; the animation's duration sets speed.
class SpringCurve extends Curve {
  const SpringCurve({this.damping = .8});
  final double damping;

  @override
  double transformInternal(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    const w0 = 12.0; // natural frequency over the normalised time
    final z = damping;
    // Time it takes the wobble to die down to ~0.1%.
    final settle = math.log(1000) / (z * w0);
    final x = t * settle;
    if (z >= 1) {
      return 1 - math.exp(-w0 * x) * (1 + w0 * x);
    }
    final wd = w0 * math.sqrt(1 - z * z);
    return 1 - math.exp(-z * w0 * x) * (math.cos(wd * x) + (z * w0 / wd) * math.sin(wd * x));
  }
}

// ───────────────────────── Loading indicator ─────────────────────────

/// One rounded "polar" shape: radius at angle θ = 1 + amp · cos(lobes · θ).
class _Blob {
  const _Blob(this.lobes, this.amp);
  final int lobes;
  final double amp;
  double r(double a) => (1 + amp * math.cos(lobes * a)) / (1 + amp);
}

/// The Expressive shapes the loader morphs through: soft burst, cookie,
/// pentagon, pill, sunny, 4-leaf cookie, oval.
const _shapes = [
  _Blob(10, .13),
  _Blob(9, .09),
  _Blob(5, .08),
  _Blob(2, .22),
  _Blob(8, .07),
  _Blob(4, .12),
  _Blob(2, .12),
];

/// Material 3 Expressive loading indicator: a shape that keeps morphing into
/// the next one while it turns. Use it wherever something is loading.
/// [contained] puts it on a soft circle (for loading over content).
class ExpressiveLoader extends StatefulWidget {
  const ExpressiveLoader({super.key, this.size = 48, this.color, this.contained = false});
  final double size;
  final Color? color;
  final bool contained;

  @override
  State<ExpressiveLoader> createState() => _ExpressiveLoaderState();
}

class _ExpressiveLoaderState extends State<ExpressiveLoader> with SingleTickerProviderStateMixin {
  static const _step = 650; // ms per shape
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: _step * _shapes.length));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Made now, not on first use: that could be in dispose(), which fails.
    Motion.reduced(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.t.accent;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final style = UiStyle.current;
    // Other themes use their own platform-style spinner.
    if (style.badge != BadgeShape.expressive || style.motion != MotionStyle.bouncy) {
      final spinner = SizedBox.square(
        dimension: widget.size * .7,
        child: style.motion == MotionStyle.ios
            ? CupertinoActivityIndicator(color: color, radius: widget.size * .3)
            : CircularProgressIndicator(color: color, strokeWidth: style.progress == ProgressStyle.thin ? 2.5 : 4, strokeCap: StrokeCap.round),
      );
      return widget.contained
          ? Container(
              width: widget.size * 1.6,
              height: widget.size * 1.6,
              decoration: BoxDecoration(color: color.withValues(alpha: .14), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: spinner,
            )
          : SizedBox.square(dimension: widget.size, child: Center(child: spinner));
    }
    final loader = SizedBox.square(
      dimension: widget.size,
      child: still
          ? CustomPaint(painter: _LoaderPainter(from: _shapes[0], to: _shapes[0], morph: 0, turn: 0, color: color))
          : AnimatedBuilder(
              animation: _c,
              builder: (_, _) {
                final pos = _c.value * _shapes.length;
                final i = pos.floor() % _shapes.length;
                final local = pos - pos.floor();
                // Morph quickly with a springy settle, then hold the shape.
                final m = const SpringCurve(damping: .55).transform((local / .7).clamp(0.0, 1.0));
                // Steady spin plus an extra quarter turn on every morph.
                final turn = _c.value * 2 * math.pi * 2 + (i + m) * math.pi / 2;
                return CustomPaint(
                  painter: _LoaderPainter(from: _shapes[i], to: _shapes[(i + 1) % _shapes.length], morph: m, turn: turn, color: color),
                );
              },
            ),
    );
    if (!widget.contained) return loader;
    return Container(
      width: widget.size * 1.6,
      height: widget.size * 1.6,
      decoration: BoxDecoration(color: color.withValues(alpha: .14), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: loader,
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter({required this.from, required this.to, required this.morph, required this.turn, required this.color});
  final _Blob from, to;
  final double morph, turn;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.shortestSide / 2;
    const n = 120;
    final path = Path();
    for (var k = 0; k <= n; k++) {
      final a = k / n * 2 * math.pi;
      final r = base * (from.r(a) + (to.r(a) - from.r(a)) * morph);
      final p = c + Offset(math.cos(a + turn), math.sin(a + turn)) * r;
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(_LoaderPainter o) => o.morph != morph || o.turn != turn || o.color != color || o.from != from;
}

// ───────────────────────── Wavy progress ─────────────────────────

/// Material 3 Expressive wavy progress bar. [value] null = still working,
/// with no known end (the wave travels along the bar).
class WavyProgress extends StatefulWidget {
  const WavyProgress({super.key, this.value, this.color, this.trackColor, this.height = 12});
  final double? value;
  final Color? color;
  final Color? trackColor;
  final double height;

  @override
  State<WavyProgress> createState() => _WavyProgressState();
}

class _WavyProgressState extends State<WavyProgress> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Made now, not on first use: that could be in dispose(), which fails.
    Motion.reduced(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // The wave is the Expressive look; other themes get their own bar.
    if (UiStyle.current.progress != ProgressStyle.expressive || UiStyle.current.motion != MotionStyle.bouncy) {
      return TweenAnimationBuilder<double>(
        tween: Tween(end: (widget.value ?? 0).clamp(0.0, 1.0)),
        duration: Motion.ms(500),
        curve: Motion.emphasized,
        builder: (_, v, _) => LinearProgressIndicator(
          value: widget.value == null ? null : v,
          color: widget.color ?? t.accent,
          backgroundColor: widget.trackColor ?? t.accent.withValues(alpha: .2),
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: (widget.value ?? 0).clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 500),
        curve: const SpringCurve(damping: 1),
        builder: (_, v, _) => AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _WavePainter(
              value: widget.value == null ? null : v,
              phase: still ? 0 : _c.value,
              color: widget.color ?? t.accent,
              track: widget.trackColor ?? t.accent.withValues(alpha: .2),
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.value, required this.phase, required this.color, required this.track});
  final double? value;
  final double phase;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.height / 3;
    final mid = size.height / 2;
    final amp = (size.height - stroke) / 2;
    const wave = 28.0;
    const gap = 6.0;
    final pen = Paint()
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Where the wavy (done) part starts and ends.
    final double start, end;
    if (value == null) {
      final head = Curves.easeInOut.transform(phase);
      final tail = Curves.easeInOut.transform((phase - .35).clamp(0.0, 1.0) / .65);
      start = tail * size.width;
      end = head * size.width;
    } else {
      start = 0;
      end = value! * size.width;
    }

    // Track: the rest of the bar, flat, with a gap next to the wave.
    pen.color = track;
    if (value == null) {
      if (start - gap > stroke) canvas.drawLine(Offset(stroke / 2, mid), Offset(start - gap, mid), pen);
    }
    if (end + gap < size.width - stroke / 2) {
      canvas.drawLine(Offset(end + gap + stroke / 2, mid), Offset(size.width - stroke / 2, mid), pen);
      // Stop dot at the end of a determinate bar.
      if (value != null) canvas.drawCircle(Offset(size.width - stroke / 2, mid), stroke / 2, Paint()..color = color);
    }

    // The wave itself.
    if (end - start > 1) {
      final path = Path();
      final shift = phase * wave;
      for (var x = start; x <= end; x += 1.5) {
        final y = mid + amp * math.sin((x - shift) / wave * 2 * math.pi);
        x == start ? path.moveTo(x.clamp(stroke / 2, size.width), y) : path.lineTo(x, y);
      }
      pen.color = color;
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_WavePainter o) => o.value != value || o.phase != phase || o.color != color;
}

// ───────────────────────── Shape morphing ─────────────────────────

/// Fully round at rest; squarer corners while pressed (Expressive buttons).
class PressMorphBorder extends StadiumBorder implements WidgetStateOutlinedBorder {
  const PressMorphBorder({super.side, this.pressedRadius = 12});
  final double pressedRadius;

  @override
  OutlinedBorder? resolve(Set<WidgetState> states) => states.contains(WidgetState.pressed)
      ? RoundedRectangleBorder(side: side, borderRadius: BorderRadius.circular(pressedRadius))
      : StadiumBorder(side: side);

  @override
  PressMorphBorder copyWith({BorderSide? side}) => PressMorphBorder(side: side ?? this.side, pressedRadius: pressedRadius);
}

/// Round when off; a rounded square when selected (Expressive toggle chips).
class SelectMorphBorder extends StadiumBorder implements WidgetStateOutlinedBorder {
  const SelectMorphBorder({super.side});

  @override
  OutlinedBorder? resolve(Set<WidgetState> states) => states.contains(WidgetState.selected)
      ? RoundedRectangleBorder(side: side, borderRadius: BorderRadius.circular(12))
      : StadiumBorder(side: side);

  @override
  SelectMorphBorder copyWith({BorderSide? side}) => SelectMorphBorder(side: side ?? this.side);
}

/// Expressive extended FAB: a rounded square instead of a pill.
const expressiveFabShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20)));

// ───────────────────────── Expressive shapes ─────────────────────────

/// A Material 3 Expressive shape (cookie, flower, burst, pill…), drawn as a
/// rounded polar curve. [amount] 0 turns it into a circle (for morphing).
class ExpressiveShape {
  const ExpressiveShape(this.lobes, this.amp);
  final int lobes;
  final double amp;

  static const cookie9 = ExpressiveShape(9, .085);
  static const cookie4 = ExpressiveShape(4, .11);
  static const flower = ExpressiveShape(8, .1);
  static const burst = ExpressiveShape(12, .07);
  static const sunny = ExpressiveShape(8, .05);
  static const pentagon = ExpressiveShape(5, .07);
  static const clover = ExpressiveShape(4, .18);
  static const pill = ExpressiveShape(2, .16);

  Path path(Rect rect, {double rotation = 0, double amount = 1}) {
    final c = rect.center;
    final base = rect.shortestSide / 2;
    final a = amp * amount;
    final path = Path();
    const n = 96;
    for (var k = 0; k <= n; k++) {
      final t = k / n * 2 * math.pi;
      final r = base * (1 + a * math.cos(lobes * t)) / (1 + a);
      final p = c + Offset(math.cos(t + rotation), math.sin(t + rotation)) * r;
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }
}

/// Use an [ExpressiveShape] as a widget border (ShapeDecoration, ClipPath…).
class ExpressiveShapeBorder extends ShapeBorder {
  const ExpressiveShapeBorder(this.shape, {this.rotation = 0, this.amount = 1, this.style});
  final ExpressiveShape shape;
  final double rotation;
  final double amount;

  /// Draw in this badge style instead of the theme's (for previews).
  final BadgeShape? style;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => switch (style ?? UiStyle.current.badge) {
        BadgeShape.expressive => shape.path(rect, rotation: rotation, amount: amount),
        BadgeShape.circle => Path()..addOval(Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2)),
        BadgeShape.squircle => squirclePath(Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2)),
        BadgeShape.rounded => Path()
          ..addRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2), Radius.circular(rect.shortestSide * .26))),
        BadgeShape.square => Path()
          ..addRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2), Radius.circular(rect.shortestSide * .06))),
        BadgeShape.hexagon => _polygon(rect, 6, math.pi / 6),
        BadgeShape.diamond => _polygon(rect, 4, 0),
        BadgeShape.leaf => Path()..addRRect(_leaf(rect)),
      };

  /// A shape with [n] straight sides and slightly rounded corners.
  static Path _polygon(Rect rect, int n, double turn) {
    final c = rect.center, r = rect.shortestSide / 2;
    Offset at(int k) => c + Offset(math.cos(k * 2 * math.pi / n + turn), math.sin(k * 2 * math.pi / n + turn)) * r;
    final path = Path();
    for (var k = 0; k < n; k++) {
      final p = at(k), from = Offset.lerp(p, at(k - 1), .16)!, to = Offset.lerp(p, at(k + 1), .16)!;
      k == 0 ? path.moveTo(from.dx, from.dy) : path.lineTo(from.dx, from.dy);
      path.quadraticBezierTo(p.dx, p.dy, to.dx, to.dy);
    }
    return path..close();
  }

  static RRect _leaf(Rect rect) {
    final box = Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2);
    final big = Radius.circular(rect.shortestSide * .5), small = Radius.circular(rect.shortestSide * .12);
    return RRect.fromRectAndCorners(box, topLeft: big, bottomRight: big, topRight: small, bottomLeft: small);
  }

  /// An iOS-style squircle (superellipse, n = 4.5) filling [r].
  static Path squirclePath(Rect r) {
    final path = Path();
    const n = 4.5;
    const steps = 96;
    for (var k = 0; k <= steps; k++) {
      final t = k / steps * 2 * math.pi;
      final c = math.cos(t), s = math.sin(t);
      final x = math.pow(c.abs(), 2 / n) * c.sign;
      final y = math.pow(s.abs(), 2 / n) * s.sign;
      final p = r.center + Offset(x * r.width / 2, y * r.height / 2);
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}
  @override
  ShapeBorder scale(double t) => this;
}

/// A slowly turning shape, for ambient decoration behind content.
class SpinningShape extends StatefulWidget {
  const SpinningShape({super.key, required this.shape, required this.size, required this.color, this.seconds = 30, this.reverse = false});
  final ExpressiveShape shape;
  final double size;
  final Color color;
  final int seconds;
  final bool reverse;
  @override
  State<SpinningShape> createState() => _SpinningShapeState();
}

class _SpinningShapeState extends State<SpinningShape> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(seconds: widget.seconds));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Made now, not on first use: that could be in dispose(), which fails.
    Motion.reduced(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Big shapes are background decoration: hidden when the theme turns
    // decorations off, and always drawn as Expressive shapes.
    final decorative = widget.size >= 100;
    if (decorative && !UiStyle.current.decorations) return SizedBox.square(dimension: widget.size);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => SizedBox.square(
          dimension: widget.size,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: widget.color,
              shape: ExpressiveShapeBorder(
                widget.shape,
                rotation: still ? 0 : (widget.reverse ? -1 : 1) * _c.value * 2 * math.pi,
                style: decorative ? BadgeShape.expressive : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An Expressive shape button: a coloured shape with an icon that morphs
/// into a circle and squeezes while pressed, then springs back.
class ShapeButton extends StatefulWidget {
  const ShapeButton({super.key, required this.shape, required this.icon, required this.color, required this.onTap, this.size = 62, this.iconColor});
  final ExpressiveShape shape;
  final IconData icon;
  final Color color;
  final Color? iconColor;
  final double size;
  final VoidCallback onTap;
  @override
  State<ShapeButton> createState() => _ShapeButtonState();
}

class _ShapeButtonState extends State<ShapeButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), reverseDuration: const Duration(milliseconds: 120));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _c.value = 1; // 1 = at rest (full shape), 0 = pressed (circle)
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _c.animateTo(0, duration: const Duration(milliseconds: 120), curve: Curves.easeOut),
      onTapCancel: () => _c.animateTo(1, curve: const SpringCurve(damping: .5)),
      onTapUp: (_) => _c.animateTo(1, curve: const SpringCurve(damping: .5)),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final v = _c.value;
          return Transform.scale(
            scale: .9 + .1 * v,
            child: SizedBox.square(
              dimension: widget.size,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: widget.color,
                  shape: ExpressiveShapeBorder(widget.shape, amount: v.clamp(0, 1.3), rotation: (1 - v) * .6),
                ),
                child: Icon(widget.icon, color: widget.iconColor ?? AppTokens.onColor(widget.color), size: widget.size * .42),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The bold summary card at the top of a screen (like Home's Today card):
/// an accent gradient with slowly turning Expressive shapes behind.
/// Text and icons inside turn white (or the accent's own text colour).
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color, this.margin, this.onTap});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final VoidCallback? onTap;

  /// The colour for words and icons on this card. The glass card is the accent
  /// mixed with what is behind it, so it can differ from the accent's own.
  static Color textOn(BuildContext context) {
    final t = context.t;
    final s = UiStyle.current;
    if (s.hero != HeroStyle.glass) return t.onAccent;
    return AppTokens.onColor(Color.alphaBlend(t.accent.withValues(alpha: _TintedGlass.strength(s)), t.bg.withValues(alpha: 1)));
  }

  /// The colour for words on a button filled with [textOn]: the accent if it
  /// can be read there, otherwise black.
  static Color buttonText(BuildContext context) =>
      textOn(context) == Colors.white && AppTokens.onColor(context.t.accent) != Colors.white ? AppTokens.black : context.t.accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = UiStyle.current;
    final base = color ?? t.accent;
    final hsl = HSLColor.fromColor(base);
    final deep = color == null ? t.accentDeep : hsl.withLightness((hsl.lightness - .2).clamp(0.0, 1.0)).toColor();
    // Brand palette: top cards are brand bands, one for light text and one
    // for dark text on the accent. Screens colour their text with
    // onAccent, so the band always matches it.
    final brand = color == null && style.palette == ColorPalette.brand && StudioBrand.current.bands != null;
    final brandGold = brand && t.onAccent.computeLuminance() < .5;
    // Text colour that reads on this card (black on the White accent).
    final on = color == null ? textOn(context) : Colors.white;
    final theme = Theme.of(context);
    final text = theme.textTheme.apply(bodyColor: on, displayColor: on);
    final radius = BorderRadius.circular(AppTokens.rXl);
    final inner = Padding(
      padding: padding,
      child: Theme(
        data: theme.copyWith(
          textTheme: text.copyWith(bodySmall: text.bodySmall?.copyWith(color: on.withValues(alpha: .8))),
          iconTheme: theme.iconTheme.copyWith(color: on),
        ),
        child: DefaultTextStyle.merge(style: TextStyle(color: on), child: IconTheme.merge(data: IconThemeData(color: on), child: child)),
      ),
    );
    final shapes = style.decorations && style.motion != MotionStyle.off;
    final decor = <Widget>[
      if (shapes) Positioned(right: -60, top: -70, child: SpinningShape(shape: ExpressiveShape.cookie9, size: 210, color: on.withValues(alpha: .09), seconds: 40)),
      if (shapes) Positioned(left: -50, bottom: -80, child: SpinningShape(shape: ExpressiveShape.flower, size: 170, color: on.withValues(alpha: .06), seconds: 55, reverse: true)),
    ];

    final Widget card = brand && style.hero != HeroStyle.glass ? _brandHero(margin, radius, brandGold, [...decor, inner]) : switch (style.hero) {
      // Accent-tinted Liquid Glass (refracts what's behind when on).
      HeroStyle.glass => Padding(
          padding: margin ?? EdgeInsets.zero,
          child: _TintedGlass(radius: AppTokens.rXl, tint: base, child: inner),
        ),
      HeroStyle.solid => Container(
          margin: margin,
          decoration: BoxDecoration(borderRadius: radius, color: base),
          child: ClipRRect(borderRadius: radius, child: Stack(children: [...decor, inner])),
        ),
      HeroStyle.outline => Container(
          margin: margin,
          decoration: BoxDecoration(borderRadius: radius, color: base, border: Border.all(color: on.withValues(alpha: .35), width: 1.5)),
          child: inner,
        ),
      HeroStyle.brutal => Container(
          margin: margin,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: base,
            border: Border.all(color: t.ink, width: 2.5),
            boxShadow: [BoxShadow(color: t.ink, offset: const Offset(5, 5))],
          ),
          child: inner,
        ),
      HeroStyle.gradient => Container(
          margin: margin,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [hsl.withHue((hsl.hue + 330) % 360).toColor(), base, hsl.withHue((hsl.hue + 30) % 360).withLightness((hsl.lightness - .1).clamp(0.0, 1.0)).toColor()],
            ),
            boxShadow: [BoxShadow(color: base.withValues(alpha: .28), blurRadius: 28, offset: const Offset(0, 12))],
          ),
          child: ClipRRect(borderRadius: radius, child: Stack(children: [...decor, inner])),
        ),
      HeroStyle.mesh || HeroStyle.stripes || HeroStyle.glow => Container(
          margin: margin,
          decoration: BoxDecoration(borderRadius: radius, boxShadow: [BoxShadow(color: base.withValues(alpha: .25), blurRadius: 24, offset: const Offset(0, 10))]),
          child: ClipRRect(
            borderRadius: radius,
            child: CustomPaint(painter: HeroPainter(style.hero, base, deep, on), child: Stack(children: [...decor, inner])),
          ),
        ),
      HeroStyle.expressive => Container(
          margin: margin,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [base, deep]),
            boxShadow: [BoxShadow(color: base.withValues(alpha: .22), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: ClipRRect(borderRadius: radius, child: Stack(children: [...decor, inner])),
        ),
    };
    if (onTap == null) return card;
    return GestureDetector(onTap: onTap, child: card);
  }

  /// The brand's band ([StudioBrand.bands]); [gold] is the one for dark text.
  static Widget _brandHero(EdgeInsetsGeometry? margin, BorderRadius radius, bool gold, List<Widget> children) => Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gold ? StudioBrand.current.bands!.onDarkText : StudioBrand.current.bands!.onLightText,
          ),
          border: Border.all(color: gold ? StudioBrand.current.bands!.rimDark : StudioBrand.current.bands!.rimLight),
          boxShadow: [BoxShadow(color: (gold ? StudioBrand.current.bands!.onDarkText : StudioBrand.current.bands!.onLightText).last.withValues(alpha: .28), blurRadius: 28, offset: const Offset(0, 12))],
        ),
        child: ClipRRect(borderRadius: radius, child: Stack(children: children)),
      );
}


/// Liquid Glass tinted with [tint] (so white text stays readable on it).
class _TintedGlass extends StatelessWidget {
  const _TintedGlass({required this.radius, required this.tint, required this.child});
  final double radius;
  final Color tint;
  final Widget child;
  static double strength(UiStyle s) => .45 + s.tint * .35;

  @override
  Widget build(BuildContext context) {
    final s = UiStyle.current;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: tint.withValues(alpha: .25), blurRadius: 28, offset: const Offset(0, 12))],
      ),
      child: Theme(
        data: Theme.of(context),
        // Content cards use the lighter glass: deep glass bends the busy
        // content above them into streaks.
        child: GlassSurface(
          radius: radius,
          shadow: false,
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(radius),
            child: DecoratedBox(
              // The tint: strong enough for white text, still see-through.
              decoration: BoxDecoration(color: tint.withValues(alpha: strength(s))),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the mesh, striped and glowing top cards.
class HeroPainter extends CustomPainter {
  const HeroPainter(this.style, this.base, this.deep, this.on);
  final HeroStyle style;
  final Color base, deep, on;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.save();
    canvas.clipRect(box);
    void blob(Offset at, double r, Color c) => canvas.drawCircle(at, r, Paint()..shader = RadialGradient(colors: [c, c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: at, radius: r)));
    final w = size.width, h = size.height;
    canvas.drawRect(box, Paint()..color = base);
    switch (style) {
      case HeroStyle.mesh:
        // Neighbouring hues, all as light as the accent, so words stay readable.
        final c = HSLColor.fromColor(base);
        Color hue(double d) {
          var x = c.withHue((c.hue + d) % 360);
          // Some hues (yellow) are brighter: tone them down under light words.
          while (on.computeLuminance() > .5 && x.toColor().computeLuminance() > .28 && x.lightness > .05) {
            x = x.withLightness(x.lightness - .03);
          }
          return x.toColor();
        }
        blob(Offset(w * .05, 0), w * .6, hue(-38));
        blob(Offset(w, h * .2), w * .55, hue(34));
        blob(Offset(w * .6, h * 1.2), w * .5, deep);
      case HeroStyle.stripes:
        final pen = Paint()
          ..color = on.withValues(alpha: .08)
          ..strokeWidth = 14;
        for (var x = -h; x < w + h; x += 34) {
          canvas.drawLine(Offset(x, h + 10), Offset(x + h + 20, -10), pen);
        }
      default:
        blob(Offset(w * .85, -h * .1), w * .6, on.withValues(alpha: .28));
        blob(Offset(0, h * 1.1), w * .5, deep);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HeroPainter o) => o.style != style || o.base != base || o.deep != deep || o.on != on;
}

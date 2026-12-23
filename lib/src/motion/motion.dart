import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/tokens.dart';
import '../theme/ui_style.dart';
import '../widgets/common.dart';

/// Motion identity: Material 3 Expressive. Things that move or
/// grow ride a spring (a small, settling overshoot); fades and colours stay
/// smooth with no bounce. One entrance pattern (fade + springy rise).
abstract final class Motion {
  static MotionStyle get _m => UiStyle.current.motion;
  static double get _speed => UiStyle.current.speed;
  static Duration _d(int ms) => _m == MotionStyle.off
      ? Duration.zero
      : Duration(milliseconds: (ms * (_m == MotionStyle.snappy ? .75 : (_m == MotionStyle.minimal ? .7 : (_m == MotionStyle.gentle ? 1.35 : (_m == MotionStyle.elastic ? 1.25 : 1)))) / _speed).round());

  /// Spatial spring (position, size, scale). Expressive: a gentle overshoot;
  /// other styles follow their own feel. Never use it for opacity.
  static Curve get spring => switch (_m) {
        MotionStyle.bouncy => const SpringCurve(damping: .72),
        MotionStyle.smooth => const Cubic(0.22, 0.25, 0, 1),
        MotionStyle.ios => const SpringCurve(damping: .88),
        MotionStyle.elastic => const SpringCurve(damping: .48),
        MotionStyle.gentle => Curves.easeInOutCubic,
        MotionStyle.snappy => Curves.easeOutQuart,
        MotionStyle.minimal || MotionStyle.off => Curves.easeOut,
      };

  /// Quicker, firmer spring for small controls.
  static Curve get springFast => switch (_m) {
        MotionStyle.bouncy => const SpringCurve(damping: .85),
        MotionStyle.ios => const SpringCurve(damping: .95),
        MotionStyle.elastic => const SpringCurve(damping: .65),
        MotionStyle.smooth => Curves.easeOutCubic,
        _ => Curves.easeOut,
      };

  /// Playful bounce for a "pop" (selection, success).
  static Curve get bounce => switch (_m) {
        MotionStyle.bouncy => const SpringCurve(damping: .5),
        MotionStyle.ios => const SpringCurve(damping: .72),
        MotionStyle.elastic => const SpringCurve(damping: .32),
        MotionStyle.gentle => Curves.easeInOut,
        MotionStyle.snappy => Curves.easeOutBack,
        MotionStyle.smooth => const Cubic(0.33, 0, 0.1, 1),
        _ => Curves.easeOut,
      };

  /// Signature curve (Material 3 "emphasized decelerate").
  static Curve get emphasized => switch (_m) {
        MotionStyle.ios => const Cubic(0.25, 0.1, 0.25, 1),
        MotionStyle.gentle => Curves.easeInOut,
        MotionStyle.smooth => const Cubic(0.22, 0.25, 0, 1),
        MotionStyle.minimal || MotionStyle.off => Curves.easeOut,
        _ => const Cubic(0.05, 0.7, 0.1, 1),
      };

  /// On-screen moves (both ends smooth).
  static Curve get standard => _m == MotionStyle.ios ? Curves.easeInOut : const Cubic(0.2, 0, 0, 1);

  /// Exits / dismissals.
  static const Curve exit = Cubic(0.3, 0, 1, 1);

  /// Light, friendly overshoot for small "joy" moments.
  static Curve get pop => _m == MotionStyle.bouncy || _m == MotionStyle.snappy || _m == MotionStyle.elastic ? const Cubic(0.175, 0.885, 0.32, 1.275) : emphasized;

  static Duration get quick => _d(150);
  static Duration get medium => _d(_m == MotionStyle.smooth ? 360 : 300);
  static Duration get slow => _d(_m == MotionStyle.smooth ? 600 : 500);

  /// The spatial curve of [style] (for previews of other motion styles).
  static Curve curveFor(MotionStyle style) => switch (style) {
        MotionStyle.bouncy => const SpringCurve(damping: .5),
        MotionStyle.smooth => const Cubic(0.22, 0.25, 0, 1),
        MotionStyle.ios => const SpringCurve(damping: .78),
        MotionStyle.elastic => const SpringCurve(damping: .28),
        MotionStyle.gentle => Curves.easeInOutCubic,
        MotionStyle.snappy => Curves.easeOutBack,
        MotionStyle.minimal || MotionStyle.off => Curves.easeOut,
      };

  /// A duration in the current motion style and speed.
  static Duration ms(int milliseconds) => _d(milliseconds);

  /// Stagger between list items; the total stays under ~400ms.
  static Duration stagger(int index, {int step = 45, int max = 8}) => _d(math.min(index, max) * step);

  /// Respect Android's "Remove animations" accessibility setting.
  static bool reduced(BuildContext context) => _m == MotionStyle.off || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
}

/// Brand entrance: fade in while rising 16px, after [index] × stagger.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0, this.rise = 16, this.delay = Duration.zero});
  final Widget child;
  final int index;
  final double rise;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final a = child.animate(delay: delay + Motion.stagger(index)).fadeIn(duration: Motion.medium, curve: Motion.standard);
    // Minimal style: fade only. Others rise into place in their own feel.
    if (UiStyle.current.motion == MotionStyle.minimal) return a;
    return a.moveY(begin: rise, end: 0, duration: Motion.ms(650), curve: Motion.spring);
  }
}

/// Press feedback for tappable surfaces: squeeze to 97% while held, settle on release.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.scale = .97, this.haptic = false});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  /// Beta "Stronger touch feedback": a small buzz on every press.
  static bool strongHaptics = false;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    // The tap itself: a button/InkWell inside still wins the tap; plain
    // cards (theme options, tiles) get it from here.
    return GestureDetector(
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: Listener(
        onPointerDown: enabled
            ? (_) {
                _set(true);
                if (Pressable.strongHaptics) HapticFeedback.lightImpact();
              }
            : null,
        onPointerUp: enabled ? (_) => _set(false) : null,
        onPointerCancel: enabled ? (_) => _set(false) : null,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          // Squeeze fast, spring back with a little bounce.
          duration: _down ? const Duration(milliseconds: 110) : const Duration(milliseconds: 520),
          curve: _down ? Curves.easeOut : Motion.bounce,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Shakes its child horizontally whenever [trigger] changes (wrong PIN, invalid form).
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});
  final int trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !Motion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    // Made now, not on first use: that could be in dispose(), which fails.
    _c;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          // Three damped oscillations, ±12px.
          final x = math.sin(_c.value * math.pi * 6) * 12 * (1 - _c.value);
          return Transform.translate(offset: Offset(x, 0), child: child);
        },
        child: widget.child,
      );
}

/// Gentle ambient float (for empty-state icons, illustrations).
class Floating extends StatelessWidget {
  const Floating({super.key, required this.child, this.distance = 6, this.period = const Duration(milliseconds: 2600)});
  final Widget child;
  final double distance;
  final Duration period;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return child
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: -distance / 2, end: distance / 2, duration: period ~/ 2, curve: Curves.easeInOutSine);
  }
}

// ───────────────────────── Success burst ─────────────────────────

/// Success, Expressive style: an accent shape unfolds from a circle into a
/// cookie on a spring while a fine check draws in, an outline shape blooms
/// behind it and small shapes drift away. Shown over everything.
void showSuccessBurst(BuildContext context, {Color? color}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null || Motion.reduced(context)) return;
  final t = context.t;
  final c = color ?? t.accent;
  HapticFeedback.mediumImpact();
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _SuccessBurst(color: c, on: AppTokens.onColor(c), onDone: () => entry.remove()));
  overlay.insert(entry);
}

class _SuccessBurst extends StatefulWidget {
  const _SuccessBurst({required this.color, required this.on, required this.onDone});
  final Color color;
  final Color on;
  final VoidCallback onDone;
  @override
  State<_SuccessBurst> createState() => _SuccessBurstState();
}

class _SuccessBurstState extends State<_SuccessBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward().whenComplete(widget.onDone);

  @override
  void initState() {
    super.initState();
    // Made now, not on first use: that could be in dispose(), which fails.
    _c;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final v = _c.value;
          double seg(double a, double b) => ((v - a) / (b - a)).clamp(0.0, 1.0);
          // 0–.45 unfold on a spring · .18–.5 check draws · .1–.75 bloom & shapes · .78–1 leave
          final unfold = const SpringCurve(damping: .55).transform(seg(0, .45));
          final check = Curves.easeOutCubic.transform(seg(.18, .5));
          final bloom = Curves.easeOutCubic.transform(seg(.1, .75));
          final leave = Curves.easeInCubic.transform(seg(.78, 1));
          final dim = (Curves.easeOut.transform(seg(0, .2)) * (1 - leave)).clamp(0.0, 1.0);
          return Stack(children: [
            Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: .18 * dim))),
            Center(
              child: Opacity(
                opacity: (1 - leave).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 1 - .12 * leave,
                  child: CustomPaint(
                    size: const Size.square(260),
                    painter: _SuccessPainter(color: widget.color, on: widget.on, unfold: unfold, check: check, bloom: bloom, spin: v),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _SuccessPainter extends CustomPainter {
  _SuccessPainter({required this.color, required this.on, required this.unfold, required this.check, required this.bloom, required this.spin});
  final Color color, on;
  final double unfold, check, bloom, spin;

  static const _bits = [ExpressiveShape.sunny, ExpressiveShape.cookie4, ExpressiveShape.flower, ExpressiveShape.pentagon];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = 48.0 * unfold;
    final light = Color.lerp(color, Colors.white, .45)!;

    // Outline shape blooming behind (ambient).
    final ringR = 56 + 62 * bloom;
    canvas.drawPath(
      ExpressiveShape.sunny.path(Rect.fromCircle(center: c, radius: ringR), rotation: -spin * 1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * (1 - bloom) + .5
        ..color = color.withValues(alpha: .55 * (1 - bloom)),
    );

    // Small shapes drifting out on gentle curves, turning and fading (secondary).
    for (var i = 0; i < 10; i++) {
      final a = i * 2 * math.pi / 10 + .3;
      final d = 62 + 66 * bloom + (i.isEven ? 8 : 0);
      final curve = math.sin(bloom * math.pi) * 10 * (i.isEven ? 1 : -1);
      final p = c + Offset(math.cos(a), math.sin(a)) * d + Offset(math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)) * curve;
      final s = (i.isEven ? 9.0 : 6.0) * (1 - bloom * .6);
      canvas.drawPath(
        _bits[i % _bits.length].path(Rect.fromCircle(center: p, radius: s), rotation: bloom * 3 + i),
        Paint()..color = (i % 3 == 0 ? light : color).withValues(alpha: (1 - bloom) * .95),
      );
    }

    if (r <= 0) return;
    final shapeRect = Rect.fromCircle(center: c, radius: r);
    final disc = ExpressiveShape.cookie9.path(shapeRect, amount: unfold.clamp(0.0, 1.2), rotation: spin * .8);

    // Soft glow, then the shape with a gentle gradient (primary).
    canvas.drawPath(disc.shift(const Offset(0, 8)), Paint()
      ..color = color.withValues(alpha: .35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    canvas.drawPath(
      disc,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [light, color])
            .createShader(shapeRect),
    );

    // Fine check that draws itself.
    final k = r / 48;
    final path = Path()
      ..moveTo(c.dx - 16 * k, c.dy + 1 * k)
      ..lineTo(c.dx - 5 * k, c.dy + 12 * k)
      ..lineTo(c.dx + 17 * k, c.dy - 11 * k);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * check),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5 * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = on,
    );
  }

  @override
  bool shouldRepaint(_SuccessPainter o) => o.unfold != unfold || o.check != check || o.bloom != bloom || o.spin != spin;
}

// ───────────────────────── Tab switching ─────────────────────────

/// Like [IndexedStack] (keeps every tab alive) but the incoming tab fades in
/// while rising slightly, so switching tabs feels continuous.
class FadeIndexedStack extends StatefulWidget {
  const FadeIndexedStack({super.key, required this.index, required this.children});
  final int index;
  final List<Widget> children;

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Motion.medium, value: 1);

  @override
  void didUpdateWidget(FadeIndexedStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !Motion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    // Made now, not on first use: that could be in dispose(), which fails.
    _c;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: Motion.emphasized);
    return AnimatedBuilder(
      animation: a,
      builder: (_, child) => Opacity(
        opacity: (.2 + .8 * a.value).clamp(0, 1),
        child: Transform.translate(offset: Offset(0, 12 * (1 - a.value)), child: child),
      ),
      // Hidden tabs: animations paused (and their screen tours wait until shown).
      child: IndexedStack(index: widget.index, children: [
        for (var i = 0; i < widget.children.length; i++) TickerMode(enabled: i == widget.index, child: widget.children[i]),
      ]),
    );
  }
}


/// The main tabs as pages you can swipe left and right between. Each page
/// keeps its state (scroll position, filters). Pages off screen have their
/// animations paused, so their screen tours wait until they're shown.
class SwipeTabs extends StatefulWidget {
  const SwipeTabs({super.key, required this.index, required this.onChanged, required this.children, this.swipe = true});
  final int index;

  /// False to stop swiping (e.g. while Home is being edited).
  final bool swipe;
  final ValueChanged<int> onChanged;
  final List<Widget> children;

  @override
  State<SwipeTabs> createState() => _SwipeTabsState();
}

class _SwipeTabsState extends State<SwipeTabs> {
  late final _pc = PageController(initialPage: widget.index);
  bool _moving = false; // a tap on the nav bar is moving the pages

  @override
  void didUpdateWidget(SwipeTabs old) {
    super.didUpdateWidget(old);
    final last = widget.children.length - 1;
    final target = widget.index.clamp(0, last < 0 ? 0 : last);
    if (!_pc.hasClients) return;
    final at = _pc.page?.round() ?? target;
    if (at == target) return;
    if ((at - target).abs() > 1 || Motion.reduced(context)) {
      _pc.jumpToPage(target);
    } else {
      _moving = true;
      _pc.animateToPage(target, duration: const Duration(milliseconds: 420), curve: Motion.emphasized).whenComplete(() => _moving = false);
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView(
        controller: _pc,
        physics: widget.swipe ? null : const NeverScrollableScrollPhysics(),
        onPageChanged: (i) {
          if (_moving) return;
          HapticFeedback.selectionClick();
          // This can fire mid-layout; tell the shell once the frame is done.
          if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) widget.onChanged(i);
            });
          } else {
            widget.onChanged(i);
          }
        },
        children: [
          for (var i = 0; i < widget.children.length; i++)
            _KeepAlive(
              child: AnimatedBuilder(
                animation: _pc,
                builder: (_, child) {
                  final page = _pc.hasClients && _pc.position.haveDimensions ? (_pc.page ?? widget.index.toDouble()) : widget.index.toDouble();
                  return TickerMode(enabled: (page - i).abs() < .999, child: child!);
                },
                child: widget.children[i],
              ),
            ),
        ],
      );
}

class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});
  final Widget child;
  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

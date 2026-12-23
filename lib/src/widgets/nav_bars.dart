import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../theme/ui_icons.dart';
import '../theme/ui_style.dart';
import '../widgets/glass.dart';
import '../widgets/app_menu.dart';

/// One tab in the bottom bar.
class NavEntry {
  const NavEntry(this.icon, this.label, {this.key});
  final IconData icon;
  final String label;
  final Key? key;
}

/// An action in the Liquid Glass "+" menu.
class NavAddAction {
  const NavAddAction(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

/// Height of the bar itself (without the phone's bottom inset).
const double kNavBarHeight = 66;

/// Width of the gap for the + button in the middle of the bar.
const double _kGap = 76;

/// The bottom bar in the chosen style (Appearance → Theme → Nav bar).
/// Every style has its own indicator, motion and touch feel.
class AppNavBar extends StatefulWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    this.gap = false,
    this.addActions = const [],
    this.style,
  });

  final List<NavEntry> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// Leave room in the middle for the + button.
  final bool gap;

  /// Liquid Glass lens only: the + button becomes a glass menu with these.
  final List<NavAddAction> addActions;

  /// For previews; defaults to the current theme's.
  final NavStyle? style;

  @override
  State<AppNavBar> createState() => _AppNavBarState();
}

class _AppNavBarState extends State<AppNavBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _duration, value: 1)..addListener(() => setState(() {}));
  double? _fromX; // where the indicator started (pixels)
  double? _lastX; // where it was drawn last frame

  // Dock: where the finger is.
  double? _touchX;
  int? _hover;

  NavStyle get _style => widget.style ?? UiStyle.current.nav;

  Duration get _duration => switch (_style) {
        NavStyle.drop => Motion.ms(560),
        NavStyle.bubble || NavStyle.curved => Motion.ms(620),
        NavStyle.line => Motion.ms(460),
        _ => Motion.ms(480),
      };

  @override
  void didUpdateWidget(AppNavBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _fromX = _lastX;
      _c.duration = _duration;
      _c.forward(from: 0);
    }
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

  void _select(int i) {
    if (i == widget.index) return;
    HapticFeedback.selectionClick();
    widget.onSelect(i);
  }

  // ── Geometry ──
  int get _n => widget.items.length;
  bool get _hasGap => widget.gap && _n.isEven;
  double _slotW(double w) => (w - (_hasGap ? _kGap : 0)) / _n;
  double _center(double w, int i) => _slotW(w) * i + _slotW(w) / 2 + (_hasGap && i >= _n ~/ 2 ? _kGap : 0);

  /// Progress through the move 0…1 (raw) and the indicator's x now.
  double get _t => _c.value;
  double _x(double w, Curve curve) {
    final to = _center(w, widget.index);
    final from = _fromX ?? to;
    final x = from + (to - from) * curve.transform(_t);
    _lastX = x;
    return x;
  }

  /// How far (in slots) the current move goes.
  double _dist(double w) => ((_center(w, widget.index) - (_fromX ?? _center(w, widget.index))).abs() / _slotW(w)).clamp(0, 3);

  /// The tabs, laid out in slots (with the + gap), each tappable.
  Widget _row(Widget Function(int i, bool sel) cell) => Row(children: [
        for (var i = 0; i < _n; i++) ...[
          if (_hasGap && i == _n ~/ 2) const SizedBox(width: _kGap),
          Expanded(
            child: KeyedSubtree(
              key: widget.items[i].key,
              child: Semantics(
                button: true,
                selected: i == widget.index,
                label: widget.items[i].label,
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _select(i), child: cell(i, i == widget.index)),
              ),
            ),
          ),
        ],
      ]);

  @override
  Widget build(BuildContext context) {
    return switch (_style) {
      NavStyle.notched || NavStyle.flat => _docked(context),
      NavStyle.floating => _float(context, _classicRow(context)),
      NavStyle.glass => _lens(context),
      NavStyle.pill => _pill(context),
      NavStyle.bubble => _bubble(context),
      NavStyle.curved => _curved(context),
      NavStyle.dock => _dock(context),
      NavStyle.drop => _drop(context),
      NavStyle.line => _line(context),
      NavStyle.spotlight => _spotlight(context),
      NavStyle.dot => _dot(context),
      NavStyle.island => _island(context),
      NavStyle.blocks => _blocks(context),
    };
  }

  // ── Shared pieces ──

  TextStyle _label(BuildContext context, bool sel, {Color? color}) {
    final t = context.t;
    return context.text.labelSmall!.copyWith(color: color ?? (sel ? t.ink : t.muted), fontWeight: sel ? FontWeight.w800 : FontWeight.w500);
  }

  Widget _icon(IconData icon, Color color, {double size = 24}) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color),
        duration: Motion.medium,
        builder: (_, c, _) => Icon(icon, color: c, size: size),
      );

  /// The classic tab: a pill springs wider under the chosen icon.
  Widget _classicRow(BuildContext context) {
    final t = context.t;
    return _row((i, sel) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: Motion.ms(520),
            curve: Motion.spring,
            padding: EdgeInsets.symmetric(horizontal: sel ? 20 : 12, vertical: 4),
            decoration: BoxDecoration(
              color: sel ? t.accent.withValues(alpha: .12) : Colors.transparent,
              borderRadius: BorderRadius.circular(UiStyle.current.corners.md + 4),
            ),
            child: AnimatedScale(
              scale: sel ? 1.12 : 1,
              duration: Motion.medium,
              curve: Motion.pop,
              child: _icon(widget.items[i].icon, sel ? t.accent : t.muted),
            ),
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(duration: Motion.medium, style: _label(context, sel), child: Text(widget.items[i].label, maxLines: 1)),
        ]));
  }

  /// Notched (Expressive) and flat (One UI, Pixel) bars, docked to the bottom.
  Widget _docked(BuildContext context) {
    final t = context.t;
    final flat = _style == NavStyle.flat;
    final brutal = UiStyle.current.card == CardStyle.brutal;
    return Container(
      decoration: flat ? BoxDecoration(border: Border(top: BorderSide(color: brutal ? t.ink : t.line, width: brutal ? 2 : 1))) : null,
      child: BottomAppBar(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: flat ? 0 : 12,
        shadowColor: Colors.black.withValues(alpha: .2),
        shape: widget.gap && !flat ? const CircularNotchedRectangle() : null,
        notchMargin: 8,
        height: 68,
        padding: EdgeInsets.zero,
        child: _classicRow(context),
      ),
    );
  }

  /// A floating bar (rounded, above the bottom edge). Glass when the theme's
  /// cards are glass.
  Widget _float(BuildContext context, Widget child, {double extraTop = 0, Color? color, bool clip = true, double side = 14, double? round}) {
    final t = context.t;
    final s = UiStyle.current;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final radius = round ?? AppTokens.rXl;
    final bar = SizedBox(height: kNavBarHeight, child: child);
    final Widget surface;
    if (s.card == CardStyle.glass && color == null) {
      surface = GlassSurface(radius: radius, strong: true, child: bar);
    } else {
      surface = Material(
        color: color ?? t.surface,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: .25),
        clipBehavior: clip ? Clip.antiAlias : Clip.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: s.card == CardStyle.brutal ? BorderSide(color: t.ink, width: 2) : BorderSide.none,
        ),
        child: bar,
      );
    }
    return Padding(padding: EdgeInsets.fromLTRB(side, extraTop, side, bottom + 10), child: surface);
  }

  // ── Island ──
  Widget _island(BuildContext context) {
    final t = context.t;
    // As small as it can be: about 58 for each tab, plus the gap for +.
    final want = 58.0 * _n + (_hasGap ? _kGap : 0);
    return LayoutBuilder(
      builder: (context, box) => _float(
        context,
        side: math.max(14, (box.maxWidth - want) / 2),
        round: 99,
        LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth, x = _x(w, Motion.spring);
          return Stack(children: [
            Positioned(
              left: x - 23,
              top: (kNavBarHeight - 46) / 2,
              width: 46,
              height: 46,
              child: DecoratedBox(decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle)),
            ),
            _row((i, sel) => Center(child: _icon(widget.items[i].icon, sel ? t.onAccent : t.muted))),
          ]);
        }),
      ),
    );
  }

  // ── Blocks ──
  Widget _blocks(BuildContext context) {
    final t = context.t;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final thick = UiStyle.current.card == CardStyle.brutal ? 2.0 : 1.0;
    return Container(
      decoration: BoxDecoration(color: t.surface.withValues(alpha: 1), border: Border(top: BorderSide(color: t.line, width: thick))),
      padding: EdgeInsets.only(bottom: bottom),
      height: kNavBarHeight + bottom + thick,
      child: _row((i, sel) => AnimatedContainer(
            duration: Motion.quick,
            color: sel ? t.accent : t.accent.withValues(alpha: 0),
            alignment: Alignment.center,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _icon(widget.items[i].icon, sel ? t.onAccent : t.muted),
              const SizedBox(height: 3),
              Text(widget.items[i].label, maxLines: 1, style: _label(context, sel, color: sel ? t.onAccent : t.muted)),
            ]),
          )),
    );
  }

  // ── Liquid Glass lens (iOS 26) ──
  Widget _lens(BuildContext context) {
    final t = context.t;
    final add = widget.addActions;
    return GlassTabBar.bottom(
      tabs: [for (final e in widget.items) GlassTab(icon: Icon(e.icon), label: e.label)],
      selectedIndex: widget.index,
      onTabSelected: _select,
      selectedIconColor: t.accent,
      selectedLabelColor: t.accent,
      unselectedIconColor: t.ink.withValues(alpha: .75),
      unselectedLabelColor: t.ink.withValues(alpha: .75),
      labelFontSize: 10.5,
      indicatorColor: t.ink.withValues(alpha: .12),
      extraButton: add.isEmpty
          ? null
          : GlassTabBarExtraButton(
              icon: Icon(UiIcons.add, size: 30, color: t.accent),
              label: 'Add',
              // Our own glass menu: a real pop-up, so Back closes it.
              onTap: () async {
                final size = MediaQuery.sizeOf(context);
                final bottom = MediaQuery.viewPaddingOf(context).bottom;
                final anchor = Rect.fromLTWH(size.width - 86, size.height - bottom - 92, 72, 72);
                final i = await showGlassMenu<int>(context, anchor: anchor, items: [
                  for (final (k, a) in add.indexed) (k, a.label, Icon(a.icon)),
                ]);
                if (i != null) {
                  HapticFeedback.lightImpact();
                  add[i].onTap();
                }
              },
            ),
    );
  }

  // ── Sliding pill ──
  Widget _pill(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final x = _x(w, Motion.spring);
        final stretch = 1 + .22 * math.sin(math.pi * _t) * math.min(1, _dist(w));
        final pw = (_slotW(w) - 8) * stretch;
        return Stack(children: [
          Positioned(
            left: x - pw / 2,
            top: 8,
            width: pw,
            height: kNavBarHeight - 16,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.accent,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [BoxShadow(color: t.accent.withValues(alpha: .35), blurRadius: 14, offset: const Offset(0, 5))],
              ),
            ),
          ),
          _row((i, sel) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                _icon(widget.items[i].icon, sel ? t.onAccent : t.muted, size: sel ? 21 : 24),
                AnimatedSize(
                  duration: Motion.medium,
                  curve: Motion.spring,
                  child: sel
                      ? Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(widget.items[i].label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: _label(context, true, color: t.onAccent)),
                        )
                      : const SizedBox(width: 0, height: 0),
                ),
              ])),
        ]);
      }),
    );
  }

  // ── Morphing bubble ──
  Widget _bubble(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final x = _x(w, Curves.easeOutBack);
        final m = math.sin(math.pi * _t) * math.min(1, _dist(w));
        const d = 46.0;
        final bw = d * (1 + .9 * m);
        final bh = d * (1 - .22 * m);
        return Stack(children: [
          Positioned(
            left: x - bw / 2,
            top: (kNavBarHeight - bh) / 2,
            width: bw,
            height: bh,
            child: DecoratedBox(decoration: BoxDecoration(color: t.accent.withValues(alpha: .16), borderRadius: BorderRadius.circular(99))),
          ),
          _row((i, sel) => Center(
                child: AnimatedScale(
                  scale: sel ? 1.18 : 1,
                  duration: Motion.medium,
                  curve: Motion.pop,
                  child: _icon(widget.items[i].icon, sel ? t.accent : t.muted),
                ),
              )),
        ]);
      }),
    );
  }

  // ── Curved dip: the bar dips and the chosen icon floats up in a circle ──
  Widget _curved(BuildContext context) {
    final t = context.t;
    final s = UiStyle.current;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    const lift = 26.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottom + 10),
      child: SizedBox(
        height: kNavBarHeight + lift,
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          final x = _x(w, Motion.spring);
          final pop = Curves.easeOutBack.transform(_t);
          return Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              top: lift,
              child: CustomPaint(
                painter: _DipPainter(
                  x: x,
                  color: t.surface,
                  radius: AppTokens.rXl,
                  border: s.card == CardStyle.brutal ? t.ink : null,
                ),
              ),
            ),
            Positioned.fill(
              top: lift,
              child: _row((i, sel) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedOpacity(opacity: sel ? 0 : 1, duration: Motion.quick, child: _icon(widget.items[i].icon, t.muted)),
                    const SizedBox(height: 3),
                    AnimatedDefaultTextStyle(
                      duration: Motion.medium,
                      style: _label(context, sel, color: sel ? t.accent : t.muted),
                      child: Text(widget.items[i].label, maxLines: 1),
                    ),
                  ])),
            ),
            // The floating circle.
            Positioned(
              left: x - 26,
              top: lift - 22 + (1 - pop) * 14,
              child: IgnorePointer(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: t.accent,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: t.accent.withValues(alpha: .4), blurRadius: 14, offset: const Offset(0, 6))],
                  ),
                  child: Transform.scale(scale: .7 + .3 * pop, child: Icon(widget.items[widget.index].icon, color: t.onAccent)),
                ),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  // ── Magnifying dock ──
  Widget _dock(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      clip: false,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        int nearest(double px) {
          var best = 0;
          for (var i = 1; i < _n; i++) {
            if ((_center(w, i) - px).abs() < (_center(w, best) - px).abs()) best = i;
          }
          return best;
        }

        return Listener(
          onPointerDown: (e) => setState(() {
            _touchX = e.localPosition.dx;
            _hover = nearest(_touchX!);
          }),
          onPointerMove: (e) {
            final h = nearest(e.localPosition.dx);
            if (h != _hover) HapticFeedback.selectionClick();
            setState(() {
              _touchX = e.localPosition.dx;
              _hover = h;
            });
          },
          onPointerUp: (e) {
            // Slide across and lift your finger to choose.
            final h = nearest(e.localPosition.dx);
            setState(() => _touchX = _hover = null);
            _select(h);
          },
          onPointerCancel: (_) => setState(() => _touchX = _hover = null),
          child: _row((i, sel) {
            final d = _touchX == null ? 99.0 : (_center(w, i) - _touchX!) / 54;
            final mag = _touchX == null ? 0.0 : math.exp(-d * d);
            return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              // Grows and lifts under the finger; eases back when you let go.
              TweenAnimationBuilder<double>(
                tween: Tween(end: mag),
                duration: _touchX == null ? Motion.medium : Motion.ms(90),
                curve: Curves.easeOutCubic,
                builder: (_, m, child) => Transform.translate(
                  offset: Offset(0, -m * 16),
                  child: Transform.scale(scale: 1 + m * .6, alignment: Alignment.bottomCenter, child: child),
                ),
                child: _icon(widget.items[i].icon, sel ? t.accent : t.ink.withValues(alpha: .8), size: 26),
              ),
              const SizedBox(height: 5),
              AnimatedScale(
                scale: sel ? 1 : 0,
                duration: Motion.medium,
                curve: Motion.pop,
                child: Container(width: 6, height: 6, decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle)),
              ),
            ]);
          }),
        );
      }),
    );
  }

  // ── Bouncing ball ──
  Widget _drop(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final x = _x(w, Curves.easeInOutCubic);
        final arc = math.sin(math.pi * _t) * (18 + 10 * math.min(1, _dist(w)));
        // The icon bounces as the ball lands.
        final land = _t > .82 ? math.sin((_t - .82) / .18 * math.pi) : 0.0;
        return Stack(children: [
          _row((i, sel) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Transform.translate(
                  offset: Offset(0, sel ? land * 4 : 0),
                  child: Transform.scale(
                    scale: sel ? 1.1 + land * .12 : 1,
                    child: _icon(widget.items[i].icon, sel ? t.accent : t.muted),
                  ),
                ),
                const SizedBox(height: 16),
              ])),
          Positioned(
            left: x - 5,
            top: kNavBarHeight - 20 - arc,
            child: IgnorePointer(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle))),
          ),
        ]);
      }),
    );
  }

  // ── Stretchy line (a worm moves its front first, then its back) ──
  Widget _line(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final to = _center(w, widget.index);
        final from = _fromX ?? to;
        final half = _slotW(w) * .28;
        final right = to >= from;
        final front = from + (to - from) * Curves.easeOutCubic.transform(_t);
        final back = from + (to - from) * Curves.easeInCubic.transform(_t);
        _lastX = from + (to - from) * Curves.easeInOut.transform(_t);
        final l = (right ? back : front) - half;
        final r = (right ? front : back) + half;
        return Stack(children: [
          Positioned(
            left: l,
            width: r - l,
            top: 0,
            height: 4,
            child: DecoratedBox(decoration: BoxDecoration(color: t.accent, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)))),
          ),
          _row((i, sel) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                _icon(widget.items[i].icon, sel ? t.accent : t.muted),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(duration: Motion.medium, style: _label(context, sel, color: sel ? t.accent : t.muted), child: Text(widget.items[i].label, maxLines: 1)),
              ])),
        ]);
      }),
    );
  }

  // ── Spotlight ──
  Widget _spotlight(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final x = _x(w, Motion.spring);
        final flicker = 1 - .35 * math.sin(math.pi * _t);
        return Stack(children: [
          Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _BeamPainter(x: x, color: t.accent, strength: flicker)))),
          _row((i, sel) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                AnimatedScale(scale: sel ? 1.1 : 1, duration: Motion.medium, curve: Motion.pop, child: _icon(widget.items[i].icon, sel ? t.accent : t.muted)),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(duration: Motion.medium, style: _label(context, sel, color: sel ? t.ink : t.muted), child: Text(widget.items[i].label, maxLines: 1)),
              ])),
        ]);
      }),
    );
  }

  // ── Dot ──
  Widget _dot(BuildContext context) {
    final t = context.t;
    return _float(
      context,
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final x = _x(w, Motion.spring);
        final stretch = 1 + 2.2 * math.sin(math.pi * _t) * math.min(1, _dist(w));
        return Stack(children: [
          _row((i, sel) => Center(
                child: AnimatedScale(
                  scale: sel ? 1.15 : 1,
                  duration: Motion.medium,
                  curve: Motion.pop,
                  child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _icon(widget.items[i].icon, sel ? t.ink : t.muted)),
                ),
              )),
          Positioned(
            left: x - 3 * stretch,
            top: kNavBarHeight / 2 + 12,
            width: 6 * stretch,
            height: 6,
            child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(3)))),
          ),
        ]);
      }),
    );
  }
}

/// A rounded bar whose top edge dips smoothly around [x].
class _DipPainter extends CustomPainter {
  _DipPainter({required this.x, required this.color, required this.radius, this.border});
  final double x;
  final Color color;
  final double radius;
  final Color? border;

  Path _path(Size size) {
    final r = math.min(radius, size.height / 2);
    const dipW = 38.0, depth = 28.0, ease = 10.0;
    final cx = x.clamp(dipW, size.width - dipW);
    // Near an edge the dip eats into the top corner instead of pushing aside.
    final rl = math.min(r, math.max(0.0, cx - dipW - ease));
    final rr = math.min(r, math.max(0.0, size.width - (cx + dipW + ease)));
    return Path()
      ..moveTo(0, rl)
      ..quadraticBezierTo(0, 0, rl, 0)
      ..lineTo(math.max(rl, cx - dipW - ease), 0)
      ..cubicTo(cx - dipW + 6, 0, cx - dipW + 4, depth, cx, depth)
      ..cubicTo(cx + dipW - 4, depth, cx + dipW - 6, 0, math.min(size.width - rr, cx + dipW + ease), 0)
      ..lineTo(size.width - rr, 0)
      ..quadraticBezierTo(size.width, 0, size.width, rr)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = _path(size);
    canvas.drawShadow(p, Colors.black.withValues(alpha: .5), 8, false);
    canvas.drawPath(p, Paint()..color = color);
    if (border != null) {
      canvas.drawPath(p, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = border!);
    }
  }

  @override
  bool shouldRepaint(_DipPainter old) => old.x != x || old.color != color || old.radius != radius || old.border != border;
}

/// A lamp at the top of the bar and a soft beam of light shining down.
class _BeamPainter extends CustomPainter {
  _BeamPainter({required this.x, required this.color, required this.strength});
  final double x;
  final Color color;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 18.0, bottom = 34.0;
    final beam = Path()
      ..moveTo(x - top, 0)
      ..lineTo(x + top, 0)
      ..lineTo(x + bottom, size.height)
      ..lineTo(x - bottom, size.height)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .32 * strength), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 1.5), width: top * 2, height: 3), const Radius.circular(2)),
      Paint()..color = color.withValues(alpha: strength),
    );
  }

  @override
  bool shouldRepaint(_BeamPainter old) => old.x != x || old.color != color || old.strength != strength;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../theme/ui_icons.dart';
import '../theme/ui_style.dart';
import 'common.dart';
import 'glass.dart';

// Ready-made pieces that follow the theme. Added in 2.0.

/// The meaning of a tag or message; each has its own colour.
enum Tone {
  neutral,
  accent,
  success,
  warning,
  danger,
  info;

  Color color(AppTokens t) => switch (this) {
        neutral => t.muted,
        accent => t.accent,
        success => t.credit,
        warning => t.warning,
        danger => t.debit,
        info => t.transfer,
      };
}

BorderRadius _round(double r) => BorderRadius.circular(r);

/// Smaller corners for tags and little boxes; fully round in round themes.
double get _tagRadius => UiStyle.current.corners.md >= 14 ? 99 : AppTokens.rSm;

/// A small label: "New", "Paid", "3 left".
class AppTag extends StatelessWidget {
  const AppTag(this.text, {super.key, this.tone = Tone.neutral, this.icon, this.filled = false, this.onRemove});
  final String text;
  final Tone tone;
  final IconData? icon;
  final bool filled;

  /// Shows a small × that calls this.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = tone.color(t);
    final ink = filled ? AppTokens.onColor(c) : readableOn(c, t.bg);
    return Container(
      padding: EdgeInsets.fromLTRB(9, 4, onRemove == null ? 9 : 5, 4),
      decoration: BoxDecoration(
        color: filled ? c : c.withValues(alpha: .13),
        borderRadius: _round(_tagRadius),
        border: UiStyle.current.card == CardStyle.brutal ? Border.all(color: t.ink, width: 1.5) : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: ink), const SizedBox(width: 5)],
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelMedium?.copyWith(color: ink, fontWeight: FontWeight.w700))),
        if (onRemove != null)
          Semantics(
            button: true,
            label: 'Remove $text',
            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onRemove, child: Padding(padding: const EdgeInsets.only(left: 4), child: Icon(UiIcons.close, size: 16, color: ink))),
          ),
      ]),
    );
  }
}

/// A number on a small round badge, on top of [child]. Zero hides it.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.child, this.tone = Tone.danger});
  final int count;
  final Widget child;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = tone.color(context.t);
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: c,
      textColor: AppTokens.onColor(c),
      label: Text(count > 99 ? '99+' : '$count', softWrap: false, overflow: TextOverflow.visible),
      child: child,
    );
  }
}

/// A message inside a screen: good news, a warning, a problem.
class AppAlert extends StatelessWidget {
  const AppAlert({super.key, required this.title, this.message, this.tone = Tone.info, this.icon, this.action, this.onAction, this.onClose});
  final String title;
  final String? message;
  final Tone tone;
  final IconData? icon;
  final String? action;
  final VoidCallback? onAction, onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = readableOn(tone.color(t), t.bg);
    final sign = icon ??
        switch (tone) {
          Tone.success => UiIcons.check_circle,
          Tone.warning => UiIcons.warning_amber,
          Tone.danger => UiIcons.error_outline,
          _ => UiIcons.info_outline,
        };
    return Container(
      padding: EdgeInsets.fromLTRB(14, 14, onClose == null ? 14 : 4, 14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .10),
        borderRadius: _round(AppTokens.rMd),
        border: Border.all(color: UiStyle.current.card == CardStyle.brutal ? t.ink : c.withValues(alpha: .35), width: UiStyle.current.card == CardStyle.brutal ? 2 : 1),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(sign, size: 22, color: c),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            if (message != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(message!, style: context.text.bodySmall)),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: InkWell(onTap: onAction, child: Text(action!, style: context.text.labelLarge?.copyWith(color: c, fontWeight: FontWeight.w800))),
              ),
          ]),
        ),
        if (onClose != null) IconButton(tooltip: 'Close', visualDensity: VisualDensity.compact, onPressed: onClose, icon: Icon(UiIcons.close, size: 18)),
      ]),
    );
  }
}

/// How a button of [AppButton] looks.
enum AppButtonKind { primary, tonal, outline, ghost, danger }

/// A button that can show that it is busy. It is only as wide as its words;
/// with [wide], as wide as it can be.
class AppButton extends StatelessWidget {
  const AppButton(this.label, {super.key, required this.onPressed, this.icon, this.kind = AppButtonKind.primary, this.busy = false, this.wide = false, this.small = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonKind kind;
  final bool busy, wide, small;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final size = Size(wide ? double.infinity : 64, small ? 40 : 50);
    final pad = EdgeInsets.symmetric(horizontal: small ? 14 : 20);
    final type = small ? context.text.labelLarge : null;
    final soft = readableOn(t.accent, t.bg);
    final child = Row(mainAxisSize: MainAxisSize.min, children: [
      if (busy) ...[
        Builder(builder: (context) => SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: DefaultTextStyle.of(context).style.color))),
        const SizedBox(width: 10),
      ] else if (icon != null) ...[
        Icon(icon, size: small ? 18 : 20),
        const SizedBox(width: 8),
      ],
      Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]);
    final tap = busy ? null : onPressed;
    return switch (kind) {
      AppButtonKind.primary => FilledButton(style: FilledButton.styleFrom(minimumSize: size, padding: pad, textStyle: type), onPressed: tap, child: child),
      AppButtonKind.tonal => FilledButton(
          style: FilledButton.styleFrom(minimumSize: size, padding: pad, textStyle: type, backgroundColor: t.accent.withValues(alpha: .15), foregroundColor: soft, elevation: 0, side: BorderSide.none),
          onPressed: tap,
          child: child,
        ),
      AppButtonKind.outline => OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: size, padding: pad, textStyle: type), onPressed: tap, child: child),
      AppButtonKind.ghost => TextButton(style: TextButton.styleFrom(minimumSize: size, padding: pad, foregroundColor: soft, side: BorderSide.none), onPressed: tap, child: child),
      AppButtonKind.danger => FilledButton(
          style: FilledButton.styleFrom(minimumSize: size, padding: pad, textStyle: type, backgroundColor: t.debit, foregroundColor: AppTokens.onColor(t.debit), side: BorderSide.none),
          onPressed: tap,
          child: child,
        ),
    };
  }
}

/// One figure with its name, and how it changed.
class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.label, required this.value, this.icon, this.change, this.goodWhenUp = true, this.trend, this.onTap});
  final String label, value;
  final IconData? icon;

  /// Change in percent, e.g. 12.5 or -3.
  final double? change;
  final bool goodWhenUp;

  /// Draws a small line of these values below.
  final List<double>? trend;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final up = (change ?? 0) >= 0;
    final c = change == null ? t.accent : (up == goodWhenUp ? t.credit : t.debit);
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          if (icon != null) ...[SymbolBadge(icon: icon!, color: t.accent, size: 32), const SizedBox(width: 10)],
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodySmall)),
        ]),
        const SizedBox(height: 10),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: context.text.headlineSmall)),
        if (change != null)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(up ? UiIcons.trending_up : UiIcons.trending_down, size: 16, color: c),
            const SizedBox(width: 4),
            Text('${change!.abs().toStringAsFixed(change! % 1 == 0 ? 0 : 1)}%', style: context.text.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w700)),
          ]),
        if (trend != null) Padding(padding: const EdgeInsets.only(top: 10), child: Sparkline(trend!, color: c, height: 30)),
      ]),
    );
  }
}

/// A small line chart without axes.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key, this.color, this.height = 36, this.fill = true});
  final List<double> values;
  final Color? color;
  final double height;
  final bool fill;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.ms(700),
        curve: Motion.standard,
        builder: (_, k, _) => CustomPaint(size: Size(double.infinity, height), painter: _Spark(values, color ?? context.t.accent, k, fill)),
      );
}

class _Spark extends CustomPainter {
  const _Spark(this.values, this.color, this.shown, this.fill);
  final List<double> values;
  final Color color;
  final double shown;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final span = high == low ? 1 : high - low;
    Offset at(int i) => Offset(size.width * i / (values.length - 1), 3 + (size.height - 6) * (1 - (values[i] - low) / span));
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = at(i - 1), b = at(i), mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(-3, 0, (size.width + 6) * shown, size.height));
    if (fill) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: .25), color.withValues(alpha: 0)]).createShader(Offset.zero & size));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Spark o) => o.values != values || o.color != color || o.shown != shown;
}

/// Progress as a ring, with [child] (or the percentage) in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing(this.value, {super.key, this.size = 72, this.color, this.child});

  /// 0 … 1.
  final double value;
  final double size;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.t.accent;
    final stroke = size * switch (UiStyle.current.progress) { ProgressStyle.thin => .05, ProgressStyle.chunky => .17, _ => .11 };
    return Semantics(
      value: '${(value * 100).round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: Motion.ms(800),
        curve: Motion.standard,
        builder: (context, v, inside) => SizedBox.square(
          dimension: size,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: CustomPaint(painter: _Ring(v, c, stroke, square: UiStyle.current.progress == ProgressStyle.square))),
            inside ?? Text('${(v * 100).round()}%', style: context.text.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
          ]),
        ),
        child: child,
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.value, this.color, this.stroke, {required this.square});
  final double value, stroke;
  final Color color;
  final bool square;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(stroke / 2);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = color.withValues(alpha: .17);
    canvas.drawArc(box, 0, 2 * math.pi, false, pen);
    if (value <= 0) return;
    canvas.drawArc(
      box,
      -math.pi / 2,
      2 * math.pi * value,
      false,
      pen
        ..color = color
        ..strokeCap = square ? StrokeCap.butt : StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Ring o) => o.value != value || o.color != color || o.stroke != stroke || o.square != square;
}

/// − 3 + for small numbers.
class NumberStepper extends StatelessWidget {
  const NumberStepper({super.key, required this.value, required this.onChanged, this.min = 0, this.max = 99, this.label});
  final int value, min, max;
  final ValueChanged<int> onChanged;

  /// Read out before the number.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    Widget key(IconData icon, String tip, int to) => IconButton(
          tooltip: tip,
          // The box around the stepper is outline enough.
          style: IconButton.styleFrom(side: BorderSide.none, backgroundColor: Colors.transparent),
          onPressed: to < min || to > max
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onChanged(to);
                },
          icon: Icon(icon, size: 20),
        );
    return Semantics(
      label: label,
      value: '$value',
      child: DecoratedBox(
        decoration: BoxDecoration(color: t.surfaceAlt, borderRadius: _round(UiStyle.current.corners.md >= 14 ? 99 : AppTokens.rMd), border: Border.all(color: t.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          key(UiIcons.remove, 'Less', value - 1),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 34),
            child: AnimatedSwitcher(
              duration: Motion.quick,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
              child: Text('$value', key: ValueKey(value), textAlign: TextAlign.center, style: context.text.titleMedium),
            ),
          ),
          key(UiIcons.add, 'More', value + 1),
        ]),
      ),
    );
  }
}

/// Stars from 1 to [max]. Without [onChanged] it only shows.
class RatingBar extends StatelessWidget {
  const RatingBar({super.key, required this.value, this.onChanged, this.max = 5, this.size = 30});
  final int value, max;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= max; i++)
          Semantics(
            button: onChanged != null,
            selected: i <= value,
            label: '$i of $max',
            child: GestureDetector(
              onTap: onChanged == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onChanged!(i);
                    },
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: AnimatedScale(
                  scale: i <= value ? 1 : .86,
                  duration: Motion.medium,
                  curve: Motion.bounce,
                  child: Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: i <= value ? context.t.warning : context.t.muted),
                ),
              ),
            ),
          ),
      ]);
}

/// Where someone is in a few steps, e.g. 2 of 4.
class StepsBar extends StatelessWidget {
  const StepsBar({super.key, required this.steps, required this.current});
  final List<String> steps;

  /// 0 = the first one. As many as there are [steps]: all done.
  final int current;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (i, name) in steps.indexed)
        Expanded(
          child: Column(children: [
            Row(children: [
              Expanded(child: Container(height: 2, color: i == 0 ? Colors.transparent : (i <= current ? t.accent : t.line))),
              AnimatedContainer(
                duration: Motion.medium,
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: ShapeDecoration(color: i <= current ? t.accent : t.surfaceAlt, shape: const ExpressiveShapeBorder(ExpressiveShape.cookie9)),
                child: i < current
                    ? Icon(UiIcons.check, size: 16, color: t.onAccent)
                    : Text('${i + 1}', style: context.text.labelMedium?.copyWith(color: i <= current ? t.onAccent : t.muted, fontWeight: FontWeight.w800)),
              ),
              Expanded(child: Container(height: 2, color: i == steps.length - 1 ? Colors.transparent : (i < current ? t.accent : t.line))),
            ]),
            const SizedBox(height: 6),
            Text(name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: context.text.labelSmall?.copyWith(color: i == current ? t.ink : t.muted)),
          ]),
        ),
    ]);
  }
}

/// One moment in a history, joined to the next by a line.
class TimelineTile extends StatelessWidget {
  const TimelineTile({super.key, required this.title, this.subtitle, this.time, this.icon, this.tone = Tone.accent, this.last = false});
  final String title;
  final String? subtitle, time;
  final IconData? icon;
  final Tone tone;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          icon == null
              ? Container(width: 14, height: 14, margin: const EdgeInsets.fromLTRB(10, 4, 10, 4), decoration: BoxDecoration(color: tone.color(t), shape: BoxShape.circle))
              : SymbolBadge(icon: icon!, color: tone.color(t), size: 34),
          if (!last) Expanded(child: Container(width: 2, color: t.line)),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 18, top: icon == null ? 0 : 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(title, style: context.text.titleSmall)),
                if (time != null) Text(time!, style: context.text.labelSmall?.copyWith(color: t.muted)),
              ]),
              if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// A heading that opens and closes what is below it.
class AppAccordion extends StatefulWidget {
  const AppAccordion({super.key, required this.title, required this.child, this.icon, this.open = false});
  final String title;
  final Widget child;
  final IconData? icon;
  final bool open;
  @override
  State<AppAccordion> createState() => _AppAccordionState();
}

class _AppAccordionState extends State<AppAccordion> {
  late bool _open = widget.open;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            borderRadius: _round(AppTokens.rLg),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                if (widget.icon != null) ...[SymbolBadge(icon: widget.icon!, color: t.accent, size: 34), const SizedBox(width: 12)],
                Expanded(child: Text(widget.title, style: context.text.titleSmall)),
                AnimatedRotation(turns: _open ? .5 : 0, duration: Motion.medium, curve: Motion.spring, child: Icon(UiIcons.expand_more, color: t.muted)),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.medium,
          curve: Motion.emphasized,
          alignment: Alignment.topCenter,
          child: _open ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: widget.child) : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

/// A search field with a clear button.
class SearchBox extends StatefulWidget {
  const SearchBox({super.key, required this.onChanged, this.hint = 'Search', this.controller});
  final ValueChanged<String> onChanged;
  final String hint;
  final TextEditingController? controller;
  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  late final _own = widget.controller == null ? TextEditingController() : null;
  TextEditingController get _c => widget.controller ?? _own!;

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _c,
        builder: (context, v, _) => TextField(
          controller: _c,
          textInputAction: TextInputAction.search,
          onChanged: widget.onChanged,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: Icon(UiIcons.search),
            suffixIcon: v.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: Icon(UiIcons.close),
                    onPressed: () {
                      _c.clear();
                      widget.onChanged('');
                    },
                  ),
          ),
        ),
      );
}

/// Grey boxes that shimmer while something loads.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width = double.infinity, this.height = 14, this.radius});
  final double width, height;
  final double? radius;

  /// A list row: a badge and two lines.
  static Widget row() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Skeleton(width: 42, height: 42),
          SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Skeleton(width: 170), SizedBox(height: 8), Skeleton(width: 110, height: 11)])),
        ]),
      );

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
    final base = t.ink.withValues(alpha: .08), light = t.ink.withValues(alpha: .03);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: _round(widget.radius ?? math.min(AppTokens.rSm, widget.height / 2)),
            gradient: LinearGradient(begin: Alignment(-3 + 4 * _c.value, 0), end: Alignment(-1 + 4 * _c.value, 0), colors: [base, light, base]),
          ),
        ),
      ),
    );
  }
}

/// Round pictures or initials, overlapping; more than [max] become "+3".
class AvatarGroup extends StatelessWidget {
  const AvatarGroup(this.names, {super.key, this.size = 36, this.max = 4});
  final List<String> names;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final shown = names.take(max).toList(), more = names.length - shown.length;
    final all = [for (final n in shown) n.trim().isEmpty ? '?' : n.trim().characters.first.toUpperCase(), if (more > 0) '+$more'];
    final step = size * .72;
    return Semantics(
      label: names.join(', '),
      excludeSemantics: true,
      child: SizedBox(
        width: size + step * (all.length - 1),
        height: size,
        child: Stack(children: [
          for (final (i, s) in all.indexed)
            Positioned(
              left: i * step,
              child: Builder(builder: (context) {
                final extra = more > 0 && i == all.length - 1;
                final h = HSLColor.fromColor(AppTokens.isMono(t.accent) || HSLColor.fromColor(t.accent).saturation < .1 ? const Color(0xFF5B7CFA) : t.accent);
                final c = extra ? t.surfaceAlt.withValues(alpha: 1) : h.withHue((h.hue + i * 47) % 360).withLightness(.45).toColor();
                return Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: t.surface.withValues(alpha: 1), width: 2)),
                  child: Text(s, style: context.text.labelMedium?.copyWith(color: extra ? t.ink : AppTokens.onColor(c), fontWeight: FontWeight.w800)),
                );
              }),
            ),
        ]),
      ),
    );
  }
}

/// Dots under pages; the current one is stretched.
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});
  final int count, index;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Semantics(
      label: '${index + 1} of $count',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: Motion.medium,
            curve: Motion.springFast,
            width: i == index ? 24 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: i == index ? t.accent : t.ink.withValues(alpha: .18), borderRadius: _round(99)),
          ),
      ]),
    );
  }
}

/// A big choice with a picture and a few words, like a plan or a mode.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({super.key, required this.title, this.subtitle, this.icon, required this.selected, required this.onTap, this.trailing});
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final r = _round(AppTokens.rMd);
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.quick,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: selected ? t.accent.withValues(alpha: .10) : t.surface, borderRadius: r, border: Border.all(color: selected ? readableOn(t.accent, t.bg) : t.line, width: 1.6)),
          child: Row(children: [
            if (icon != null) ...[SymbolBadge(icon: icon!, color: t.accent, size: 38, filled: selected), const SizedBox(width: 12)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.text.titleSmall),
                if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
              ]),
            ),
            const SizedBox(width: 8),
            trailing ?? Icon(selected ? UiIcons.radio_button_checked : UiIcons.radio_button_off, color: selected ? readableOn(t.accent, t.bg) : t.muted),
          ]),
        ),
      ),
    );
  }
}

/// A bar of actions that floats at the bottom, e.g. while things are selected.
class FloatingToolbar extends StatelessWidget {
  const FloatingToolbar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final row = Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), child: Row(mainAxisSize: MainAxisSize.min, children: children));
    if (UiStyle.current.usesGlass) return GlassSurface(radius: 99, strong: true, child: row);
    final brutal = UiStyle.current.card == CardStyle.brutal;
    return Material(
      color: t.surface,
      elevation: brutal ? 0 : 8,
      shadowColor: Colors.black.withValues(alpha: .3),
      shape: RoundedRectangleBorder(borderRadius: _round(UiStyle.current.corners.md >= 14 ? 99 : AppTokens.rMd), side: BorderSide(color: brutal ? t.ink : t.line, width: brutal ? 2 : 1)),
      child: row,
    );
  }
}

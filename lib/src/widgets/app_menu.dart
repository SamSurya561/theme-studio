import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../theme/ui_style.dart';
import 'expressive.dart' show SpringCurve;
import 'glass.dart';

/// A drop-in for [PopupMenuButton]. In glass themes the menu is a frosted
/// glass panel that grows out of the button (like Apple's pull-down menus);
/// it is a real pop-up, so Back and tapping outside close it.
/// Menu items are [PopupMenuItem]s whose child is a Text or a ListTile.
class AppPopupMenu<T> extends StatelessWidget {
  const AppPopupMenu({super.key, required this.itemBuilder, this.onSelected, this.icon, this.child, this.initialValue, this.tooltip});
  final PopupMenuItemBuilder<T> itemBuilder;
  final PopupMenuItemSelected<T>? onSelected;
  final Widget? icon;
  final Widget? child;
  final T? initialValue;
  final String? tooltip;

  static (String, Widget?) _describe(Widget? w) {
    if (w is Text) return (w.data ?? '', null);
    if (w is ListTile) return (w.title is Text ? (w.title as Text).data ?? '' : '', w.leading);
    return ('', null);
  }

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final entries = itemBuilder(context).whereType<PopupMenuItem<T>>().toList();
    HapticFeedback.selectionClick();
    final picked = await Navigator.of(context).push<T>(_GlassMenuRoute<T>(
      anchor: anchor,
      items: [for (final e in entries) (e.value as T, _describe(e.child).$1, _describe(e.child).$2, e.value == initialValue)],
    ));
    if (picked != null) onSelected?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (!UiStyle.current.usesGlass) {
      return PopupMenuButton<T>(itemBuilder: itemBuilder, onSelected: onSelected, icon: icon, initialValue: initialValue, tooltip: tooltip, child: child);
    }
    return Builder(
      builder: (ctx) => child != null
          ? InkWell(borderRadius: BorderRadius.circular(12), onTap: () => _open(ctx), child: child)
          : IconButton(tooltip: tooltip, icon: icon ?? const Icon(Icons.more_vert_rounded), onPressed: () => _open(ctx)),
    );
  }
}

/// Opens the glass menu next to [anchor] (screen coordinates); returns the
/// picked value. Back or a tap outside closes it.
Future<T?> showGlassMenu<T>(BuildContext context, {required Rect anchor, required List<(T value, String label, Widget? icon)> items}) {
  HapticFeedback.selectionClick();
  return Navigator.of(context).push<T>(_GlassMenuRoute<T>(anchor: anchor, items: [for (final i in items) (i.$1, i.$2, i.$3, false)]));
}

class _GlassMenuRoute<T> extends PopupRoute<T> {
  _GlassMenuRoute({required this.anchor, required this.items});
  final Rect anchor;
  final List<(T value, String label, Widget? icon, bool selected)> items;

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: .12);
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Close menu';
  @override
  Duration get transitionDuration => Motion.ms(560);
  @override
  Duration get reverseTransitionDuration => Motion.ms(220);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final t = context.t;
    final size = MediaQuery.sizeOf(context);
    const width = 250.0, rowH = 54.0;
    final height = items.length * rowH + (items.length - 1);
    final right = anchor.center.dx > size.width / 2;
    final left = (right ? anchor.right - width : anchor.left).clamp(12.0, size.width - width - 12);
    final below = anchor.bottom + 8 + height < size.height - 40;
    // Never under the status bar, even when it is taller than the room above.
    final safeTop = MediaQuery.viewPaddingOf(context).top + 8;
    final target = Rect.fromLTWH(left, below ? anchor.bottom + 8 : math.max(safeTop, anchor.top - 8 - height), width, height);
    final dark = t.bg.computeLuminance() < .3;

    final menu = Material(
      type: MaterialType.transparency,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, (value, label, icon, selected)) in items.indexed) ...[
          if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: (dark ? Colors.white : Colors.black).withValues(alpha: .08)),
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.pop(context, value);
            },
            child: SizedBox(
              height: rowH,
              child: Row(children: [
                const SizedBox(width: 16),
                if (icon != null) ...[IconTheme(data: IconThemeData(color: t.ink, size: 22), child: icon), const SizedBox(width: 14)],
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: t.ink, fontWeight: FontWeight.w600))),
                if (selected) Icon(Icons.check_rounded, color: t.accent, size: 20),
                const SizedBox(width: 16),
              ]),
            ),
          ),
        ],
      ]),
    );

    // Liquid morph: the glass starts as the button itself and flows out
    // into the menu, overshooting and settling like a drop of liquid.
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final reverse = animation.status == AnimationStatus.reverse;
        final a = animation.value;
        final v = reverse ? Curves.easeInCubic.transform(a) : const SpringCurve(damping: .62).transform(a);
        final r = Rect.lerp(anchor, target, v)!;
        // Jelly: width and height wobble out of step while it settles.
        final wobble = reverse ? 0.0 : math.sin(a * math.pi * 2.2) * (1 - a) * .08;
        final w = r.width * (1 + wobble), h = r.height * (1 - wobble);
        final radius = (anchor.shortestSide / 2) + (26 - anchor.shortestSide / 2) * v.clamp(0.0, 1.0);
        final content = ((a - .35) / .5).clamp(0.0, 1.0);
        return Stack(children: [
          Positioned(
            left: r.center.dx - w / 2,
            top: r.center.dy - h / 2,
            width: math.max(1, w),
            height: math.max(1, h),
            child: GlassSurface(
              radius: radius.clamp(8.0, 200.0),
              strong: true,
              readable: true,
              child: Opacity(
                opacity: content,
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: width,
                  maxWidth: width,
                  minHeight: height,
                  maxHeight: height,
                  child: menu,
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }
}

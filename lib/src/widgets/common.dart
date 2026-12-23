import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' show GlassSegmentedControl, GlassSegment;
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../motion/motion.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

import 'expressive.dart';
import '../utils/errors.dart';
import '../theme/ui_icons.dart';
import 'glass.dart';
import '../theme/ui_style.dart';
import 'glass_modals.dart';
export 'expressive.dart';

export 'app_select.dart';

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppTokens.s4), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = UiStyle.current;
    final r = BorderRadius.circular(AppTokens.rLg);
    final dark = t.bg.computeLuminance() < .3;
    final ink = InkWell(borderRadius: r, onTap: onTap, child: Padding(padding: padding, child: child));

    final Widget card = switch (style.card) {
      // Frosted / liquid glass (tinted when the card has its own colour).
      CardStyle.glass => GlassSurface(
          radius: AppTokens.rLg,
          shadow: false,
          child: Material(color: color?.withValues(alpha: .35) ?? Colors.transparent, borderRadius: r, child: ink),
        ),
      CardStyle.outlined => Material(
          color: color ?? Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: r, side: AppTheme.outlineSide(style, t.line, 1.2)),
          clipBehavior: Clip.antiAlias,
          child: ink,
        ),
      CardStyle.elevated => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: dark ? .35 : .07), blurRadius: 18, offset: const Offset(0, 6)),
              BoxShadow(color: Colors.black.withValues(alpha: dark ? .2 : .04), blurRadius: 3, offset: const Offset(0, 1)),
            ],
          ),
          child: Material(color: color ?? t.surface, borderRadius: r, clipBehavior: Clip.antiAlias, child: ink),
        ),
      // Neumorphic: lit from the top-left, pressed into the background.
      CardStyle.soft => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            color: color ?? t.bg,
            boxShadow: [
              BoxShadow(color: Colors.white.withValues(alpha: dark ? .04 : .9), blurRadius: 14, offset: const Offset(-6, -6)),
              BoxShadow(color: Colors.black.withValues(alpha: dark ? .5 : .12), blurRadius: 16, offset: const Offset(6, 8)),
            ],
          ),
          child: Material(color: Colors.transparent, borderRadius: r, clipBehavior: Clip.antiAlias, child: ink),
        ),
      // Neo Brutal: thick ink outline and a hard offset shadow.
      CardStyle.brutal => Container(
          decoration: BoxDecoration(
            borderRadius: r,
            border: Border.all(color: t.ink, width: 2),
            boxShadow: [BoxShadow(color: t.ink, offset: const Offset(4, 4))],
            color: color ?? t.surface,
          ),
          child: Material(color: Colors.transparent, borderRadius: r, clipBehavior: Clip.antiAlias, child: ink),
        ),
      CardStyle.flat => Material(color: color ?? t.surface, borderRadius: r, clipBehavior: Clip.antiAlias, child: ink),
      CardStyle.tinted => Material(
          color: color ?? Color.alphaBlend(t.accent.withValues(alpha: dark ? .16 : .09), t.surface),
          borderRadius: r,
          clipBehavior: Clip.antiAlias,
          child: ink,
        ),
      // A glowing line in the accent colour.
      CardStyle.neon => DecoratedBox(
          decoration: BoxDecoration(borderRadius: r, boxShadow: [BoxShadow(color: t.accent.withValues(alpha: dark ? .30 : .16), blurRadius: 14)]),
          child: Material(
            color: color ?? t.surface,
            shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: t.accent.withValues(alpha: .75), width: math.max(1, 1.2 * style.outline))),
            clipBehavior: Clip.antiAlias,
            child: ink,
          ),
        ),
      CardStyle.filled => Material(
          color: color ?? t.surface,
          borderRadius: r,
          child: InkWell(
            borderRadius: r,
            onTap: onTap,
            child: Container(
              padding: padding,
              decoration: BoxDecoration(borderRadius: r, border: style.outline == 0 ? null : Border.all(color: t.line, width: style.outline)),
              child: child,
            ),
          ),
        ),
    };
    final lifted = style.shadow > 0 && const {CardStyle.filled, CardStyle.outlined, CardStyle.flat, CardStyle.tinted, CardStyle.elevated}.contains(style.card)
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              // Under a see-through card the shadow would show: give it a floor.
              color: style.card == CardStyle.outlined ? t.bg : null,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: (dark ? .5 : .16) * style.shadow), blurRadius: 6 + 22 * style.shadow, offset: Offset(0, 2 + 8 * style.shadow))],
            ),
            child: card,
          )
        : card;
    // Tappable cards give a gentle squeeze under the finger.
    return onTap == null ? lifted : Pressable(onTap: onTap, scale: .98, child: lifted);
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.padding});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(4, AppTokens.s6, 0, AppTokens.s3),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20))),
          if (action != null)
            // Expressive: the action is a small tonal pill.
            Pressable(
              onTap: onAction,
              child: _ActionPill(
                color: t.accent.withValues(alpha: .12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: onAction,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(action!, style: context.text.labelLarge?.copyWith(color: t.accent, fontWeight: FontWeight.w800)),
                      Icon(UiIcons.chevron_right, size: 18, color: t.accent),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Like [IconBadge] but for a Material icon and a theme colour.
class SymbolBadge extends StatelessWidget {
  const SymbolBadge({super.key, required this.icon, required this.color, this.size = 42, this.filled = false});
  final IconData icon;
  final Color color;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = iconTint(t, color);
    // Outline badges: the icon must stand out on the screen itself.
    final soft = readableOn(c, t.bg);
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: filled ? c : soft.withValues(alpha: .16),
        shape: ExpressiveShapeBorder(badgeShape(icon.codePoint)),
      ),
      child: Icon(icon, color: filled ? AppTokens.onColor(c) : soft, size: size * .48),
    );
  }
}

/// Which Expressive shape a badge gets: always the same for the same icon.
ExpressiveShape badgeShape(int seed) => const [
      ExpressiveShape.cookie9,
      ExpressiveShape.sunny,
      ExpressiveShape.cookie4,
      ExpressiveShape.flower,
      ExpressiveShape.pentagon,
      ExpressiveShape.burst,
    ][seed.abs() % 6];

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Floating(
              child: SizedBox.square(
                dimension: 104,
                child: Stack(alignment: Alignment.center, children: [
                  SpinningShape(shape: ExpressiveShape.cookie9, size: 104, color: t.accent.withValues(alpha: .12), seconds: 24),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: ShapeDecoration(color: t.accent, shape: const ExpressiveShapeBorder(ExpressiveShape.sunny)),
                    child: Icon(icon, size: 28, color: t.onAccent),
                  ),
                ]),
              ),
            ).animate().scale(begin: const Offset(.6, .6), duration: const Duration(milliseconds: 650), curve: Motion.bounce).fadeIn(duration: Motion.medium),
            const SizedBox(height: AppTokens.s4),
            Reveal(index: 1, child: Text(title, style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center)),
            if (message != null) ...[
              const SizedBox(height: AppTokens.s2),
              Text(message!, style: context.text.bodyMedium?.copyWith(color: t.muted), textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              const SizedBox(height: AppTokens.s5),
              FilledButton.icon(
                onPressed: onAction,
                icon: Icon(UiIcons.add),
                label: Text(action!),
                style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The small "Calendar ›" pill: tonal, or a glass pill in glass themes.
class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.color, required this.child});
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (UiStyle.current.card == CardStyle.glass) {
      return GlassSurface(radius: 99, shadow: false, child: child);
    }
    return Material(color: color, borderRadius: BorderRadius.circular(99), child: child);
  }
}

/// Pill-style segmented control (Debit / Credit / Transfer, Day / Month / Year…).
/// In Liquid Glass it's Apple's glass segmented control (a jelly lens slides).
class PillTabs<T> extends StatelessWidget {
  const PillTabs({super.key, required this.values, required this.selected, required this.label, required this.onChanged, this.colorOf});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final Color Function(T)? colorOf;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final idx = math.max(0, values.indexOf(selected));
    final n = values.length;
    if (UiStyle.current.controls == ControlStyle.glass) {
      final c = colorOf?.call(selected);
      return GlassSegmentedControl(
        segments: [for (final v in values) GlassSegment(label: label(v))],
        selectedIndex: idx,
        height: 44,
        indicatorColor: c?.withValues(alpha: .55),
        selectedTextStyle: context.text.labelLarge?.copyWith(color: c != null ? Colors.white : t.ink, fontWeight: FontWeight.w800),
        unselectedTextStyle: context.text.labelLarge?.copyWith(color: t.muted),
        onSegmentSelected: (i) {
          HapticFeedback.selectionClick();
          onChanged(values[i]);
        },
      );
    }
    final squared = UiStyle.current.controls == ControlStyle.shadcn;
    // One indicator glides between options (instead of each tab blinking on/off).
    return Container(
      padding: const EdgeInsets.all(4),
      // Expressive connected button group: a pill, with a pill that springs between options.
      decoration: BoxDecoration(color: t.surfaceAlt, borderRadius: BorderRadius.circular(squared ? AppTokens.rMd : 99)),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 520),
            curve: const SpringCurve(damping: .7),
            alignment: Alignment(n == 1 ? 0 : -1 + 2 * idx / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: colorOf?.call(selected) ?? t.surface,
                  borderRadius: BorderRadius.circular(squared ? AppTokens.rSm : 99),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .07), blurRadius: 10, offset: const Offset(0, 3))],
                ),
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (final v in values)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(v);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: context.text.labelLarge!.copyWith(
                          color: v == selected ? (colorOf != null ? Colors.white : t.ink) : t.muted,
                        ),
                        child: Text(label(v), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}

// ───────────────────────── Feedback ─────────────────────────

/// Shows [e] as a short, plain message (nothing if the person cancelled).
void toastError(BuildContext context, Object e, {String? lead}) {
  final m = lead == null ? friendlyError(e) : friendlyErrorWith(lead, e);
  if (m != null) {
    toast(context, m, icon: UiIcons.error_outline);
  }
}

void toast(BuildContext context, String msg, {IconData? icon}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        if (icon != null) ...[
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: context.t.bg.withValues(alpha: .15), shape: BoxShape.circle),
            child: Icon(icon, color: context.t.bg, size: 18),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(child: Text(msg)),
      ]),
      duration: const Duration(seconds: 3),
    ));
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Delete',
  bool destructive = true,
  IconData? icon,
}) async {
  final r = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: .5),
    transitionDuration: const Duration(milliseconds: 420),
    // Pops in with a springy scale. Glass rises instead (see GlassRise).
    transitionBuilder: (_, a, _, child) {
      final spring = CurvedAnimation(parent: a, curve: Motion.spring, reverseCurve: Curves.easeIn);
      return FadeTransition(
        // Quick with glass: the blur behind only shows once the fade is over.
        opacity: CurvedAnimation(parent: a, curve: UiStyle.current.usesGlass ? const Interval(0, .3, curve: Curves.easeOut) : Curves.easeOut),
        child: UiStyle.current.usesGlass
            ? AnimatedBuilder(animation: spring, builder: (_, child) => GlassRise(spring.value, child: child!), child: child)
            : ScaleTransition(scale: Tween(begin: .85, end: 1.0).animate(spring), child: child),
      );
    },
    pageBuilder: (ctx, _, _) {
      final t = ctx.t;
      final color = destructive ? const Color(0xFFD92D20) : t.accent;
      Widget box(Widget child) => UiStyle.current.usesGlass
          ? GlassSurface(radius: AppTokens.rXl, strong: true, readable: true, child: child)
          : Material(color: t.surface, borderRadius: BorderRadius.circular(AppTokens.rXl), child: child);
      return glassBackdrop(Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: box(
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: ShapeDecoration(color: color.withValues(alpha: .15), shape: const ExpressiveShapeBorder(ExpressiveShape.cookie9)),
                  child: Icon(icon ?? (destructive ? UiIcons.delete_outline : UiIcons.help_outline), color: color, size: 28),
                ),
                const SizedBox(height: 16),
                Text(title, textAlign: TextAlign.center, style: ctx.text.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center, style: ctx.text.bodyMedium?.copyWith(color: t.muted, height: 1.45)),
                const SizedBox(height: 22),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 50), backgroundColor: color, foregroundColor: destructive ? Colors.white : t.onAccent),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(confirmText)),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ));
    },
  );
  return r ?? false;
}

// ───────────────────────── Pickers ─────────────────────────

/// Bottom-sheet scaffold used by every create/edit form.
Future<T?> showFormSheet<T>(BuildContext context, {required String title, required Widget Function(BuildContext) builder}) {
  return showAppSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .92),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppTokens.s5, 0, AppTokens.s5, AppTokens.s6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                Container(width: 14, height: 14, decoration: ShapeDecoration(color: ctx.t.accent, shape: const ExpressiveShapeBorder(ExpressiveShape.cookie4))),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: ctx.text.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
              ]),
              const SizedBox(height: AppTokens.s5),
              builder(ctx),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Label above a form field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8, top: 14),
        child: Text(text, style: context.text.labelLarge?.copyWith(color: context.t.muted)),
      );
}


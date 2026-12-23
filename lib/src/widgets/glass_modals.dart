import 'dart:ui' as ui;

import '../motion/motion.dart';
import 'expressive.dart' show SpringCurve;
import 'glass.dart';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/ui_style.dart';

/// Liquid Glass themes make pop-ups glass too: sheets are frosted glass over
/// the screen, dialogs and pickers blur everything behind them (like iOS).
bool get glassModals => UiStyle.current.usesGlass;

/// Like [showModalBottomSheet]; frosted glass in glass themes.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool? showDragHandle,
  Color? backgroundColor,
}) {
  if (!glassModals) {
    return showModalBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      showDragHandle: showDragHandle,
      backgroundColor: backgroundColor,
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    showDragHandle: false,
    elevation: 0,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .22),
    builder: (ctx) => GlassSheetFrame(handle: showDragHandle ?? true, child: builder(ctx)),
  );
}

/// The sheet's glass: the same Liquid Glass as the bar (your depth, blur,
/// frost and tint), kept readable, that swells up into place like liquid.
class GlassSheetFrame extends StatelessWidget {
  const GlassSheetFrame({super.key, required this.child, this.handle = true});
  final Widget child;
  final bool handle;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final dark = t.bg.computeLuminance() < .3;
    final r = AppTokens.rXl;
    final body = Column(mainAxisSize: MainAxisSize.min, children: [
      if (handle)
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 12),
          child: Container(
            width: 38,
            height: 5,
            decoration: BoxDecoration(color: (dark ? Colors.white : Colors.black).withValues(alpha: .3), borderRadius: BorderRadius.circular(3)),
          ),
        ),
      Flexible(child: Material(type: MaterialType.transparency, child: child)),
    ]);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.ms(620),
      curve: const SpringCurve(damping: .58),
      builder: (_, v, child) => Transform(
        alignment: Alignment.bottomCenter,
        // Liquid swell: a little wide and short first, then it settles.
        transform: Matrix4.diagonal3Values(1 + (1 - v) * .05, .9 + .1 * v, 1),
        child: child,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r)),
        child: Stack(children: [
          // The glass runs past the bottom edge so only the top corners round.
          Positioned(left: 0, right: 0, top: 0, bottom: -r - 4, child: GlassSurface(radius: r, strong: true, readable: true, shadow: false, child: const SizedBox.expand())),
          body,
        ]),
      ),
    );
  }
}

/// Blurs the whole screen behind a dialog in glass themes.
Widget glassBackdrop(Widget child) {
  if (!glassModals) return child;
  final s = UiStyle.current;
  return BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 8 + s.blur * 12, sigmaY: 8 + s.blur * 12), child: child);
}

/// For showDatePicker / showTimePicker `builder:`.
Widget glassDialogBuilder(BuildContext context, Widget? child) => glassBackdrop(child ?? const SizedBox());

/// Like [showDialog]; the screen behind blurs in glass themes.
Future<T?> showAppDialog<T>({required BuildContext context, required WidgetBuilder builder, bool barrierDismissible = true}) => showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: glassModals ? Colors.black.withValues(alpha: .2) : null,
      builder: (ctx) {
        final child = builder(ctx);
        // Glass themes: a standard dialog becomes a liquid glass card.
        if (glassModals && child is AlertDialog) return glassBackdrop(LiquidDialog(dialog: child));
        return glassBackdrop(child);
      },
    );

/// An [AlertDialog]'s title, content and buttons on the same Liquid Glass as
/// the bar (your glass settings, kept readable), popping in like jelly.
class LiquidDialog extends StatelessWidget {
  const LiquidDialog({super.key, required this.dialog});
  final AlertDialog dialog;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final text = Theme.of(context).textTheme;
    final d = dialog;
    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(28, 24, 28, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.ms(560),
          curve: const SpringCurve(damping: .55),
          builder: (_, v, child) => Opacity(
            opacity: v.clamp(0, 1),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(.82 + .18 * v + (1 - v) * .04, .82 + .18 * v - (1 - v) * .04, 1),
              child: child,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: GlassSurface(
              radius: AppTokens.rXl,
              strong: true,
              readable: true,
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (d.icon != null) ...[IconTheme(data: IconThemeData(color: t.accent, size: 28), child: d.icon!), const SizedBox(height: 12)],
                    if (d.title != null)
                      DefaultTextStyle(style: text.titleLarge!.copyWith(fontWeight: FontWeight.w800, color: t.ink), child: d.title!),
                    if (d.content != null) ...[
                      const SizedBox(height: 10),
                      Flexible(
                        child: SingleChildScrollView(
                          child: DefaultTextStyle(style: text.bodyMedium!.copyWith(color: t.muted, height: 1.45), child: d.content!),
                        ),
                      ),
                    ],
                    if (d.actions != null && d.actions!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      // Buttons sized to their label here (themes may make them full width).
                      Builder(builder: (context) {
                        final th = Theme.of(context);
                        ButtonStyle fit(ButtonStyle? s) => (s ?? const ButtonStyle()).copyWith(minimumSize: const WidgetStatePropertyAll(Size(64, 44)));
                        return Theme(
                          data: th.copyWith(
                            filledButtonTheme: FilledButtonThemeData(style: fit(th.filledButtonTheme.style)),
                            elevatedButtonTheme: ElevatedButtonThemeData(style: fit(th.elevatedButtonTheme.style)),
                            outlinedButtonTheme: OutlinedButtonThemeData(style: fit(th.outlinedButtonTheme.style)),
                            textButtonTheme: TextButtonThemeData(style: fit(th.textButtonTheme.style)),
                          ),
                          child: Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: d.actions!),
                        );
                      }),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

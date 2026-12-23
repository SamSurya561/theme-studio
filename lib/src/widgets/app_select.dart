import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'common.dart';
import '../theme/ui_icons.dart';
import 'glass_modals.dart';

/// One choice in an [AppSelect].
class SelectOption<T> {
  const SelectOption(this.value, this.label, {this.subtitle, this.icon, this.color});
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? color;
}

enum SelectStyle {
  /// Looks like the app's text fields (label, filled, rounded).
  field,

  /// Small pill for the end of a list row (e.g. Settings → Lock after).
  compact,
}

/// The app's own dropdown: a themed field that opens a rounded bottom sheet
/// with the options, instead of Material's plain square menu.
///
/// Give [noneLabel] to offer an empty choice (value `null`).
/// Use [grid] for short labels such as day numbers (shown as circles).
class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.noneLabel,
    this.placeholder = 'Choose',
    this.prefixIcon,
    this.style = SelectStyle.field,
    this.grid = false,
    this.enabled = true,
  });

  final String label;
  final T? value;
  final List<SelectOption<T>> options;
  final ValueChanged<T?> onChanged;
  final String? noneLabel;
  final String placeholder;
  final IconData? prefixIcon;
  final SelectStyle style;
  final bool grid;
  final bool enabled;

  SelectOption<T>? get _selected {
    for (final o in options) {
      if (o.value == value) return o;
    }
    return null;
  }

  Future<void> _open(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus(); // So the keyboard does not come back afterwards.
    final picked = await showAppSelectSheet<T>(
      context,
      title: label,
      options: options,
      selected: value,
      noneLabel: noneLabel,
      grid: grid,
    );
    if (picked != null) onChanged(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final sel = _selected;
    final text = sel?.label ?? noneLabel ?? placeholder;
    final empty = sel == null;

    if (style == SelectStyle.compact) {
      return Material(
        color: t.surfaceAlt,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: enabled ? () => _open(context) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelLarge?.copyWith(color: empty ? t.muted : t.ink, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 2),
              Icon(UiIcons.expand_more, size: 20, color: t.muted),
            ]),
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(AppTokens.rMd),
      onTap: enabled ? () => _open(context) : null,
      child: InputDecorator(
        isEmpty: false,
        decoration: InputDecoration(
          labelText: label,
          enabled: enabled,
          prefixIcon: sel?.icon != null
              ? Icon(sel!.icon, color: sel.color)
              : (prefixIcon == null ? null : Icon(prefixIcon)),
          suffixIcon: Icon(UiIcons.expand_more, color: t.muted),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyLarge?.copyWith(color: empty ? t.muted : t.ink),
        ),
      ),
    );
  }
}

/// Wraps the picked value so "picked nothing" (null) differs from "dismissed".
class SelectResult<T> {
  const SelectResult(this.value);
  final T? value;
}

Future<SelectResult<T>?> showAppSelectSheet<T>(
  BuildContext context, {
  required String title,
  required List<SelectOption<T>> options,
  T? selected,
  String? noneLabel,
  bool grid = false,
}) {
  return showAppSheet<SelectResult<T>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final t = ctx.t;
      final all = <SelectOption<T?>>[
        if (noneLabel != null) SelectOption<T?>(null, noneLabel),
        for (final o in options) SelectOption<T?>(o.value, o.label, subtitle: o.subtitle, icon: o.icon, color: o.color),
      ];
      final maxH = MediaQuery.of(ctx).size.height * .7;

      Widget header() => Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
            child: Row(children: [
              Container(width: 14, height: 14, decoration: ShapeDecoration(color: t.accent, shape: const ExpressiveShapeBorder(ExpressiveShape.cookie4))),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: ctx.text.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
            ]),
          );

      if (grid) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            header(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final o in all)
                  _GridChoice(
                    label: o.label,
                    selected: o.value == selected,
                    onTap: () => Navigator.pop(ctx, SelectResult<T>(o.value)),
                  ),
              ]),
            ),
          ]),
        );
      }

      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          header(),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: all.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (_, i) {
                final o = all[i];
                final isSel = o.value == selected;
                return Material(
                  color: isSel ? t.accent.withValues(alpha: .14) : t.surfaceAlt.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(isSel ? 18 : 22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(isSel ? 18 : 22),
                    onTap: () => Navigator.pop(ctx, SelectResult<T>(o.value)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(children: [
                        if (o.icon != null) ...[
                          SymbolBadge(icon: o.icon!, color: o.color ?? t.muted, size: 38),
                          const SizedBox(width: 14),
                        ],
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              o.label,
                              style: ctx.text.titleSmall?.copyWith(
                                color: o.value == null ? t.muted : (isSel ? t.accent : t.ink),
                                fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                            if (o.subtitle != null) Text(o.subtitle!, style: ctx.text.bodySmall),
                          ]),
                        ),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 150),
                          opacity: isSel ? 1 : 0,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: ShapeDecoration(color: t.accent, shape: const ExpressiveShapeBorder(ExpressiveShape.sunny)),
                            child: Icon(UiIcons.check, size: 16, color: t.onAccent),
                          ),
                        ),
                      ]),
                    ),
                  ),
                );
              },
            ),
          ),
        ]),
      );
    },
  );
}

class _GridChoice extends StatelessWidget {
  const _GridChoice({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final short = label.length <= 3;
    return Material(
      color: selected ? t.accent : t.surfaceAlt,
      shape: short ? const CircleBorder() : const StadiumBorder(),
      child: InkWell(
        customBorder: short ? const CircleBorder() : const StadiumBorder(),
        onTap: onTap,
        child: Container(
          width: short ? 46 : null,
          height: 46,
          padding: short ? null : const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          child: Text(
            label,
            style: context.text.titleSmall?.copyWith(color: selected ? t.onAccent : t.ink, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

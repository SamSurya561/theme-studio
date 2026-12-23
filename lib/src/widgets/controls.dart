import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/tokens.dart';
import '../theme/ui_style.dart';

bool get _glass => UiStyle.current.controls == ControlStyle.glass;

/// A switch in the theme's control style (Liquid Glass gets Apple's glass
/// switch; the others are themed Material switches).
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (!_glass) return Switch(value: value, onChanged: onChanged);
    final t = context.t;
    final sw = GlassSwitch(value: value, onChanged: onChanged ?? (_) {}, activeColor: t.accent, width: 58, height: 26);
    if (onChanged != null) return sw;
    return IgnorePointer(child: Opacity(opacity: .45, child: sw));
  }
}

/// A list row with a switch (replaces SwitchListTile so it follows the theme).
class AppSwitchTile extends StatelessWidget {
  const AppSwitchTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
  });
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    if (!_glass) {
      return SwitchListTile(value: value, onChanged: onChanged, title: title, subtitle: subtitle, secondary: secondary, contentPadding: contentPadding);
    }
    return MergeSemantics(
      child: ListTile(
        leading: secondary,
        title: title,
        subtitle: subtitle,
        contentPadding: contentPadding,
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        trailing: AppSwitch(value: value, onChanged: onChanged),
      ),
    );
  }
}

/// A slider in the theme's control style.
class AppSlider extends StatelessWidget {
  const AppSlider({super.key, required this.value, required this.onChanged, this.min = 0, this.max = 1, this.divisions, this.label});
  final double value;
  final ValueChanged<double>? onChanged;
  final double min, max;
  final int? divisions;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (!_glass) return Slider(value: value, onChanged: onChanged, min: min, max: max, divisions: divisions, label: label);
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: GlassSlider(
        value: value.clamp(min, max),
        onChanged: onChanged ?? (_) {},
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        activeColor: t.accent,
      ),
    );
  }
}

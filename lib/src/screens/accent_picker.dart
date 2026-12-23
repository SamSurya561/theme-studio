import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/i18n.dart';
import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../theme/ui_icons.dart';
import '../theme/ui_style.dart';
import '../widgets/controls.dart';
import '../widgets/expressive.dart';
import '../widgets/glass_modals.dart';
import '../services/settings_service.dart';

/// Appearance → Accent colour: presets, your own colours (picker or hex),
/// and an optional different colour for Dark mode.
class AccentSection extends ConsumerStatefulWidget {
  const AccentSection({super.key});
  @override
  ConsumerState<AccentSection> createState() => _AccentSectionState();
}

class _AccentSectionState extends ConsumerState<AccentSection> {
  /// Which mode's colour you're choosing (when they differ).
  bool _editDark = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final split = s.darkAccentName != null;
    final dark = split && _editDark;
    final current = dark ? s.darkAccentName! : s.accentName;
    final currentColor = AppTokens.colorFor(current);

    void pick(String name) {
      HapticFeedback.selectionClick();
      ctrl.setAccent(name, dark: dark);
    }

    Future<void> custom() async {
      final c = await showAccentPicker(context, initial: currentColor);
      if (c != null) pick(AppTokens.hexOf(c));
    }

    final customs = [
      // A colour that came with a theme is shown too.
      for (final h in {if (AppTokens.parseHex(current) != null) current.toUpperCase(), ...s.recentColors})
        if (!AppTokens.accents.values.any((v) => AppTokens.hexOf(v) == h)) h,
    ];
    bool chosen(MapEntry<String, Color> e) => current == e.key || current.toUpperCase() == AppTokens.hexOf(e.value);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
        child: Row(children: [
          Expanded(child: Text(tr('Accent colour'), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelLarge?.copyWith(color: t.muted))),
          Container(width: 14, height: 14, decoration: BoxDecoration(color: currentColor, shape: BoxShape.circle, border: Border.all(color: t.line))),
          const SizedBox(width: 6),
          Text(AppTokens.labelFor(current), style: context.text.labelLarge?.copyWith(color: t.accent, fontWeight: FontWeight.w800)),
        ]),
      ),
      // Light / Dark colours.
      AppSwitchTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18),
        title: Text(tr('Different colour in Dark mode')),
        subtitle: Text(split ? tr('Pick Light, then Dark, below') : tr('One colour for both')),
        value: split,
        onChanged: (v) {
          ctrl.setSplitAccent(v);
          setState(() => _editDark = v);
        },
      ),
      AnimatedSize(
        duration: Motion.medium,
        curve: Motion.spring,
        child: !split
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Row(children: [
                  for (final (isDark, label, icon) in [(false, tr('Light mode'), UiIcons.wb_sunny), (true, tr('Dark mode'), UiIcons.nights_stay)])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: isDark ? 0 : 8),
                        child: _ModeChip(
                          label: label,
                          icon: icon,
                          color: AppTokens.colorFor(isDark ? s.darkAccentName : s.accentName),
                          dark: isDark,
                          selected: _editDark == isDark,
                          onTap: () => setState(() => _editDark = isDark),
                        ),
                      ),
                    ),
                ]),
              ),
      ),
      // Presets, your own colours, and "+" for a new one.
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in AppTokens.accents.entries) _Swatch(name: e.key, color: e.value, selected: chosen(e), onTap: () => pick(e.key)),
          for (final h in customs) _Swatch(name: h, color: AppTokens.colorFor(h), selected: current.toUpperCase() == h, onTap: () => pick(h)),
          Tooltip(
            message: tr('Your own colour'),
            child: Pressable(
              onTap: custom,
              child: Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const ShapeDecoration(
                  gradient: SweepGradient(colors: [Colors.red, Colors.yellow, Colors.green, Colors.cyan, Colors.blue, Colors.purple, Colors.red]),
                  shape: CircleBorder(),
                ),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: t.surface, shape: BoxShape.circle),
                  child: Icon(UiIcons.add, color: t.ink, size: 20),
                ),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.label, required this.icon, required this.color, required this.dark, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final Color color;
  final bool dark;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final bg = dark ? const Color(0xFF141416) : const Color(0xFFF7F5F2);
    final ink = dark ? Colors.white : const Color(0xFF16181B);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.spring,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppTokens.rMd),
          border: Border.all(color: selected ? t.accent : t.line, width: selected ? 2.4 : 1),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: ink.withValues(alpha: .7)),
          const SizedBox(width: 6),
          Expanded(child: Text(label, style: context.text.labelLarge?.copyWith(color: ink, fontWeight: FontWeight.w700))),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: ink.withValues(alpha: .2))),
          ),
        ]),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.name, required this.color, required this.selected, required this.onTap});
  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final expressive = UiStyle.current.badge == BadgeShape.expressive;
    return Tooltip(
      message: AppTokens.labelFor(name),
      child: GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: Motion.ms(520),
          curve: Motion.spring,
          builder: (_, k, _) => Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            child: Transform.rotate(
              // Only Expressive shapes turn (a turned square looks like a diamond).
              angle: expressive ? k * .8 : 0,
              child: Container(
                width: 34 + 10 * k,
                height: 34 + 10 * k,
                decoration: ShapeDecoration(
                  color: color,
                  shape: ExpressiveShapeBorder(ExpressiveShape.cookie9, amount: .4 + .6 * k),
                  shadows: AppTokens.isMono(color) || color.computeLuminance() > .8 ? [BoxShadow(color: t.ink.withValues(alpha: .25), blurRadius: 2)] : null,
                ),
                child: k > .5 ? Transform.rotate(angle: expressive ? -k * .8 : 0, child: Icon(UiIcons.check, color: AppTokens.onColor(color), size: 20)) : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Your own colour ─────────────────────────

/// A colour picker: drag on the square for shade, along the rainbow for hue,
/// or type a hex code. Shows how text reads on it.
Future<Color?> showAccentPicker(BuildContext context, {required Color initial}) => showAppSheet<Color>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _Picker(initial: initial),
    );

class _Picker extends StatefulWidget {
  const _Picker({required this.initial});
  final Color initial;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);
  late final _hex = TextEditingController(text: AppTokens.hexOf(widget.initial));
  String? _hexError;

  Color get _color => _hsv.toColor();

  void _set(HSVColor v, {bool fromHex = false}) {
    setState(() {
      _hsv = v;
      _hexError = null;
      if (!fromHex) _hex.text = AppTokens.hexOf(v.toColor());
    });
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = _color;
    final on = AppTokens.onColor(c);
    // Contrast with white (how text reads on buttons in this colour).
    double contrast(Color a, Color b) {
      final l1 = a.computeLuminance(), l2 = b.computeLuminance();
      return (math.max(l1, l2) + .05) / (math.min(l1, l2) + .05);
    }

    final ratio = contrast(c, on);
    final readable = ratio >= 4.5 ? tr('Text reads well on it') : (ratio >= 3 ? tr('Text is OK on it') : tr('Text is hard to read on it'));

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('Your own colour'), style: context.text.titleLarge),
          const SizedBox(height: 14),
          // Preview: a button and a top card in the colour.
          AnimatedContainer(
            duration: Motion.quick,
            height: 84,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(AppTokens.rLg)),
            child: Row(children: [
              Icon(UiIcons.wb_sunny, color: on),
              const SizedBox(width: 10),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sample text', style: context.text.titleLarge?.copyWith(color: on, fontWeight: FontWeight.w900)),
                  Text(readable, style: context.text.bodySmall?.copyWith(color: on.withValues(alpha: .85))),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          // Shade: saturation → right, brightness ↑.
          AspectRatio(
            aspectRatio: 1.6,
            child: LayoutBuilder(builder: (context, box) {
              void at(Offset p) => _set(_hsv.withSaturation((p.dx / box.maxWidth).clamp(0, 1)).withValue(1 - (p.dy / box.maxHeight).clamp(0, 1)));
              return GestureDetector(
                onPanDown: (d) => at(d.localPosition),
                onPanUpdate: (d) => at(d.localPosition),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.rMd),
                  child: CustomPaint(
                    painter: _ShadePainter(_hsv.hue),
                    child: Stack(children: [
                      Positioned(
                        left: _hsv.saturation * box.maxWidth - 14,
                        top: (1 - _hsv.value) * box.maxHeight - 14,
                        child: _Knob(color: c),
                      ),
                    ]),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          // Hue.
          LayoutBuilder(builder: (context, box) {
            void at(double x) => _set(_hsv.withHue((x / box.maxWidth).clamp(0, 1) * 360));
            return GestureDetector(
              onPanDown: (d) => at(d.localPosition.dx),
              onPanUpdate: (d) => at(d.localPosition.dx),
              child: SizedBox(
                height: 34,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    top: 7,
                    bottom: 7,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        gradient: LinearGradient(colors: [for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h.toDouble(), 1, 1).toColor()]),
                      ),
                    ),
                  ),
                  Positioned(left: _hsv.hue / 360 * box.maxWidth - 17, top: 0, child: _Knob(color: HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(), size: 34)),
                ]),
              ),
            );
          }),
          const SizedBox(height: 16),
          TextField(
            controller: _hex,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')), LengthLimitingTextInputFormatter(7)],
            decoration: InputDecoration(
              labelText: tr('Hex code'),
              hintText: '#C8102E',
              errorText: _hexError,
              prefixIcon: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(width: 22, height: 22, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: t.line))),
              ),
            ),
            onChanged: (v) {
              final p = AppTokens.parseHex(v);
              if (p != null) {
                _set(HSVColor.fromColor(p), fromHex: true);
              } else {
                setState(() => _hexError = v.replaceAll('#', '').length >= 6 ? tr('Use 6 letters/digits, like #C8102E') : null);
              }
            },
          ),
          const SizedBox(height: 10),
          // Quick shades of the current hue.
          Row(children: [
            for (final v in const [.35, .5, .65, .8, .95])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Pressable(
                    onTap: () => _set(_hsv.withValue(v).withSaturation(math.max(.55, _hsv.saturation))),
                    child: Container(
                      height: 30,
                      decoration: BoxDecoration(
                        color: _hsv.withValue(v).withSaturation(math.max(.55, _hsv.saturation)).toColor(),
                        borderRadius: BorderRadius.circular(AppTokens.rSm),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: on, minimumSize: const Size.fromHeight(52)),
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.pop(context, c);
            },
            icon: Icon(UiIcons.check),
            label: Text(trf('Use {hex}', {'hex': AppTokens.hexOf(c)})),
          ),
        ]),
      ),
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob({required this.color, this.size = 28});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 6, offset: const Offset(0, 2))],
        ),
      );
}

/// White → hue across, black from the bottom.
class _ShadePainter extends CustomPainter {
  _ShadePainter(this.hue);
  final double hue;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..shader = LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, hue, 1, 1).toColor()]).createShader(r));
    canvas.drawRect(
      r,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black]).createShader(r),
    );
  }

  @override
  bool shouldRepaint(_ShadePainter old) => old.hue != hue;
}

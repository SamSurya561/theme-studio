import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/i18n.dart';
import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../services/settings_service.dart';
import '../studio_brand.dart';
import '../services/sun.dart';
import 'theme_studio_screen.dart';
import 'app_icon_screen.dart';
import 'accent_picker.dart';
import '../services/brand_service.dart';
import '../theme/ui_icons.dart';
import '../widgets/controls.dart';

/// Settings → Appearance: theme, accent colour, dark mode, AMOLED.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(tr('Appearance'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
        Reveal(
          child: HeroCard(
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: ShapeDecoration(color: t.onAccent.withValues(alpha: .2), shape: const ExpressiveShapeBorder(ExpressiveShape.flower)),
                child: Icon(UiIcons.palette, color: t.onAccent, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Make it yours'), style: context.text.titleLarge?.copyWith(color: t.onAccent, fontWeight: FontWeight.w900)),
                  Text(tr('Theme, colours and dark mode. Only on this phone.'), style: context.text.bodySmall?.copyWith(color: t.onAccent.withValues(alpha: .85))),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text(tr('Theme'), style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemeStudioScreen())),
            icon: Icon(UiIcons.tune),
            label: Text(tr('Customize')),
          ),
        ]),
        const SizedBox(height: 6),
        const ThemePresetStrip(),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemeStudioScreen())),
          child: ListTile(
            leading: SymbolBadge(icon: UiIcons.palette, color: t.accent, size: 38, filled: true),
            title: Text(tr('Mix and match')),
            subtitle: Text(tr('Icons, fonts, corners, animations, cards, bar, glass')),
            trailing: Icon(UiIcons.chevron_right),
          ),
        ),
        if (StudioBrand.current.hasIcons) const SizedBox(height: 10),
        if (StudioBrand.current.hasIcons) AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppIconScreen())),
          child: ListTile(
            leading: const AppLogo(size: 38),
            title: Text(tr('App icon & logo')),
            subtitle: Text(tr('The logo in brand colours, your accent or your own colours')),
            trailing: Icon(UiIcons.chevron_right),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          index: 1,
          child: AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
          // Theme: four preview cards (Sunset = light by day, dark by night).
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
            child: Row(children: [
              for (final (key, label) in [
                ('system', tr('Auto')),
                ('light', tr('Light')),
                ('dark', tr('Dark')),
                ('sun', tr('Sunset')),
              ]) ...[
                if (key != 'system') const SizedBox(width: 8),
                Expanded(
                  child: _ThemeCard(
                    kind: key,
                    label: label,
                    selected: key == 'sun' ? s.sunMode : (!s.sunMode && s.themeMode.name == key),
                    onTap: () => key == 'sun' ? ctrl.setSunMode(true) : ctrl.setThemeMode(ThemeMode.values.byName(key)),
                  ),
                ),
              ],
            ]),
          ),
          if (s.sunMode)
            Builder(builder: (context) {
              final sun = SunTimes.forDay(DateTime.now());
              return Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: Row(children: [
                  Icon(UiIcons.wb_twilight, size: 18, color: t.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      trf('Light from sunrise ({rise}), dark from sunset ({set})',
                          {'rise': TimeOfDay.fromDateTime(sun.sunrise).format(context), 'set': TimeOfDay.fromDateTime(sun.sunset).format(context)}),
                      style: context.text.bodySmall,
                    ),
                  ),
                ]),
              );
            }),
          // Accent colours: presets, your own (picker / hex), Light vs Dark.
          const AccentSection(),
          if (s.themeMode != ThemeMode.light)
            AppSwitchTile(
              secondary: SymbolBadge(icon: UiIcons.contrast, color: const Color(0xFF0F8A5F), size: 38),
              title: Text(tr('AMOLED black')),
              subtitle: Text(tr('Pure black dark mode. Saves battery on OLED screens.')),
              value: s.amoled,
              onChanged: ctrl.setAmoled,
            ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.kind, required this.label, required this.selected, required this.onTap});
  final String kind; // system · light · dark · sun
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    Widget screen(Color bg, Color card, Color line) => Container(
          color: bg,
          padding: const EdgeInsets.all(6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 16, decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(6))),
            const SizedBox(height: 4),
            Container(height: 6, width: 26, decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 4),
            Expanded(child: Container(decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(6)))),
          ]),
        );
    final light = screen(const Color(0xFFF7F5F2), Colors.white, const Color(0xFFE0DBD3));
    final dark = screen(const Color(0xFF0D0E10), const Color(0xFF1F2226), const Color(0xFF34383E));
    final preview = switch (kind) {
      'light' => light,
      'dark' => dark,
      _ => Row(children: [Expanded(child: ClipRect(child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: light))), Expanded(child: dark)]),
    };
    return Pressable(
      onTap: onTap,
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: Motion.spring,
          height: 92,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(selected ? 16 : 20),
            border: Border.all(color: selected ? t.accent : t.line, width: selected ? 3 : 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(selected ? 12 : 16),
            child: Stack(fit: StackFit.expand, children: [
              preview,
              if (kind == 'sun')
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const ShapeDecoration(color: Color(0xFFD97706), shape: ExpressiveShapeBorder(ExpressiveShape.sunny)),
                    child: Icon(UiIcons.wb_twilight, color: Colors.white, size: 15),
                  ),
                ),
              if (selected)
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: ShapeDecoration(color: t.accent, shape: const ExpressiveShapeBorder(ExpressiveShape.sunny)),
                      child: Icon(UiIcons.check, size: 13, color: t.onAccent),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: context.text.labelMedium?.copyWith(color: selected ? t.accent : t.muted, fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
      ]),
    );
  }
}


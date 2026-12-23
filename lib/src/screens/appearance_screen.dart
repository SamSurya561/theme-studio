import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/i18n.dart';
import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../services/settings_service.dart';
import '../studio_brand.dart';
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

    void studio([StudioTab tab = StudioTab.themes]) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ThemeStudioScreen(tab: tab)));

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
          TextButton.icon(onPressed: () => studio(), icon: Icon(UiIcons.apps), label: Text(tr('See all'))),
        ]),
        const SizedBox(height: 6),
        const ThemePresetStrip(),
        const SizedBox(height: 14),
        AppCard(
          padding: EdgeInsets.zero,
          onTap: () => studio(StudioTab.text),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: SymbolBadge(icon: UiIcons.auto_awesome, color: t.accent, size: 40, filled: true),
            title: Text(tr('Change every part')),
            subtitle: Text(tr('Fonts, shapes, cards, controls, bar, motion, background')),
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
          const Padding(padding: EdgeInsets.fromLTRB(14, 14, 14, 4), child: ThemeModePicker()),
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

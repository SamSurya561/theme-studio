import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:theme_studio/theme_studio.dart';

import 'news.dart';
import 'update_screen.dart';
import 'updater.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.open});

  /// Opens another page of the bar.
  final ValueChanged<int> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final style = ref.watch(uiStyleProvider);
    final update = ref.watch(updateProvider);
    final news = ref.watch(newsProvider).value?.firstOrNull;
    final on = HeroCard.textOn(context);
    void go(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    void surprise() {
      HapticFeedback.mediumImpact();
      final r = surpriseTheme(allowGlass: true);
      ref.read(uiStyleProvider.notifier).set(r.style);
      ref.read(settingsProvider.notifier).setAccents(r.accent, r.accentDark);
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(children: [
          LogoMark(size: 34, fg: t.onAccent, bg: t.accent),
          const SizedBox(width: 10),
          const Flexible(child: Text('Theme Studio', maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          IconButton(tooltip: 'App update', onPressed: () => go(const UpdateScreen()), icon: CountBadge(count: update.hasUpdate ? 1 : 0, child: Icon(UiIcons.system_update))),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 28), children: [
        if (update.hasUpdate) ...[
          AppAlert(
            tone: Tone.accent,
            icon: UiIcons.system_update,
            title: 'Version ${update.latest!.version} is ready',
            message: 'New themes and elements to try.',
            action: 'Update now',
            onAction: () => go(const UpdateScreen()),
          ),
          const SizedBox(height: 12),
        ],
        HeroCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('You are using', style: context.text.labelLarge?.copyWith(color: on)),
            Text(ThemePreset.byId(style.preset)?.name ?? 'Your own mix', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.headlineMedium?.copyWith(color: on)),
            const SizedBox(height: 4),
            Text('${style.font.family} · ${style.card.label} cards · ${style.nav.label} bar', style: context.text.bodySmall?.copyWith(color: on)),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(140, 46), backgroundColor: on, foregroundColor: on.computeLuminance() > .4 ? Colors.black : Colors.white, side: BorderSide.none),
              onPressed: surprise,
              icon: Icon(UiIcons.auto_awesome),
              label: const Text('Surprise me'),
            ),
          ]),
        ),
        SectionHeader('Pick a theme', action: 'See all', onAction: () => open(3)),
        const ThemePresetStrip(),
        if (news != null) ...[
          SectionHeader('New in ${news.version}', action: 'All versions', onAction: () => go(const NewsScreen())),
          AppCard(child: NewsList((version: news.version, lines: news.lines.take(4).toList()))),
        ],
        const SectionHeader('In this version'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            for (final (icon, n, what) in [
              (UiIcons.auto_awesome, ThemePreset.all.length, 'themes'),
              (UiIcons.palette, ColorPalette.values.length, 'palettes'),
              (UiIcons.text_fields, FontChoice.values.length, 'fonts'),
              (UiIcons.space_dashboard, NavStyle.values.length, 'bottom bars'),
            ])
              AppCard(
                onTap: () => open(3),
                child: Row(children: [
                  SymbolBadge(icon: icon, color: t.accent, size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$n', style: context.text.titleLarge),
                      Text(what, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodySmall),
                    ]),
                  ),
                ]),
              ),
          ],
        ),
      ]),
    );
  }
}

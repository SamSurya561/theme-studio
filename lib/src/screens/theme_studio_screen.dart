import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/fonts.dart';

import '../i18n/i18n.dart';
import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../theme/ui_style.dart';
import '../widgets/common.dart';
import '../services/ui_style_service.dart';
import '../services/fav_themes.dart';
import '../services/settings_service.dart';
import '../studio_brand.dart';
import '../widgets/glass_modals.dart';
import '../theme/ui_icons.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/nav_bars.dart';

// Settings → Appearance → Theme: pick a whole look, or change any part.

/// Three sample icons in a given icon style (for previews).
List<IconData> sampleIcons(IconStyle s) => switch (s) {
      IconStyle.rounded => const [Icons.home_rounded, Icons.receipt_long_rounded, Icons.settings_rounded],
      IconStyle.outlined => const [Icons.home_outlined, Icons.receipt_long_outlined, Icons.settings_outlined],
      IconStyle.sharp => const [Icons.home_sharp, Icons.receipt_long_sharp, Icons.settings_sharp],
      IconStyle.filled => const [Icons.home, Icons.receipt_long, Icons.settings],
    };

TextStyle _font(FontChoice f, TextStyle? base) => fontStyle(f, base);

/// The preset carousel (also used on the Appearance screen).
class ThemePresetStrip extends ConsumerWidget {
  const ThemePresetStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cur = ref.watch(uiStyleProvider);
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: ThemePreset.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final p = ThemePreset.all[i];
          return Reveal(
            index: i < 6 ? i : 0,
            rise: 10,
            child: ThemePresetCard(
              preset: p,
              selected: cur.preset == p.id,
              onTap: () {
                HapticFeedback.mediumImpact();
                ref.read(uiStyleProvider.notifier).applyPreset(p);
                if (p.beta) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      duration: const Duration(seconds: 5),
                      content: Text(tr('Liquid Glass is in beta: it may look different on some phones and use more battery. Turn Refraction off in Mix and match if it feels slow.')),
                    ));
                }
              },
            ),
          );
        },
      ),
    );
  }
}

/// A theme as a little phone: its colours, cards, badge shape, icons,
/// font, progress bar and nav bar.
class ThemePresetCard extends StatelessWidget {
  const ThemePresetCard({super.key, required this.preset, required this.selected, required this.onTap});
  final ThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = preset.style;
    final bg = preset.preview[0], surf = preset.preview[1], acc = preset.preview[2];
    final dark = bg.computeLuminance() < .3;
    final ink = dark ? Colors.white : const Color(0xFF16181B);
    final rc = s.corners.lg * .45;
    final icons = sampleIcons(s.icons);

    Widget miniCard(IconData icon) {
      final r = BorderRadius.circular(rc);
      final decoration = switch (s.card) {
        CardStyle.outlined => BoxDecoration(borderRadius: r, border: Border.all(color: ink.withValues(alpha: .2))),
        CardStyle.elevated => BoxDecoration(borderRadius: r, color: surf, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 6, offset: const Offset(0, 2))]),
        CardStyle.glass => BoxDecoration(
            borderRadius: r,
            color: Colors.white.withValues(alpha: dark ? .14 : .5),
            border: Border.all(color: Colors.white.withValues(alpha: .7), width: .8),
          ),
        CardStyle.soft => BoxDecoration(borderRadius: r, color: bg, boxShadow: [
            BoxShadow(color: Colors.white.withValues(alpha: .9), blurRadius: 5, offset: const Offset(-2, -2)),
            BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 6, offset: const Offset(2, 3)),
          ]),
        CardStyle.brutal => BoxDecoration(borderRadius: r, color: surf, border: Border.all(color: ink, width: 1.5), boxShadow: [BoxShadow(color: ink, offset: const Offset(2, 2))]),
        CardStyle.filled => BoxDecoration(borderRadius: r, color: surf, border: Border.all(color: ink.withValues(alpha: .08))),
      };
      return Expanded(
        child: Container(
          height: 38,
          padding: const EdgeInsets.all(6),
          decoration: decoration,
          child: Row(children: [
            Container(
              width: 22,
              height: 22,
              decoration: ShapeDecoration(color: acc.withValues(alpha: .18), shape: ExpressiveShapeBorder(ExpressiveShape.cookie9, style: s.badge)),
              child: Icon(icon, size: 13, color: acc),
            ),
            const SizedBox(width: 5),
            Expanded(child: Container(height: 5, decoration: BoxDecoration(color: ink.withValues(alpha: .18), borderRadius: BorderRadius.circular(3)))),
          ]),
        ),
      );
    }

    final heroDeco = switch (s.hero) {
      HeroStyle.glass => BoxDecoration(borderRadius: BorderRadius.circular(rc * 1.2), color: acc.withValues(alpha: .6), border: Border.all(color: Colors.white.withValues(alpha: .8))),
      HeroStyle.brutal => BoxDecoration(borderRadius: BorderRadius.circular(rc), color: acc, border: Border.all(color: ink, width: 1.5), boxShadow: [BoxShadow(color: ink, offset: const Offset(2, 2))]),
      HeroStyle.gradient => BoxDecoration(
          borderRadius: BorderRadius.circular(rc * 1.2),
          gradient: LinearGradient(colors: [HSLColor.fromColor(acc).withHue((HSLColor.fromColor(acc).hue + 330) % 360).toColor(), acc]),
        ),
      _ => BoxDecoration(borderRadius: BorderRadius.circular(rc * 1.2), color: acc),
    };
    final floating = s.nav == NavStyle.floating || s.nav == NavStyle.glass;

    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.spring,
        width: 150,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: selected ? t.accent : t.line, width: selected ? 3 : 1),
        ),
        child: Column(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: Container(
                padding: const EdgeInsets.fromLTRB(9, 10, 9, 8),
                decoration: BoxDecoration(
                  color: bg,
                  gradient: preset.id == 'glass' || preset.id == 'aurora'
                      ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [bg, acc.withValues(alpha: .45), bg])
                      : null,
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: heroDeco,
                    alignment: Alignment.centerLeft,
                    child: Text('₹12,450', style: _font(s.font, const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                  ),
                  const SizedBox(height: 6),
                  Row(children: [miniCard(icons[0]), const SizedBox(width: 5), miniCard(icons[1])]),
                  const SizedBox(height: 7),
                  _MiniProgress(style: s.progress, color: acc, track: ink.withValues(alpha: .12)),
                  const Spacer(),
                  Container(
                    height: 18,
                    margin: EdgeInsets.symmetric(horizontal: floating ? 6 : 0),
                    decoration: BoxDecoration(
                      color: s.nav == NavStyle.glass ? Colors.white.withValues(alpha: dark ? .15 : .55) : surf,
                      borderRadius: BorderRadius.circular(floating ? 99 : 4),
                      border: s.nav == NavStyle.glass ? Border.all(color: Colors.white.withValues(alpha: .7), width: .8) : null,
                      boxShadow: floating ? [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 4)] : null,
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (final ic in icons) Icon(ic, size: 11, color: ic == icons.first ? acc : ink.withValues(alpha: .5)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
            child: Row(children: [
              Expanded(
                child: Text(preset.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _font(s.font, context.text.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
              ),
              if (preset.beta) const BetaTag(),
              AnimatedSwitcher(
                duration: Motion.medium,
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: selected ? Icon(UiIcons.check_circle, key: const ValueKey(1), color: t.accent, size: 20) : const SizedBox(key: ValueKey(0), width: 20),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.style, required this.color, required this.track});
  final ProgressStyle style;
  final Color color;
  final Color track;
  @override
  Widget build(BuildContext context) {
    final h = switch (style) { ProgressStyle.thin => 3.0, ProgressStyle.thick => 8.0, _ => 6.0 };
    final r = style == ProgressStyle.square ? 0.0 : 99.0;
    return SizedBox(
      height: h,
      child: Row(children: [
        Expanded(flex: 6, child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(r)))),
        if (style == ProgressStyle.expressive) const SizedBox(width: 3),
        Expanded(flex: 4, child: Container(decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(r)))),
      ]),
    );
  }
}

// ───────────────────────── Theme studio ─────────────────────────

class ThemeStudioScreen extends ConsumerStatefulWidget {
  const ThemeStudioScreen({super.key});
  @override
  ConsumerState<ThemeStudioScreen> createState() => _ThemeStudioScreenState();
}

class _ThemeStudioScreenState extends ConsumerState<ThemeStudioScreen> {
  final _scroll = ScrollController();
  ({UiStyle style, String accent, String? accentDark})? _surpriseBefore;
  int _surprises = 0;

  /// A new random look every tap; the first tap remembers your old look for Undo.
  void _surprise() {
    final settings = ref.read(settingsProvider);
    _surpriseBefore ??= (style: ref.read(uiStyleProvider), accent: settings.accentName, accentDark: settings.darkAccentName);
    final r = surpriseTheme(allowGlass: true);
    HapticFeedback.mediumImpact();
    _keepPlace();
    ref.read(uiStyleProvider.notifier).set(r.style);
    final c = ref.read(settingsProvider.notifier);
    c.setSplitAccent(false);
    c.setAccent(r.accent);
    if (r.accentDark != null) {
      c.setSplitAccent(true);
      c.setAccent(r.accentDark!, dark: true);
    }
    setState(() => _surprises++);
  }

  void _undoSurprise() {
    final b = _surpriseBefore;
    if (b == null) return;
    _keepPlace();
    ref.read(uiStyleProvider.notifier).set(b.style);
    final c = ref.read(settingsProvider.notifier);
    c.setSplitAccent(false);
    c.setAccent(b.accent);
    if (b.accentDark != null) {
      c.setSplitAccent(true);
      c.setAccent(b.accentDark!, dark: true);
    }
    setState(() {
      _surpriseBefore = null;
      _surprises = 0;
    });
  }

  /// A name for a surprise look, like "Saffron Bouncy".
  String _surpriseName() {
    final s = ref.read(uiStyleProvider);
    final a = AppTokens.labelFor(ref.read(settingsProvider).accentName);
    return '$a ${s.motion.label}';
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// A theme change rebuilds everything (and the top of the list can change
  /// height): keep you where you were.
  void _keepPlace() {
    if (!_scroll.hasClients) return;
    final at = _scroll.offset;
    void hold(int frames) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_scroll.hasClients) return;
          final max = _scroll.position.maxScrollExtent;
          if ((_scroll.offset - at).abs() > 1) _scroll.jumpTo(at.clamp(0, max));
          if (frames > 1) hold(frames - 1);
        });
    hold(4);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = ref.watch(uiStyleProvider);
    final ctrl = ref.read(uiStyleProvider.notifier);
    void set(UiStyle n) {
      HapticFeedback.selectionClick();
      _keepPlace();
      ctrl.set(n);
    }

    final presetName = ThemePreset.byId(s.preset)?.name;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Theme Studio'))),
      body: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 4, 16, 120), children: [
        Text(
          presetName == null ? tr('Custom theme: your own mix') : trf('Using {name}', {'name': presetName}),
          style: context.text.bodySmall,
        ),
        const SizedBox(height: 10),
        const ThemePresetStrip(),
        if (s.preset == 'custom' || presetName == null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: ctrl.resetToPreset, icon: Icon(UiIcons.restart_alt), label: Text(tr('Undo my changes'))),
          ),
        ],
        const SizedBox(height: 12),
        _FavActions(onSurprise: _surprise, onSave: () => saveFavThemeFlow(context, ref)),
        AnimatedSize(
          duration: Motion.medium,
          curve: Motion.emphasized,
          child: _surpriseBefore == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _SurpriseBar(
                    count: _surprises,
                    onAgain: _surprise,
                    onUndo: _undoSurprise,
                    onSave: () async {
                      final f = await saveFavThemeFlow(context, ref, suggested: _surpriseName());
                      if (f != null) setState(() => _surpriseBefore = null);
                    },
                  ),
                ),
        ),
        const FavThemeStrip(),

        // ── Icons
        _Section(tr('Icons'), UiIcons.interests, [
          _Choices<IconStyle>(
            values: IconStyle.values,
            selected: s.icons,
            label: (v) => tr(v.label),
            preview: (v, sel) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (final i in sampleIcons(v)) Icon(i, size: 20, color: sel ? t.accent : t.ink),
            ]),
            onPick: (v) => set(s.copyWith(icons: v)),
          ),
          AppSwitchTile(
            contentPadding: EdgeInsets.zero,
            value: s.colorfulIcons,
            title: Text(tr('Colourful icons')),
            subtitle: Text(s.colorfulIcons ? tr('Each icon in its own colour') : tr('Every icon in your accent colour')),
            onChanged: (v) {
              set(s.copyWith(colorfulIcons: v));
              rebuildEverything();
            },
          ),
        ]),

        // ── Font & text
        _Section(tr('Font & text'), UiIcons.text_fields, [
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: FontChoice.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = FontChoice.values[i];
                final sel = f == s.font;
                return _Tile(
                  selected: sel,
                  width: 112,
                  onTap: () => set(s.copyWith(font: f)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Aa ₹', style: _font(f, context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: sel ? t.accent : t.ink))),
                    Text(f.family, maxLines: 1, overflow: TextOverflow.ellipsis, style: _font(f, context.text.labelMedium?.copyWith(fontWeight: FontWeight.w700))),
                    Text(tr(f.note), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelSmall?.copyWith(color: t.muted)),
                  ]),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Icon(UiIcons.text_decrease, color: t.muted, size: 20),
            Expanded(
              child: AppSlider(
                value: s.textScale,
                min: .85,
                max: 1.3,
                divisions: 9,
                label: '${(s.textScale * 100).round()}%',
                onChanged: (v) => set(s.copyWith(textScale: v)),
              ),
            ),
            Icon(UiIcons.text_increase, color: t.muted, size: 26),
          ]),
          AppSwitchTile(contentPadding: EdgeInsets.zero, value: s.boldText, title: Text(tr('Bold text')), onChanged: (v) => set(s.copyWith(boldText: v))),
          AppSwitchTile(
            contentPadding: EdgeInsets.zero,
            value: s.compact,
            title: Text(tr('Compact layout')),
            subtitle: Text(tr('Fits more on the screen')),
            onChanged: (v) => set(s.copyWith(compact: v)),
          ),
        ]),

        // ── Shapes & corners
        _Section(tr('Shapes & corners'), UiIcons.rounded_corner, [
          Text(tr('Corners'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<CornerStyle>(
            values: CornerStyle.values,
            selected: s.corners,
            label: (v) => tr(v.label),
            preview: (v, sel) => AnimatedContainer(
              duration: Motion.medium,
              width: 34,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(v.lg * .45),
                border: Border.all(color: sel ? t.accent : t.ink, width: 2),
              ),
            ),
            onPick: (v) => set(s.copyWith(corners: v)),
          ),
          const SizedBox(height: 14),
          Text(tr('Badge shape'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<BadgeShape>(
            values: BadgeShape.values,
            selected: s.badge,
            label: (v) => tr(v.label),
            preview: (v, sel) => Container(
              width: 30,
              height: 30,
              decoration: ShapeDecoration(color: sel ? t.accent : t.accent.withValues(alpha: .3), shape: ExpressiveShapeBorder(ExpressiveShape.cookie9, style: v)),
            ),
            onPick: (v) => set(s.copyWith(badge: v)),
          ),
          AppSwitchTile(
            contentPadding: EdgeInsets.zero,
            value: s.decorations,
            title: Text(tr('Turning shapes on top cards')),
            onChanged: (v) => set(s.copyWith(decorations: v)),
          ),
        ]),

        // ── Animations
        _Section(tr('Animations'), UiIcons.animation, [
          for (final m in MotionStyle.values) _MotionRow(style: m, selected: s.motion == m, onTap: () => set(s.copyWith(motion: m))),
          const SizedBox(height: 8),
          Row(children: [
            Text(tr('Speed'), style: context.text.labelLarge?.copyWith(color: t.muted)),
            Expanded(
              child: AppSlider(
                value: s.speed,
                min: .5,
                max: 1.5,
                divisions: 4,
                label: s.speed == 1 ? tr('Normal') : (s.speed < 1 ? tr('Slower') : tr('Faster')),
                onChanged: s.noMotion ? null : (v) => set(s.copyWith(speed: v)),
              ),
            ),
          ]),
        ]),

        // ── Surfaces
        _Section(tr('Cards & surfaces'), UiIcons.layers, [
          Text(tr('Cards'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<CardStyle>(
            values: CardStyle.values,
            selected: s.card,
            label: (v) => tr(v.label),
            preview: (v, sel) => _CardSwatch(style: v, selected: sel),
            onPick: (v) => set(s.copyWith(card: v)),
          ),
          const SizedBox(height: 14),
          Text(tr('Top cards'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<HeroStyle>(
            values: HeroStyle.values,
            selected: s.hero,
            label: (v) => tr(v.label),
            preview: (v, sel) => _HeroSwatch(style: v),
            onPick: (v) => set(s.copyWith(hero: v)),
          ),
          const SizedBox(height: 14),
          Text(tr('Progress bars'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<ProgressStyle>(
            values: ProgressStyle.values,
            selected: s.progress,
            label: (v) => tr(v.label),
            preview: (v, sel) => SizedBox(width: 60, child: _MiniProgress(style: v, color: t.accent, track: t.accent.withValues(alpha: .2))),
            onPick: (v) => set(s.copyWith(progress: v)),
          ),
        ]),

        // ── Bottom bar (live: tap the tabs in each preview)
        _Section(tr('Bottom bar'), UiIcons.space_dashboard, [
          Text(tr('Tap the tabs to feel each one, then choose.'), style: context.text.bodySmall),
          const SizedBox(height: 10),
          for (final v in NavStyle.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: NavStylePreview(style: v, selected: s.nav == v, onPick: () => set(s.copyWith(nav: v))),
            ),
        ]),

        // ── Text boxes & controls
        _Section(tr('Text boxes & controls'), UiIcons.tune, [
          Text(tr('Text boxes'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<InputStyle>(
            values: InputStyle.values,
            selected: s.input,
            label: (v) => tr(v.label),
            preview: (v, sel) => _InputSwatch(style: v),
            onPick: (v) => set(s.copyWith(input: v)),
          ),
          const SizedBox(height: 14),
          Text(tr('Switches, sliders & buttons'), style: context.text.labelLarge?.copyWith(color: t.muted)),
          const SizedBox(height: 8),
          _Choices<ControlStyle>(
            values: ControlStyle.values,
            selected: s.controls,
            label: (v) => tr(v.label),
            preview: (v, sel) => _ControlSwatch(style: v),
            onPick: (v) => set(s.copyWith(controls: v)),
          ),
          const SizedBox(height: 14),
          const _ControlsDemo(),
        ]),

        // ── Liquid Glass controls
        AnimatedSize(
          duration: Motion.medium,
          curve: Motion.spring,
          child: !s.usesGlass
              ? const SizedBox(width: double.infinity)
              : _Section(tr('Liquid Glass'), UiIcons.blur_on, [
                  Row(children: [
                    Expanded(child: Text(tr('Shape the glass like Apple: how deep it is, how blurry and frosted, and how tinted.'), style: context.text.bodySmall)),
                    const BetaTag(),
                  ]),
                  const SizedBox(height: 8),
                  const _GlassDemo(),
                  const SizedBox(height: 8),
                  _SliderRow(label: tr('Depth'), value: s.depth, onChanged: (v) => set(s.copyWith(depth: v))),
                  _SliderRow(label: tr('Blur'), value: s.blur, onChanged: (v) => set(s.copyWith(blur: v))),
                  _SliderRow(label: tr('Frost'), value: s.frost, onChanged: (v) => set(s.copyWith(frost: v))),
                  _SliderRow(label: tr('Tint'), value: s.tint, onChanged: (v) => set(s.copyWith(tint: v))),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final (name, d, b, f, ti) in [
                      (tr('Clear'), .35, .15, 0.0, .1),
                      (tr('Regular'), .5, .5, .5, .35),
                      (tr('Frosted'), .45, .85, .9, .55),
                      (tr('Deep'), 1.0, .45, .35, .3),
                    ])
                      ActionChip(
                        label: Text(name),
                        onPressed: () => set(s.copyWith(depth: d, blur: b, frost: f, tint: ti)),
                      ),
                  ]),
                  const SizedBox(height: 4),
                  AppSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    value: s.refraction,
                    title: Text(tr('Refraction')),
                    subtitle: Text(tr('Glass bends what is behind it, like Apple. Uses more battery; turn off on slow phones.')),
                    onChanged: (v) => set(s.copyWith(refraction: v)),
                  ),
                  AppSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    value: s.reflections,
                    title: Text(tr('Reflections & light edges')),
                    onChanged: (v) => set(s.copyWith(reflections: v)),
                  ),
                  AppSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    value: s.ambient,
                    title: Text(tr('Colour glow behind screens')),
                    subtitle: Text(tr('Gives the glass something to show through')),
                    onChanged: (v) => set(s.copyWith(ambient: v)),
                  ),
                ]),
        ),
        const SizedBox(height: 12),
        Text(tr('Your theme is only on this phone. Colours and dark mode are in Appearance.'),
            style: context.text.bodySmall, textAlign: TextAlign.center),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.icon, this.children);
  final String title;
  final IconData icon;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              SymbolBadge(icon: icon, color: context.t.accent, size: 34, filled: true),
              const SizedBox(width: 10),
              Text(title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 12),
            ...children,
          ]),
        ),
      );
}

/// A row of selectable tiles, each with a small preview.
class _Choices<T> extends StatelessWidget {
  const _Choices({required this.values, required this.selected, required this.label, required this.preview, required this.onPick});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final Widget Function(T value, bool selected) preview;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final v = values[i];
            final sel = v == selected;
            return _Tile(
              selected: sel,
              onTap: () => onPick(v),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(height: 34, child: Center(child: preview(v, sel))),
                const SizedBox(height: 6),
                Text(label(v), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
              ]),
            );
          },
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.selected, required this.onTap, required this.child, this.width = 96});
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.spring,
        width: width,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? t.accent.withValues(alpha: .12) : t.surfaceAlt,
          borderRadius: BorderRadius.circular(selected ? AppTokens.rMd : AppTokens.rLg * .7),
          border: Border.all(color: selected ? t.accent : Colors.transparent, width: 2),
        ),
        child: child,
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.label, required this.value, required this.onChanged});
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(width: 70, child: Text(label, style: context.text.labelLarge)),
        Expanded(child: AppSlider(value: value, onChanged: onChanged)),
        SizedBox(width: 40, child: Text('${(value * 100).round()}%', textAlign: TextAlign.end, style: context.text.labelMedium)),
      ]);
}

/// One motion style with a ball that plays it when tapped.
class _MotionRow extends StatefulWidget {
  const _MotionRow({required this.style, required this.selected, required this.onTap});
  final MotionStyle style;
  final bool selected;
  final VoidCallback onTap;
  @override
  State<_MotionRow> createState() => _MotionRowState();
}

class _MotionRowState extends State<_MotionRow> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    // Made now, not on first use: that could be in dispose(), which fails.
    _c;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _play() {
    widget.onTap();
    if (widget.style == MotionStyle.off) return;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final curve = Motion.curveFor(widget.style);
    return InkWell(
      borderRadius: BorderRadius.circular(AppTokens.rMd),
      onTap: _play,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(children: [
          Icon(widget.selected ? UiIcons.radio_button_checked : UiIcons.radio_button_off, color: widget.selected ? t.accent : t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(widget.style.label), style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              Text(tr(widget.style.note), style: context.text.bodySmall),
            ]),
          ),
          // The demo track.
          Container(
            width: 90,
            height: 26,
            decoration: BoxDecoration(color: t.surfaceAlt, borderRadius: BorderRadius.circular(99)),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) {
                final v = widget.style == MotionStyle.minimal ? 0.0 : curve.transform(_c.value);
                final fade = widget.style == MotionStyle.minimal ? (_c.value < .5 ? 1 - _c.value * 2 : (_c.value - .5) * 2) : 1.0;
                return Align(
                  alignment: Alignment(-1 + 2 * v, 0),
                  child: Opacity(
                    opacity: fade.clamp(0, 1),
                    child: Container(width: 22, height: 22, margin: const EdgeInsets.all(2), decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle)),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _CardSwatch extends StatelessWidget {
  const _CardSwatch({required this.style, required this.selected});
  final CardStyle style;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final r = BorderRadius.circular(8);
    return Container(
      width: 46,
      height: 28,
      decoration: switch (style) {
        CardStyle.filled => BoxDecoration(borderRadius: r, color: t.surface, border: Border.all(color: t.line)),
        CardStyle.outlined => BoxDecoration(borderRadius: r, border: Border.all(color: t.ink.withValues(alpha: .4), width: 1.5)),
        CardStyle.elevated => BoxDecoration(borderRadius: r, color: t.surface, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 6, offset: const Offset(0, 3))]),
        CardStyle.glass => BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(colors: [t.accent.withValues(alpha: .35), Colors.white.withValues(alpha: .4)]),
            border: Border.all(color: Colors.white.withValues(alpha: .8)),
          ),
        CardStyle.soft => BoxDecoration(borderRadius: r, color: t.surfaceAlt, boxShadow: [
            BoxShadow(color: Colors.white.withValues(alpha: .8), blurRadius: 4, offset: const Offset(-2, -2)),
            BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 5, offset: const Offset(2, 2)),
          ]),
        CardStyle.brutal => BoxDecoration(borderRadius: BorderRadius.circular(3), color: t.surface, border: Border.all(color: t.ink, width: 2), boxShadow: [BoxShadow(color: t.ink, offset: const Offset(3, 3))]),
      },
    );
  }
}

class _HeroSwatch extends StatelessWidget {
  const _HeroSwatch({required this.style});
  final HeroStyle style;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final a = t.accent;
    final r = BorderRadius.circular(9);
    return Container(
      width: 50,
      height: 28,
      decoration: switch (style) {
        HeroStyle.expressive => BoxDecoration(borderRadius: r, gradient: LinearGradient(colors: [a, t.accentDeep])),
        HeroStyle.solid => BoxDecoration(borderRadius: r, color: a),
        HeroStyle.gradient => BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(colors: [HSLColor.fromColor(a).withHue((HSLColor.fromColor(a).hue + 330) % 360).toColor(), a])),
        HeroStyle.glass => BoxDecoration(borderRadius: r, color: a.withValues(alpha: .55), border: Border.all(color: Colors.white.withValues(alpha: .85))),
        HeroStyle.outline => BoxDecoration(borderRadius: r, color: a, border: Border.all(color: Colors.white.withValues(alpha: .6), width: 1.5)),
        HeroStyle.brutal => BoxDecoration(borderRadius: BorderRadius.circular(3), color: a, border: Border.all(color: t.ink, width: 2), boxShadow: [BoxShadow(color: t.ink, offset: const Offset(3, 3))]),
      },
      child: style == HeroStyle.expressive
          ? Align(alignment: Alignment.topRight, child: Container(width: 14, height: 14, decoration: ShapeDecoration(color: Colors.white.withValues(alpha: .3), shape: const ExpressiveShapeBorder(ExpressiveShape.cookie9, style: BadgeShape.expressive))))
          : null,
    );
  }
}



/// A small "BETA" tag.
class BetaTag extends StatelessWidget {
  const BetaTag({super.key});
  @override
  Widget build(BuildContext context) {
    final c = const Color(0xFF7C3AED);
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: c.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
      child: Text('BETA', style: context.text.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w900, letterSpacing: .6, fontSize: 9.5)),
    );
  }
}

/// One nav bar style, live: tap its tabs to see the motion; tap the card to choose it.
class NavStylePreview extends StatefulWidget {
  const NavStylePreview({super.key, required this.style, required this.selected, required this.onPick});
  final NavStyle style;
  final bool selected;
  final VoidCallback onPick;
  @override
  State<NavStylePreview> createState() => _NavStylePreviewState();
}

class _NavStylePreviewState extends State<NavStylePreview> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final v = widget.style;
    return Pressable(
      onTap: widget.onPick,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.spring,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        decoration: BoxDecoration(
          color: widget.selected ? t.accent.withValues(alpha: .10) : t.surfaceAlt,
          borderRadius: BorderRadius.circular(AppTokens.rLg),
          border: Border.all(color: widget.selected ? t.accent : Colors.transparent, width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(tr(v.label), style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
            if (v == NavStyle.glass) const BetaTag(),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: Motion.medium,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: widget.selected ? Icon(UiIcons.check_circle, key: const ValueKey(1), color: t.accent, size: 20) : const SizedBox(key: ValueKey(0), width: 20),
            ),
          ]),
          Text(tr(v.note), style: context.text.bodySmall),
          // The bar itself, sitting on a little colourful backdrop.
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.rMd),
            child: SizedBox(
              height: v == NavStyle.curved ? 110 : (v == NavStyle.glass ? 104 : 92),
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: AmbientBackground(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: AppNavBar(
                      style: v,
                      index: _i,
                      gap: v != NavStyle.glass,
                      onSelect: (i) => setState(() => _i = i),
                      items: [
                        NavEntry(UiIcons.space_dashboard, tr('Home')),
                        NavEntry(UiIcons.receipt_long, tr('Entries')),
                        NavEntry(UiIcons.insights, tr('Reports')),
                        NavEntry(UiIcons.grid_view, tr('More')),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A tiny text box in an input style.
class _InputSwatch extends StatelessWidget {
  const _InputSwatch({required this.style});
  final InputStyle style;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final dark = t.bg.computeLuminance() < .3;
    final deco = switch (style) {
      InputStyle.filled => BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(8)),
      InputStyle.outlined => BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: t.muted, width: 1.2)),
      InputStyle.underline => BoxDecoration(border: Border(bottom: BorderSide(color: t.muted, width: 1.6))),
      InputStyle.pill => BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(99)),
      InputStyle.glass => BoxDecoration(
          color: Colors.white.withValues(alpha: dark ? .1 : .6),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: .8)),
          gradient: LinearGradient(colors: [t.accent.withValues(alpha: .15), Colors.transparent]),
        ),
      InputStyle.soft => BoxDecoration(
          color: Color.lerp(t.bg, Colors.black, .08),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: dark ? .05 : .8), offset: const Offset(1, 1))],
        ),
      InputStyle.brutal => BoxDecoration(color: t.surface, borderRadius: BorderRadius.circular(2), border: Border.all(color: t.ink, width: 2), boxShadow: [BoxShadow(color: t.ink, offset: const Offset(2, 2))]),
    };
    return Container(
      width: 70,
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.centerLeft,
      decoration: deco,
      child: Container(width: 26, height: 4, decoration: BoxDecoration(color: t.muted.withValues(alpha: .5), borderRadius: BorderRadius.circular(2))),
    );
  }
}

/// A tiny switch in a control style.
class _ControlSwatch extends StatelessWidget {
  const _ControlSwatch({required this.style});
  final ControlStyle style;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final (track, thumb, border, radius, w, h) = switch (style) {
      ControlStyle.material => (t.accent, t.onAccent, null as Color?, 99.0, 44.0, 24.0),
      ControlStyle.ios => (const Color(0xFF34C759), Colors.white, null, 99.0, 44.0, 26.0),
      ControlStyle.glass => (const Color(0xFF34C759), Colors.white.withValues(alpha: .85), Colors.white, 99.0, 48.0, 24.0),
      ControlStyle.minimal => (t.accent.withValues(alpha: .25), t.accent, null, 99.0, 40.0, 18.0),
      ControlStyle.shadcn => (t.accent, t.onAccent, null, 99.0, 40.0, 22.0),
      ControlStyle.bold => (t.accent, t.ink, t.ink, 3.0, 46.0, 24.0),
    };
    return Container(
      width: w,
      height: h,
      padding: const EdgeInsets.all(3),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(radius),
        border: border == null ? null : Border.all(color: border, width: style == ControlStyle.bold ? 2 : 1),
      ),
      child: Container(
        width: style == ControlStyle.glass ? h + 4 : h - 6,
        decoration: BoxDecoration(
          color: thumb,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: style == ControlStyle.ios || style == ControlStyle.glass ? [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 3)] : null,
        ),
      ),
    );
  }
}

/// The real controls, so you see the chosen styles live.
class _ControlsDemo extends StatefulWidget {
  const _ControlsDemo();
  @override
  State<_ControlsDemo> createState() => _ControlsDemoState();
}

class _ControlsDemoState extends State<_ControlsDemo> {
  bool _on = true;
  bool _check = true;
  double _v = .6;
  int _seg = 0;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(decoration: InputDecoration(labelText: tr('Try typing here'), prefixIcon: Icon(UiIcons.edit))),
      const SizedBox(height: 6),
      Row(children: [
        Checkbox(value: _check, onChanged: (v) => setState(() => _check = v ?? false)),
        Expanded(child: Text(tr('Paid'))),
        AppSwitch(value: _on, onChanged: (v) => setState(() => _on = v)),
      ]),
      AppSlider(value: _v, onChanged: (v) => setState(() => _v = v)),
      SegmentedButton<int>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: 0, label: Text(tr('Day'))),
          ButtonSegment(value: 1, label: Text(tr('Week'))),
          ButtonSegment(value: 2, label: Text(tr('Month'))),
        ],
        selected: {_seg},
        onSelectionChanged: (v) => setState(() => _seg = v.first),
      ),
    ]);
  }
}

/// A glass card over colourful shapes so the glass settings show.
class _GlassDemo extends StatelessWidget {
  const _GlassDemo();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTokens.rLg),
      child: SizedBox(
        height: 130,
        child: Stack(children: [
          Positioned.fill(child: AmbientBackground(child: const SizedBox.expand())),
          // Stripes and dots behind the glass, to see it bend and blur.
          Positioned.fill(
            child: Row(children: [
              for (var i = 0; i < 12; i++) Expanded(child: Container(color: i.isEven ? t.accent.withValues(alpha: .55) : Colors.transparent)),
            ]),
          ),
          Positioned(left: 30, top: 18, child: Icon(UiIcons.restaurant, size: 64, color: t.ink.withValues(alpha: .6))),
          Center(
            child: SizedBox(
              width: 210,
              height: 78,
              child: GlassSurface(
                radius: 28,
                strong: true,
                child: Center(child: Text('₹12,450', style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Favourite themes & Surprise me ─────────────────────────

/// Asks for a name and saves the look in use now. Returns the new favourite.
Future<FavTheme?> saveFavThemeFlow(BuildContext context, WidgetRef ref, {String? suggested}) async {
  final n = ref.read(favThemesProvider).length + 1;
  final c = TextEditingController(text: suggested ?? trf('My theme {n}', {'n': n}));
  c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
  final name = await showAppDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('Save as favourite')),
      content: TextField(
        controller: c,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        maxLength: 30,
        decoration: InputDecoration(labelText: tr('Name')),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('Save'))),
      ],
    ),
  );
  if (name == null || name.trim().isEmpty || !context.mounted) return null;
  final f = ref.read(favThemesProvider.notifier).saveCurrent(name);
  HapticFeedback.mediumImpact();
  toast(context, trf('Saved "{name}" to My themes', {'name': f.name}), icon: UiIcons.favorite);
  return f;
}

/// Save as favourite · Surprise me.
class _FavActions extends StatelessWidget {
  const _FavActions({required this.onSurprise, required this.onSave});
  final VoidCallback onSurprise, onSave;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: onSave, icon: Icon(UiIcons.favorite), label: Text(tr('Save as favourite')))),
        const SizedBox(width: 10),
        Expanded(child: _SurpriseButton(onTap: onSurprise)),
      ]);
}

/// A button whose sparkles burst and spin every tap.
class _SurpriseButton extends StatefulWidget {
  const _SurpriseButton({required this.onTap});
  final VoidCallback onTap;
  @override
  State<_SurpriseButton> createState() => _SurpriseButtonState();
}

class _SurpriseButtonState extends State<_SurpriseButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    // Made now, not on first use: that could be in dispose(), which fails.
    _c;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: () {
          _c.forward(from: 0);
          widget.onTap();
        },
        icon: AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.rotate(
            angle: Curves.easeOutBack.transform(_c.value) * 6.283,
            child: Transform.scale(scale: 1 + .5 * (1 - (2 * _c.value - 1).abs()), child: child),
          ),
          child: Icon(UiIcons.auto_awesome),
        ),
        label: Text(tr('Surprise me')),
      );
}

/// After a surprise: how many so far, and Again · Undo · Save.
class _SurpriseBar extends StatelessWidget {
  const _SurpriseBar({required this.count, required this.onAgain, required this.onUndo, required this.onSave});
  final int count;
  final VoidCallback onAgain, onUndo, onSave;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(children: [
        AnimatedSwitcher(
          duration: Motion.medium,
          transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Motion.pop), child: c),
          child: SymbolBadge(key: ValueKey(count), icon: UiIcons.auto_awesome, color: t.accent, size: 36, filled: true),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(count == 1 ? tr('Surprise!') : trf('Surprise #{n}', {'n': count}), style: context.text.titleSmall),
            Text(tr('Like it? Save it to My themes.'), style: context.text.bodySmall),
          ]),
        ),
        IconButton(tooltip: tr('Undo'), onPressed: onUndo, icon: Icon(UiIcons.undo)),
        IconButton(tooltip: tr('Again'), onPressed: onAgain, icon: Icon(UiIcons.refresh)),
        FilledButton.tonal(
          onPressed: onSave,
          style: FilledButton.styleFrom(minimumSize: const Size(64, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
          child: Text(tr('Save')),
        ),
      ]),
    );
  }
}

/// "My themes": your saved looks as little phones, with what each one uses.
class FavThemeStrip extends ConsumerWidget {
  const FavThemeStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favThemesProvider);
    // Rebuild when the look changes so the tick follows.
    ref.watch(uiStyleProvider);
    ref.watch(settingsProvider);
    final ctrl = ref.read(favThemesProvider.notifier);
    return AnimatedSize(
      duration: Motion.medium,
      curve: Motion.emphasized,
      alignment: Alignment.topCenter,
      child: favs.isEmpty
          ? const SizedBox(width: double.infinity)
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionHeader(trf('My themes ({n})', {'n': favs.length})),
              SizedBox(
                height: 268,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  itemCount: favs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => Reveal(
                    key: ValueKey(favs[i].id),
                    index: i < 6 ? i : 0,
                    rise: 10,
                    child: _FavThemeCard(
                      fav: favs[i],
                      selected: ctrl.isCurrent(favs[i]),
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        ctrl.apply(favs[i]);
                      },
                      onMore: () => _favMenu(context, ref, favs[i]),
                    ),
                  ),
                ),
              ),
            ]),
    );
  }
}

Future<void> _favMenu(BuildContext context, WidgetRef ref, FavTheme f) async {
  final ctrl = ref.read(favThemesProvider.notifier);
  final action = await showAppSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Row(children: [
            Icon(UiIcons.favorite, color: ctx.t.accent),
            const SizedBox(width: 10),
            Expanded(child: Text(f.name, style: ctx.text.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ),
        ListTile(leading: Icon(UiIcons.check_circle), title: Text(tr('Apply')), onTap: () => Navigator.pop(ctx, 'apply')),
        ListTile(leading: Icon(UiIcons.edit), title: Text(tr('Rename')), onTap: () => Navigator.pop(ctx, 'rename')),
        ListTile(
          leading: Icon(UiIcons.sync_),
          title: Text(tr('Update with my current look')),
          subtitle: Text(tr('Keeps the name, saves what you use now')),
          onTap: () => Navigator.pop(ctx, 'update'),
        ),
        ListTile(leading: Icon(UiIcons.content_copy), title: Text(tr('Duplicate')), onTap: () => Navigator.pop(ctx, 'copy')),
        ListTile(
          leading: Icon(UiIcons.delete_outline, color: ctx.t.debit),
          title: Text(tr('Delete'), style: TextStyle(color: ctx.t.debit)),
          onTap: () => Navigator.pop(ctx, 'delete'),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (!context.mounted || action == null) return;
  switch (action) {
    case 'apply':
      ctrl.apply(f);
    case 'rename':
      final c = TextEditingController(text: f.name);
      final name = await showAppDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('Rename')),
          content: TextField(controller: c, autofocus: true, maxLength: 30, textCapitalization: TextCapitalization.words, onSubmitted: (v) => Navigator.pop(ctx, v)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('Save'))),
          ],
        ),
      );
      if (name != null && name.trim().isNotEmpty) ctrl.rename(f, name);
    case 'update':
      ctrl.updateToCurrent(f);
      if (context.mounted) toast(context, trf('"{name}" now matches your current look', {'name': f.name}), icon: UiIcons.sync_);
    case 'copy':
      ctrl.duplicate(f, tr('copy'));
    case 'delete':
      final at = ref.read(favThemesProvider).indexWhere((x) => x.id == f.id);
      ctrl.delete(f);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(trf('Deleted "{name}"', {'name': f.name})),
          action: SnackBarAction(label: tr('Undo'), onPressed: () => ctrl.restore(f, at)),
        ));
  }
}

/// A saved look: the little phone preview plus chips for its colours, icons,
/// font, shapes, cards and bar.
class _FavThemeCard extends StatelessWidget {
  const _FavThemeCard({required this.fav, required this.selected, required this.onTap, required this.onMore});
  final FavTheme fav;
  final bool selected;
  final VoidCallback onTap, onMore;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = fav.style;
    final own = s.palette == ColorPalette.brand;
    final glass = s.card == CardStyle.glass;
    final zinc = s.palette == ColorPalette.shadcn;
    final bg = zinc ? Colors.white : own ? StudioBrand.current.light.bg : (glass ? const Color(0xFFDCE7F7) : const Color(0xFFF7F5F2));
    final surf = own ? StudioBrand.current.light.surface : (glass ? const Color(0x99FFFFFF) : Colors.white);
    final preset = ThemePreset(fav.id, fav.name, '', s, [bg, surf, fav.accentColor]);

    Widget chip(IconData icon, String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: t.surfaceAlt, borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 11, color: t.muted),
            const SizedBox(width: 3),
            Text(text, style: context.text.labelSmall?.copyWith(fontSize: 10, color: t.muted)),
          ]),
        );

    return GestureDetector(
      onLongPress: onMore,
      child: SizedBox(
        width: 150,
        child: Column(children: [
          SizedBox(
            height: 214,
            child: Stack(children: [
              ThemePresetCard(preset: preset, selected: selected, onTap: onTap),
              Positioned(
                right: 2,
                top: 2,
                child: Material(
                  color: Colors.black.withValues(alpha: .28),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onMore,
                    child: const Padding(padding: EdgeInsets.all(5), child: Icon(Icons.more_horiz_rounded, size: 18, color: Colors.white)),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          // What this look uses, at a glance.
          Wrap(spacing: 4, runSpacing: 4, alignment: WrapAlignment.center, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (final c in [fav.accentColor, if (fav.accentDark != null) AppTokens.colorFor(fav.accentDark)])
                Container(width: 12, height: 12, margin: const EdgeInsets.only(right: 2), decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: t.line))),
              Icon(sampleIcons(s.icons).first, size: 13, color: t.muted),
            ]),
            chip(UiIcons.text_fields, s.font.family.split(' ').first),
            chip(UiIcons.dashboard_customize, s.card.label),
            chip(UiIcons.swap_vert, s.nav.label.split(' ').first),
          ]),
        ]),
      ),
    );
  }
}

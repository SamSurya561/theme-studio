import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/i18n.dart';
import '../motion/motion.dart';
import '../services/fav_themes.dart';
import '../services/look_code.dart';
import '../services/settings_service.dart';
import '../services/sun.dart';
import '../services/ui_style_service.dart';
import '../theme/fonts.dart';
import '../theme/tokens.dart';
import '../theme/ui_icons.dart';
import '../theme/ui_style.dart';
import '../widgets/app_menu.dart';
import '../widgets/common.dart';
import '../widgets/controls.dart';
import '../widgets/elements.dart';
import '../widgets/glass.dart';
import '../widgets/glass_modals.dart';
import '../widgets/nav_bars.dart';
import 'accent_picker.dart';

part 'studio_favourites.dart';
part 'studio_previews.dart';

/// The parts of a look, each with its own page in the studio.
enum StudioTab {
  themes('Themes'),
  colours('Colours'),
  text('Text'),
  shapes('Shapes'),
  cards('Cards'),
  controls('Controls'),
  bar('Bar'),
  motion('Motion'),
  background('Background');

  const StudioTab(this.label);
  final String label;

  IconData get icon => switch (this) {
        themes => UiIcons.auto_awesome,
        colours => UiIcons.palette,
        text => UiIcons.text_fields,
        shapes => UiIcons.interests,
        cards => UiIcons.layers,
        controls => UiIcons.tune,
        bar => UiIcons.space_dashboard,
        motion => UiIcons.animation,
        background => UiIcons.blur_on,
      };
}

/// The Theme Studio: pick a whole look, or change any part of it. What you
/// change shows at once, in the whole app and in the sample on top.
class ThemeStudioScreen extends ConsumerStatefulWidget {
  const ThemeStudioScreen({super.key, this.tab = StudioTab.themes});

  /// The page to open first.
  final StudioTab tab;

  @override
  ConsumerState<ThemeStudioScreen> createState() => _ThemeStudioScreenState();
}

class _ThemeStudioScreenState extends ConsumerState<ThemeStudioScreen> {
  final _scroll = ScrollController();
  late StudioTab _tab = widget.tab;
  bool _sample = true;

  // Undo and redo: whole looks. Quick changes (a slider) count as one.
  late Look _look;
  final _undo = <Look>[], _redo = <Look>[];
  DateTime _changed = DateTime(0);
  bool _restoring = false;

  Look _now() {
    final c = ref.read(settingsProvider);
    return (style: ref.read(uiStyleProvider), accent: c.accentName, accentDark: c.darkAccentName);
  }

  @override
  void initState() {
    super.initState();
    _look = _now();
    ref.listenManual(uiStyleProvider, (_, _) => _onChange());
    ref.listenManual(settingsProvider.select((s) => (s.accentName, s.darkAccentName)), (_, _) => _onChange());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onChange() {
    final now = _now();
    if (now == _look) return;
    if (!_restoring) {
      final at = DateTime.now();
      if (at.difference(_changed) > const Duration(milliseconds: 600)) _undo.add(_look);
      _changed = at;
      _redo.clear();
      if (_undo.length > 60) _undo.removeAt(0);
    }
    _look = now;
    _keepPlace();
    if (mounted) setState(() {});
  }

  void _show(Look l) {
    ref.read(uiStyleProvider.notifier).set(l.style);
    ref.read(settingsProvider.notifier).setAccents(l.accent, l.accentDark);
  }

  void _step(List<Look> from, List<Look> to) {
    if (from.isEmpty) return;
    HapticFeedback.selectionClick();
    to.add(_look);
    _restoring = true;
    _show(from.removeLast());
    _changed = DateTime(0);
    _restoring = false;
    setState(() {});
  }

  void _surprise() {
    HapticFeedback.mediumImpact();
    _changed = DateTime(0); // every surprise can be undone
    final r = surpriseTheme(allowGlass: true);
    _show((style: r.style, accent: r.accent, accentDark: r.accentDark));
  }

  void _set(UiStyle n) {
    HapticFeedback.selectionClick();
    ref.read(uiStyleProvider.notifier).set(n);
  }

  void _open(StudioTab tab) {
    if (tab == _tab) return;
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _tab = tab);
  }

  /// A theme change rebuilds everything and can change heights: stay where
  /// you were.
  void _keepPlace() {
    if (!_scroll.hasClients) return;
    final at = _scroll.offset;
    void hold(int frames) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scroll.hasClients) return;
          final max = _scroll.position.maxScrollExtent;
          if ((_scroll.offset - at).abs() > 1 && !_scroll.position.isScrollingNotifier.value) _scroll.jumpTo(at.clamp(0, max));
          if (frames > 1) hold(frames - 1);
        });
    hold(4);
  }

  Future<void> _menu(String v) async {
    switch (v) {
      case 'save':
        final name = AppTokens.labelFor(_look.accent);
        await saveFavThemeFlow(context, ref, suggested: name.startsWith('#') ? null : '$name ${_look.style.card.label}');
      case 'copy':
        await copyThemeCode(context, _now());
      case 'code':
        final l = await askThemeCode(context);
        if (l == null || !mounted) return;
        _changed = DateTime(0);
        _show(l);
        toast(context, tr('Theme added'), icon: UiIcons.check_circle);
      case 'reset':
        ref.read(uiStyleProvider.notifier).resetToPreset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = ref.watch(uiStyleProvider);
    final preset = ThemePreset.byId(s.preset)?.name;
    final sample = switch (_tab) {
      StudioTab.themes || StudioTab.bar || StudioTab.motion => null,
      StudioTab.controls => const _ControlsSample(),
      _ => const _LookSample(),
    };
    // Under a bar of the app that lets the page show through, too.
    final bottom = math.max(MediaQuery.viewPaddingOf(context).bottom, MediaQuery.paddingOf(context).bottom);

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(tr('Theme Studio'), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(preset ?? tr('Your own mix'), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelMedium?.copyWith(color: t.muted)),
        ]),
        actions: [
          IconButton(tooltip: tr('Undo'), onPressed: _undo.isEmpty ? null : () => _step(_undo, _redo), icon: Icon(UiIcons.undo)),
          IconButton(tooltip: tr('Redo'), onPressed: _redo.isEmpty ? null : () => _step(_redo, _undo), icon: Transform.flip(flipX: true, child: Icon(UiIcons.undo))),
          _SurpriseButton(onTap: _surprise),
          AppPopupMenu<String>(
            tooltip: tr('More'),
            onSelected: _menu,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'save', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(UiIcons.favorite), title: Text(tr('Save as favourite')))),
              PopupMenuItem(value: 'copy', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(UiIcons.share), title: Text(tr('Copy theme code')))),
              PopupMenuItem(value: 'code', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(UiIcons.data_object), title: Text(tr('Use a theme code')))),
              PopupMenuItem(value: 'reset', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(UiIcons.restart_alt), title: Text(tr('Undo all my changes')))),
            ],
          ),
        ],
      ),
      body: Column(children: [
        _TabStrip(selected: _tab, onPick: _open),
        if (sample != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Column(children: [
              AnimatedSize(
                duration: Motion.medium,
                curve: Motion.emphasized,
                alignment: Alignment.topCenter,
                child: _sample ? sample : const SizedBox(width: double.infinity),
              ),
              Semantics(
                button: true,
                label: _sample ? tr('Hide the sample') : tr('Show the sample'),
                child: InkResponse(
                  onTap: () => setState(() => _sample = !_sample),
                  child: SizedBox(
                    height: 26,
                    width: 90,
                    child: AnimatedRotation(turns: _sample ? .5 : 0, duration: Motion.medium, child: Icon(UiIcons.expand_more, size: 22, color: t.muted)),
                  ),
                ),
              ),
            ]),
          ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(16, sample == null ? 8 : 0, 16, bottom + 40),
            children: [
              // New page, new entrance; a new colour is not a new page.
              Reveal(
                key: ValueKey(_tab),
                rise: 8,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _page(context, s)),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  List<Widget> _page(BuildContext context, UiStyle s) => switch (_tab) {
        StudioTab.themes => const [_ThemesPage()],
        StudioTab.colours => _colours(context, s),
        StudioTab.text => _text(context, s),
        StudioTab.shapes => _shapes(context, s),
        StudioTab.cards => _cards(context, s),
        StudioTab.controls => _controls(context, s),
        StudioTab.bar => [
            Text(tr('Tap the tabs to feel each one, then choose.'), style: context.text.bodySmall),
            const SizedBox(height: 10),
            for (final v in NavStyle.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NavStylePreview(style: v, selected: s.nav == v, onPick: () => _set(s.copyWith(nav: v))),
              ),
          ],
        StudioTab.motion => _motion(context, s),
        StudioTab.background => _background(context, s),
      };

  List<Widget> _colours(BuildContext context, UiStyle s) {
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final b = Theme.of(context).brightness;
    return [
      _Group(tr('Light or dark'), [
        const ThemeModePicker(),
        if (settings.themeMode != ThemeMode.light)
          _Switch(tr('AMOLED black'), tr('Pure black in Dark mode. Saves battery on OLED screens.'), settings.amoled, ctrl.setAmoled),
      ]),
      AppCard(padding: EdgeInsets.zero, child: const AccentSection()),
      const SizedBox(height: 14),
      _Group(tr('Palette'), note: tr('The colours of pages, cards and words'), [
        _Choices<ColorPalette>(
          values: ColorPalette.values,
          selected: s.palette,
          label: (v) => tr(v.label),
          preview: (v, _) {
            final p = AppTokens.of(v, b, settings.accentFor(b));
            return Container(
              width: 74,
              height: 38,
              padding: const EdgeInsets.fromLTRB(7, 6, 7, 0),
              decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(9), border: Border.all(color: p.line)),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: p.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(6)), border: Border.all(color: p.line, width: .8)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 34, height: 4, color: p.ink),
                  const SizedBox(height: 4),
                  Container(width: 22, height: 4, color: p.muted),
                ]),
              ),
            );
          },
          onPick: (v) => _set(s.copyWith(palette: v)),
        ),
        const SizedBox(height: 12),
        _SliderRow(label: tr('Colour wash'), value: s.wash, onChanged: (v) => _set(s.copyWith(wash: v))),
        Text(tr('Mixes your colour into pages and cards.'), style: context.text.bodySmall),
        _Switch(tr('High contrast'), tr('Darker small text and clearer lines'), s.highContrast, (v) => _set(s.copyWith(highContrast: v))),
      ]),
    ];
  }

  List<Widget> _text(BuildContext context, UiStyle s) => [
        _Group(tr('Headings font'), [_FontGrid(selected: s.font, onPick: (f) => _set(s.copyWith(font: f)))]),
        _Group(tr('Font for the rest'), [
          PillTabs<bool>(
            values: const [false, true],
            selected: s.bodyFont != null,
            label: (v) => v ? tr('Another one') : tr('Same font'),
            onChanged: (v) => _set(s.copyWith(bodyFont: () => v ? (s.font == FontChoice.inter ? FontChoice.figtree : FontChoice.inter) : null)),
          ),
          if (s.bodyFont != null) ...[
            const SizedBox(height: 12),
            _FontGrid(selected: s.bodyFont!, onPick: (f) => _set(s.copyWith(bodyFont: () => f))),
          ],
        ]),
        _Group(tr('Size and spacing'), [
          _SliderRow(label: tr('Size'), value: s.textScale, min: .85, max: 1.3, divisions: 9, onChanged: (v) => _set(s.copyWith(textScale: v))),
          _SliderRow(
            label: tr('Letters'),
            value: s.tracking,
            min: -1,
            max: 1,
            divisions: 8,
            words: (v) => v == 0 ? tr('Normal') : (v < 0 ? tr('Tight') : tr('Airy')),
            onChanged: (v) => _set(s.copyWith(tracking: v)),
          ),
          _Switch(tr('Bold text'), null, s.boldText, (v) => _set(s.copyWith(boldText: v))),
          _Switch(tr('Compact layout'), tr('Fits more on the screen'), s.compact, (v) => _set(s.copyWith(compact: v))),
        ]),
      ];

  List<Widget> _shapes(BuildContext context, UiStyle s) {
    final t = context.t;
    return [
      _Group(tr('Corners'), [
        _Choices<CornerStyle>(
          values: CornerStyle.values,
          selected: s.corners,
          label: (v) => tr(v.label),
          preview: (v, sel) => Container(
            width: 44,
            height: 32,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(math.min(16, v.lg * .5)), border: Border.all(color: t.ink, width: 2)),
          ),
          onPick: (v) => _set(s.copyWith(corners: v)),
        ),
      ]),
      _Group(tr('Badges'), note: tr('The shape behind small icons'), [
        _Choices<BadgeShape>(
          values: BadgeShape.values,
          selected: s.badge,
          label: (v) => tr(v.label),
          preview: (v, sel) => Container(
            width: 36,
            height: 36,
            decoration: ShapeDecoration(color: t.accent, shape: ExpressiveShapeBorder(ExpressiveShape.cookie9, style: v)),
            child: Icon(UiIcons.favorite, size: 17, color: t.onAccent),
          ),
          onPick: (v) => _set(s.copyWith(badge: v)),
        ),
      ]),
      _Group(tr('Icons'), [
        _Choices<IconStyle>(
          values: IconStyle.values,
          selected: s.icons,
          label: (v) => tr(v.label),
          tile: 130,
          preview: (v, sel) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (final i in sampleIcons(v)) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Icon(i, size: 24, color: t.ink)),
          ]),
          onPick: (v) => _set(s.copyWith(icons: v)),
        ),
        _Switch(tr('Colourful icons'), s.colorfulIcons ? tr('Each icon in its own colour') : tr('Every icon in your accent colour'), s.colorfulIcons, (v) {
          _set(s.copyWith(colorfulIcons: v));
          rebuildEverything();
        }),
      ]),
    ];
  }

  List<Widget> _cards(BuildContext context, UiStyle s) {
    final t = context.t;
    return [
      _Group(tr('Cards'), [
        _Choices<CardStyle>(
          values: CardStyle.values,
          selected: s.card,
          label: (v) => tr(v.label),
          preview: (v, _) => Container(width: 58, height: 34, decoration: cardSwatch(v, t, BorderRadius.circular(8))),
          onPick: (v) => _set(s.copyWith(card: v)),
        ),
        const SizedBox(height: 10),
        _SliderRow(label: tr('Shadow'), value: s.shadow, onChanged: (v) => _set(s.copyWith(shadow: v))),
        _SliderRow(label: tr('Outline'), value: s.outline, max: 3, divisions: 6, words: (v) => v == 0 ? tr('None') : '${v % 1 == 0 ? v.toInt() : v}', onChanged: (v) => _set(s.copyWith(outline: v))),
      ]),
      _Group(tr('Top cards'), note: tr('The big coloured card on a screen'), [
        _Choices<HeroStyle>(
          values: HeroStyle.values,
          selected: s.hero,
          label: (v) => tr(v.label),
          preview: (v, _) => _HeroSwatch(style: v),
          onPick: (v) => _set(s.copyWith(hero: v)),
        ),
        _Switch(tr('Turning shapes'), tr('Quiet shapes that move on top cards'), s.decorations, (v) => _set(s.copyWith(decorations: v))),
      ]),
      _Group(tr('Progress bars'), [
        _Choices<ProgressStyle>(
          values: ProgressStyle.values,
          selected: s.progress,
          label: (v) => tr(v.label),
          height: 26,
          preview: (v, _) => SizedBox(width: 70, child: _MiniProgress(style: v, color: t.accent, track: t.accent.withValues(alpha: .2))),
          onPick: (v) => _set(s.copyWith(progress: v)),
        ),
      ]),
    ];
  }

  List<Widget> _controls(BuildContext context, UiStyle s) => [
        _Group(tr('Buttons'), [
          _Choices<ButtonLook>(
            values: ButtonLook.values,
            selected: s.button,
            label: (v) => tr(v.label),
            preview: (v, _) => _ButtonSwatch(look: v),
            onPick: (v) => _set(s.copyWith(button: v)),
          ),
        ]),
        _Group(tr('Switches and sliders'), [
          _Choices<ControlStyle>(
            values: ControlStyle.values,
            selected: s.controls,
            label: (v) => tr(v.label),
            preview: (v, _) => _ControlSwatch(style: v),
            onPick: (v) => _set(s.copyWith(controls: v)),
          ),
        ]),
        _Group(tr('Text boxes'), [
          _Choices<InputStyle>(
            values: InputStyle.values,
            selected: s.input,
            label: (v) => tr(v.label),
            preview: (v, _) => _InputSwatch(style: v),
            onPick: (v) => _set(s.copyWith(input: v)),
          ),
        ]),
      ];

  List<Widget> _motion(BuildContext context, UiStyle s) => [
        _Group(tr('How things move'), note: tr('Tap one to see it'), [
          for (final m in MotionStyle.values) _MotionRow(style: m, selected: s.motion == m, onTap: () => _set(s.copyWith(motion: m))),
        ]),
        _Group(tr('Speed'), [
          _SliderRow(
            label: tr('Speed'),
            value: s.speed,
            min: .5,
            max: 1.5,
            divisions: 4,
            words: (v) => v == 1 ? tr('Normal') : (v < 1 ? tr('Slower') : tr('Faster')),
            onChanged: s.noMotion ? null : (v) => _set(s.copyWith(speed: v)),
          ),
        ]),
      ];

  List<Widget> _background(BuildContext context, UiStyle s) => [
        _Group(tr('Behind every screen'), [
          _Choices<BackdropStyle>(
            values: BackdropStyle.values,
            selected: s.backdrop,
            label: (v) => tr(v.label),
            height: 56,
            preview: (v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Container(
                foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: context.t.line)),
                width: 80,
                height: 56,
                child: v == BackdropStyle.plain ? ColoredBox(color: context.t.bg) : AmbientBackground(style: v, still: true, child: const SizedBox.expand()),
              ),
            ),
            onPick: (v) => _set(s.copyWith(backdrop: v)),
          ),
        ]),
        if (!s.usesGlass)
          ListTile(
            leading: Icon(UiIcons.blur_on),
            title: Text(tr('Liquid Glass')),
            subtitle: Text(tr('Choose Glass cards to shape the glass here')),
            onTap: () => _open(StudioTab.cards),
            trailing: Icon(UiIcons.chevron_right),
          )
        else
          _Group(tr('Liquid Glass'), note: tr('How deep, blurry, frosted and tinted the glass is'), trailing: const BetaTag(), [
            const _GlassDemo(),
            const SizedBox(height: 8),
            _SliderRow(label: tr('Depth'), value: s.depth, onChanged: (v) => _set(s.copyWith(depth: v))),
            _SliderRow(label: tr('Blur'), value: s.blur, onChanged: (v) => _set(s.copyWith(blur: v))),
            _SliderRow(label: tr('Frost'), value: s.frost, onChanged: (v) => _set(s.copyWith(frost: v))),
            _SliderRow(label: tr('Tint'), value: s.tint, onChanged: (v) => _set(s.copyWith(tint: v))),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (name, d, b, f, ti) in [
                (tr('Clear'), .35, .15, 0.0, .1),
                (tr('Regular'), .5, .5, .5, .35),
                (tr('Frosted'), .45, .85, .9, .55),
                (tr('Deep'), 1.0, .45, .35, .3),
              ])
                ActionChip(label: Text(name), onPressed: () => _set(s.copyWith(depth: d, blur: b, frost: f, tint: ti))),
            ]),
            _Switch(tr('Refraction'), tr('Glass bends what is behind it. Uses more battery; turn off on slow phones.'), s.refraction, (v) => _set(s.copyWith(refraction: v))),
            _Switch(tr('Reflections & light edges'), null, s.reflections, (v) => _set(s.copyWith(reflections: v))),
            _Switch(tr('Colour glow behind screens'), tr('Gives the glass something to show through'), s.ambient, (v) => _set(s.copyWith(ambient: v))),
          ]),
      ];
}

// ───────────────────────── Themes ─────────────────────────

class _ThemesPage extends ConsumerStatefulWidget {
  const _ThemesPage();
  @override
  ConsumerState<_ThemesPage> createState() => _ThemesPageState();
}

class _ThemesPageState extends ConsumerState<_ThemesPage> {
  ThemeGroup? _group;

  @override
  Widget build(BuildContext context) {
    final cur = ref.watch(uiStyleProvider).preset;
    final list = [for (final p in ThemePreset.all) if (_group == null || p.group == _group) p];
    final prefs = ref.read(prefsProvider);
    final colours = prefs.getBool('themeColors') ?? true;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const FavThemeStrip(),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(children: [
          for (final g in [null, ...ThemeGroup.values])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(g == null ? trf('All {n}', {'n': ThemePreset.all.length}) : tr(g.label), overflow: TextOverflow.visible),
                selected: _group == g,
                showCheckmark: false,
                onSelected: (_) => setState(() => _group = g),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, box) {
        final n = math.max(2, (box.maxWidth / 190).floor());
        final w = (box.maxWidth - 12 * (n - 1)) / n - .01;
        return Wrap(spacing: 12, runSpacing: 14, children: [
          for (final p in list)
            SizedBox(
              key: ValueKey(p.id),
              width: w,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(height: 228, child: ThemePresetCard(preset: p, width: null, selected: cur == p.id, onTap: () => _pickTheme(context, ref, p))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: Text(tr(p.description), maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.bodySmall),
                ),
              ]),
            ),
        ]);
      }),
      const SizedBox(height: 12),
      _Switch(tr('Use each theme\'s own colour'), colours ? tr('Your own colour comes back with a theme that has none') : tr('Themes keep the colour you have now'), colours, (v) {
        prefs.setBool('themeColors', v);
        setState(() {});
      }),
    ]);
  }
}

/// Auto, Light, Dark, or light by day and dark after sunset.
class ThemeModePicker extends ConsumerWidget {
  const ThemeModePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (final (key, label) in [('system', tr('Auto')), ('light', tr('Light')), ('dark', tr('Dark')), ('sun', tr('Sunset'))]) ...[
          if (key != 'system') const SizedBox(width: 8),
          Expanded(
            child: _ModeCard(
              kind: key,
              label: label,
              selected: key == 'sun' ? s.sunMode : (!s.sunMode && s.themeMode.name == key),
              onTap: () {
                HapticFeedback.selectionClick();
                key == 'sun' ? ctrl.setSunMode(true) : ctrl.setThemeMode(ThemeMode.values.byName(key));
              },
            ),
          ),
        ],
      ]),
      if (s.sunMode)
        Builder(builder: (context) {
          final sun = SunTimes.forDay(DateTime.now());
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              Icon(UiIcons.wb_twilight, size: 18, color: t.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trf('Light from sunrise ({rise}), dark from sunset ({set})', {'rise': TimeOfDay.fromDateTime(sun.sunrise).format(context), 'set': TimeOfDay.fromDateTime(sun.sunset).format(context)}),
                  style: context.text.bodySmall,
                ),
              ),
            ]),
          );
        }),
    ]);
  }
}

class _ModeCard extends ConsumerWidget {
  const _ModeCard({required this.kind, required this.label, required this.selected, required this.onTap});
  final String kind, label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(settingsProvider);
    Widget screen(bool dark) {
      final b = dark ? Brightness.dark : Brightness.light;
      final p = AppTokens.forStyle(UiStyle.current, b, settings.accentFor(b));
      return Container(
        color: p.bg,
        padding: const EdgeInsets.all(6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 14, decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(5))),
          const SizedBox(height: 5),
          Container(height: 4, width: 24, color: p.muted),
          const SizedBox(height: 5),
          Expanded(child: Container(decoration: BoxDecoration(color: p.surface.withValues(alpha: 1), border: Border.all(color: p.line, width: .8), borderRadius: BorderRadius.circular(5)))),
        ]),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Column(children: [
          AnimatedContainer(
            duration: Motion.quick,
            height: 84,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? readableOn(t.accent, t.bg) : t.line, width: selected ? 2.4 : 1)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(fit: StackFit.expand, children: [
                switch (kind) {
                  'light' => screen(false),
                  'dark' => screen(true),
                  _ => Row(children: [Expanded(child: screen(false)), Expanded(child: screen(true))]),
                },
                if (kind == 'sun')
                  Center(
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(color: Color(0xFFD97706), shape: BoxShape.circle),
                      child: Icon(UiIcons.wb_twilight, color: Colors.white, size: 15),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: context.text.labelMedium?.copyWith(color: selected ? t.ink : t.muted, fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
        ]),
      ),
    );
  }
}

// ───────────────────────── Pieces of the screen ─────────────────────────

/// The pages, in one line that scrolls; the open one stays in view.
class _TabStrip extends StatefulWidget {
  const _TabStrip({required this.selected, required this.onPick});
  final StudioTab selected;
  final ValueChanged<StudioTab> onPick;
  @override
  State<_TabStrip> createState() => _TabStripState();
}

class _TabStripState extends State<_TabStrip> {
  final _keys = {for (final t in StudioTab.values) t: GlobalKey()};

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _keys[widget.selected]?.currentContext;
        if (c != null && c.mounted) Scrollable.ensureVisible(c, alignment: .5, duration: Motion.medium, curve: Motion.emphasized);
      });

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(_TabStrip old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _reveal();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(children: [
        for (final tab in StudioTab.values)
          Semantics(
            key: _keys[tab],
            button: true,
            selected: tab == widget.selected,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onPick(tab),
              child: Builder(builder: (context) {
                final on = tab == widget.selected;
                final c = on ? t.onAccent : t.muted;
                return AnimatedContainer(
                  duration: Motion.quick,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: on ? t.accent : t.accent.withValues(alpha: 0), borderRadius: BorderRadius.circular(AppTokens.rMd)),
                  child: Row(children: [
                    Icon(tab.icon, size: 19, color: c),
                    const SizedBox(width: 7),
                    Text(tr(tab.label), style: context.text.labelLarge?.copyWith(color: on ? c : t.ink, fontWeight: on ? FontWeight.w800 : FontWeight.w600)),
                  ]),
                );
              }),
            ),
          ),
      ]),
    );
  }
}

/// A titled part of a page.
class _Group extends StatelessWidget {
  const _Group(this.title, this.children, {this.note, this.trailing});
  final String title;
  final String? note;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Flexible(child: Text(title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w800))), ?trailing]),
          if (note != null) Text(note!, style: context.text.bodySmall),
          const SizedBox(height: 10),
          ...children,
        ]),
      );
}

class _Switch extends StatelessWidget {
  const _Switch(this.title, this.note, this.value, this.onChanged);
  final String title;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) =>
      AppSwitchTile(contentPadding: EdgeInsets.zero, value: value, title: Text(title), subtitle: note == null ? null : Text(note!), onChanged: onChanged);
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.label, required this.value, required this.onChanged, this.min = 0, this.max = 1, this.divisions, this.words});
  final String label;
  final double value, min, max;
  final int? divisions;
  final String Function(double)? words;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(width: 78, child: Text(label, style: context.text.labelLarge)),
        Expanded(child: AppSlider(value: value, min: min, max: max, divisions: divisions, onChanged: onChanged)),
        SizedBox(width: 54, child: Text(words?.call(value) ?? '${(value * 100).round()}%', maxLines: 1, textAlign: TextAlign.end, style: context.text.labelMedium)),
      ]);
}

class _FontGrid extends StatelessWidget {
  const _FontGrid({required this.selected, required this.onPick});
  final FontChoice selected;
  final ValueChanged<FontChoice> onPick;

  @override
  Widget build(BuildContext context) => _Choices<FontChoice>(
        values: FontChoice.values,
        selected: selected,
        label: (f) => f.family,
        height: 38,
        preview: (f, _) => Text('Aa 12', maxLines: 1, style: _font(f, context.text.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
        onPick: onPick,
      );
}

/// Sparkles that burst and spin with every tap.
class _SurpriseButton extends StatefulWidget {
  const _SurpriseButton({required this.onTap});
  final VoidCallback onTap;
  @override
  State<_SurpriseButton> createState() => _SurpriseButtonState();
}

class _SurpriseButtonState extends State<_SurpriseButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tr('Surprise me'),
        onPressed: () {
          _c.forward(from: 0);
          widget.onTap();
        },
        icon: AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.rotate(
            angle: Curves.easeOutBack.transform(_c.value) * 2 * math.pi,
            child: Transform.scale(scale: 1 + .4 * (1 - (2 * _c.value - 1).abs()), child: child),
          ),
          child: Icon(UiIcons.auto_awesome),
        ),
      );
}

// ───────────────────────── Live samples ─────────────────────────

/// The look on real pieces, at their real size.
class _LookSample extends StatefulWidget {
  const _LookSample();
  @override
  State<_LookSample> createState() => _LookSampleState();
}

class _LookSampleState extends State<_LookSample> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HeroCard(
        child: Builder(builder: (context) {
          final ink = UiStyle.current.hero == HeroStyle.glass ? t.ink : t.onAccent;
          return Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Balance'), style: context.text.labelMedium?.copyWith(color: ink)),
                Text('12,450', style: context.text.headlineSmall?.copyWith(color: ink)),
              ]),
            ),
            Icon(UiIcons.account_balance_wallet, color: ink, size: 28),
          ]);
        }),
      ),
      const SizedBox(height: 8),
      AppCard(
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
        child: Row(children: [
          SymbolBadge(icon: UiIcons.restaurant, color: t.accent, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Lunch'), maxLines: 1, style: context.text.titleSmall),
              Text(tr('Today, 1:20 pm'), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodySmall),
            ]),
          ),
          AppTag(tr('Paid'), tone: Tone.success),
          const SizedBox(width: 6),
          AppSwitch(value: _on, onChanged: (v) => setState(() => _on = v)),
        ]),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: AppButton(tr('Save'), wide: true, small: true, onPressed: () {})),
        const SizedBox(width: 8),
        Expanded(child: AppButton(tr('Cancel'), wide: true, small: true, kind: AppButtonKind.outline, onPressed: () {})),
      ]),
    ]);
  }
}

/// Buttons, a text box, a switch and a slider, to try.
class _ControlsSample extends StatefulWidget {
  const _ControlsSample();
  @override
  State<_ControlsSample> createState() => _ControlsSampleState();
}

class _ControlsSampleState extends State<_ControlsSample> {
  bool _on = true, _check = true;
  double _v = .6;
  int _seg = 0;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(decoration: InputDecoration(hintText: tr('Try typing here'), prefixIcon: Icon(UiIcons.edit))),
        Row(children: [
          Checkbox(value: _check, onChanged: (v) => setState(() => _check = v ?? false)),
          Expanded(child: AppSlider(value: _v, onChanged: (v) => setState(() => _v = v))),
          AppSwitch(value: _on, onChanged: (v) => setState(() => _on = v)),
        ]),
        Row(children: [
          Expanded(child: AppButton(tr('Save'), wide: true, small: true, onPressed: () {})),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: PillTabs<int>(values: const [0, 1, 2], selected: _seg, label: (i) => [tr('Day'), tr('Week'), tr('Month')][i], onChanged: (i) => setState(() => _seg = i)),
          ),
        ]),
      ]);
}

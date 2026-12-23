import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../branding/logo.dart';
import '../i18n/i18n.dart';
import '../motion/motion.dart';
import '../theme/tokens.dart';
import '../theme/ui_icons.dart';
import '../widgets/common.dart';
import '../widgets/glass_modals.dart';
import '../services/brand_service.dart';
import '../services/settings_service.dart';
import '../studio_brand.dart';
import 'accent_picker.dart';

/// Settings → Appearance → App icon & logo: the logo on your
/// phone's Home screen and inside the app, in the brand colourways, any
/// accent colour, or your own colours.
class AppIconScreen extends ConsumerWidget {
  const AppIconScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final brand = ref.watch(brandProvider);
    final accentName = ref.watch(settingsProvider).accentName;
    final iconWay = LogoWay.byId(brand.icon) ?? LogoWay.all.first;
    final brandWays = LogoWay.all.where((w) => !w.accent).toList();
    final accentWays = LogoWay.all.where((w) => w.accent).toList();
    // Your accent colour's own icon (or the closest one for your own hex colour).
    final myAccentWay = LogoWay.forAccent(accentName) ?? LogoWay.closestAccent(t.accent);

    return Scaffold(
      appBar: AppBar(title: Text(tr('App icon & logo'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 48), children: [
        Reveal(child: _HomePreview(way: iconWay)),

        // ── App icon
        SectionHeader(tr('App icon')),
        Text(tr('The logo on your Home screen and in the app list.'), style: context.text.bodySmall),
        const SizedBox(height: 12),
        _Label(tr('Brand colours')),
        _Grid(children: [
          for (final w in brandWays) _Choice(selected: brand.icon == w.id, label: _short(w), onTap: () => _setIcon(context, ref, w.id), child: LogoMark.way(w, size: 56)),
        ]),
        const SizedBox(height: 14),
        _Label(tr('Accent colours')),
        _AccentRow(ways: accentWays, selectedId: brand.icon, highlight: myAccentWay?.id, onTap: (w) => _setIcon(context, ref, w.id)),
        const SizedBox(height: 14),
        AppCard(
          color: t.accent.withValues(alpha: .10),
          child: Row(children: [
            Icon(UiIcons.info_outline, color: t.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(tr('Android swaps the icon in a few seconds; the app may close once while it does. If the Home screen icon disappears, add it again from the app list.'),
                  style: context.text.bodySmall?.copyWith(color: t.ink)),
            ),
          ]),
        ),

        // ── Logo inside the app
        SectionHeader(tr('Logo inside the app')),
        Text(tr('Shown on Home, in Settings and on screens across the app.'), style: context.text.bodySmall),
        const SizedBox(height: 12),
        _Grid(children: [
          _Choice(selected: brand.logo == 'accent', label: tr('Accent'), onTap: () => _setLogo(ref, 'accent'), child: const AppLogo(size: 56, choice: 'accent')),
          _Choice(
            selected: brand.logo == 'custom',
            label: tr('My colours'),
            onTap: () => _customLogo(context, ref),
            child: brand.logoFg == null
                ? Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: t.accent, width: 1.5), color: t.accent.withValues(alpha: .08)),
                    child: Icon(UiIcons.palette, color: t.accent, size: 26),
                  )
                : const AppLogo(size: 56, choice: 'custom'),
          ),
          for (final w in brandWays) _Choice(selected: brand.logo == w.id, label: _short(w), onTap: () => _setLogo(ref, w.id), child: LogoMark.way(w, size: 56)),
        ]),
        if (brand.logo == 'custom') ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: () => _customLogo(context, ref), icon: Icon(UiIcons.edit), label: Text(tr('Change my colours'))),
          ),
        ],

        // ── Your own colours on the Home screen
        SectionHeader(tr('Your logo on the Home screen')),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const AppLogo(size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  trf('Android only switches between the icons built into the app. To use exactly your logo colours, add a Home screen shortcut that opens {app}.', {'app': StudioBrand.current.appName}),
                  style: context.text.bodySmall,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => _pinLogo(context, ref), icon: Icon(UiIcons.space_dashboard), label: Text(tr('Add my logo to the Home screen'))),
          ]),
        ),
      ]),
    );
  }

  static String _short(LogoWay w) => w.shortName ?? w.name;

  void _setLogo(WidgetRef ref, String id) {
    HapticFeedback.selectionClick();
    ref.read(brandProvider.notifier).setLogo(id);
  }

  Future<void> _customLogo(BuildContext context, WidgetRef ref) async {
    final b = ref.read(brandProvider);
    final r = await showAppSheet<(Color, Color)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CustomLogoSheet(fg: b.logoFg ?? StudioBrand.current.logoOnDark, bg: b.logoBg ?? StudioBrand.current.colors.values.first),
    );
    if (r == null) return;
    HapticFeedback.mediumImpact();
    ref.read(brandProvider.notifier).setCustomLogo(r.$1, r.$2);
  }

  Future<void> _setIcon(BuildContext context, WidgetRef ref, String id) async {
    if (ref.read(brandProvider).icon == id) return;
    final ok = await confirm(
      context,
      title: tr('Change the app icon?'),
      message: tr('Android swaps it in a few seconds. The app may close once; just open it again.'),
      confirmText: tr('Change'),
      destructive: false,
    );
    if (!ok) return;
    HapticFeedback.mediumImpact();
    final done = await ref.read(brandProvider.notifier).setLauncherIcon(id);
    if (context.mounted) {
      if (done) {
        showSuccessBurst(context);
        toast(context, tr('App icon changed'), icon: UiIcons.check_circle);
      } else {
        toastError(context, tr('Could not change the icon on this phone.'));
      }
    }
  }

  Future<void> _pinLogo(BuildContext context, WidgetRef ref) async {
    final b = ref.read(brandProvider);
    final accent = context.t.accent;
    final way = LogoWay.byId(b.logo);
    final (Color fg, Color bg) = b.logo == 'custom' && b.logoFg != null && b.logoBg != null
        ? (b.logoFg!, b.logoBg!)
        : way != null
            ? (way.fg, way.bg)
            : (logoOn(accent).fg, accent);
    final png = await renderLogoPng(fg: fg, bg: bg);
    if (png == null || !context.mounted) return;
    final ok = await BrandCtrl.pinShortcut(png);
    if (!context.mounted) return;
    if (ok) {
      toast(context, tr('Confirm on the next screen to add it to your Home screen'), icon: UiIcons.space_dashboard);
    } else {
      toastError(context, tr('This phone does not allow adding shortcuts to the Home screen.'));
    }
  }
}

/// Pick the crest colour and the background colour, with a live preview.
class _CustomLogoSheet extends StatefulWidget {
  const _CustomLogoSheet({required this.fg, required this.bg});
  final Color fg, bg;
  @override
  State<_CustomLogoSheet> createState() => _CustomLogoSheetState();
}

class _CustomLogoSheetState extends State<_CustomLogoSheet> {
  late Color _fg = widget.fg, _bg = widget.bg;

  static List<Color> get _quick => [...StudioBrand.current.colors.values, StudioBrand.current.logoOnDark, StudioBrand.current.logoOnLight, Colors.white, Colors.black];

  Future<void> _pick(bool fg) async {
    final c = await showAccentPicker(context, initial: fg ? _fg : _bg);
    if (c != null) setState(() => fg ? _fg = c : _bg = c);
  }

  Widget _row(String label, Color value, bool fg) {
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(label, style: context.text.titleSmall),
        const Spacer(),
        Text(AppTokens.hexOf(value), style: context.text.labelMedium?.copyWith(color: t.muted)),
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final c in [..._quick, ...AppTokens.accents.values.take(14)])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Pressable(
                onTap: () => setState(() => fg ? _fg = c : _bg = c),
                child: AnimatedContainer(
                  duration: Motion.medium,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: value == c ? t.accent : t.line, width: value == c ? 3 : 1)),
                ),
              ),
            ),
          Pressable(
            onTap: () => _pick(fg),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [Colors.red, Colors.yellow, Colors.green, Colors.cyan, Colors.blue, Colors.purple, Colors.red]),
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white),
            ),
          ),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = (_fg.computeLuminance() + .05) / (_bg.computeLuminance() + .05);
    final contrast = r < 1 ? 1 / r : r;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('My logo colours'), style: context.text.titleLarge),
          const SizedBox(height: 16),
          Center(
            child: AnimatedSwitcher(
              duration: Motion.medium,
              transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Motion.pop), child: c),
              child: LogoMark(key: ValueKey('${_fg.toARGB32()}${_bg.toARGB32()}'), size: 120, fg: _fg, bg: _bg, shadow: true),
            ),
          ),
          if (contrast < 2.2) ...[
            const SizedBox(height: 8),
            Text(tr('These two colours are close: the logo may be hard to see.'),
                textAlign: TextAlign.center, style: context.text.bodySmall?.copyWith(color: context.t.warning)),
          ],
          const SizedBox(height: 16),
          _row(tr('Logo colour'), _fg, true),
          const SizedBox(height: 12),
          _row(tr('Background colour'), _bg, false),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  final f = _fg;
                  _fg = _bg;
                  _bg = f;
                }),
                icon: Icon(UiIcons.swap_vert),
                label: Text(tr('Swap')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: FilledButton(onPressed: () => Navigator.pop(context, (_fg, _bg)), child: Text(tr('Use these colours')))),
          ]),
        ]),
      ),
    );
  }
}

/// A mini phone Home screen with the chosen icon.
class _HomePreview extends StatelessWidget {
  const _HomePreview({required this.way});
  final LogoWay way;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    Widget fake(Color c) => Container(width: 44, height: 44, decoration: BoxDecoration(color: c.withValues(alpha: .55), shape: BoxShape.circle));
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.rXl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(way.bg, Colors.black, .55)!, const Color(0xFF101418), Color.lerp(t.accent, Colors.black, .7)!],
        ),
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [fake(Colors.blueGrey), fake(Colors.teal), fake(Colors.orange), fake(Colors.indigo)]),
        const Spacer(),
        // The chosen icon springs in whenever it changes.
        AnimatedSwitcher(
          duration: Motion.medium,
          transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Motion.pop), child: c),
          child: Column(key: ValueKey(way.id), mainAxisSize: MainAxisSize.min, children: [
            LogoMark.way(way, size: 70, shadow: true),
            const SizedBox(height: 6),
            Text(StudioBrand.current.appName, style: context.text.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text.toUpperCase(), style: context.text.labelSmall?.copyWith(color: context.t.muted, fontWeight: FontWeight.w800, letterSpacing: .8)),
      );
}

/// Every accent colour's crest in a row; yours comes first.
class _AccentRow extends StatelessWidget {
  const _AccentRow({required this.ways, required this.selectedId, required this.highlight, required this.onTap});
  final List<LogoWay> ways;
  final String selectedId;
  final String? highlight;
  final ValueChanged<LogoWay> onTap;

  @override
  Widget build(BuildContext context) {
    final list = [...ways.where((w) => w.id == highlight), ...ways.where((w) => w.id != highlight)];
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final w = list[i];
          return SizedBox(
            width: 70,
            child: _Choice(
              selected: w.id == selectedId,
              label: w.id == highlight ? tr('Your accent') : w.name,
              onTap: () => onTap(w),
              child: LogoMark.way(w, size: 56),
            ),
          );
        },
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: .86,
        children: [for (final (i, c) in children.indexed) Reveal(index: i < 8 ? i : 0, child: c)],
      );
}

class _Choice extends StatelessWidget {
  const _Choice({required this.selected, required this.label, required this.onTap, required this.child});
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Pressable(
      onTap: onTap,
      child: Column(children: [
        Stack(clipBehavior: Clip.none, children: [
          AnimatedContainer(
            duration: Motion.medium,
            curve: Motion.spring,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? t.accent : Colors.transparent, width: 2.5)),
            child: AnimatedScale(scale: selected ? 1.06 : 1, duration: Motion.medium, curve: Motion.pop, child: SizedBox.square(dimension: 56, child: child)),
          ),
          if (selected) Positioned(right: -2, bottom: -2, child: Icon(UiIcons.check_circle, color: t.accent, size: 20)),
        ]),
        const SizedBox(height: 4),
        Text(label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelSmall?.copyWith(fontSize: 10.5, height: 1.15, fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
      ]),
    );
  }
}

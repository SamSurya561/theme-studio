part of 'theme_studio_screen.dart';

// The small pictures of every option.

/// Three sample icons in a given icon style (for previews).
List<IconData> sampleIcons(IconStyle s) => switch (s) {
      IconStyle.rounded => const [Icons.home_rounded, Icons.receipt_long_rounded, Icons.settings_rounded],
      IconStyle.outlined => const [Icons.home_outlined, Icons.receipt_long_outlined, Icons.settings_outlined],
      IconStyle.sharp => const [Icons.home_sharp, Icons.receipt_long_sharp, Icons.settings_sharp],
      IconStyle.filled => const [Icons.home, Icons.receipt_long, Icons.settings],
    };

TextStyle _font(FontChoice f, TextStyle? base) => fontStyle(f, base);

/// Applies a theme, with its colours unless the person keeps their own.
void _pickTheme(BuildContext context, WidgetRef ref, ThemePreset p) {
  HapticFeedback.mediumImpact();
  ref.read(uiStyleProvider.notifier).applyPreset(p, color: ref.read(prefsProvider).getBool('themeColors') ?? true);
  if (!p.beta) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(tr('Liquid Glass is in beta: it may look different on some phones and use more battery. Turn Refraction off in Theme Studio → Background if it feels slow.')),
    ));
}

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
              onTap: () => _pickTheme(context, ref, p),
            ),
          );
        },
      ),
    );
  }
}

/// A theme as a little phone, in the very colours you would get: its cards,
/// badge shape, icons, font, button, progress bar and bottom bar.
class ThemePresetCard extends ConsumerWidget {
  const ThemePresetCard({super.key, required this.preset, required this.selected, required this.onTap, this.width = 150, this.accent});
  final ThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  /// Null: as wide as there is room.
  final double? width;

  /// Show it in this colour instead of the theme's own.
  final Color? accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final s = preset.style;
    final settings = ref.watch(settingsProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final own = accent ?? AppTokens.colorFor((dark ? preset.accentDark : null) ?? preset.accent ?? (dark ? settings.darkAccentName ?? settings.accentName : settings.accentName));
    final p = AppTokens.forStyle(s, dark ? Brightness.dark : Brightness.light, own);
    final acc = p.accent, surf = p.surface.withValues(alpha: 1), ink = p.ink;
    final rc = s.corners.lg * .45;
    final icons = sampleIcons(s.icons);

    Widget miniCard(IconData icon) => Expanded(
          child: Container(
            height: 36,
            padding: const EdgeInsets.all(6),
            decoration: cardSwatch(s.card, p, BorderRadius.circular(rc)),
            child: Row(children: [
              Container(
                width: 22,
                height: 22,
                decoration: ShapeDecoration(color: acc.withValues(alpha: .18), shape: ExpressiveShapeBorder(ExpressiveShape.cookie9, style: s.badge)),
                child: Icon(icon, size: 13, color: readableOn(acc, surf)),
              ),
              const SizedBox(width: 5),
              Expanded(child: Container(height: 5, decoration: BoxDecoration(color: ink.withValues(alpha: .18), borderRadius: BorderRadius.circular(3)))),
            ]),
          ),
        );

    final docked = !s.nav.floats;
    final button = s.button == ButtonLook.outline
        ? BoxDecoration(borderRadius: BorderRadius.circular(rc * .7), border: Border.all(color: acc, width: 1.2))
        : BoxDecoration(
            color: s.button == ButtonLook.tonal ? acc.withValues(alpha: .2) : acc,
            borderRadius: BorderRadius.circular(switch (s.button) { ButtonLook.square => 0, ButtonLook.pill => 99, _ => s.corners.md >= 14 ? 99 : rc * .7 }),
            border: s.card == CardStyle.brutal ? Border.all(color: ink, width: 1.4) : null,
          );
    final screen = Padding(
      padding: const EdgeInsets.fromLTRB(9, 10, 9, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _HeroSwatch(
          style: s.hero,
          tokens: p,
          width: double.infinity,
          height: 36,
          radius: rc * 1.1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('12,450', maxLines: 1, style: _font(s.font, TextStyle(color: s.hero == HeroStyle.glass ? ink : p.onAccent, fontWeight: FontWeight.w800, fontSize: 12.5))),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Row(children: [miniCard(icons[0]), const SizedBox(width: 6), miniCard(icons[1])]),
        const SizedBox(height: 8),
        _MiniProgress(style: s.progress, color: acc, track: ink.withValues(alpha: .12)),
        const SizedBox(height: 8),
        Row(children: [
          Container(width: 44, height: 15, decoration: button),
          const SizedBox(width: 6),
          Expanded(child: Container(height: 5, decoration: BoxDecoration(color: ink.withValues(alpha: .12), borderRadius: BorderRadius.circular(3)))),
        ]),
        const Spacer(),
        Container(
          height: 19,
          margin: EdgeInsets.symmetric(horizontal: s.nav == NavStyle.island ? 22 : (docked ? 0 : 5)),
          decoration: BoxDecoration(
            color: s.nav == NavStyle.glass ? Colors.white.withValues(alpha: dark ? .15 : .55) : surf,
            borderRadius: BorderRadius.circular(docked ? math.min(rc, 5) : 99),
            border: Border.all(color: s.nav == NavStyle.glass ? Colors.white.withValues(alpha: .7) : p.line, width: .8),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (final ic in icons) Icon(ic, size: 11, color: ic == icons.first ? readableOn(acc, surf) : ink.withValues(alpha: .5)),
          ]),
        ),
      ]),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: preset.name,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.medium,
          curve: Motion.springFast,
          width: width,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? readableOn(t.accent, t.bg) : t.line, width: selected ? 2.4 : 1),
          ),
          child: Column(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Theme(
                  data: Theme.of(context).copyWith(extensions: [p]),
                  child: s.hasBackdrop
                      ? AmbientBackground(style: s.backdrop == BackdropStyle.plain ? BackdropStyle.glow : s.backdrop, still: true, child: screen)
                      : ColoredBox(color: p.bg, child: screen),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 7, 6, 5),
              child: Row(children: [
                Expanded(
                  child: Text(preset.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _font(s.font, context.text.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
                ),
                if (preset.beta) const BetaTag(),
                if (selected) Padding(padding: const EdgeInsets.only(left: 4), child: Icon(UiIcons.check_circle, color: readableOn(t.accent, t.bg), size: 20)),
              ]),
            ),
          ]),
        ),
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
    final h = switch (style) { ProgressStyle.thin => 3.0, ProgressStyle.thick => 8.0, ProgressStyle.chunky => 11.0, _ => 6.0 };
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

/// Every option at once, each with a small preview.
class _Choices<T> extends StatelessWidget {
  const _Choices({required this.values, required this.selected, required this.label, required this.preview, required this.onPick, this.tile = 98, this.height = 40});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final Widget Function(T value, bool selected) preview;
  final ValueChanged<T> onPick;

  /// How wide a tile should be, at least.
  final double tile, height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const gap = 8.0;
        final n = math.max(2, ((box.maxWidth + gap) / (tile + gap)).floor());
        // A hair less, so rounding never pushes the last one to a new line.
        final w = (box.maxWidth - gap * (n - 1)) / n - .01;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final v in values)
            _Tile(
              label: label(v),
              selected: v == selected,
              width: w,
              onTap: () => onPick(v),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(height: height, child: Center(child: preview(v, v == selected))),
                const SizedBox(height: 6),
                Text(label(v), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelMedium?.copyWith(fontWeight: v == selected ? FontWeight.w800 : FontWeight.w600)),
              ]),
            ),
        ]);
      });
}

class _Tile extends StatelessWidget {
  const _Tile({required this.selected, required this.onTap, required this.child, required this.label, this.width = 96});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.quick,
          width: width,
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          decoration: BoxDecoration(
            color: selected ? t.accent.withValues(alpha: .10) : t.surfaceAlt.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(AppTokens.rMd),
            border: Border.all(color: selected ? readableOn(t.accent, t.bg) : t.line, width: selected ? 2 : 1),
          ),
          child: child,
        ),
      ),
    );
  }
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

/// How a card of [style] looks, drawn small.
BoxDecoration cardSwatch(CardStyle style, AppTokens t, BorderRadius r) {
  final dark = t.bg.computeLuminance() < .3;
  return switch (style) {
    CardStyle.filled => BoxDecoration(borderRadius: r, color: t.surface, border: Border.all(color: t.line)),
    CardStyle.outlined => BoxDecoration(borderRadius: r, border: Border.all(color: t.muted.withValues(alpha: .6), width: 1.2)),
    CardStyle.elevated => BoxDecoration(borderRadius: r, color: t.surface, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark ? .5 : .16), blurRadius: 6, offset: const Offset(0, 3))]),
    CardStyle.glass => BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(colors: [t.accent.withValues(alpha: .25), Colors.white.withValues(alpha: dark ? .15 : .5)]),
        border: Border.all(color: Colors.white.withValues(alpha: dark ? .35 : .85)),
      ),
    CardStyle.soft => BoxDecoration(borderRadius: r, color: t.bg, boxShadow: [
        BoxShadow(color: Colors.white.withValues(alpha: dark ? .06 : .9), blurRadius: 4, offset: const Offset(-2, -2)),
        BoxShadow(color: Colors.black.withValues(alpha: dark ? .5 : .16), blurRadius: 5, offset: const Offset(2, 2)),
      ]),
    CardStyle.brutal => BoxDecoration(borderRadius: r, color: t.surface, border: Border.all(color: t.ink, width: 1.6), boxShadow: [BoxShadow(color: t.ink, offset: const Offset(2.4, 2.4))]),
    CardStyle.flat => BoxDecoration(borderRadius: r, color: t.surface),
    CardStyle.tinted => BoxDecoration(borderRadius: r, color: Color.alphaBlend(t.accent.withValues(alpha: .16), t.surface)),
    CardStyle.neon => BoxDecoration(borderRadius: r, color: t.surface, border: Border.all(color: t.accent, width: 1.2), boxShadow: [BoxShadow(color: t.accent.withValues(alpha: .4), blurRadius: 7)]),
  };
}

/// A top card drawn small, in a style.
class _HeroSwatch extends StatelessWidget {
  const _HeroSwatch({required this.style, this.tokens, this.width = 62, this.height = 34, this.radius = 9, this.child});
  final HeroStyle style;
  final AppTokens? tokens;
  final double width, height, radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = tokens ?? context.t;
    final a = t.accent;
    final r = BorderRadius.circular(style == HeroStyle.brutal ? math.min(radius, 8) : radius);
    final c = HSLColor.fromColor(a);
    final deco = switch (style) {
      HeroStyle.expressive => BoxDecoration(gradient: LinearGradient(colors: [a, t.accentDeep])),
      HeroStyle.gradient => BoxDecoration(gradient: LinearGradient(colors: [c.withHue((c.hue + 330) % 360).toColor(), a])),
      HeroStyle.glass => BoxDecoration(color: a.withValues(alpha: .3)),
      _ => BoxDecoration(color: a),
    };
    final edge = switch (style) {
      HeroStyle.glass => Border.all(color: Colors.white.withValues(alpha: .85)),
      HeroStyle.outline => Border.all(color: t.onAccent.withValues(alpha: .5), width: 1.4),
      HeroStyle.brutal => Border.all(color: t.ink, width: 1.8),
      _ => null,
    };
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(borderRadius: r, boxShadow: style == HeroStyle.brutal ? [BoxShadow(color: t.ink, offset: const Offset(2.4, 2.4))] : null),
      child: ClipRRect(
        borderRadius: r,
        child: Container(
          decoration: deco,
          foregroundDecoration: edge == null ? null : BoxDecoration(borderRadius: r, border: edge),
          child: CustomPaint(
            painter: const {HeroStyle.mesh, HeroStyle.stripes, HeroStyle.glow}.contains(style) ? HeroPainter(style, a, t.accentDeep, t.onAccent) : null,
            child: Stack(children: [
              if (style == HeroStyle.expressive)
                Positioned(
                  right: -4,
                  top: -5,
                  child: Container(width: 24, height: 24, decoration: ShapeDecoration(color: t.onAccent.withValues(alpha: .2), shape: const ExpressiveShapeBorder(ExpressiveShape.cookie9, style: BadgeShape.expressive))),
                ),
              ?child,
            ]),
          ),
        ),
      ),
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
      InputStyle.tinted => BoxDecoration(color: t.accent.withValues(alpha: .16), borderRadius: BorderRadius.circular(8)),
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
      ControlStyle.outline => (Colors.transparent, readableOn(t.accent, t.bg), readableOn(t.accent, t.bg), 99.0, 44.0, 24.0),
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
                child: Center(child: Text('12,450', style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A main button drawn small, in one of the looks.
class _ButtonSwatch extends StatelessWidget {
  const _ButtonSwatch({required this.look});
  final ButtonLook look;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final auto = UiStyle.current.corners;
    final soft = readableOn(t.accent, t.bg);
    final r = switch (look) {
      ButtonLook.square => 0.0,
      ButtonLook.rounded => 9.0,
      ButtonLook.pill => 99.0,
      _ => auto.md >= 14 ? 99.0 : auto.md * .7,
    };
    return Container(
      width: 66,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: switch (look) { ButtonLook.outline => null, ButtonLook.tonal => t.accent.withValues(alpha: .18), _ => t.accent },
        borderRadius: BorderRadius.circular(r),
        border: look == ButtonLook.outline ? Border.all(color: soft, width: 1.6) : null,
        boxShadow: look == ButtonLook.raised ? [BoxShadow(color: t.accent.withValues(alpha: .45), blurRadius: 9, offset: const Offset(0, 4))] : null,
      ),
      child: Text(tr('Save'), style: context.text.labelMedium?.copyWith(color: look == ButtonLook.outline || look == ButtonLook.tonal ? soft : t.onAccent, fontWeight: FontWeight.w700)),
    );
  }
}

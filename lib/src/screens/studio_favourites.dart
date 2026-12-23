part of 'theme_studio_screen.dart';

// Favourite themes, and theme codes.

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
        ListTile(leading: Icon(UiIcons.share), title: Text(tr('Copy theme code')), subtitle: Text(tr('To send it or use it in another app')), onTap: () => Navigator.pop(ctx, 'share')),
        ListTile(leading: Icon(UiIcons.add_box), title: Text(tr('Duplicate')), onTap: () => Navigator.pop(ctx, 'copy')),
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
    case 'share':
      await copyThemeCode(context, (style: f.style, accent: f.accent, accentDark: f.accentDark));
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
    final preset = ThemePreset(fav.id, fav.name, '', s, const [], accent: fav.accent);
    final dark = Theme.of(context).brightness == Brightness.dark;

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
              ThemePresetCard(preset: preset, selected: selected, onTap: onTap, accent: AppTokens.colorFor(dark ? fav.accentDark ?? fav.accent : fav.accent)),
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

/// Puts the code of [look] on the clipboard.
Future<void> copyThemeCode(BuildContext context, Look look) async {
  await Clipboard.setData(ClipboardData(text: LookCode.encode(look)));
  if (context.mounted) toast(context, tr('Theme code copied. Paste it anywhere.'), icon: UiIcons.content_copy);
}

/// Asks for a theme code; null when none was given.
Future<Look?> askThemeCode(BuildContext context) => showAppDialog<Look>(context: context, builder: (_) => const _CodeDialog());

class _CodeDialog extends StatefulWidget {
  const _CodeDialog();
  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _c = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _use() {
    final look = LookCode.decode(_c.text);
    if (look != null) return Navigator.pop(context, look);
    setState(() => _problem = tr('That is not a theme code. It starts with TS2-'));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr('Use a theme code')),
        content: TextField(
          controller: _c,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(hintText: 'TS2-…', errorText: _problem, errorMaxLines: 2),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final d = await Clipboard.getData(Clipboard.kTextPlain);
              if (mounted) _c.text = d?.text ?? '';
            },
            child: Text(tr('Paste')),
          ),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 44)), onPressed: _use, child: Text(tr('Use it'))),
        ],
      );
}

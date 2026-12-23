import 'package:flutter/material.dart';
import 'package:theme_studio/theme_studio.dart';

/// Every element of the plugin, live, with the name to use in code.
class ElementsPage extends StatefulWidget {
  const ElementsPage({super.key});
  @override
  State<ElementsPage> createState() => _ElementsPageState();
}

class _ElementsPageState extends State<ElementsPage> {
  String _find = '';

  // What the elements show.
  int _stars = 4, _count = 2, _step = 1, _page = 0, _shake = 0, _segment = 0;
  double _slide = .6, _ring = .64;
  bool _on = true, _tick = true, _alert = true, _busy = false;
  String? _city = 'Chennai', _plan = 'Yearly';
  final _tags = ['Food', 'Travel', 'Bills'];

  Widget _row(List<Widget> c) => Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: c);

  Widget _column(List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, w) in c.indexed) ...[if (i > 0) const SizedBox(height: 10), w],
      ]);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final demos = <(String, String, Widget Function())>[
      (
        'Buttons',
        'AppButton',
        () => _row([
              AppButton('Primary', onPressed: () => toast(context, 'Tapped', icon: UiIcons.touch_app)),
              AppButton('Tonal', kind: AppButtonKind.tonal, icon: UiIcons.favorite, onPressed: () {}),
              AppButton('Outline', kind: AppButtonKind.outline, onPressed: () {}),
              AppButton('Ghost', kind: AppButtonKind.ghost, onPressed: () {}),
              AppButton('Delete', kind: AppButtonKind.danger, icon: UiIcons.delete_outline, onPressed: () {}),
              AppButton('Off', onPressed: null),
              AppButton(
                _busy ? 'Saving' : 'Tap to save',
                small: true,
                busy: _busy,
                onPressed: () async {
                  setState(() => _busy = true);
                  await Future<void>.delayed(const Duration(seconds: 2));
                  if (mounted) setState(() => _busy = false);
                },
              ),
            ])
      ),
      (
        'Shape buttons',
        'ShapeButton',
        () => _row([
              ShapeButton(shape: ExpressiveShape.cookie9, icon: UiIcons.call_made, color: t.debit, onTap: () {}),
              ShapeButton(shape: ExpressiveShape.flower, icon: UiIcons.call_received, color: t.credit, onTap: () {}),
              ShapeButton(shape: ExpressiveShape.sunny, icon: UiIcons.add, color: t.accent, onTap: () {}),
              ShapeButton(shape: ExpressiveShape.clover, icon: UiIcons.mic, color: t.transfer, onTap: () {}),
            ])
      ),
      (
        'Tags and badges',
        'AppTag · CountBadge · SymbolBadge',
        () => _column([
              _row([
                for (final tone in Tone.values) AppTag(tone.name[0].toUpperCase() + tone.name.substring(1), tone: tone),
                const AppTag('New', tone: Tone.accent, filled: true),
              ]),
              _row([
                for (final x in _tags) AppTag(x, icon: UiIcons.tag, tone: Tone.accent, onRemove: () => setState(() => _tags.remove(x))),
                if (_tags.length < 3) AppButton('Bring back', small: true, kind: AppButtonKind.ghost, onPressed: () => setState(() => _tags..clear()..addAll(['Food', 'Travel', 'Bills']))),
              ]),
              Row(children: [
                CountBadge(count: 3, child: Icon(UiIcons.mail, size: 28)),
                const SizedBox(width: 24),
                CountBadge(count: 120, tone: Tone.accent, child: Icon(UiIcons.chat, size: 28)),
                const SizedBox(width: 24),
                SymbolBadge(icon: UiIcons.restaurant, color: t.accent),
                const SizedBox(width: 10),
                SymbolBadge(icon: UiIcons.savings, color: t.credit, filled: true),
              ]),
            ])
      ),
      (
        'Messages',
        'AppAlert · toast · confirm',
        () => _column([
              if (_alert) AppAlert(title: 'Saved', message: 'Everything is safe.', tone: Tone.success, onClose: () => setState(() => _alert = false)),
              AppAlert(title: 'Storage almost full', message: '1.2 GB left on this phone.', tone: Tone.warning, action: 'Free up space', onAction: () => toast(context, 'Cleaning…')),
              const AppAlert(title: 'Could not send', message: 'Check your internet.', tone: Tone.danger),
              _row([
                AppButton('Toast', small: true, kind: AppButtonKind.tonal, onPressed: () => toast(context, 'Hello there', icon: UiIcons.waving_hand)),
                AppButton('Ask first', small: true, kind: AppButtonKind.outline, onPressed: () => confirm(context, title: 'Delete this?', message: 'You cannot undo it.')),
              ]),
            ])
      ),
      (
        'Pop-ups',
        'showAppSheet · showAppDialog · AppPopupMenu',
        () => _row([
              AppButton('Sheet', small: true, kind: AppButtonKind.tonal, onPressed: () {
                showAppSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (context) => SafeArea(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (final (i, x) in [(UiIcons.share, 'Share'), (UiIcons.edit, 'Rename'), (UiIcons.content_copy, 'Copy')])
                        ListTile(leading: Icon(i), title: Text(x), onTap: () => Navigator.pop(context)),
                      const SizedBox(height: 8),
                    ]),
                  ),
                );
              }),
              AppButton('Dialog', small: true, kind: AppButtonKind.tonal, onPressed: () {
                showAppDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('A new look'),
                    content: const Text('Dialogs follow the theme too.'),
                    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Nice'))],
                  ),
                );
              }),
              AppPopupMenu<int>(
                icon: Icon(UiIcons.more_horiz),
                itemBuilder: (_) => [
                  for (final (i, x) in ['First', 'Second', 'Third'].indexed) PopupMenuItem(value: i, child: Text(x)),
                ],
              ),
            ])
      ),
      (
        'Text boxes',
        'TextField · SearchBox · AppSelect',
        () => _column([
              TextField(decoration: InputDecoration(labelText: 'Name', prefixIcon: Icon(UiIcons.person))),
              const TextField(decoration: InputDecoration(labelText: 'Email', errorText: 'This email is not complete')),
              SearchBox(onChanged: (_) {}),
              AppSelect<String>(
                label: 'City',
                value: _city,
                options: const [SelectOption('Chennai', 'Chennai'), SelectOption('Madurai', 'Madurai'), SelectOption('Ooty', 'Ooty')],
                onChanged: (v) => setState(() => _city = v),
              ),
            ])
      ),
      (
        'Switches, ticks and sliders',
        'AppSwitch · AppSlider · Checkbox',
        () => _column([
              AppSwitchTile(contentPadding: EdgeInsets.zero, title: const Text('Notifications'), subtitle: const Text('Sounds and banners'), value: _on, onChanged: (v) => setState(() => _on = v)),
              Row(children: [
                Checkbox(value: _tick, onChanged: (v) => setState(() => _tick = v ?? false)),
                Expanded(child: AppSlider(value: _slide, onChanged: (v) => setState(() => _slide = v))),
              ]),
              PillTabs<int>(values: const [0, 1, 2], selected: _segment, label: (i) => const ['Day', 'Week', 'Month'][i], onChanged: (i) => setState(() => _segment = i)),
            ])
      ),
      (
        'Choices',
        'ChoiceCard · NumberStepper · RatingBar',
        () => _column([
              for (final (x, note, icon) in [('Monthly', 'Stop any time', UiIcons.calendar_month), ('Yearly', 'Two months free', UiIcons.savings)])
                ChoiceCard(title: x, subtitle: note, icon: icon, selected: _plan == x, onTap: () => setState(() => _plan = x)),
              _row([
                NumberStepper(value: _count, onChanged: (v) => setState(() => _count = v)),
                RatingBar(value: _stars, onChanged: (v) => setState(() => _stars = v)),
              ]),
            ])
      ),
      (
        'Figures',
        'StatCard · Sparkline',
        () => _column([
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: StatCard(label: 'Income', value: '1,24,500', change: 12.5, icon: UiIcons.trending_up, trend: const [3, 4, 3.5, 6, 5, 8, 9])),
                const SizedBox(width: 10),
                Expanded(child: StatCard(label: 'Spent', value: '48,200', change: 4, goodWhenUp: false, icon: UiIcons.shopping_cart, trend: const [5, 4, 6, 5, 7, 6, 7.5])),
              ]),
            ])
      ),
      (
        'Progress',
        'ProgressRing · WavyProgress · StepsBar · ExpressiveLoader',
        () => _column([
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                ProgressRing(_ring),
                ProgressRing(_ring, color: t.credit, child: Icon(UiIcons.water_drop, color: t.credit)),
                const ExpressiveLoader(),
              ]),
              WavyProgress(value: _ring),
              LinearProgressIndicator(value: _ring),
              AppSlider(value: _ring, onChanged: (v) => setState(() => _ring = v)),
              StepsBar(steps: const ['Cart', 'Address', 'Pay', 'Done'], current: _step),
              _row([
                AppButton('Back', small: true, kind: AppButtonKind.outline, onPressed: _step == 0 ? null : () => setState(() => _step--)),
                AppButton('Next', small: true, onPressed: _step == 4 ? null : () => setState(() => _step++)),
              ]),
            ])
      ),
      (
        'Lists and history',
        'TimelineTile · AppAccordion · AvatarGroup',
        () => _column([
              TimelineTile(title: 'Order placed', time: '10:20', icon: UiIcons.shopping_cart),
              TimelineTile(title: 'Packed', subtitle: 'Two boxes', time: '11:05', icon: UiIcons.inventory),
              TimelineTile(title: 'On the way', time: '12:40', icon: UiIcons.local_shipping, tone: Tone.success, last: true),
              const AppAccordion(title: 'Can I change my order?', child: Text('Yes, until it is packed.')),
              const AvatarGroup(['Asha', 'Ben', 'Chitra', 'Dev', 'Esha', 'Farid']),
            ])
      ),
      ('While it loads', 'Skeleton', () => _column([Skeleton.row(), Skeleton.row()])),
      (
        'Pages',
        'PageDots · FloatingToolbar',
        () => _column([
              SizedBox(
                height: 110,
                child: PageView(
                  clipBehavior: Clip.none,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final x in ['Swipe me', 'One more', 'The last one'])
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: HeroCard(margin: EdgeInsets.zero, child: Center(child: Text(x, style: context.text.titleLarge?.copyWith(color: HeroCard.textOn(context)))))),
                  ],
                ),
              ),
              Center(child: PageDots(count: 3, index: _page)),
              Center(
                child: FloatingToolbar(children: [
                  for (final i in [UiIcons.edit, UiIcons.share, UiIcons.content_copy, UiIcons.delete_outline]) IconButton(onPressed: () {}, icon: Icon(i)),
                ]),
              ),
            ])
      ),
      (
        'Motion',
        'Reveal · Pressable · Shake · Floating',
        () => _row([
              Pressable(onTap: () {}, child: AppCard(child: Text('Press and hold', style: context.text.titleSmall))),
              Shake(trigger: _shake, child: AppButton('Shake', kind: AppButtonKind.tonal, small: true, onPressed: () => setState(() => _shake++))),
              Floating(child: SymbolBadge(icon: UiIcons.rocket_launch, color: t.accent, filled: true)),
            ])
      ),
      (
        'Nothing here yet',
        'EmptyState',
        () => EmptyState(icon: UiIcons.notes, title: 'No notes', message: 'Write the first one.', action: 'New note', onAction: () {}),
      ),
    ];
    final q = _find.trim().toLowerCase();
    final shown = [for (final d in demos) if ('${d.$1} ${d.$2}'.toLowerCase().contains(q)) d];

    return Scaffold(
      appBar: AppBar(title: const Text('Elements')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 28),
        children: [
          SearchBox(hint: 'Find an element', onChanged: (v) => setState(() => _find = v)),
          for (final (title, code, build) in shown)
            Column(key: ValueKey(title), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 26),
              Text(title, style: context.text.titleLarge),
              Text(code, style: context.text.bodySmall),
              const SizedBox(height: 12),
              build(),
            ]),
          if (shown.isEmpty) EmptyState(icon: UiIcons.search_off, title: 'Nothing called "$_find"'),
        ],
      ),
    );
  }
}

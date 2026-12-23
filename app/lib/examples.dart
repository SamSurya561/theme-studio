import 'package:flutter/material.dart';
import 'package:theme_studio/theme_studio.dart';

/// Whole screens as real apps have them, to judge a theme. All made up.
class ExamplesPage extends StatefulWidget {
  const ExamplesPage({super.key});
  @override
  State<ExamplesPage> createState() => _ExamplesPageState();
}

class _ExamplesPageState extends State<ExamplesPage> {
  int _i = 0;
  static const _names = ['Money', 'Shop', 'Chat', 'Sign up'];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Screens')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: PillTabs<int>(values: const [0, 1, 2, 3], selected: _i, label: (i) => _names[i], onChanged: (i) => setState(() => _i = i)),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(_i),
              padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 28),
              children: [
                Reveal(key: ValueKey(_i), child: const [_Money(), _Shop(), _Chat(), _SignUp()][_i]),
              ],
            ),
          ),
        ]),
      );
}

class _Money extends StatelessWidget {
  const _Money();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final on = HeroCard.textOn(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HeroCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Balance', style: context.text.labelLarge?.copyWith(color: on)),
          Text('₹1,24,500', style: context.text.displaySmall?.copyWith(color: on, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          WavyProgress(value: .62, color: on, trackColor: on.withValues(alpha: .25)),
          const SizedBox(height: 6),
          Text('62% of this month\'s budget left', style: context.text.bodySmall?.copyWith(color: on)),
        ]),
      ),
      const SizedBox(height: 12),
      const Row(children: [
        Expanded(child: StatCard(label: 'In', value: '₹82,000', change: 8, trend: [2, 3, 5, 4, 7, 8])),
        SizedBox(width: 10),
        Expanded(child: StatCard(label: 'Out', value: '₹31,400', change: -5, goodWhenUp: false, trend: [8, 7, 7.5, 5, 6, 4])),
      ]),
      const SectionHeader('Today'),
      for (final (icon, name, note, amount, out) in [
        (UiIcons.restaurant, 'Lunch', 'Cash · 1:20 pm', '320', true),
        (UiIcons.business_center, 'Salary', 'Bank · 10:00 am', '45,000', false),
        (UiIcons.local_gas_station, 'Petrol', 'UPI · 8:45 am', '1,200', true),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            onTap: () {},
            child: Row(children: [
              SymbolBadge(icon: icon, color: t.accent),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: context.text.titleSmall), Text(note, style: context.text.bodySmall)])),
              Text('${out ? '−' : '+'}₹$amount', style: context.text.titleMedium?.copyWith(color: out ? t.debit : t.credit)),
            ]),
          ),
        ),
    ]);
  }
}

class _Shop extends StatefulWidget {
  const _Shop();
  @override
  State<_Shop> createState() => _ShopState();
}

class _ShopState extends State<_Shop> {
  int _n = 1, _size = 1;
  bool _liked = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: 210,
          child: Stack(alignment: Alignment.center, children: [
            SpinningShape(shape: ExpressiveShape.flower, size: 180, color: t.accent.withValues(alpha: .15)),
            Icon(UiIcons.local_drink, size: 96, color: readableOn(t.accent, t.bg)),
            Positioned(right: 8, top: 8, child: IconButton(tooltip: 'Like', onPressed: () => setState(() => _liked = !_liked), icon: Icon(UiIcons.favorite, color: _liked ? t.debit : t.muted))),
            const Positioned(left: 14, top: 14, child: AppTag('20% off', tone: Tone.success)),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      Row(children: [Expanded(child: Text('Steel bottle', style: context.text.headlineSmall)), Text('₹640', style: context.text.headlineSmall)]),
      const SizedBox(height: 4),
      Row(children: [const RatingBar(value: 4, size: 20), const SizedBox(width: 6), Flexible(child: Text('128 reviews', style: context.text.bodySmall))]),
      const SizedBox(height: 12),
      Text('Keeps water cold for a day and tea hot until evening.', style: context.text.bodyMedium),
      const SizedBox(height: 16),
      PillTabs<int>(values: const [0, 1, 2], selected: _size, label: (i) => const ['500 ml', '750 ml', '1 litre'][i], onChanged: (i) => setState(() => _size = i)),
      const SizedBox(height: 16),
      Row(children: [
        NumberStepper(value: _n, min: 1, max: 9, onChanged: (v) => setState(() => _n = v)),
        const SizedBox(width: 10),
        Expanded(child: AppButton('Add ₹${640 * _n}', icon: UiIcons.shopping_cart, wide: true, onPressed: () => toast(context, 'Added $_n to the cart', icon: UiIcons.check_circle))),
      ]),
    ]);
  }
}

class _Chat extends StatefulWidget {
  const _Chat();
  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  final _c = TextEditingController();
  final _all = <(bool, String)>[(false, 'Are we still on for tonight?'), (true, 'Yes! Seven o\'clock?'), (false, 'Perfect. I will bring dessert.'), (true, 'Best news today')];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    void send() {
      if (_c.text.trim().isEmpty) return;
      setState(() => _all.add((true, _c.text.trim())));
      _c.clear();
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const AvatarGroup(['Meera'], size: 44),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Meera', style: context.text.titleMedium), Text('Online', style: context.text.bodySmall)])),
        IconButton(tooltip: 'Call', onPressed: () {}, icon: Icon(UiIcons.call)),
      ]),
      const SizedBox(height: 16),
      for (final (me, words) in _all)
        Align(
          alignment: me ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 260),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: me ? t.accent : t.surfaceAlt,
              borderRadius: BorderRadius.circular(UiStyle.current.corners.lg).copyWith(bottomRight: me ? const Radius.circular(4) : null, bottomLeft: me ? null : const Radius.circular(4)),
            ),
            child: Text(words, style: context.text.bodyMedium?.copyWith(color: me ? t.onAccent : t.ink)),
          ),
        ),
      const SizedBox(height: 12),
      TextField(
        controller: _c,
        onSubmitted: (_) => send(),
        decoration: InputDecoration(hintText: 'Message', suffixIcon: IconButton(tooltip: 'Send', style: IconButton.styleFrom(side: BorderSide.none), onPressed: send, icon: Icon(UiIcons.send))),
      ),
    ]);
  }
}

class _SignUp extends StatefulWidget {
  const _SignUp();
  @override
  State<_SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<_SignUp> {
  String _plan = 'Free';
  bool _mail = true;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const StepsBar(steps: ['You', 'Plan', 'Done'], current: 1),
        const SizedBox(height: 20),
        Text('Choose a plan', style: context.text.headlineSmall),
        Text('You can change it later.', style: context.text.bodySmall),
        const SizedBox(height: 14),
        for (final (name, note, icon) in [('Free', 'Everything you need to start', UiIcons.redeem), ('Plus', 'More space and backups', UiIcons.workspace_premium)])
          Padding(padding: const EdgeInsets.only(bottom: 10), child: ChoiceCard(title: name, subtitle: note, icon: icon, selected: _plan == name, onTap: () => setState(() => _plan = name))),
        TextField(decoration: InputDecoration(labelText: 'Name', prefixIcon: Icon(UiIcons.person))),
        const SizedBox(height: 4),
        AppSwitchTile(contentPadding: EdgeInsets.zero, title: const Text('Send me news'), subtitle: const Text('Once a month'), value: _mail, onChanged: (v) => setState(() => _mail = v)),
        const SizedBox(height: 10),
        AppButton('Continue', wide: true, onPressed: () => toast(context, 'Only an example', icon: UiIcons.waving_hand)),
        const SizedBox(height: 8),
        AppButton('Not now', wide: true, kind: AppButtonKind.ghost, onPressed: () {}),
      ]);
}

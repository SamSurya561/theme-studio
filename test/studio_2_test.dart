import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme_studio/theme_studio.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
  return x > y ? x / y : y / x;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => StudioBrand.current = const StudioBrand(appName: 'Demo', colors: {'Leaf': Color(0xFF2F7D4F)}));

  Future<ProviderContainer> open([Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues(saved);
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    return c;
  }

  test('every theme has its own name, and words can be read in it, day and night', () {
    expect(ThemePreset.all.map((p) => p.id).toSet(), hasLength(ThemePreset.all.length));
    for (final p in ThemePreset.all) {
      for (final b in Brightness.values) {
        for (final wash in [0.0, 1.0]) {
          final t = AppTokens.forStyle(p.style.copyWith(wash: wash), b, AppTokens.colorFor((b == Brightness.dark ? p.accentDark : null) ?? p.accent));
          final why = '${p.name} ${b.name} wash $wash';
          for (final page in [t.bg, Color.alphaBlend(t.surface, t.bg)]) {
            expect(contrast(t.ink, page), greaterThan(7), reason: '$why ink');
            expect(contrast(t.muted, page), greaterThan(4), reason: '$why muted');
          }
          expect(contrast(t.onAccent, t.accent), greaterThan(2.9), reason: '$why button');
        }
      }
    }
  });

  test('Black & Gold: exact colours, black by day and gold by night', () async {
    final p = ThemePreset.byId('blackgold')!;
    final day = AppTokens.forStyle(p.style, Brightness.light, AppTokens.colorFor(p.accent)), night = AppTokens.forStyle(p.style, Brightness.dark, AppTokens.colorFor(p.accentDark));
    expect((day.accent, day.bg), (const Color(0xFF0C0B0A), const Color(0xFFF7F1E5)));
    expect((night.accent, night.bg), (const Color(0xFFD4A84B), const Color(0xFF0C0B0A)));
    expect(contrast(night.accent, night.surface), greaterThan(7));
    expect(contrast(night.onAccent, night.accent), greaterThan(7));
    expect(contrast(day.warning, day.bg), greaterThan(4.5));

    final c = await open();
    c.read(uiStyleProvider.notifier).applyPreset(p);
    expect((c.read(settingsProvider).accentName, c.read(settingsProvider).darkAccentName), ('#0C0B0A', '#D4A84B'));
    c.read(uiStyleProvider.notifier).applyPreset(ThemePreset.byId('shadcn')!);
    expect((c.read(settingsProvider).accentName, c.read(settingsProvider).darkAccentName), ('Leaf', null));
  });

  test('an app can have Black & Gold as its own, with its own fonts and colour names', () async {
    StudioBrand.current = StudioBrand(
      appName: 'Feast',
      colors: const {'Feast Black': Color(0xFF0C0B0A), 'Feast Gold': Color(0xFFD4A84B)},
      darkAccent: 'Feast Gold',
      style: ThemePreset.blackGold.copyWith(preset: 'blackgold', font: FontChoice.brand),
    );
    final c = await open();
    expect(ThemePreset.all.where((p) => p.id == 'blackgold' || p.id == 'brand'), hasLength(1));
    expect(c.read(uiStyleProvider).font, FontChoice.brand);
    c.read(uiStyleProvider.notifier).applyPreset(ThemePreset.byId('ocean')!);
    c.read(uiStyleProvider.notifier).applyPreset(ThemePreset.all.first);
    expect(c.read(uiStyleProvider).font, FontChoice.brand);
    expect((c.read(settingsProvider).accentName, c.read(settingsProvider).darkAccentName), ('Feast Black', 'Feast Gold'));
  });

  test('a look saved before 2.0 still looks the same', () {
    final old = const UiStyle(preset: 'custom', card: CardStyle.brutal).toJson()
      ..removeWhere((k, _) => const ['bodyFont', 'tracking', 'button', 'backdrop', 'outline', 'shadow', 'wash', 'highContrast'].contains(k));
    expect(UiStyle.fromJson(old), const UiStyle(preset: 'custom', card: CardStyle.brutal));
  });

  test('a theme code brings the whole look back, and nonsense does not', () {
    for (final p in ThemePreset.all) {
      final Look l = (style: p.style.copyWith(bodyFont: () => FontChoice.lora, wash: .4), accent: '#123456', accentDark: 'Teal');
      expect(LookCode.decode('Look at this: ${LookCode.encode(l)} nice'), l, reason: p.name);
    }
    expect(LookCode.decode('hello'), isNull);
    expect(LookCode.decode('TS2-abc'), isNull);
    expect(LookCode.decode(LookCode.encode((style: const UiStyle(), accent: 'Leaf', accentDark: null)))!.accent, '#2F7D4F');
  });

  test('a theme brings its colour; your own comes back', () async {
    final c = await open();
    final settings = c.read(settingsProvider.notifier), style = c.read(uiStyleProvider.notifier);
    settings.setAccent('Teal');
    settings.setSplitAccent(true);
    settings.setAccent('Coral', dark: true);
    style.applyPreset(ThemePreset.byId('ocean')!);
    style.applyPreset(ThemePreset.byId('forest')!);
    expect((c.read(settingsProvider).accentName, c.read(settingsProvider).darkAccentName), ('#2F7D4F', null));
    style.applyPreset(ThemePreset.byId('shadcn')!);
    expect((c.read(settingsProvider).accentName, c.read(settingsProvider).darkAccentName), ('Teal', 'Coral'));
    // Changed by hand while a theme was on: that one stays.
    style.applyPreset(ThemePreset.byId('ocean')!);
    settings.setAccent('Ruby');
    style.applyPreset(ThemePreset.byId('shadcn')!);
    expect(c.read(settingsProvider).accentName, 'Ruby');
    // Shapes only.
    style.applyPreset(ThemePreset.byId('forest')!, color: false);
    expect(c.read(settingsProvider).accentName, 'Ruby');
  });

  // The fonts come from the internet; tests have none, so the letters are the
  // test font everywhere (it is wider than all of them, so a hard test).
  Future<void> show(WidgetTester tester, ProviderContainer c, Widget home) async {
    tester.view
      ..physicalSize = const Size(360 * 2, 780 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: Consumer(builder: (context, ref, _) {
        final s = ref.watch(uiStyleProvider), a = ref.watch(settingsProvider);
        return MaterialApp(theme: AppTheme.build(Brightness.light, a.accent, style: s), builder: (context, child) => withAmbient(child!), home: home);
      }),
    ));
    await tester.pump(const Duration(seconds: 1));
  }

  for (final tab in StudioTab.values) {
    testWidgets('studio page ${tab.label} fits a small phone in every theme', (tester) async {
      final c = await open();
      for (final p in ThemePreset.all) {
        c.read(uiStyleProvider.notifier).applyPreset(p);
        await show(tester, c, ThemeStudioScreen(key: ValueKey(p.id), tab: tab));
        expect(tester.takeException(), isNull, reason: p.name);
        await tester.drag(find.byType(ListView).last, const Offset(0, -900));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: '${p.name}, further down');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('undo and redo walk through looks', (tester) async {
    final c = await open();
    c.read(uiStyleProvider.notifier).applyPreset(ThemePreset.byId('shadcn')!);
    await show(tester, c, const ThemeStudioScreen());
    final before = c.read(uiStyleProvider), colour = c.read(settingsProvider).accentName;
    await tester.tap(find.byTooltip('Surprise me'));
    await tester.pump(const Duration(seconds: 1));
    final after = c.read(uiStyleProvider);
    expect(after, isNot(before));
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump(const Duration(seconds: 1));
    expect((c.read(uiStyleProvider), c.read(settingsProvider).accentName), (before, colour));
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump(const Duration(seconds: 1));
    expect(c.read(uiStyleProvider), after);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('every element draws and answers', (tester) async {
    final c = await open();
    var number = 1, stars = 0, closed = false;
    for (final p in ThemePreset.all) {
      c.read(uiStyleProvider.notifier).applyPreset(p);
      await show(
        tester,
        c,
        Scaffold(
          key: ValueKey(p.id),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              StatefulBuilder(builder: (context, set) => NumberStepper(value: number, max: 2, onChanged: (v) => set(() => number = v))),
              StatefulBuilder(builder: (context, set) => RatingBar(value: stars, onChanged: (v) => set(() => stars = v))),
              AppAlert(title: 'Saved', message: 'All good', tone: Tone.success, onClose: () => closed = true),
              for (final k in AppButtonKind.values) AppButton(k.name, kind: k, busy: k == AppButtonKind.tonal, onPressed: () {}),
              Row(children: const [Flexible(child: AppTag('Paid', tone: Tone.success)), Flexible(child: AppTag('A very long tag that has no room', filled: true))]),
              const StatCard(label: 'Income', value: '1,20,450', change: 12.5, trend: [1, 4, 2, 6, 5]),
              const ProgressRing(.4),
              const StepsBar(steps: ['Cart', 'Pay', 'Done'], current: 1),
              const TimelineTile(title: 'Ordered', time: '10:20'),
              const TimelineTile(title: 'Sent', subtitle: 'On the way', icon: Icons.send, last: true),
              const AppAccordion(title: 'More', child: Text('Inside')),
              SearchBox(onChanged: (_) {}),
              Skeleton.row(),
              const AvatarGroup(['Asha', 'Ben', 'Chitra', 'Dev', 'Esha', 'Farid']),
              const PageDots(count: 4, index: 1),
              ChoiceCard(title: 'Monthly', subtitle: 'Cancel any time', selected: true, onTap: () {}),
              FloatingToolbar(children: [IconButton(onPressed: () {}, icon: const Icon(Icons.delete))]),
              const CountBadge(count: 120, child: Icon(Icons.mail)),
            ]),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: p.name);
    }
    await tester.tap(find.byTooltip('More'));
    await tester.tap(find.byIcon(Icons.star_outline_rounded).last);
    await tester.tap(find.byTooltip('Close'));
    await tester.pump(const Duration(milliseconds: 400));
    expect((number, stars, closed), (2, 5, true));
    await tester.tap(find.byTooltip('More'), warnIfMissed: false);
    expect(number, 2, reason: 'not over the most allowed');
    await tester.ensureVisible(find.text('More'));
    await tester.tap(find.text('More'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Inside'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}

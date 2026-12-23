import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme_studio/theme_studio.dart';

const _brand = StudioBrand(
  appName: 'Blue Cafe',
  colors: {'Cafe Blue': Color(0xFF123456), 'Cafe Sand': Color(0xFFE0C080)},
  darkAccent: 'Cafe Sand',
  light: BrandPalette(bg: Color(0xFFAABBCC), surface: Colors.white, surfaceAlt: Colors.white, ink: Colors.black, muted: Colors.grey, line: Colors.grey),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> open([Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues(saved);
    StudioBrand.current = _brand;
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    return c;
  }

  test('a new phone gets the brand look and its two colours', () async {
    final c = await open();
    final s = c.read(settingsProvider);
    expect((s.accentName, s.darkAccentName), ('Cafe Blue', 'Cafe Sand'));
    expect(s.accent, const Color(0xFF123456));
    expect(c.read(uiStyleProvider).preset, 'brand');
    expect(ThemePreset.all.first.name, 'Blue Cafe');
    expect(AppTokens.light(s.accent, brand: true).bg, const Color(0xFFAABBCC));
  });

  test('own colour replaces the brand pair, and is remembered', () async {
    final c = await open();
    c.read(settingsProvider.notifier).setAccent('Teal');
    expect(c.read(settingsProvider).darkAccentName, isNull);
    final p = c.read(prefsProvider);
    final again = ProviderContainer(overrides: [prefsProvider.overrideWithValue(p)]);
    addTearDown(again.dispose);
    expect(again.read(settingsProvider).accentName, 'Teal');
    expect(again.read(settingsProvider).darkAccentName, isNull);
  });

  test('changing only the Dark colour keeps the Light one after a restart', () async {
    final c = await open();
    c.read(settingsProvider.notifier).setAccent('Teal', dark: true);
    final again = ProviderContainer(overrides: [prefsProvider.overrideWithValue(c.read(prefsProvider))]);
    addTearDown(again.dispose);
    expect((again.read(settingsProvider).accentName, again.read(settingsProvider).darkAccentName), ('Cafe Blue', 'Teal'));
  });

  test('nothing from another brand is left in the plugin', () {
    StudioBrand.current = _brand;
    StudioBrand.current = const StudioBrand(appName: 'Other', themeName: 'Other look', colors: {'Other Red': Color(0xFFB00020)});
    expect(AppTokens.accents.keys.where((k) => k.contains('Cafe')), isEmpty);
    expect(ThemePreset.all.where((p) => p.name.contains('Cafe')), isEmpty);
    for (var i = 0; i < 200; i++) {
      final t = surpriseTheme(allowGlass: true);
      expect(AppTokens.accents.keys, contains(t.accent));
    }
  });

  testWidgets('without a logo picture the first letter of the app is used', (tester) async {
    await open();
    await tester.pumpWidget(const MaterialApp(home: LogoMark(size: 40, fg: Colors.white, bg: Colors.black)));
    expect(find.text('B'), findsOneWidget);
  });

  test('words on every accent can be read', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
      return x > y ? x / y : y / x;
    }

    for (final c in [...AppTokens.accents.values, const Color(0xFFBA914F), const Color(0xFFFFEE00)]) {
      for (final brand in [true, false]) {
        for (final t in [AppTokens.light(c, brand: brand), AppTokens.dark(c, brand: brand)]) {
          expect(contrast(t.onAccent, t.accent), greaterThan(2.9), reason: '$c brand=$brand');
        }
      }
    }
  });

  test('Shadcn: zinc colours, survives a restart, and can be the app default', () async {
    final c = await open();
    final p = ThemePreset.byId('shadcn')!;
    c.read(uiStyleProvider.notifier).applyPreset(p);
    final again = ProviderContainer(overrides: [prefsProvider.overrideWithValue(c.read(prefsProvider))]);
    addTearDown(again.dispose);
    expect(again.read(uiStyleProvider), p.style);
    expect(AppTokens.of(ColorPalette.shadcn, Brightness.light, AppTokens.black).accent, const Color(0xFF18181B));
    expect(AppTokens.of(ColorPalette.shadcn, Brightness.dark, AppTokens.black).bg, const Color(0xFF09090B));

    StudioBrand.current = const StudioBrand(appName: 'Zed', colors: {'Zinc': AppTokens.black}, style: ThemePreset.shadcn);
    expect(ThemePreset.all.first.id, 'shadcn');
    expect(ThemePreset.all.where((p) => p.id == 'shadcn' || p.id == 'brand'), hasLength(1));
  });
}

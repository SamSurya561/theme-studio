import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/i18n.dart';
import '../studio_brand.dart';
import '../theme/tokens.dart';

/// Overridden in main() with the loaded instance.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

const _keep = Object();

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    required this.accentName,
    this.lang = AppLang.en,
    this.amoled = false,
    this.sunMode = false,
    this.darkAccentName,
    this.recentColors = const [],
  });

  final ThemeMode themeMode;
  final String accentName;
  final AppLang lang;

  /// Pure black backgrounds in dark mode.
  final bool amoled;

  /// Light from sunrise, dark from sunset (overrides [themeMode]).
  final bool sunMode;

  /// Accent in Light mode (a preset name or '#RRGGBB').
  Color get accent => AppTokens.colorFor(accentName);

  /// Accent in Dark mode: its own colour, or the same as Light.
  Color get darkAccent => darkAccentName == null ? accent : AppTokens.colorFor(darkAccentName);

  /// A different accent in Dark mode (or null = same as Light).
  final String? darkAccentName;

  /// Your own colours you picked lately ('#RRGGBB'), newest first.
  final List<String> recentColors;

  Color accentFor(Brightness b) => b == Brightness.dark ? darkAccent : accent;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? accentName,
    AppLang? lang,
    bool? amoled,
    bool? sunMode,
    Object? darkAccentName = _keep,
    List<String>? recentColors,
  }) =>
      AppSettings(
        darkAccentName: darkAccentName == _keep ? this.darkAccentName : darkAccentName as String?,
        recentColors: recentColors ?? this.recentColors,
        themeMode: themeMode ?? this.themeMode,
        accentName: accentName ?? this.accentName,
        lang: lang ?? this.lang,
        amoled: amoled ?? this.amoled,
        sunMode: sunMode ?? this.sunMode,
      );
}

class SettingsController extends Notifier<AppSettings> {
  SharedPreferences get _p => ref.read(prefsProvider);

  @override
  AppSettings build() {
    final p = ref.read(prefsProvider);
    final brand = StudioBrand.current;
    // The brand's own pair until the person picks a colour.
    final picked = p.getString('accent');
    return AppSettings(
      themeMode: ThemeMode.values[p.getInt('themeMode') ?? 0],
      accentName: picked ?? brand.accent,
      lang: AppLang.fromCode(p.getString('lang')),
      amoled: p.getBool('amoled') ?? false,
      sunMode: p.getBool('sunMode') ?? false,
      darkAccentName: p.getString('accentDark') ?? (picked == null ? brand.darkAccent : null),
      recentColors: p.getStringList('accentRecent') ?? const [],
    );
  }

  /// Picking Auto / Light / Dark turns sunset mode off.
  void setThemeMode(ThemeMode m) {
    _p.setInt('themeMode', m.index);
    _p.setBool('sunMode', false);
    state = state.copyWith(themeMode: m, sunMode: false);
  }

  void setSunMode(bool on) {
    _p.setBool('sunMode', on);
    state = state.copyWith(sunMode: on);
  }

  /// Sets the accent (a preset name or '#RRGGBB'). With [dark], only the
  /// Dark-mode colour (when Light and Dark have their own colours).
  void setAccent(String name, {bool dark = false}) {
    if (AppTokens.parseHex(name) != null) _remember(name.toUpperCase());
    if (dark) {
      _p.setString('accentDark', name);
      _p.setString('accent', state.accentName);
      state = state.copyWith(darkAccentName: name);
      return;
    }
    final brand = StudioBrand.current;
    // Leaving the brand's Light and Dark pair for your own
    // colour: one colour for both modes again.
    if (brand.darkAccent != null && state.accentName == brand.accent && state.darkAccentName == brand.darkAccent && name != brand.accent) {
      _p.remove('accentDark');
      state = state.copyWith(darkAccentName: null);
    }
    _p.setString('accent', name);
    state = state.copyWith(accentName: name);
    // Black is made for Light mode, White for Dark mode (single colour only).
    if (state.darkAccentName == null) {
      if (name == 'Black') setThemeMode(ThemeMode.light);
      if (name == 'White') setThemeMode(ThemeMode.dark);
    }
  }

  /// A theme brings its own [color] (and maybe another one for [dark] mode), or none. The person's own colour is kept
  /// aside, and comes back with the next theme that has none.
  void setThemeAccent(String? color, [String? dark]) {
    final fromTheme = _p.getString('accentTheme') == state.accentName;
    void put(String light, String? dark) {
      _p.setString('accent', light);
      dark == null ? _p.remove('accentDark') : _p.setString('accentDark', dark);
      state = state.copyWith(accentName: light, darkAccentName: dark);
    }

    if (color != null) {
      if (!fromTheme) _p.setStringList('accentMine', [state.accentName, ?state.darkAccentName]);
      _p.setString('accentTheme', color);
      put(color, dark);
    } else if (fromTheme) {
      final mine = _p.getStringList('accentMine') ?? [StudioBrand.current.accent, ?StudioBrand.current.darkAccent];
      _p.remove('accentTheme');
      put(mine.first, mine.length > 1 ? mine[1] : null);
    }
  }

  /// Both colours at once ([dark] null: the same in Light and Dark mode).
  void setAccents(String light, String? dark) {
    setSplitAccent(false);
    setAccent(light);
    if (dark == null) return;
    setSplitAccent(true);
    setAccent(dark, dark: true);
  }

  /// Different colours for Light and Dark mode, or one for both.
  void setSplitAccent(bool on) {
    if (on) {
      _p.setString('accentDark', state.accentName);
      state = state.copyWith(darkAccentName: state.accentName);
    } else {
      _p.setString('accent', state.accentName);
      _p.remove('accentDark');
      state = state.copyWith(darkAccentName: null);
    }
  }

  void _remember(String hex) {
    final list = [hex, ...state.recentColors.where((h) => h != hex)].take(8).toList();
    _p.setStringList('accentRecent', list);
    state = state.copyWith(recentColors: list);
  }

  void setLang(AppLang l) {
    _p.setString('lang', l.code);
    I18n.lang = l;
    state = state.copyWith(lang: l);
  }

  void setAmoled(bool v) {
    _p.setBool('amoled', v);
    state = state.copyWith(amoled: v);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Ticks every minute so sunset mode switches on time.
final minuteProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
});

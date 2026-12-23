import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/tokens.dart';
import '../theme/ui_style.dart';
import '../studio_brand.dart';
import 'settings_service.dart';
import 'ui_style_service.dart';

/// A look you saved with your own name: the whole theme plus its colours.
@immutable
class FavTheme {
  const FavTheme({required this.id, required this.name, required this.style, required this.accent, this.accentDark, required this.savedAt});
  final String id;
  final String name;
  final UiStyle style;

  /// Accent (a colour name or '#RRGGBB'), and its own Dark-mode colour if any.
  final String accent;
  final String? accentDark;
  final DateTime savedAt;

  Color get accentColor => AppTokens.colorFor(accent);

  FavTheme copyWith({String? name, UiStyle? style, String? accent, Object? accentDark = _keep}) => FavTheme(
        id: id,
        name: name ?? this.name,
        style: style ?? this.style,
        accent: accent ?? this.accent,
        accentDark: accentDark == _keep ? this.accentDark : accentDark as String?,
        savedAt: savedAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'style': style.toJson(),
        'accent': accent,
        'accentDark': accentDark,
        'savedAt': savedAt.millisecondsSinceEpoch,
      };

  static FavTheme? fromJson(Object? j) {
    if (j is! Map) return null;
    try {
      return FavTheme(
        id: j['id'] as String,
        name: j['name'] as String,
        style: UiStyle.fromJson(Map<String, dynamic>.from(j['style'] as Map)),
        accent: j['accent'] as String? ?? StudioBrand.current.accent,
        accentDark: j['accentDark'] as String?,
        savedAt: DateTime.fromMillisecondsSinceEpoch((j['savedAt'] as num?)?.toInt() ?? 0),
      );
    } catch (_) {
      return null;
    }
  }
}

const _keep = Object();

/// Your favourite themes on this phone, newest first.
class FavThemesCtrl extends Notifier<List<FavTheme>> {
  static const _key = 'favThemes';

  @override
  List<FavTheme> build() {
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List).map(FavTheme.fromJson).whereType<FavTheme>().toList();
    } catch (_) {
      return const [];
    }
  }

  void _save(List<FavTheme> list) {
    ref.read(prefsProvider).setString(_key, jsonEncode(list.map((f) => f.toJson()).toList()));
    state = list;
  }

  /// Saves the look in use now under [name].
  FavTheme saveCurrent(String name) {
    final s = ref.read(settingsProvider);
    final f = FavTheme(
      id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      name: name.trim(),
      style: ref.read(uiStyleProvider),
      accent: s.accentName,
      accentDark: s.darkAccentName,
      savedAt: DateTime.now(),
    );
    _save([f, ...state]);
    return f;
  }

  /// One tap: the whole look and its colours.
  void apply(FavTheme f) {
    ref.read(uiStyleProvider.notifier).set(f.style);
    ref.read(settingsProvider.notifier).setAccents(f.accent, f.accentDark);
  }

  void rename(FavTheme f, String name) => _save([for (final x in state) x.id == f.id ? x.copyWith(name: name.trim()) : x]);

  /// Replace a favourite with the look in use now (keeps its name).
  void updateToCurrent(FavTheme f) {
    final s = ref.read(settingsProvider);
    _save([
      for (final x in state) x.id == f.id ? x.copyWith(style: ref.read(uiStyleProvider), accent: s.accentName, accentDark: s.darkAccentName) : x,
    ]);
  }

  void duplicate(FavTheme f, String copyLabel) {
    final i = state.indexWhere((x) => x.id == f.id);
    final copy = FavTheme(
      id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      name: '${f.name} ($copyLabel)',
      style: f.style,
      accent: f.accent,
      accentDark: f.accentDark,
      savedAt: DateTime.now(),
    );
    _save([...state]..insert(i + 1, copy));
  }

  void delete(FavTheme f) => _save(state.where((x) => x.id != f.id).toList());

  /// Put a deleted favourite back where it was (Undo).
  void restore(FavTheme f, int at) => _save([...state]..insert(at.clamp(0, state.length), f));

  /// Is the look in use now exactly this favourite?
  bool isCurrent(FavTheme f) {
    final s = ref.read(settingsProvider);
    return ref.read(uiStyleProvider) == f.style && s.accentName == f.accent && s.darkAccentName == f.accentDark;
  }
}

final favThemesProvider = NotifierProvider<FavThemesCtrl, List<FavTheme>>(FavThemesCtrl.new);

/// "Surprise me": a random but readable combination of every part of a theme
/// plus an accent (and sometimes its own Dark-mode colour).
({UiStyle style, String accent, String? accentDark}) surpriseTheme({required bool allowGlass, Random? rnd}) {
  final r = rnd ?? Random();
  T pick<T>(List<T> v) => v[r.nextInt(v.length)];
  final glass = allowGlass && r.nextInt(4) == 0; // now and then, a glass look
  final palette = r.nextInt(4) == 0 ? ColorPalette.brand : pick(ColorPalette.values);
  final style = UiStyle(
    preset: 'custom',
    icons: pick(IconStyle.values),
    font: pick(FontChoice.values),
    corners: pick(CornerStyle.values),
    badge: pick(BadgeShape.values),
    motion: pick(MotionStyle.values.where((m) => m != MotionStyle.off).toList()),
    card: glass ? CardStyle.glass : pick(CardStyle.values.where((c) => c != CardStyle.glass).toList()),
    hero: glass ? HeroStyle.glass : pick(HeroStyle.values.where((h) => h != HeroStyle.glass).toList()),
    nav: glass ? NavStyle.glass : pick(NavStyle.values.where((n) => n != NavStyle.glass).toList()),
    input: glass ? InputStyle.glass : pick(InputStyle.values.where((i) => i != InputStyle.glass).toList()),
    controls: glass ? ControlStyle.glass : pick(ControlStyle.values.where((c) => c != ControlStyle.glass).toList()),
    progress: pick(ProgressStyle.values),
    decorations: r.nextBool(),
    palette: palette,
    button: pick(ButtonLook.values),
    backdrop: r.nextInt(3) == 0 ? pick(BackdropStyle.values) : BackdropStyle.plain,
    shadow: r.nextInt(4) == 0 ? .5 : 0,
    wash: r.nextInt(4) == 0 ? .5 : 0,
  );
  final names = AppTokens.accents.keys.where((k) => k != 'Black' && k != 'White').toList();
  final accent = palette == ColorPalette.brand && r.nextBool() ? StudioBrand.current.accent : pick(names);
  // Very dark accents read poorly at night: give those a lighter Dark-mode colour.
  final dark = AppTokens.colorFor(accent).computeLuminance() < .06
      ? (palette == ColorPalette.brand && StudioBrand.current.darkAccent != null ? StudioBrand.current.darkAccent! : pick(names.where((n) => AppTokens.colorFor(n).computeLuminance() > .12).toList()))
      : null;
  return (style: style, accent: accent, accentDark: dark);
}

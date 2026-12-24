import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/ui_style.dart';
import '../studio_brand.dart';
import 'settings_service.dart';

/// The theme (look, icons, fonts, corners, motion…) chosen on this phone.
class UiStyleCtrl extends Notifier<UiStyle> {
  static const _key = 'uiStyle';

  @override
  UiStyle build() {
    final raw = ref.read(prefsProvider).getString(_key);
    // The brand's own look until the person picks another theme.
    UiStyle s = StudioBrand.current.style;
    if (raw != null) {
      try {
        s = UiStyle.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {}
    }
    UiStyle.current = s;
    return s;
  }

  void set(UiStyle s) {
    if (s == state) return;
    UiStyle.current = s;
    ref.read(prefsProvider).setString(_key, jsonEncode(s.toJson()));
    state = s;
  }

  /// Apply a whole theme preset (keeps nothing from before). With [color], the
  /// theme's own colour too; otherwise only its shapes, fonts and so on.
  void applyPreset(ThemePreset p, {bool color = true}) {
    set(p.style);
    if (color) ref.read(settingsProvider.notifier).setThemeAccent(p.accent, p.accentDark);
  }

  /// Back to the preset this style came from (or the brand's).
  void resetToPreset() => set((ThemePreset.byId(state.preset) ?? ThemePreset.all.first).style);
}

final uiStyleProvider = NotifierProvider<UiStyleCtrl, UiStyle>(UiStyleCtrl.new);

/// Rebuilds every widget on screen (keeping their state), so icons, corners
/// and shapes that read [UiStyle.current] pick up a new theme at once.
void rebuildEverything() {
  void mark(Element e) {
    e.markNeedsBuild();
    e.visitChildren(mark);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(mark);
}

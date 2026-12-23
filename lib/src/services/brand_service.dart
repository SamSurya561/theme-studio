import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../branding/logo.dart';
import '../studio_brand.dart';
import '../theme/tokens.dart';
import 'settings_service.dart';

/// The logo (inside the app) and launcher
/// icon, in a colourway chosen on this phone.
@immutable
class Brand {
  const Brand({this.logo = 'accent', this.logoFg, this.logoBg, this.icon = ''});

  /// 'accent' (follows your accent colour), a built-in colourway id, or
  /// 'custom' ([logoFg] logo on [logoBg]).
  final String logo;
  final Color? logoFg, logoBg;

  /// The launcher icon: a built-in colourway id .
  final String icon;

  Brand copyWith({String? logo, Color? logoFg, Color? logoBg, String? icon}) =>
      Brand(logo: logo ?? this.logo, logoFg: logoFg ?? this.logoFg, logoBg: logoBg ?? this.logoBg, icon: icon ?? this.icon);
}

class BrandCtrl extends Notifier<Brand> {
  static const _ch = MethodChannel('theme_studio/icon');

  @override
  Brand build() {
    final p = ref.read(prefsProvider);
    var icon = p.getString('appIcon') ?? LogoWay.primary;
    var logo = p.getString('logo') ?? 'accent';
    if (LogoWay.all.isNotEmpty && LogoWay.byId(icon) == null) {
      icon = LogoWay.primary;
      Future.microtask(() => setLauncherIcon(LogoWay.primary));
    }
    if (logo != 'accent' && logo != 'custom' && LogoWay.byId(logo) == null) {
      logo = 'accent';
      p.setString('logo', logo);
    }
    Color? col(String k) => AppTokens.parseHex(p.getString(k) ?? '');
    return Brand(logo: logo, logoFg: col('logoFg'), logoBg: col('logoBg'), icon: icon);
  }

  void setLogo(String id) {
    ref.read(prefsProvider).setString('logo', id);
    state = state.copyWith(logo: id);
  }

  /// Your own logo colours: logo [fg] on [bg].
  void setCustomLogo(Color fg, Color bg) {
    final p = ref.read(prefsProvider);
    p.setString('logo', 'custom');
    p.setString('logoFg', AppTokens.hexOf(fg));
    p.setString('logoBg', AppTokens.hexOf(bg));
    state = state.copyWith(logo: 'custom', logoFg: fg, logoBg: bg);
  }

  /// Switches the launcher icon to built-in colourway [id].
  /// Android may close the app for a moment while it swaps the icon.
  Future<bool> setLauncherIcon(String id) async {
    try {
      await _ch.invokeMethod('setIcon', {'alias': id == LogoWay.primary ? null : '${StudioBrand.current.iconAliasPrefix}$id'});
      await ref.read(prefsProvider).setString('appIcon', id);
      state = state.copyWith(icon: id);
      return true;
    } catch (e) {
      debugPrint('set icon: $e');
      return false;
    }
  }

  /// Pins a Home screen shortcut that opens the app with [png] as its picture.
  static Future<bool> pinShortcut(List<int> png, {String? label}) async {
    try {
      return await _ch.invokeMethod<bool>('pinShortcut', {'png': Uint8List.fromList(png), 'label': label ?? StudioBrand.current.appName}) ?? false;
    } catch (e) {
      debugPrint('pin shortcut: $e');
      return false;
    }
  }
}

final brandProvider = NotifierProvider<BrandCtrl, Brand>(BrandCtrl.new);

/// The logo in colours that read on [accent].
({Color fg, bool realGold}) logoOn(Color accent) {
  final b = StudioBrand.current;
  if (b.logoFull != null && b.logoFullFor.any((n) => b.colors[n] == accent)) return (fg: b.logoOnDark, realGold: true);
  return (fg: AppTokens.onColor(accent) == Colors.white ? b.logoOnDark : b.logoOnLight, realGold: false);
}

/// The app's logo: the logo in your chosen colourway, your accent colour or
/// your own colours.
class AppLogo extends ConsumerWidget {
  const AppLogo({super.key, this.size = 44, this.choice});
  final double size;

  /// Show this choice instead of the saved one (previews).
  final String? choice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(brandProvider);
    final id = choice ?? b.logo;
    if (id == 'custom' && b.logoFg != null && b.logoBg != null) return LogoMark(size: size, fg: b.logoFg!, bg: b.logoBg);
    final way = LogoWay.byId(id);
    if (way != null) return LogoMark.way(way, size: size);
    final accent = context.t.accent;
    final on = logoOn(accent);
    return LogoMark(size: size, fg: on.fg, bg: accent, realGold: on.realGold);
  }
}

/// The logo as a square PNG ([fg] on a round [bg]) for a Home screen shortcut.
Future<List<int>?> renderLogoPng({required Color fg, required Color bg, int size = 432}) async {
  try {
    final data = await rootBundle.load(StudioBrand.current.logo!);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final art = (await codec.getNextFrame()).image;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final s = size.toDouble();
    c.drawCircle(Offset(s / 2, s / 2), s / 2, Paint()..color = bg);
    final pad = s * .14;
    c.drawImageRect(
      art,
      Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble()),
      Rect.fromLTWH(pad, pad, s - pad * 2, s - pad * 2),
      Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter = ColorFilter.mode(fg, BlendMode.srcIn),
    );
    final img = await rec.endRecording().toImage(size, size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    return png?.buffer.asUint8List();
  } catch (e) {
    debugPrint('logo png: $e');
    return null;
  }
}

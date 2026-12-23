import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n/i18n.dart';
import 'motion/motion.dart';
import 'services/settings_service.dart';
import 'services/sun.dart';
import 'services/ui_style_service.dart';
import 'studio_brand.dart';
import 'theme/app_theme.dart';
import 'theme/ui_style.dart';
import 'utils/errors.dart';
import 'widgets/glass.dart';

abstract final class ThemeStudio {
  /// Call once in `main()`, then wrap the app in the [ProviderScope] it
  /// returns: `runApp(await ThemeStudio.start(brand: ..., child: MyApp()))`.
  static Future<ProviderScope> start({
    required StudioBrand brand,
    required Widget child,
    String? Function(Object error)? friendlyError,
    String Function(String english)? translate,
  }) async {
    WidgetsFlutterBinding.ensureInitialized();
    StudioBrand.current = brand;
    if (friendlyError != null) studioErrorText = friendlyError;
    if (translate != null) studioTranslate = translate;
    final prefs = await SharedPreferences.getInstance();
    // Fonts bundled in the app are used first; others download once.
    GoogleFonts.config.allowRuntimeFetching = true;
    unawaited(LiquidGlassWidgets.initialize(enablePerformanceMonitor: false).catchError((_) {}));
    return ProviderScope(overrides: [prefsProvider.overrideWithValue(prefs)], child: child);
  }
}

/// A [MaterialApp] that follows Theme Studio and Appearance.
class StudioApp extends ConsumerStatefulWidget {
  const StudioApp({super.key, required this.home, this.scaffoldMessengerKey, this.navigatorKey, this.supportedLocales = const [Locale('en')]});
  final Widget home;
  final GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey;
  final GlobalKey<NavigatorState>? navigatorKey;
  final List<Locale> supportedLocales;

  @override
  ConsumerState<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends ConsumerState<StudioApp> {
  UiStyle? _lastStyle;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final style = ref.watch(uiStyleProvider);
    UiStyle.current = style;
    if (_lastStyle != null && _lastStyle != style) {
      WidgetsBinding.instance.addPostFrameCallback((_) => rebuildEverything());
    }
    _lastStyle = style;
    final now = s.sunMode ? ref.watch(minuteProvider).value ?? DateTime.now() : DateTime.now();
    return MaterialApp(
      title: StudioBrand.current.appName,
      supportedLocales: widget.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: widget.scaffoldMessengerKey,
      navigatorKey: widget.navigatorKey,
      themeMode: !s.sunMode ? s.themeMode : (SunTimes.forDay(now).isDay(now) ? ThemeMode.light : ThemeMode.dark),
      theme: AppTheme.build(Brightness.light, s.accent, style: style),
      darkTheme: AppTheme.build(Brightness.dark, s.darkAccent, amoled: s.amoled, style: style),
      themeAnimationDuration: Motion.ms(320),
      themeAnimationCurve: Motion.standard,
      scrollBehavior: style.motion == MotionStyle.ios ? const _BouncyScroll() : null,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: style.textScale == 1 ? mq.textScaler : _Scaled(mq.textScaler, style.textScale),
            boldText: mq.boldText || style.boldText,
            disableAnimations: mq.disableAnimations || style.noMotion,
          ),
          // Dark clock and battery icons on light screens, light ones on dark.
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: (Theme.of(context).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
            child: LiquidGlassWidgets.wrap(theme: appGlassTheme(), brightnessResolver: Theme.maybeBrightnessOf, child: child!),
          ),
        );
      },
      home: widget.home,
    );
  }
}

class _BouncyScroll extends MaterialScrollBehavior {
  const _BouncyScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

/// The phone's text size times the theme's text size.
class _Scaled extends TextScaler {
  const _Scaled(this.base, this.factor);
  final TextScaler base;
  final double factor;
  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;
  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => base.textScaleFactor * factor;
  @override
  bool operator ==(Object other) => other is _Scaled && other.base == base && other.factor == factor;
  @override
  int get hashCode => Object.hash(base, factor);
}

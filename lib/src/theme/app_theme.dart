import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/expressive.dart';
import 'tokens.dart';
import 'fonts.dart';
import 'ui_style.dart';
import '../widgets/glass.dart';
import 'ui_icons.dart';

class AppTheme {
  static ThemeData build(Brightness brightness, Color accent, {bool amoled = false, UiStyle style = const UiStyle()}) {
    var t = AppTokens.forStyle(style, brightness, accent, amoled: amoled);
    // Neo Brutal: ink-coloured outlines everywhere.
    if (style.card == CardStyle.brutal) t = t.withLine(t.ink);
    // Liquid Glass: all surfaces are glass.
    if (style.card == CardStyle.glass) t = t.glassy();
    // Corners scale with the chosen corner style (28 = Expressive "large").
    final k = style.corners.lg / 28;
    double r(double v) => v * k;
    final glassBg = style.hasBackdrop;
    final expressiveButtons = style.motion == MotionStyle.bouncy && style.badge == BadgeShape.expressive;
    final squareButtons = style.corners == CornerStyle.none || style.corners == CornerStyle.sharp || style.corners == CornerStyle.shadcn || style.corners == CornerStyle.small;
    final brutal = style.card == CardStyle.brutal;
    final dark = brightness == Brightness.dark;
    // Pop-ups (sheets, dialogs, menus) are frosted in glass themes.
    final glassy = style.card == CardStyle.glass || style.controls == ControlStyle.glass;
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(
      primary: t.accent,
      onPrimary: t.onAccent,
      surface: t.surface,
      onSurface: t.ink,
      onSurfaceVariant: t.muted,
      outline: t.line,
      outlineVariant: t.line,
      error: const Color(0xFFD92D20),
    );

    final base = brightness == Brightness.light ? ThemeData.light() : ThemeData.dark();
    final textTheme = styleTextTheme(style, base.textTheme).apply(
      bodyColor: t.ink,
      displayColor: t.ink,
    );

    // Material 3 Expressive: buttons are fully round and get squarer
    // corners while pressed (the change animates).
    // Other themes: a steady pill, a rounded rectangle (sharp/small corners)
    // or a bold outlined block (Neo Brutal).
    final brutalSide = BorderSide(color: t.ink, width: 2);
    WidgetStateProperty<OutlinedBorder> morph([double pressed = 14]) => WidgetStateProperty.resolveWith((s) {
          if (brutal) return RoundedRectangleBorder(borderRadius: BorderRadius.circular(style.corners.sm), side: brutalSide);
          if (squareButtons) return RoundedRectangleBorder(borderRadius: BorderRadius.circular(style.corners.md));
          if (!expressiveButtons) return const StadiumBorder();
          return s.contains(WidgetState.pressed) ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(pressed)) : const StadiumBorder();
        });

    // The main buttons can have a look of their own.
    final OutlinedBorder? own = brutal
        ? null
        : switch (style.button) {
            ButtonLook.pill => const StadiumBorder(),
            ButtonLook.rounded => RoundedRectangleBorder(borderRadius: BorderRadius.circular(math.max(8, style.corners.md))),
            ButtonLook.square => const RoundedRectangleBorder(),
            _ => null,
          };
    WidgetStateProperty<OutlinedBorder> buttonShape() => own == null ? morph() : WidgetStatePropertyAll(own);
    final soft = readableOn(t.accent, t.bg);
    final (Color fill, Color words, BorderSide? edge) = switch (style.button) {
      ButtonLook.tonal => (Color.alphaBlend(t.accent.withValues(alpha: .16), t.surface.withValues(alpha: 1)), soft, null),
      ButtonLook.outline => (Colors.transparent, soft, BorderSide(color: soft, width: 1.6)),
      _ => (t.accent, t.onAccent, null),
    };
    // Letter spacing for everything, on top of each style's own.
    double sp(double v) => v + style.tracking * (style.tracking < 0 ? .5 : 1);
    TextStyle? air(TextStyle? x) => style.tracking == 0 ? x : x?.copyWith(letterSpacing: sp(x.letterSpacing ?? 0));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: glassBg ? Colors.transparent : t.bg,
      visualDensity: style.compact ? VisualDensity.compact : VisualDensity.standard,
      canvasColor: t.bg,
      textTheme: textTheme.copyWith(
        displaySmall: textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: sp(-1)),
        headlineMedium: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: sp(-.6)),
        headlineSmall: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: sp(-.4)),
        // Expressive "emphasized" type: heavier, tighter headings.
        displayMedium: textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: sp(-1.2)),
        headlineLarge: textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: sp(-.8)),
        titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: sp(-.3)),
        titleMedium: air(textTheme.titleMedium)?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: air(textTheme.titleSmall)?.copyWith(fontWeight: FontWeight.w600),
        labelLarge: air(textTheme.labelLarge)?.copyWith(fontWeight: FontWeight.w700),
        labelMedium: air(textTheme.labelMedium),
        labelSmall: air(textTheme.labelSmall),
        bodyLarge: air(textTheme.bodyLarge),
        bodyMedium: air(textTheme.bodyMedium),
        bodySmall: air(textTheme.bodySmall)?.copyWith(color: t.muted),
      ),
      extensions: [t],
      splashFactory: switch (style.motion) {
        MotionStyle.bouncy || MotionStyle.elastic => InkSparkle.splashFactory,
        MotionStyle.ios || MotionStyle.off => NoSplash.splashFactory,
        _ => InkRipple.splashFactory,
      },
      appBarTheme: AppBarTheme(
        backgroundColor: glassBg ? Colors.transparent : t.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: t.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: t.ink),
        systemOverlayStyle: brightness == Brightness.light
            ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent)
            : SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.rLg),
          side: brutal ? BorderSide(color: t.line, width: 2) : outlineSide(style, t.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: fill,
          foregroundColor: words,
          side: edge,
          elevation: style.button == ButtonLook.raised ? 8 : null,
          shadowColor: style.button == ButtonLook.raised ? t.accent.withValues(alpha: .7) : null,
          minimumSize: const Size.fromHeight(54),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          animationDuration: const Duration(milliseconds: 220),
        ).copyWith(shape: buttonShape()),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.ink,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: t.line, width: 1.2),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          animationDuration: const Duration(milliseconds: 220),
        ).copyWith(shape: buttonShape()),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: t.accent, textStyle: textTheme.labelLarge).copyWith(shape: morph(10)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom().copyWith(shape: morph())),
      // Icon buttons: round, a rounded square while pressed.
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(side: glassy ? BorderSide(color: Colors.white.withValues(alpha: dark ? .22 : .7)) : null).copyWith(shape: morph(12)),
      ),
      inputDecorationTheme: _inputs(style, t),
      chipTheme: ChipThemeData(
        backgroundColor: glassy ? Colors.white.withValues(alpha: dark ? .08 : .45) : (style.controls == ControlStyle.minimal ? Colors.transparent : t.surfaceAlt),
        selectedColor: style.controls == ControlStyle.bold ? t.accent : t.accent.withValues(alpha: .14),
        side: BorderSide(color: brutal || style.controls == ControlStyle.bold ? t.ink : (glassy ? Colors.white.withValues(alpha: .35) : t.line), width: style.controls == ControlStyle.bold ? 2 : 1),
        // Round when off, a rounded square when selected.
        shape: expressiveButtons ? const SelectMorphBorder() : (squareButtons || brutal ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(style.corners.sm)) : const StadiumBorder()),
        labelStyle: textTheme.labelLarge?.copyWith(color: t.ink, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        showCheckmark: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: glassy ? _frost(t) : t.surface,
        modalBarrierColor: glassy ? Colors.black.withValues(alpha: .25) : null,
        elevation: brutal ? 0 : null,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: t.line,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppTokens.rXl)),
          side: brutal ? brutalSide : (glassy ? BorderSide(color: Colors.white.withValues(alpha: .3)) : BorderSide.none),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brutal ? t.accent : (glassy ? _frost(t) : t.ink),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: glassy ? t.ink : t.bg, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(22))),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(20))),
      ),
      switchTheme: _switches(style, t),
      tabBarTheme: TabBarThemeData(
        labelColor: t.ink,
        unselectedLabelColor: t.muted,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: textTheme.labelLarge,
        indicator: BoxDecoration(color: t.surface, borderRadius: BorderRadius.circular(r(12)), boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 8, offset: const Offset(0, 2)),
        ]),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        elevation: 4,
        shape: brutal ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(style.corners.sm), side: brutalSide) : null, // Round only where asked for: wide buttons with words use this theme too.
      ),
      // 2024+ Material progress bars and sliders (rounded, with a gap and an end dot).
      // Progress bars in the chosen style.
      progressIndicatorTheme: switch (style.progress) {
        // ignore: deprecated_member_use
        ProgressStyle.expressive => ProgressIndicatorThemeData(color: t.accent, linearTrackColor: t.accent.withValues(alpha: .18), year2023: false),
        ProgressStyle.thick => ProgressIndicatorThemeData(
            color: t.accent,
            linearTrackColor: t.accent.withValues(alpha: .16),
            linearMinHeight: 10,
            borderRadius: BorderRadius.circular(99),
            // ignore: deprecated_member_use
            year2023: true,
          ),
        ProgressStyle.thin => ProgressIndicatorThemeData(
            color: t.accent,
            linearTrackColor: t.ink.withValues(alpha: .08),
            linearMinHeight: 3,
            borderRadius: BorderRadius.circular(99),
            // ignore: deprecated_member_use
            year2023: true,
          ),
        ProgressStyle.chunky => ProgressIndicatorThemeData(
            color: t.accent,
            linearTrackColor: t.accent.withValues(alpha: .16),
            linearMinHeight: 16,
            borderRadius: BorderRadius.circular(style.corners.sm),
            // ignore: deprecated_member_use
            year2023: true,
          ),
        // ignore: deprecated_member_use
        ProgressStyle.square => ProgressIndicatorThemeData(color: t.accent, linearTrackColor: t.accent.withValues(alpha: .18), linearMinHeight: 8, borderRadius: BorderRadius.zero, year2023: true),
      },
      sliderTheme: _sliders(style, t),
      // ── Pop-ups follow the app's colours, corners and accent ──
      focusColor: t.accent.withValues(alpha: .10),
      highlightColor: t.accent.withValues(alpha: .08),
      hoverColor: t.accent.withValues(alpha: .05),
      splashColor: t.accent.withValues(alpha: .10),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.accent,
        selectionColor: t.accent.withValues(alpha: .25),
        selectionHandleColor: t.accent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: glassy ? _frost(t) : t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: .25),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(22)), side: BorderSide(color: t.line)),
        textStyle: textTheme.bodyLarge?.copyWith(color: t.ink, fontWeight: FontWeight.w600),
        iconColor: t.muted,
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(t.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(22)), side: BorderSide(color: t.line)),
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(t.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.rMd))),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: glassy ? _frost(t) : t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.rXl),
          side: brutal ? brutalSide : (glassy ? BorderSide(color: Colors.white.withValues(alpha: .35)) : BorderSide.none),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: t.ink),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: t.muted, height: 1.45),
        barrierColor: Colors.black.withValues(alpha: .45),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (style.controls == ControlStyle.bold ? t.ink : t.accent) : Colors.transparent),
        checkColor: WidgetStatePropertyAll(style.controls == ControlStyle.bold ? t.bg : t.onAccent),
        side: BorderSide(color: style.controls == ControlStyle.bold ? t.ink : t.muted, width: style.controls == ControlStyle.bold ? 2.2 : 1.6),
        shape: switch (style.controls) {
          ControlStyle.ios || ControlStyle.glass => const CircleBorder(),
          ControlStyle.bold => const RoundedRectangleBorder(),
          _ => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(6))),
        },
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (style.controls == ControlStyle.bold ? t.ink : t.accent) : t.muted),
      ),
      segmentedButtonTheme: _segmented(style, t, glassy),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(r(10))),
        textStyle: textTheme.bodySmall?.copyWith(color: t.bg, fontWeight: FontWeight.w600),
      ),
      expansionTileTheme: ExpansionTileThemeData(iconColor: t.accent, collapsedIconColor: t.muted),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.rLg)),
        headerBackgroundColor: t.accent,
        headerForegroundColor: t.onAccent,
        headerHeadlineStyle: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: t.onAccent),
        weekdayStyle: textTheme.labelMedium?.copyWith(color: t.muted, fontWeight: FontWeight.w700),
        dayStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        dayForegroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? t.onAccent : (s.contains(WidgetState.disabled) ? t.muted.withValues(alpha: .4) : t.ink)),
        dayBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : null),
        dayOverlayColor: WidgetStatePropertyAll(t.accent.withValues(alpha: .1)),
        todayForegroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.onAccent : t.accent),
        todayBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : null),
        todayBorder: BorderSide(color: t.accent, width: 1.5),
        yearForegroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.onAccent : t.ink),
        yearBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : null),
        rangePickerBackgroundColor: t.surface,
        rangePickerSurfaceTintColor: Colors.transparent,
        rangePickerHeaderBackgroundColor: t.accent,
        rangePickerHeaderForegroundColor: t.onAccent,
        rangeSelectionBackgroundColor: t.accent.withValues(alpha: .14),
        dividerColor: t.line,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: t.muted),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: t.accent, textStyle: textTheme.labelLarge),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: t.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.rLg)),
        dialBackgroundColor: t.surfaceAlt,
        dialHandColor: t.accent,
        dialTextColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? t.onAccent : t.ink),
        hourMinuteColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent.withValues(alpha: .14) : t.surfaceAlt),
        hourMinuteTextColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : t.ink),
        hourMinuteShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.rMd)),
        dayPeriodColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent.withValues(alpha: .14) : Colors.transparent),
        dayPeriodTextColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : t.muted),
        dayPeriodBorderSide: BorderSide(color: t.line),
        dayPeriodShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(12))),
        entryModeIconColor: t.muted,
        helpTextStyle: textTheme.labelLarge?.copyWith(color: t.muted),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: t.muted),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: t.accent, textStyle: textTheme.labelLarge),
      ),
      // How screens open, in the chosen motion style (with the glass
      // background behind each screen when it's on).
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        TargetPlatform.android: AmbientPageTransitions(
          switch (style.motion) {
            MotionStyle.bouncy || MotionStyle.elastic => const PredictiveBackPageTransitionsBuilder(),
            MotionStyle.smooth || MotionStyle.gentle => const FadeForwardsPageTransitionsBuilder(),
            MotionStyle.ios => const CupertinoPageTransitionsBuilder(),
            MotionStyle.snappy => const ZoomPageTransitionsBuilder(),
            MotionStyle.minimal => const FadeUpwardsPageTransitionsBuilder(),
            MotionStyle.off => const NoPageTransitions(),
          },
          ambient: glassBg,
        ),
      }),
    );
  }
  /// Frosted pop-up colour (sheets, dialogs, menus) for glass themes.
  static Color _frost(AppTokens t) {
    final dark = t.bg.computeLuminance() < .3;
    return dark ? const Color(0xFF1C1C1E).withValues(alpha: .86) : const Color(0xFFF7F7FA).withValues(alpha: .9);
  }

  /// The line round cards and boxes, as thick as the theme says.
  static BorderSide outlineSide(UiStyle style, Color color, [double base = 1]) => style.outline == 0 ? BorderSide.none : BorderSide(color: color, width: base * style.outline);

  /// Text boxes in the chosen input style.
  static InputDecorationTheme _inputs(UiStyle style, AppTokens t) {
    final dark = t.bg.computeLuminance() < .3;
    const err = Color(0xFFD92D20);
    OutlineInputBorder ob(double radius, [BorderSide side = BorderSide.none]) => OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: side);
    final common = (labelStyle: TextStyle(color: t.muted), hintStyle: TextStyle(color: t.muted));
    InputDecorationTheme box({
      required Color? fill,
      required InputBorder border,
      required InputBorder focused,
      InputBorder? error,
      EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    }) =>
        InputDecorationTheme(
          filled: fill != null,
          fillColor: fill,
          contentPadding: padding,
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: focused,
          errorBorder: error ?? border.copyWith(borderSide: const BorderSide(color: err, width: 1.4)),
          focusedErrorBorder: focused.copyWith(borderSide: const BorderSide(color: err, width: 1.8)),
          labelStyle: common.labelStyle,
          hintStyle: common.hintStyle,
          floatingLabelStyle: TextStyle(color: t.accent, fontWeight: FontWeight.w600),
          prefixIconColor: t.muted,
          suffixIconColor: t.muted,
        );
    final rm = AppTokens.rMd;
    return switch (style.input) {
      InputStyle.filled => box(fill: t.surfaceAlt, border: ob(rm), focused: ob(rm, BorderSide(color: t.accent, width: 1.6))),
      InputStyle.outlined => box(
          fill: t.surface,
          border: ob(rm, BorderSide(color: t.line, width: math.max(1, 1.2 * style.outline))),
          focused: ob(rm, BorderSide(color: t.accent, width: 2)),
        ),
      InputStyle.underline => box(
          fill: null,
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
          border: UnderlineInputBorder(borderSide: BorderSide(color: t.line, width: 1.2)),
          focused: UnderlineInputBorder(borderSide: BorderSide(color: t.accent, width: 2.2)),
        ),
      InputStyle.pill => box(
          fill: t.surfaceAlt,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          border: ob(99),
          focused: ob(99, BorderSide(color: t.accent, width: 1.6)),
        ),
      InputStyle.glass => box(
          fill: Colors.white.withValues(alpha: dark ? .07 : .5),
          border: ob(rm, BorderSide(color: Colors.white.withValues(alpha: dark ? .16 : .7), width: 1)),
          focused: ob(rm, BorderSide(color: t.accent.withValues(alpha: .9), width: 1.6)),
        ),
      InputStyle.soft => box(
          fill: Color.lerp(t.bg, dark ? Colors.black : const Color(0xFF8A94A6), dark ? .35 : .12),
          border: ob(AppTokens.rLg),
          focused: ob(AppTokens.rLg, BorderSide(color: t.accent.withValues(alpha: .6), width: 1.4)),
        ),
      InputStyle.brutal => box(
          fill: t.surface,
          border: ob(style.corners.sm, BorderSide(color: t.ink, width: 2)),
          focused: ob(style.corners.sm, BorderSide(color: t.accent, width: 2.6)),
        ),
      InputStyle.tinted => box(
          fill: t.accent.withValues(alpha: dark ? .16 : .09),
          border: ob(rm),
          focused: ob(rm, BorderSide(color: t.accent, width: 1.8)),
        ),
    };
  }

  /// Switches in the chosen control style.
  static SwitchThemeData _switches(UiStyle style, AppTokens t) {
    WidgetStateProperty<T> on<T>(T a, T b) => WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? a : b);
    return switch (style.controls) {
      ControlStyle.material => SwitchThemeData(
          // Expressive switch: a check in the knob when on.
          thumbIcon: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
              ? Icon(UiIcons.check, color: t.accent, size: 16)
              : Icon(UiIcons.close, color: t.surfaceAlt, size: 16)),
          thumbColor: on(t.onAccent, t.muted),
          trackColor: on(t.accent, t.surfaceAlt),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
      ControlStyle.ios || ControlStyle.glass => SwitchThemeData(
          thumbColor: WidgetStateProperty.all(Colors.white),
          trackColor: on(const Color(0xFF34C759), t.ink.withValues(alpha: .14)),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          thumbIcon: WidgetStateProperty.all(const Icon(null)),
        ),
      ControlStyle.minimal => SwitchThemeData(
          thumbColor: on(t.accent, t.muted),
          trackColor: on(t.accent.withValues(alpha: .25), Colors.transparent),
          trackOutlineColor: on(Colors.transparent, t.line),
          trackOutlineWidth: WidgetStateProperty.all(1.2),
        ),
      // Solid track, a knob in the page colour.
      ControlStyle.shadcn => SwitchThemeData(
          thumbColor: on(t.onAccent, t.bg.computeLuminance() < .3 ? t.ink : t.bg),
          trackColor: on(t.accent, t.bg.computeLuminance() < .3 ? t.surfaceAlt : t.line),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          thumbIcon: WidgetStateProperty.all(const Icon(null)),
        ),
      ControlStyle.bold => SwitchThemeData(
          thumbColor: on(t.ink, t.ink),
          trackColor: on(t.accent, t.surface),
          trackOutlineColor: WidgetStateProperty.all(t.ink),
          trackOutlineWidth: WidgetStateProperty.all(2.2),
        ),
      ControlStyle.outline => SwitchThemeData(
          thumbColor: on(readableOn(t.accent, t.bg), t.muted),
          trackColor: WidgetStateProperty.all(Colors.transparent),
          trackOutlineColor: on(readableOn(t.accent, t.bg), t.muted),
          trackOutlineWidth: WidgetStateProperty.all(1.8),
          thumbIcon: WidgetStateProperty.all(const Icon(null)),
        ),
    };
  }

  /// Sliders in the chosen control style.
  static SliderThemeData _sliders(UiStyle style, AppTokens t) => switch (style.controls) {
        // ignore: deprecated_member_use
        ControlStyle.material => SliderThemeData(year2023: false, activeTrackColor: t.accent, thumbColor: t.accent, inactiveTrackColor: t.accent.withValues(alpha: .2)),
        ControlStyle.ios || ControlStyle.glass => SliderThemeData(
            trackHeight: 4,
            activeTrackColor: t.accent,
            inactiveTrackColor: t.ink.withValues(alpha: .12),
            thumbColor: Colors.white,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13, elevation: 3, pressedElevation: 5),
            overlayColor: Colors.transparent,
          ),
        ControlStyle.minimal => SliderThemeData(
            trackHeight: 2,
            activeTrackColor: t.ink,
            inactiveTrackColor: t.line,
            thumbColor: t.ink,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7, elevation: 0),
          ),
        ControlStyle.shadcn => SliderThemeData(
            trackHeight: 6,
            activeTrackColor: t.accent,
            inactiveTrackColor: t.surfaceAlt,
            thumbColor: t.accent,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9, elevation: 0),
            overlayColor: t.accent.withValues(alpha: .1),
          ),
        ControlStyle.bold => SliderThemeData(
            trackHeight: 10,
            activeTrackColor: t.accent,
            inactiveTrackColor: t.surface,
            thumbColor: t.ink,
            trackShape: const RectangularSliderTrackShape(),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12, elevation: 0),
          ),
        ControlStyle.outline => SliderThemeData(
            trackHeight: 3,
            activeTrackColor: readableOn(t.accent, t.bg),
            inactiveTrackColor: t.line,
            thumbColor: readableOn(t.accent, t.bg),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9, elevation: 0),
            overlayColor: t.accent.withValues(alpha: .12),
          ),
      };

  /// Segmented buttons (like the GST picker) in the chosen control style.
  static SegmentedButtonThemeData _segmented(UiStyle style, AppTokens t, bool glassy) {
    final dark = t.bg.computeLuminance() < .3;
    WidgetStateProperty<T> on<T>(T a, T b) => WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? a : b);
    final ButtonStyle b = switch (style.controls) {
      ControlStyle.material => ButtonStyle(
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          backgroundColor: on(t.accent, t.surfaceAlt),
          foregroundColor: on(t.onAccent, t.muted),
          side: WidgetStatePropertyAll(BorderSide(color: t.line)),
        ),
      // iOS segmented control: a raised white segment on a grey track.
      ControlStyle.ios || ControlStyle.glass => ButtonStyle(
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          backgroundColor: on(glassy ? Colors.white.withValues(alpha: dark ? .22 : .85) : t.surface, glassy ? Colors.white.withValues(alpha: dark ? .06 : .35) : t.surfaceAlt),
          foregroundColor: on(t.ink, t.muted),
          side: WidgetStatePropertyAll(BorderSide(color: glassy ? Colors.white.withValues(alpha: .3) : t.line, width: .8)),
          elevation: on(2.0, 0.0),
        ),
      ControlStyle.minimal => ButtonStyle(
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          foregroundColor: on(t.ink, t.muted),
          side: on(BorderSide(color: t.ink, width: 1.4), BorderSide(color: t.line)),
        ),
      ControlStyle.shadcn => ButtonStyle(
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(style.corners.md))),
          backgroundColor: on(t.surfaceAlt, t.surface),
          foregroundColor: on(t.ink, t.muted),
          side: WidgetStatePropertyAll(BorderSide(color: t.line)),
        ),
      ControlStyle.bold => ButtonStyle(
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
          backgroundColor: on(t.accent, t.surface),
          foregroundColor: on(t.onAccent, t.ink),
          side: WidgetStatePropertyAll(BorderSide(color: t.ink, width: 2)),
        ),
      ControlStyle.outline => ButtonStyle(
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(style.corners.md))),
          backgroundColor: on(t.accent.withValues(alpha: .12), Colors.transparent),
          foregroundColor: on(readableOn(t.accent, t.bg), t.muted),
          side: WidgetStatePropertyAll(BorderSide(color: readableOn(t.accent, t.bg), width: 1.4)),
        ),
    };
    return SegmentedButtonThemeData(style: b);
  }
}

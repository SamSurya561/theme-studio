import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../studio_brand.dart';
import 'ui_style.dart';

// Each font is called directly (not looked up by name) so the app only
// carries these, not the whole Google Fonts catalogue.

/// The [base] text theme in font [f].
TextTheme fontTextTheme(FontChoice f, TextTheme base) => switch (f) {
      FontChoice.jakarta => GoogleFonts.plusJakartaSansTextTheme(base),
      FontChoice.inter => GoogleFonts.interTextTheme(base),
      FontChoice.notoSans => GoogleFonts.notoSansTextTheme(base),
      FontChoice.roboto => GoogleFonts.robotoTextTheme(base),
      FontChoice.dmSans => GoogleFonts.dmSansTextTheme(base),
      FontChoice.manrope => GoogleFonts.manropeTextTheme(base),
      FontChoice.outfit => GoogleFonts.outfitTextTheme(base),
      FontChoice.nunito => GoogleFonts.nunitoTextTheme(base),
      FontChoice.poppins => GoogleFonts.poppinsTextTheme(base),
      FontChoice.spaceGrotesk => GoogleFonts.spaceGroteskTextTheme(base),
      FontChoice.lexend => GoogleFonts.lexendTextTheme(base),
      FontChoice.sora => GoogleFonts.soraTextTheme(base),
      FontChoice.geist => GoogleFonts.geistTextTheme(base),
      FontChoice.figtree => GoogleFonts.figtreeTextTheme(base),
      FontChoice.urbanist => GoogleFonts.urbanistTextTheme(base),
      FontChoice.onest => GoogleFonts.onestTextTheme(base),
      FontChoice.hanken => GoogleFonts.hankenGroteskTextTheme(base),
      FontChoice.rubik => GoogleFonts.rubikTextTheme(base),
      FontChoice.quicksand => GoogleFonts.quicksandTextTheme(base),
      FontChoice.comfortaa => GoogleFonts.comfortaaTextTheme(base),
      FontChoice.bricolage => GoogleFonts.bricolageGrotesqueTextTheme(base),
      FontChoice.lora => GoogleFonts.loraTextTheme(base),
      FontChoice.merriweather => GoogleFonts.merriweatherTextTheme(base),
      FontChoice.mulish => GoogleFonts.mulishTextTheme(base),
      FontChoice.jetbrainsMono => GoogleFonts.jetBrainsMonoTextTheme(base),
      FontChoice.playfair => GoogleFonts.playfairDisplayTextTheme(base),
      FontChoice.cormorant => _cormorantTextTheme(base),
      FontChoice.brand => _brandTextTheme(base),
    };

/// The text theme of a whole [style]: headings in its font, the rest in its
/// body font, with its letter spacing.
TextTheme styleTextTheme(UiStyle style, TextTheme base) {
  var t = fontTextTheme(style.font, base);
  final body = style.bodyFont;
  if (body != null && body != style.font) {
    final b = fontTextTheme(body, base);
    t = t.copyWith(
      titleSmall: b.titleSmall,
      bodyLarge: b.bodyLarge,
      bodyMedium: b.bodyMedium,
      bodySmall: b.bodySmall,
      labelLarge: b.labelLarge,
      labelMedium: b.labelMedium,
      labelSmall: b.labelSmall,
    );
  }
  return t;
}

/// Cormorant Garamond for headings and titles (a little
/// heavier, it is a delicate face), Plus Jakarta Sans for everything else.
TextTheme _cormorantTextTheme(TextTheme base) {
  final t = GoogleFonts.plusJakartaSansTextTheme(base);
  TextStyle? head(TextStyle? s, {FontWeight w = FontWeight.w700, double grow = 1.12}) =>
      GoogleFonts.cormorantGaramond(
        textStyle: s?.copyWith(fontWeight: w, fontSize: s.fontSize == null ? null : s.fontSize! * grow, letterSpacing: 0),
        // Lining figures: amounts read ₹0, not old-style ₹o.
        fontFeatures: const [FontFeature.liningFigures()],
      );
  return t.copyWith(
    displayLarge: head(t.displayLarge),
    displayMedium: head(t.displayMedium),
    displaySmall: head(t.displaySmall),
    headlineLarge: head(t.headlineLarge),
    headlineMedium: head(t.headlineMedium),
    headlineSmall: head(t.headlineSmall),
    titleLarge: head(t.titleLarge),
  );
}

/// The brand's own fonts: [StudioBrand.headingFont] and [StudioBrand.bodyFont].
TextTheme _brandTextTheme(TextTheme base) {
  final b = StudioBrand.current;
  TextStyle? body(TextStyle? s) => b.bodyFont == null ? s : b.bodyFont!(textStyle: s);
  final t = b.bodyFont == null
      ? GoogleFonts.plusJakartaSansTextTheme(base)
      : base.copyWith(
          displayLarge: body(base.displayLarge),
          displayMedium: body(base.displayMedium),
          displaySmall: body(base.displaySmall),
          headlineLarge: body(base.headlineLarge),
          headlineMedium: body(base.headlineMedium),
          headlineSmall: body(base.headlineSmall),
          titleLarge: body(base.titleLarge),
          titleMedium: body(base.titleMedium),
          titleSmall: body(base.titleSmall),
          bodyLarge: body(base.bodyLarge),
          bodyMedium: body(base.bodyMedium),
          bodySmall: body(base.bodySmall),
          labelLarge: body(base.labelLarge),
          labelMedium: body(base.labelMedium),
          labelSmall: body(base.labelSmall),
        );
  if (b.headingFont == null) return t;
  TextStyle? head(TextStyle? s) => b.headingFont!(textStyle: s?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0, fontFeatures: const [FontFeature.liningFigures()]));
  return t.copyWith(
    displayLarge: head(t.displayLarge),
    displayMedium: head(t.displayMedium),
    displaySmall: head(t.displaySmall),
    headlineLarge: head(t.headlineLarge),
    headlineMedium: head(t.headlineMedium),
    headlineSmall: head(t.headlineSmall),
    titleLarge: head(t.titleLarge),
  );
}

/// [base] in font [f] (for previews).
TextStyle fontStyle(FontChoice f, TextStyle? base) => switch (f) {
      FontChoice.jakarta => GoogleFonts.plusJakartaSans(textStyle: base),
      FontChoice.inter => GoogleFonts.inter(textStyle: base),
      FontChoice.notoSans => GoogleFonts.notoSans(textStyle: base),
      FontChoice.roboto => GoogleFonts.roboto(textStyle: base),
      FontChoice.dmSans => GoogleFonts.dmSans(textStyle: base),
      FontChoice.manrope => GoogleFonts.manrope(textStyle: base),
      FontChoice.outfit => GoogleFonts.outfit(textStyle: base),
      FontChoice.nunito => GoogleFonts.nunito(textStyle: base),
      FontChoice.poppins => GoogleFonts.poppins(textStyle: base),
      FontChoice.spaceGrotesk => GoogleFonts.spaceGrotesk(textStyle: base),
      FontChoice.lexend => GoogleFonts.lexend(textStyle: base),
      FontChoice.sora => GoogleFonts.sora(textStyle: base),
      FontChoice.geist => GoogleFonts.geist(textStyle: base),
      FontChoice.figtree => GoogleFonts.figtree(textStyle: base),
      FontChoice.urbanist => GoogleFonts.urbanist(textStyle: base),
      FontChoice.onest => GoogleFonts.onest(textStyle: base),
      FontChoice.hanken => GoogleFonts.hankenGrotesk(textStyle: base),
      FontChoice.rubik => GoogleFonts.rubik(textStyle: base),
      FontChoice.quicksand => GoogleFonts.quicksand(textStyle: base),
      FontChoice.comfortaa => GoogleFonts.comfortaa(textStyle: base),
      FontChoice.bricolage => GoogleFonts.bricolageGrotesque(textStyle: base),
      FontChoice.lora => GoogleFonts.lora(textStyle: base),
      FontChoice.merriweather => GoogleFonts.merriweather(textStyle: base),
      FontChoice.mulish => GoogleFonts.mulish(textStyle: base),
      FontChoice.jetbrainsMono => GoogleFonts.jetBrainsMono(textStyle: base),
      FontChoice.playfair => GoogleFonts.playfairDisplay(textStyle: base),
      FontChoice.cormorant => GoogleFonts.cormorantGaramond(textStyle: base?.copyWith(fontWeight: FontWeight.w700), fontFeatures: const [FontFeature.liningFigures()]),
      FontChoice.brand => (StudioBrand.current.headingFont ?? StudioBrand.current.bodyFont ?? GoogleFonts.plusJakartaSans)(textStyle: base?.copyWith(fontWeight: FontWeight.w700)),
    };

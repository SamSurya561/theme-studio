/// The app is English only. [tr] and [trf] stay as the one place UI text
/// passes through (placeholders, and a hook if a language is ever added).
enum AppLang {
  en('en', 'English');

  const AppLang(this.code, this.label);
  final String code;
  final String label;

  static AppLang fromCode(String? c) => AppLang.en;
}

abstract final class I18n {
  static AppLang lang = AppLang.en;

  /// Locale for intl date formatting (month & day names).
  static const String dateLocale = 'en_IN';

  /// Locale for speech recognition.
  static const String speechLocale = 'en_IN';
}

/// Set by the app to translate the plugin's text (default: English).
String Function(String en) studioTranslate = (en) => en;

String tr(String en) => studioTranslate(en);

/// Text with {placeholders}: trf('{n} entries', {'n': 5}).
String trf(String en, Map<String, Object?> args) {
  var s = tr(en);
  args.forEach((k, v) => s = s.replaceAll('{$k}', '${v ?? ''}'));
  return s;
}

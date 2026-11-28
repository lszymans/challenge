import 'package:material_ui/material_ui.dart';

/// Locales supported by the app. Every locale here needs a matching
/// `assets/translations/<languageCode>-<countryCode>.json` file and an entry
/// in `CFBundleLocalizations` (ios/Runner/Info.plist).
abstract final class AppLocales {
  static const en = Locale('en', 'US');
  static const pl = Locale('pl', 'PL');

  static const supported = [en, pl];
  static const fallback = en;
}

extension AppLocaleX on Locale {
  /// Language name in its own language (endonym), e.g. `English`, `Polski`.
  /// Intentionally not translated - users look for their own language.
  String get nativeName => switch (languageCode) {
    'en' => 'English',
    'pl' => 'Polski',
    _ => toLanguageTag(),
  };
}

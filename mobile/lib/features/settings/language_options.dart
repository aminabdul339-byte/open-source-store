import 'dart:ui';

import '../../core/l10n/locale_codes.dart';

/// One app language as the website lists it (`src/lib/locale.ts`
/// `LOCALE_CONFIG`: native name and flag), plus the short label the Home pill
/// shows (canvas: the code in capitals, `中文` for Chinese).
class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.name,
    required this.flag,
    required this.shortLabel,
  });

  /// Flutter locale code (`zh`, not the site's `cn`).
  final String code;
  final String name;
  final String flag;
  final String shortLabel;

  Locale get locale => Locale(code);
}

const appLanguages = <AppLanguage>[
  AppLanguage(code: 'en', name: 'English', flag: '🇺🇸', shortLabel: 'EN'),
  AppLanguage(code: 'zh', name: '中文', flag: '🇨🇳', shortLabel: '中文'),
  AppLanguage(code: 'ja', name: '日本語', flag: '🇯🇵', shortLabel: 'JA'),
  AppLanguage(code: 'ko', name: '한국어', flag: '🇰🇷', shortLabel: 'KO'),
  AppLanguage(code: 'es', name: 'Español', flag: '🇪🇸', shortLabel: 'ES'),
  AppLanguage(code: 'fr', name: 'Français', flag: '🇫🇷', shortLabel: 'FR'),
  AppLanguage(code: 'de', name: 'Deutsch', flag: '🇩🇪', shortLabel: 'DE'),
  AppLanguage(code: 'pt', name: 'Português', flag: '🇵🇹', shortLabel: 'PT'),
  AppLanguage(code: 'ru', name: 'Русский', flag: '🇷🇺', shortLabel: 'RU'),
  AppLanguage(code: 'pl', name: 'Polski', flag: '🇵🇱', shortLabel: 'PL'),
  AppLanguage(code: 'ar', name: 'العربية', flag: '🇸🇦', shortLabel: 'AR'),
  AppLanguage(code: 'it', name: 'Italiano', flag: '🇮🇹', shortLabel: 'IT'),
];

/// The language entry for [locale]; English when unknown.
AppLanguage languageFor(Locale locale) => appLanguages.firstWhere(
  (language) => language.code == locale.languageCode,
  orElse: () => appLanguages.first,
);

/// Every supported locale code has an entry (guards the two lists drifting).
bool get appLanguagesCoverSupportedLocales =>
    appLanguages.map((l) => l.code).toList().toString() ==
    supportedLocaleCodes.toString();

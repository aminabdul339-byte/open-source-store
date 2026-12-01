import 'dart:ui';

/// Flutter locale code <-> API / website locale code. Only Chinese differs.
const supportedLocaleCodes = [
  'en', 'zh', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'pl', 'ar', 'it', //
];

const _flutterToApi = {'zh': 'cn'};
const _apiToFlutter = {'cn': 'zh'};

String apiCodeFor(Locale locale) =>
    _flutterToApi[locale.languageCode] ?? locale.languageCode;

Locale localeForApiCode(String code) => Locale(_apiToFlutter[code] ?? code);

/// Tag for endpoints that localize their content through `?locale=`
/// (categories, announcements). The website sends its HTML language tag
/// (`zh-CN`, `pt-BR`; `src/lib/locale.ts` `LOCALE_HTML_LANG`), and the server
/// matches that, not the site code `cn` ([apiCodeFor]), which falls back to
/// the default language.
String contentLocaleFor(Locale locale) =>
    _contentTags[locale.languageCode] ?? locale.languageCode;

const _contentTags = {'zh': 'zh-CN', 'pt': 'pt-BR'};

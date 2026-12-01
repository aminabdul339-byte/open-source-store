import 'dart:ui';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../prefs/prefs.dart';
import 'locale_codes.dart';

part 'locale_provider.g.dart';

/// The saved locale if it is still supported, otherwise the device language
/// when supported, otherwise English. (App-only: the website ignores the
/// browser language and defaults to English.)
Locale resolveInitialLocale(String? saved, Locale device) {
  for (final code in [saved, device.languageCode]) {
    if (code != null && supportedLocaleCodes.contains(code)) {
      return Locale(code);
    }
  }
  return const Locale('en');
}

/// Single source of truth for the app language. Widgets change it through
/// `WidgetRef.changeAppLocale` (core/l10n/locale_actions.dart), which also
/// updates easy_localization.
@Riverpod(keepAlive: true, name: 'localeProvider')
class AppLocale extends _$AppLocale {
  @override
  Locale build() => resolveInitialLocale(
    ref.watch(prefsProvider).getString(PrefKeys.locale),
    PlatformDispatcher.instance.locale,
  );

  Future<void> set(Locale locale) async {
    final next = Locale(locale.languageCode);
    if (!supportedLocaleCodes.contains(next.languageCode)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported locale');
    }
    state = next;
    await ref.read(prefsProvider).setString(PrefKeys.locale, next.languageCode);
  }
}

/// Locale code the API understands (`zh` -> `cn`), for the `locale` query
/// parameter of endpoints that localize their content.
@Riverpod(keepAlive: true)
String apiLocaleCode(Ref ref) => apiCodeFor(ref.watch(localeProvider));

/// Tag for the `locale` query parameter of content endpoints (see
/// [contentLocaleFor]). Depend on it so localized data refetches when the
/// language changes.
@Riverpod(keepAlive: true)
String contentLocale(Ref ref) => contentLocaleFor(ref.watch(localeProvider));

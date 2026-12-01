import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'prefs.g.dart';

abstract final class PrefKeys {
  static const locale = 'locale';
  static const currency = 'currency';

  /// Recent search terms, newest first (`features/search/data/search_history.dart`).
  static const searchHistory = 'search_history';

  /// Whether the "I agree 'Purchase Notice'" box in the product SKU sheet was
  /// ticked (the website keeps it in `daigou_mobile_disclaimer_agreed`).
  static const purchaseNoticeAgreed = 'purchase_notice_agreed';

  /// Debug / profile builds only: the environment picked in the in-app
  /// switcher (see `lib/app/env.dart`).
  static const environment = 'environment';
}

/// Opens preferences once at startup; `main` passes the result to
/// `prefsProvider.overrideWithValue`.
Future<SharedPreferencesWithCache> openPrefs() =>
    SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );

@Riverpod(keepAlive: true)
SharedPreferencesWithCache prefs(Ref ref) => throw UnimplementedError(
  'prefsProvider must be overridden in the root ProviderScope',
);

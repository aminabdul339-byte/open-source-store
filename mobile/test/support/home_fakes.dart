import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';
import 'package:jiyun_app_client/features/messages/unread_message_count.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProductCategory fakeCategory(
  int n, {
  String? parentId,
  String? imageUrl,
  String? name,
}) => ProductCategory(
  id: 'c$n',
  parentId: parentId,
  name: name ?? 'Category $n',
  keyword: 'keyword $n',
  imageUrl: imageUrl,
);

/// 12 top-level categories, one child of the first.
List<ProductCategory> fakeCategories() => [
  for (var i = 1; i <= 12; i++) fakeCategory(i),
  fakeCategory(13, parentId: 'c1'),
];

ExchangeRates fakeRates() => ExchangeRates.fromItems(
  baseCurrency: 'CNY',
  settlementCurrency: 'USD',
  items: const [
    (currency: 'USD', unitsPerCnyE8: 14000000),
    (currency: 'EUR', unitsPerCnyE8: 12900000),
    (currency: 'JPY', unitsPerCnyE8: 2100000000),
    (currency: 'CNY', unitsPerCnyE8: 100000000),
  ],
);

/// Providers Home reads, answered locally (no network). The category data
/// depends on the content locale, like the real provider.
List<Override> homeOverrides({
  required SharedPreferencesWithCache prefs,
  Future<List<ProductCategory>> Function()? categories,
  Future<ExchangeRates> Function()? rates,
  int unread = 0,
  Future<int> Function()? unreadLoader,
}) => [
  prefsProvider.overrideWithValue(prefs),
  productCategoriesProvider.overrideWith((ref) {
    ref.watch(contentLocaleProvider);
    return categories?.call() ?? Future.value(fakeCategories());
  }),
  exchangeRatesProvider.overrideWith(
    (ref) => rates?.call() ?? Future.value(fakeRates()),
  ),
  unreadMessageCountProvider.overrideWith(
    (ref) => unreadLoader?.call() ?? Future.value(unread),
  ),
];

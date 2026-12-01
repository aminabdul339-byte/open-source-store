import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/shop/data/shop_repository.dart';
import 'package:jiyun_app_client/features/shop/shop_page.dart';

import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/shop/shop_test_support.dart';
import '../support/home_fakes.dart';
import 'golden_support.dart';

class _MockPrefs extends Mock implements SharedPreferencesWithCache {}

const _titles = [
  'Breathable mesh running shoes, lightweight unisex trainers',
  'Cushioned road running shoes with reflective trim',
  'Women’s knit sneakers, soft sole, slip-on',
  'Trail running shoes, non-slip outsole',
  'Kids’ light-up running shoes',
  'Carbon-plate racing flats, breathable upper',
];
const _cents = [8900, 12800, 6900, 15600, 5800, 23900];

ProductSearchPage _page({int count = 6, bool hasMore = false}) =>
    ProductSearchPage(
      items: [
        for (var i = 0; i < count; i++)
          SearchProduct(
            id: 'p$i',
            channel: '1688',
            title: _titles[i % _titles.length],
            priceCnyCents: _cents[i % _cents.length],
          ),
      ],
      hasMore: hasMore,
    );

/// The Shop page for [platform], its repository answering [result] for page
/// 1 (never answering when null: the loading skeleton).
Widget _shop(String platform, String name, {ProductSearchPage? result}) =>
    Builder(
      builder: (context) {
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final media = MediaQuery.of(context);
        final prefs = _MockPrefs();
        when(() => prefs.getString(any())).thenReturn(null);
        when(() => prefs.getStringList(any())).thenReturn(const []);
        final repository = FakeShopRepository();
        if (result != null) {
          repository.complete(
            shopQuery(
              platform: platform,
              listingShopId: 'shop-1',
              language: rtl ? 'ar' : 'en',
            ),
            1,
            result,
          );
        }
        return MediaQuery(
          // The status bar of the 390 x 844 canvas phone.
          data: media.copyWith(padding: media.padding.copyWith(top: 47)),
          child: ProviderScope(
            overrides: <Override>[
              prefsProvider.overrideWithValue(prefs),
              localeProvider.overrideWithValue(Locale(rtl ? 'ar' : 'en')),
              shopRepositoryProvider.overrideWithValue(repository),
              exchangeRatesProvider.overrideWith(
                (ref) => Future.value(fakeRates()),
              ),
            ],
            child: ShopPage(
              platform: platform,
              shopId: 'shop-1',
              shopName: name,
            ),
          ),
        );
      },
    );

const _ltr = {'en': TextDirection.ltr};

void main() {
  for (final (widths, locales) in [
    (const [390.0], goldenLocales),
    (const [320.0], _ltr),
  ]) {
    goldenSuite(
      'shop',
      [
        GoldenCase(
          '1688',
          () => _shop(
            '1688',
            'Fleet Runner Factory Store',
            result: _page(hasMore: true),
          ),
        ),
        GoldenCase(
          'weidian, end of list',
          () => _shop('weidian', 'Daily Kicks Studio', result: _page(count: 4)),
        ),
        GoldenCase(
          'loading',
          () => _shop('1688', 'Fleet Runner Factory Store'),
        ),
        GoldenCase(
          'empty',
          () => _shop(
            '1688',
            'Fleet Runner Factory Store',
            result: _page(count: 0),
          ),
        ),
      ],
      scenarioHeight: 760,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );
  }
}

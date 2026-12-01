import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/cart/cart_badge_provider.dart';
import 'package:jiyun_app_client/features/product/data/product_providers.dart';
import 'package:jiyun_app_client/features/product/data/product_request.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/product/share_sheet.dart';
import 'package:jiyun_app_client/features/product/sku_sheet.dart';
import 'package:jiyun_app_client/features/product/widgets/product_skeleton.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/product/product_test_support.dart';
import '../support/home_fakes.dart';
import 'golden_support.dart';

class _MockPrefs extends Mock implements SharedPreferencesWithCache {}

ProductRequest _req() => ProductRequest.fromRoute(
  channel: '1688',
  id: '764086668614',
  language: 'en',
);

/// [child] with the providers the product screens read, answered locally.
Widget _scope(
  Widget child, {
  bool agreed = false,
  List<Override> extra = const [],
}) => Builder(
  builder: (context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final media = MediaQuery.of(context);
    final prefs = _MockPrefs();
    when(() => prefs.getString(any())).thenReturn(null);
    when(() => prefs.getBool(any())).thenReturn(agreed);
    final repository = FakeProductRepository(
      product: fakeProductJson(
        images: 0,
        video: true,
        variants: [
          fakeVariant('a', 'Sunset', 'EU 38', swatch: false),
          fakeVariant('b', 'Black', 'EU 38', swatch: false, stock: 4),
          fakeVariant('c', 'Sunset', 'EU 39', swatch: false),
          fakeVariant('d', 'Black', 'EU 39', swatch: false, stock: 0),
        ],
      ),
    );
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(top: 47, bottom: 34),
      ),
      child: ProviderScope(
        overrides: <Override>[
          prefsProvider.overrideWithValue(prefs),
          localeProvider.overrideWithValue(Locale(rtl ? 'ar' : 'en')),
          exchangeRatesProvider.overrideWith(
            (ref) => Future.value(fakeRates()),
          ),
          cartItemCountProvider.overrideWith((ref) async => 3),
          productWarehouseNameProvider.overrideWith(
            (ref) async => 'HioBuy Warehouse',
          ),
          ...productOverrides(repository),
          ...extra,
        ],
        child: child,
      ),
    );
  },
);

void main() {
  goldenSuite(
    'product_detail',
    [
      GoldenCase(
        'detail',
        () => _scope(const ProductPage(channel: '1688', id: '764086668614')),
      ),
      GoldenCase('skeleton', () => _scope(ProductSkeleton(onBack: () {}))),
    ],
    scenarioHeight: 844,
    widths: const [390],
  );
  goldenSuite(
    'product_detail',
    [
      GoldenCase(
        'detail',
        () => _scope(const ProductPage(channel: '1688', id: '764086668614')),
      ),
    ],
    scenarioHeight: 844,
    widths: const [320],
    locales: const {'en': TextDirection.ltr},
  );

  Widget sheet({bool attention = false}) => _scope(
    Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: 640,
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: SkuSheet(
            request: _req(),
            action: SkuAction.addToCart,
            initialAttention: attention,
          ),
        ),
      ),
    ),
  );

  void sheetSuite(List<double> widths, Map<String, TextDirection> locales) =>
      goldenSuite(
        'product_sku_sheet',
        [
          GoldenCase('default', sheet),
          GoldenCase('nudge', () => sheet(attention: true)),
        ],
        scenarioHeight: 700,
        widths: widths,
        locales: locales,
      );
  sheetSuite(const [390], goldenLocales);
  sheetSuite(const [320], const {'en': TextDirection.ltr});

  Widget share() => _scope(
    ShareSheet(
      share: const ProductShare(
        title: 'Breathable mesh running shoes, lightweight unisex trainers with cushioned sole',
        url: 'https://shop.example/product/1688/a/1',
        channel: '1688',
        priceLine: 'CNY 89 ≈ \$12.46',
      ),
    ),
  );
  goldenSuite(
    'product_share_sheet',
    [GoldenCase('share', share)],
    widths: const [390],
  );
  goldenSuite(
    'product_share_sheet',
    [GoldenCase('share', share)],
    widths: const [320],
    locales: const {'en': TextDirection.ltr},
  );
}

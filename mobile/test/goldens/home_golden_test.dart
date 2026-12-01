import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';
import 'package:jiyun_app_client/features/home/home_page.dart';
import 'package:jiyun_app_client/features/messages/unread_message_count.dart';
import 'package:jiyun_app_client/features/settings/language_currency_sheet.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/home_fakes.dart';
import 'golden_support.dart';

class _MockPrefs extends Mock implements SharedPreferencesWithCache {}

SharedPreferencesWithCache _prefs() {
  final prefs = _MockPrefs();
  when(() => prefs.getString(any())).thenReturn(null);
  return prefs;
}

/// Home's providers answered locally; the locale follows the frame's text
/// direction (en / ar). [categories] never completing = the loading state.
Widget _scope(
  Widget child, {
  Future<List<ProductCategory>>? categories,
  Widget Function(Widget child)? wrap,
}) => Builder(
  builder: (context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final media = MediaQuery.of(context);
    return MediaQuery(
      // The status bar of the 390 x 844 canvas phone.
      data: media.copyWith(padding: media.padding.copyWith(top: 47)),
      child: ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(_prefs()),
          localeProvider.overrideWithValue(Locale(rtl ? 'ar' : 'en')),
          productCategoriesProvider.overrideWith(
            (ref) => categories ?? Future.value(fakeCategories()),
          ),
          exchangeRatesProvider.overrideWith((ref) async => fakeRates()),
          unreadMessageCountProvider.overrideWith((ref) async => 2),
        ],
        child: wrap == null ? child : wrap(child),
      ),
    );
  },
);

/// What `showAppBottomSheet` draws around a sheet: rounded top, grab handle.
Widget _sheetFrame(Widget sheet) => Align(
  alignment: Alignment.bottomCenter,
  child: DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E4E8),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Flexible(child: sheet),
        ],
      ),
    ),
  ),
);

const _ltr = {'en': TextDirection.ltr};

void main() {
  // 390 en + ar, and the narrow 320 en.
  for (final (widths, locales) in [
    (const [390.0], goldenLocales),
    (const [320.0], _ltr),
  ]) {
    goldenSuite(
      'home',
      [
        GoldenCase('default', () => _scope(const HomePage())),
        GoldenCase(
          'loading',
          () => _scope(
            const HomePage(),
            categories: Completer<List<ProductCategory>>().future,
          ),
        ),
      ],
      scenarioHeight: 844,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );

    goldenSuite(
      'language_currency_sheet',
      [
        for (final (name, page) in [
          ('first sheet', LanguageCurrencyPage.menu),
          ('language list', LanguageCurrencyPage.language),
          ('currency list', LanguageCurrencyPage.currency),
        ])
          GoldenCase(
            name,
            () => _scope(_sheetFrame(LanguageCurrencySheet(initialPage: page))),
          ),
      ],
      // Fixed (the sheet's list cannot be measured by the scenario table).
      scenarioHeight: 760,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );
  }
}

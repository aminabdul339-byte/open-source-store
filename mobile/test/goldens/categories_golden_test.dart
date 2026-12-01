import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/categories/categories_page.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/home_fakes.dart';
import 'golden_support.dart';

class _MockPrefs extends Mock implements SharedPreferencesWithCache {}

List<ProductCategory> _categories() => [
  for (final (i, name) in [
    'Electronics',
    'Women Clothing',
    'Men Clothing',
    'Beauty',
    'Home & Garden',
    'Shoes',
    'Bags',
    'Toys',
    'Sports',
    'Automotive',
    'Office Supplies',
    'Pet Supplies',
  ].indexed)
    fakeCategory(i + 1, name: name),
  fakeCategory(100, parentId: 'c1', name: 'Smart Electronics'),
  fakeCategory(101, parentId: 'c1', name: 'Audio'),
  fakeCategory(102, parentId: 'c1', name: 'Phone Accessories'),
  for (final (i, name) in [
    'Smart Home',
    'Automation Kits',
    'Portable Television',
    'Translator',
    'Smart Glasses',
  ].indexed)
    fakeCategory(200 + i, parentId: 'c100', name: name),
  for (final (i, name) in ['Earphones', 'Speakers', 'Microphones'].indexed)
    fakeCategory(300 + i, parentId: 'c102', name: name),
];

Widget _scope({Future<List<ProductCategory>>? categories}) => Builder(
  builder: (context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final media = MediaQuery.of(context);
    final prefs = _MockPrefs();
    when(() => prefs.getString(any())).thenReturn(null);
    return MediaQuery(
      // The status bar of the 390 x 844 canvas phone.
      data: media.copyWith(padding: media.padding.copyWith(top: 47)),
      child: ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          localeProvider.overrideWithValue(Locale(rtl ? 'ar' : 'en')),
          productCategoriesProvider.overrideWith(
            (ref) => categories ?? Future.value(_categories()),
          ),
        ],
        child: const CategoriesPage(),
      ),
    );
  },
);

const _ltr = {'en': TextDirection.ltr};

void main() {
  // 390 en + ar, and the narrow 320 en.
  for (final (widths, locales) in [
    (const [390.0], goldenLocales),
    (const [320.0], _ltr),
  ]) {
    goldenSuite(
      'categories',
      [
        GoldenCase('default', _scope),
        GoldenCase(
          'loading',
          () => _scope(categories: Completer<List<ProductCategory>>().future),
        ),
      ],
      scenarioHeight: 760,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );
  }
}

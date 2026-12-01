@Tags(['live'])
library;

import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';

import '../../support/fakes.dart';
import '../../support/prefs.dart';

const _local = AppEnvironment(
  name: 'local',
  apiBaseUrl: 'http://127.0.0.1:8787',
  siteOrigin: 'http://127.0.0.1:8787',
);

/// Reads Home's public data from a real local API (never production):
///
///     # repo root: npm run dev:api
///     API_SMOKE=1 fvm flutter test test/core/api/live_home_smoke_test.dart
void main() {
  final enabled = Platform.environment['API_SMOKE'] == '1';
  const skip = 'set API_SMOKE=1 and start `npm run dev:api`';

  Future<ProviderContainer> container() async {
    final c = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(_local),
        sessionStoreProvider.overrideWithValue(memorySessionStore()),
        prefsProvider.overrideWithValue(await testPrefs()),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('GET /api/exchange-rates loads and parses', () async {
    final c = await container();
    final rates = await c.read(exchangeRatesProvider.future);
    expect(rates.baseCurrency, 'CNY');
    for (final rate in rates.currencies) {
      expect(rate.unitsPerCnyE8, greaterThan(0));
    }
    expect(
      c.read(displayCurrencyProvider),
      rates.currencies.isEmpty ? isNull : isNotNull,
    );
  }, skip: enabled ? false : skip);

  test('GET /api/products/categories loads and parses (en and zh)', () async {
    final c = await container();
    final all = await c.read(productCategoriesProvider.future);
    for (final category in all) {
      expect(category.id, isNotEmpty);
      expect(category.name, isNotEmpty);
    }
    expect(topLevelCategories(all).every((c) => c.parentId == null), isTrue);

    await c.read(localeProvider.notifier).set(const Locale('zh'));
    final zh = await c.read(productCategoriesProvider.future);
    expect(zh.length, all.length);
  }, skip: enabled ? false : skip);
}

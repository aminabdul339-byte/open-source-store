import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/currency/currency_provider.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';

import '../../support/fake_adapter.dart';
import '../../support/prefs.dart';

ExchangeRates _rates(
  List<(String, int)> items, {
  String settlement = 'USD',
  String base = 'CNY',
}) => ExchangeRates.fromItems(
  baseCurrency: base,
  settlementCurrency: settlement,
  items: [
    for (final (code, rate) in items) (currency: code, unitsPerCnyE8: rate),
  ],
);

Map<String, Object?> _body(List<Map<String, Object?>> items) => {
  'data': {
    'baseCurrency': 'CNY',
    'scale': 10000,
    'unitsPerCnyScale': 100000000,
    'settlementCurrency': 'USD',
    'displayOnly': true,
    'items': items,
  },
  'requestId': 'req_1',
};

Map<String, Object?> _item(String code, int e8) => {
  'currency': code,
  'cnyPerUnitE4': 1,
  'unitsPerCnyE8': e8,
  'version': 1,
  'updatedAt': 1,
};

void main() {
  group('enabled currency list', () {
    test('keeps the API order and drops invalid codes and rates', () {
      final rates = _rates([
        ('USD', 14000000),
        ('eur', 12900000), // lower case
        ('EURO', 12900000), // not 3 letters
        ('JPY', 0), // not positive
        ('GBP', -5),
        ('CNY', 100000000),
        ('KRW', 190000000000),
      ]);
      expect(rates.currencies.map((c) => c.code), ['USD', 'CNY', 'KRW']);
    });

    test('an empty response gives an empty list and no selection', () {
      final rates = _rates([]);
      expect(rates.currencies, isEmpty);
      expect(rates.resolve('USD'), isNull);
    });
  });

  group('selected currency (the website order)', () {
    final all = _rates([
      ('EUR', 12900000),
      ('USD', 14000000),
      ('CNY', 100000000),
      ('JPY', 2100000000),
    ], settlement: 'JPY');

    test('the saved currency wins while it is enabled', () {
      expect(all.resolve('EUR')?.code, 'EUR');
    });

    test('else the settlement currency', () {
      expect(all.resolve(null)?.code, 'JPY');
      expect(all.resolve('GBP')?.code, 'JPY'); // saved but no longer enabled
    });

    test('else USD, then the base currency, then the first', () {
      final noSettlement = _rates([
        ('EUR', 12900000),
        ('USD', 14000000),
        ('CNY', 100000000),
      ], settlement: 'JPY');
      expect(noSettlement.resolve(null)?.code, 'USD');
      final noUsd = _rates([
        ('EUR', 12900000),
        ('CNY', 100000000),
      ], settlement: 'JPY');
      expect(noUsd.resolve(null)?.code, 'CNY');
      final onlyEur = _rates([('EUR', 12900000)], settlement: 'JPY');
      expect(onlyEur.resolve(null)?.code, 'EUR');
    });
  });

  test('CurrencyRate converts CNY fen for display', () {
    const usd = CurrencyRate(code: 'USD', unitsPerCnyE8: 14000000);
    expect(usd.fromCnyCents(1234), 173);
  });

  test('narrow symbols like the website', () {
    expect(currencySymbol('USD'), r'$');
    expect(currencySymbol('CAD'), r'$');
    expect(currencySymbol('AUD'), r'$');
    expect(currencySymbol('CNY'), '¥');
    expect(currencySymbol('JPY'), '¥');
    expect(currencySymbol('EUR'), '€');
    expect(currencySymbol('GBP'), '£');
    expect(currencySymbol('KRW'), '₩');
    // No narrow symbol: the code-like symbol stays.
    expect(currencySymbol('CHF'), 'CHF');
  });

  group('providers', () {
    late FakeHttpClientAdapter adapter;
    late ProviderContainer container;

    Future<void> setUpContainer(Map<String, Object> prefsData) async {
      adapter = FakeHttpClientAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))
        ..httpClientAdapter = adapter;
      container = ProviderContainer(
        overrides: [
          prefsProvider.overrideWithValue(await testPrefs(prefsData)),
          dioProvider.overrideWithValue(dio),
        ],
      );
      addTearDown(container.dispose);
    }

    test(
      'parses GET /api/exchange-rates and resolves the display currency',
      () async {
        await setUpContainer({});
        adapter.enqueue(
          FakeReply.json(
            _body([
              _item('EUR', 12900000),
              _item('USD', 14000000),
              _item('xx', 5),
            ]),
          ),
        );
        final rates = await container.read(exchangeRatesProvider.future);
        expect(rates.settlementCurrency, 'USD');
        expect(rates.currencies.map((c) => c.code), ['EUR', 'USD']);
        expect(adapter.requests.single.path, '/api/exchange-rates');
        expect(container.read(displayCurrencyProvider)?.code, 'USD');
      },
    );

    test('the saved choice drives the display currency', () async {
      await setUpContainer({'currency': 'EUR'});
      adapter.enqueue(
        FakeReply.json(_body([_item('EUR', 12900000), _item('USD', 14000000)])),
      );
      await container.read(exchangeRatesProvider.future);
      expect(container.read(displayCurrencyProvider)?.code, 'EUR');
      await container.read(currencyProvider.notifier).set('USD');
      expect(container.read(displayCurrencyProvider)?.code, 'USD');
    });

    test('a failure is kept (no silent retry) as an ApiFailure', () async {
      await setUpContainer({});
      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'X', 'message': 'Down', 'details': null},
          'requestId': 'req_9',
        }, status: 500),
      );
      await expectLater(
        container.read(exchangeRatesProvider.future),
        throwsA(isA<ServerFailure>()),
      );
      expect(container.read(displayCurrencyProvider), isNull);
    });
  });
}

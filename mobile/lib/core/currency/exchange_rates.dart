import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../api/api_error_mapper.dart';
import '../api/dio_provider.dart';
import '../api/no_retry.dart';
import 'currency_provider.dart';
import 'money.dart';

part 'exchange_rates.g.dart';

final _currencyCode = RegExp(r'^[A-Z]{3}$');

/// One enabled display currency.
class CurrencyRate {
  const CurrencyRate({required this.code, required this.unitsPerCnyE8});

  final String code;

  /// 1 CNY = `unitsPerCnyE8 / unitsPerCnyScale` units of [code].
  final int unitsPerCnyE8;

  /// Narrow symbol, like `Intl.NumberFormat(currencyDisplay: 'narrowSymbol')`
  /// on the website (`$` for CAD, `¥` for CNY); the code when there is none.
  String get symbol => currencySymbol(code);

  /// CNY fen -> minor units of this currency (display only).
  int fromCnyCents(int cnyCents) =>
      convertCnyCentsToDisplayMinor(cnyCents, unitsPerCnyE8);

  @override
  bool operator ==(Object other) =>
      other is CurrencyRate &&
      other.code == code &&
      other.unitsPerCnyE8 == unitsPerCnyE8;

  @override
  int get hashCode => Object.hash(code, unitsPerCnyE8);
}

/// `GET /api/exchange-rates`, reduced to what the app displays. The server
/// returns only enabled currencies; like the website, entries without a valid
/// code or a positive integer rate are dropped and the API order is kept.
class ExchangeRates {
  const ExchangeRates({
    required this.baseCurrency,
    required this.settlementCurrency,
    required this.currencies,
  });

  factory ExchangeRates.fromItems({
    required String baseCurrency,
    required String settlementCurrency,
    required Iterable<({String currency, int unitsPerCnyE8})> items,
  }) => ExchangeRates(
    baseCurrency: baseCurrency,
    settlementCurrency: settlementCurrency,
    currencies: [
      for (final item in items)
        if (_currencyCode.hasMatch(item.currency) && item.unitsPerCnyE8 > 0)
          CurrencyRate(code: item.currency, unitsPerCnyE8: item.unitsPerCnyE8),
    ],
  );

  final String baseCurrency;

  /// The store's settlement currency (what customers are charged in).
  final String settlementCurrency;
  final List<CurrencyRate> currencies;

  CurrencyRate? byCode(String? code) {
    for (final rate in currencies) {
      if (rate.code == code) return rate;
    }
    return null;
  }

  /// The website's choice (`commerce-header-shared.tsx`): the saved currency
  /// if still enabled, else the settlement currency, USD, the base currency,
  /// then the first one. Null when there are no usable rates.
  CurrencyRate? resolve(String? saved) =>
      byCode(saved) ??
      byCode(settlementCurrency) ??
      byCode('USD') ??
      byCode(baseCurrency) ??
      (currencies.isEmpty ? null : currencies.first);
}

/// Narrow currency symbol: `CA$` -> `$`, `CN¥` -> `¥`; code-like symbols
/// (`CHF`, `kr`) stay.
String currencySymbol(String code) {
  final symbol = NumberFormat.simpleCurrency(
    locale: 'en',
    name: code,
  ).currencySymbol;
  final narrow = RegExp(r'^[A-Za-z]+([^A-Za-z0-9\s])$').firstMatch(symbol);
  return narrow?.group(1) ?? symbol;
}

/// Loaded once and kept; a failure is retried explicitly (`ref.invalidate`).
@Riverpod(keepAlive: true, retry: noRetry)
Future<ExchangeRates> exchangeRates(Ref ref) async {
  final response = await guardApi(
    () => ref.read(apiProvider).publicConfig.getExchangeRates(),
  );
  final data = response.data;
  return ExchangeRates.fromItems(
    baseCurrency: data.baseCurrency.toJson().toString(),
    settlementCurrency: data.settlementCurrency,
    items: [
      for (final item in data.items)
        (currency: item.currency, unitsPerCnyE8: item.unitsPerCnyE8),
    ],
  );
}

/// The currency prices are displayed in: the saved choice resolved against the
/// enabled rates; null until the rates load (or when there are none).
@Riverpod(keepAlive: true)
CurrencyRate? displayCurrency(Ref ref) {
  final rates = ref.watch(exchangeRatesProvider).value;
  return rates?.resolve(ref.watch(currencyProvider));
}

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/currency/display_price.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';

const _usd = CurrencyRate(code: 'USD', unitsPerCnyE8: 14000000);
const _eur = CurrencyRate(code: 'EUR', unitsPerCnyE8: 12900000);

void main() {
  group('formatUsdDisplayPrice', () {
    test('stays USD in USD, or while a rate is unknown', () {
      expect(
        formatUsdDisplayPrice(3240, display: _usd, usd: _usd),
        'USD 32.40',
      );
      expect(
        formatUsdDisplayPrice(3240, display: null, usd: null),
        'USD 32.40',
      );
      expect(
        formatUsdDisplayPrice(3240, display: _eur, usd: null),
        'USD 32.40',
      );
    });

    test('converts through the CNY rates into the display currency', () {
      // 32.40 USD * 0.129 / 0.14 = 29.85 EUR.
      expect(formatUsdDisplayPrice(3240, display: _eur, usd: _usd), '€29.85');
    });
  });
}

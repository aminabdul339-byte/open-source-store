import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/currency/money.dart';

void main() {
  moneyConversionTests();
  group('roundHalfUp', () {
    BigInt r(int n, int d) => roundHalfUp(BigInt.from(n), BigInt.from(d));

    test('rounds halves up and the rest to nearest', () {
      expect(r(5, 10), BigInt.one);
      expect(r(4, 10), BigInt.zero);
      expect(r(15, 10), BigInt.two);
      expect(r(14, 10), BigInt.one);
      expect(r(0, 10), BigInt.zero);
    });

    test('negative amounts are symmetric (half away from zero)', () {
      expect(r(-5, 10), -BigInt.one);
      expect(r(-4, 10), BigInt.zero);
      expect(r(-15, 10), -BigInt.two);
    });

    test('rejects a non-positive denominator', () {
      expect(() => r(1, 0), throwsArgumentError);
      expect(() => r(1, -3), throwsArgumentError);
    });
  });

  group('convertCnyCentsToDisplayMinor', () {
    test('the CNY rate (1e8) is the identity', () {
      expect(convertCnyCentsToDisplayMinor(12345, 100000000), 12345);
    });

    test('1 CNY = 0.14 USD at unitsPerCnyE8 14000000', () {
      expect(convertCnyCentsToDisplayMinor(100, 14000000), 14);
      // 12.34 CNY * 0.14 = 1.7276 USD -> 173 cents
      expect(convertCnyCentsToDisplayMinor(1234, 14000000), 173);
    });

    test('rounds half up at the boundary', () {
      // 5 fen * 0.1 = 0.5 cent -> 1; 4 fen -> 0.4 -> 0.
      expect(convertCnyCentsToDisplayMinor(5, 10000000), 1);
      expect(convertCnyCentsToDisplayMinor(4, 10000000), 0);
      // 15 fen * 0.1 = 1.5 -> 2.
      expect(convertCnyCentsToDisplayMinor(15, 10000000), 2);
    });

    test('rates above 1 (JPY, KRW) scale up', () {
      // 1 CNY = 21 JPY: 100 fen -> 2100 minor units.
      expect(convertCnyCentsToDisplayMinor(100, 2100000000), 2100);
    });

    test('does not overflow 64 bits for large amounts and rates', () {
      const cents = 1000000000000; // 10 billion CNY
      const rate = 190000000000; // 1900 units per CNY
      expect(convertCnyCentsToDisplayMinor(cents, rate), 1900000000000000);
    });

    test('negative amounts (refunds) round symmetrically', () {
      expect(convertCnyCentsToDisplayMinor(-5, 10000000), -1);
      expect(convertCnyCentsToDisplayMinor(-1234, 14000000), -173);
    });

    test('honours a custom scale', () {
      expect(convertCnyCentsToDisplayMinor(100, 14, scale: 100), 14);
    });

    test('rejects a rate that is not positive', () {
      expect(() => convertCnyCentsToDisplayMinor(100, 0), throwsArgumentError);
      expect(() => convertCnyCentsToDisplayMinor(100, -1), throwsArgumentError);
    });
  });

  group('formatMinor', () {
    test('two decimals, integer math', () {
      expect(formatMinor(0), '0.00');
      expect(formatMinor(5), '0.05');
      expect(formatMinor(1234), '12.34');
      expect(formatMinor(100), '1.00');
      expect(formatMinor(-1234), '-12.34');
      expect(formatMinor(-5), '-0.05');
    });
  });
}

void moneyConversionTests() {
  group('convertMinorBetweenCurrencies', () {
    test('goes through the CNY rates and rounds half up', () {
      // 1 CNY = 0.14 USD = 0.129 EUR: 100.00 USD -> 92.14 EUR.
      expect(
        convertMinorBetweenCurrencies(
          10000,
          fromUnitsPerCnyE8: 14000000,
          toUnitsPerCnyE8: 12900000,
        ),
        9214,
      );
      expect(
        convertMinorBetweenCurrencies(
          3240,
          fromUnitsPerCnyE8: 14000000,
          toUnitsPerCnyE8: 14000000,
        ),
        3240,
      );
    });

    test('rejects non-positive rates', () {
      expect(
        () => convertMinorBetweenCurrencies(
          1,
          fromUnitsPerCnyE8: 0,
          toUnitsPerCnyE8: 1,
        ),
        throwsArgumentError,
      );
    });
  });
}

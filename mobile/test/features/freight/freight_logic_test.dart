import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/freight/data/freight_logic.dart';
import 'package:jiyun_app_client/gen/shipping_estimates/models/estimate_quotes_item.dart';

EstimateQuotesItem _quote(String code, int usdFen, {String currency = 'CNY'}) =>
    EstimateQuotesItem.fromJson({
      'code': code,
      'name': code,
      'description': null,
      'eta': null,
      'note': null,
      'partial': false,
      'priceUsdFen': usdFen,
      'referencePrice': {
        'currency': currency,
        'amountCents': 23160,
        'displayOnly': true,
      },
    });

FreightInput _parse({
  String country = 'US',
  String attribute = 'general',
  String weight = '2.5',
  String length = '',
  String width = '',
  String height = '',
}) => parseFreightInput(
  countryCode: country,
  attribute: attribute,
  weight: weight,
  length: length,
  width: width,
  height: height,
);

void main() {
  group('parsePositiveNumber', () {
    test('accepts positive decimals, with a point or a decimal comma', () {
      expect(parsePositiveNumber('2.5'), 2.5);
      expect(parsePositiveNumber(' 3 '), 3);
      expect(parsePositiveNumber('2,5'), 2.5);
      expect(parsePositiveNumber('.5'), 0.5);
    });

    test('rejects empty, zero, negative and non numbers', () {
      for (final text in ['', ' ', '0', '0.0', '-1', 'abc', '1.2.3', '1,2,3']) {
        expect(parsePositiveNumber(text), isNull, reason: text);
      }
    });
  });

  group('parseFreightInput', () {
    test('checks destination, product type, weight, then size in order', () {
      expect(
        _parse(country: '', attribute: '', weight: '').issue,
        FreightInputIssue.destination,
      );
      expect(
        _parse(attribute: '', weight: '').issue,
        FreightInputIssue.productType,
      );
      expect(_parse(weight: '').issue, FreightInputIssue.weight);
      expect(_parse(weight: '0').issue, FreightInputIssue.weight);
      expect(
        _parse(length: '10').issue,
        FreightInputIssue.dimensionsIncomplete,
      );
      expect(
        _parse(length: '10', width: '5').issue,
        FreightInputIssue.dimensionsIncomplete,
      );
      expect(
        _parse(length: '10', width: '5', height: '0').issue,
        FreightInputIssue.dimensionsInvalid,
      );
      expect(
        _parse(length: '10', width: 'x', height: '3').issue,
        FreightInputIssue.dimensionsInvalid,
      );
    });

    test('builds the request without sizes when all three are empty', () {
      final request = _parse(weight: '2,5').request!;
      expect(request.countryCode, 'US');
      expect(request.attribute, 'general');
      expect(request.weightKg, 2.5);
      expect(request.lengthCm, isNull);
      expect(request.widthCm, isNull);
      expect(request.heightCm, isNull);
      expect(request.toJson().containsKey('lengthCm'), isFalse);
    });

    test('sends all three sizes together', () {
      final request = _parse(
        length: '40',
        width: '30.5',
        height: '20',
      ).request!;
      expect(request.lengthCm, 40);
      expect(request.widthCm, 30.5);
      expect(request.heightCm, 20);
    });
  });

  group('sortQuotesByPrice', () {
    final quotes = [_quote('b', 5890), _quote('a', 3240), _quote('c', 4120)];

    test('orders by priceUsdFen both ways', () {
      expect(
        [for (final q in sortQuotesByPrice(quotes, ascending: true)) q.code],
        ['a', 'c', 'b'],
      );
      expect(
        [for (final q in sortQuotesByPrice(quotes, ascending: false)) q.code],
        ['b', 'c', 'a'],
      );
    });

    test('keeps the server order for equal prices and the input intact', () {
      final ties = [_quote('x', 100), _quote('y', 100), _quote('z', 50)];
      expect(
        [for (final q in sortQuotesByPrice(ties, ascending: true)) q.code],
        ['z', 'x', 'y'],
      );
      expect(
        [for (final q in sortQuotesByPrice(ties, ascending: false)) q.code],
        ['x', 'y', 'z'],
      );
      expect([for (final q in ties) q.code], ['x', 'y', 'z']);
    });
  });

  test('lowestPriceUsdFen is the minimum, null without quotes', () {
    expect(lowestPriceUsdFen(const []), isNull);
    expect(
      lowestPriceUsdFen([_quote('a', 300), _quote('b', 120), _quote('c', 120)]),
      120,
    );
  });

  test('formatReferencePrice shows the server currency and amount', () {
    expect(formatReferencePrice(_quote('a', 1).referencePrice), 'CNY 231.60');
    expect(
      formatReferencePrice(_quote('a', 1, currency: 'EUR').referencePrice),
      'EUR 231.60',
    );
  });
}

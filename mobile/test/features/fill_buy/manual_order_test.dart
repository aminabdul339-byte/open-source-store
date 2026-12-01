import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/fill_buy/data/manual_order.dart';

void main() {
  group('inferManualPlatform', () {
    test('each platform by its domains and subdomains', () {
      expect(inferManualPlatform('jd.com'), 'jd');
      expect(inferManualPlatform('item.jd.com'), 'jd');
      expect(inferManualPlatform('pinduoduo.com'), 'pinduoduo');
      expect(inferManualPlatform('mobile.yangkeduo.com'), 'pinduoduo');
      expect(inferManualPlatform('poizon.com'), 'poizon');
      expect(inferManualPlatform('m.dewu.com'), 'poizon');
    });

    test('other hosts, look-alikes and empty are unknown', () {
      expect(inferManualPlatform('example.com'), isNull);
      expect(inferManualPlatform('notjd.com'), isNull);
      expect(inferManualPlatform('jd.com.evil.test'), isNull);
      expect(inferManualPlatform(''), isNull);
    });
  });

  group('parseManualAmount', () {
    test('amounts with up to two decimals are minor units', () {
      expect(parseManualAmount('199'), 19900);
      expect(parseManualAmount('0.5'), 50);
      expect(parseManualAmount(' 12.34 '), 1234);
    });

    test('zero only when allowed; malformed text never', () {
      expect(parseManualAmount('0'), isNull);
      expect(parseManualAmount('0', allowZero: true), 0);
      for (final bad in ['', 'abc', '1.234', '-1', '1e5', '1.', '.5', '1,5']) {
        expect(parseManualAmount(bad, allowZero: true), isNull, reason: bad);
      }
      expect(parseManualAmount('99999999999999999999'), isNull);
    });
  });

  test('joinSpecifications joins "k: v" rows, "—" when empty', () {
    expect(
      joinSpecifications([
        (key: ' color ', value: 'red'),
        (key: '', value: ''),
        (key: 'size', value: ''),
        (key: '', value: 'XL'),
      ]),
      'color: red; size; XL',
    );
    expect(joinSpecifications([(key: ' ', value: '')]), '—');
    expect(joinSpecifications(const []), '—');
  });

  test('manualTotalCents is price x quantity + shipping, typed or not', () {
    expect(
      manualTotalCents(unitPriceCents: 19900, quantity: 3, shippingCents: 800),
      60500,
    );
    expect(
      manualTotalCents(unitPriceCents: null, quantity: 3, shippingCents: null),
      0,
    );
  });

  test('safeHttpsUrl accepts https without credentials only', () {
    expect(safeHttpsUrl(' https://item.jd.com/1.html ')?.host, 'item.jd.com');
    expect(
      safeHttpsUrl('https://item.jd.com')?.toString(),
      'https://item.jd.com/',
    );
    expect(safeHttpsUrl('http://item.jd.com/1'), isNull);
    expect(safeHttpsUrl('https://user:pw@jd.com/'), isNull);
    expect(safeHttpsUrl('not a link'), isNull);
    expect(safeHttpsUrl(''), isNull);
  });

  group('ManualOrderForm', () {
    ManualOrderForm form({String remark = '', String itemRemark = ''}) =>
        ManualOrderForm(
          id: 'a',
          sourcePlatform: 'jd',
          sellerName: 's',
          domesticShippingCents: 800,
          remark: remark,
          items: [
            ManualOrderItem(
              productUrl: 'https://jd.com/1',
              name: 'n',
              specification: '—',
              unitPriceCents: 1000,
              quantity: 2,
              remark: itemRemark,
            ),
          ],
        );

    test('amounts, and the body ignores the ID', () {
      expect(form().goodsCents, 2000);
      expect(form().totalCents, 2800);
      expect(form().body, form().withId('b').body);
      expect(form().body, isNot(form(remark: 'x').body));
    });

    test('a single line note edits the order remark when there is one', () {
      final edited = form(remark: 'old').withLineRemark(0, ' new ');
      expect(edited.remark, 'new');
      expect(edited.items.single.remark, '');
      final line = form().withLineRemark(0, 'hi');
      expect(line.remark, '');
      expect(line.items.single.remark, 'hi');
      expect(form(remark: 'o').remarkOf(0), 'o');
      expect(form(remark: 'o', itemRemark: 'i').remarkOf(0), 'i');
    });
  });
}

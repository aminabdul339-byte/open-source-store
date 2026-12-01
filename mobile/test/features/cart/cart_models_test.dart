import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/cart/data/cart_models.dart';
import 'package:jiyun_app_client/features/cart/widgets/quantity_dialog.dart';

import 'cart_test_support.dart';

void main() {
  group('parsing', () {
    test('a standard item reads title, image, options, stock and prices', () {
      final entry = parseStandardEntry(
        standardItemJson('i1', quantity: 2, version: 4),
        'en',
      );
      expect(entry.title, 'Running sneakers');
      // The website's fixImageUrl: spaces are escaped.
      expect(entry.imageUrl, 'https://img.test/a%20b.jpg');
      expect(entry.specs.map((s) => '${s.label}:${s.value}'), [
        'Size:EU 42',
        'Color:White',
      ]);
      expect(cartSpecText(entry.specs), 'EU 42,White');
      expect(entry.quantity, 2);
      expect(entry.version, 4);
      expect(entry.unitPriceCents, 2490);
      expect(entry.unavailable, isFalse);
    });

    test('no title falls back to the product id; no options show "-"', () {
      final json = standardItemJson('i1', productId: 'pid9', attributes: []);
      (json['product']! as Map)['title'] = <String, String>{};
      final entry = parseStandardEntry(json, 'en');
      expect(entry.title, 'pid9');
      expect(cartSpecText(entry.specs), '-');
    });

    test('options without name/value use their keys, metadata is skipped', () {
      final specs = cartSpecAttributes([
        {'Color': 'Red', 'prop_id': '9', 'language': 'en'},
      ]);
      expect(specs.map((s) => '${s.label}=${s.value}'), ['Color=Red']);
    });

    test('a missing SKU or stock 0 makes the line unavailable', () {
      expect(
        parseStandardEntry(
          standardItemJson('i', variant: false),
          'en',
        ).unavailable,
        isTrue,
      );
      expect(
        parseStandardEntry(standardItemJson('i', stock: 0), 'en').unavailable,
        isTrue,
      );
      // Unknown stock counts as available (only exactly 0 is out of stock).
      expect(
        parseStandardEntry(
          standardItemJson('i', stock: null),
          'en',
        ).unavailable,
        isFalse,
      );
    });

    test('the image falls back to the first product image', () {
      final entry = parseStandardEntry(
        standardItemJson('i', image: null),
        'en',
      );
      expect(entry.imageUrl, 'https://img.test/main.jpg');
    });
  });

  group('shops', () {
    test('name: shop name, then platform name, then unknown', () {
      final named = buildCartShops([
        standardGroup([standardEntry('a')]),
      ]).single;
      expect(named.name, 'Fleet Runner Store');

      final platform = buildCartShops([
        standardGroup([standardEntry('a')], shopName: null),
      ]).single;
      expect(platform.name, 'Taobao');

      final weidian = buildCartShops([
        standardGroup(
          [standardEntry('a', channel: 'weidian')],
          channel: 'weidian',
          shopName: null,
        ),
      ]).single;
      expect(weidian.name, 'Weidian');

      // Manual groups have no marketplace name to fall back to.
      final manual = buildCartShops([
        manualGroup([manualEntry('m1')]),
      ]).single;
      expect(manual.name, isNull);
      expect(
        buildCartShops([
          manualGroup([manualEntry('m1')], shopName: 'JD seller'),
        ]).single.name,
        'JD seller',
      );
    });

    test('the logo platform is the first line\'s marketplace', () {
      final shops = buildCartShops([
        standardGroup([standardEntry('a')]),
        manualGroup([manualEntry('m1')]),
      ]);
      expect(shops[0].platform, 'taobao');
      // A Fill & Buy platform has no logo: PlatformLogo draws the store icon.
      expect(shops[1].platform, 'jd');
    });

    test(
      'submitted and removed manual entries and unknown channels vanish',
      () {
        final shops = buildCartShops([
          manualGroup([
            manualEntry('m1', state: 'submitted'),
            manualEntry('m2', state: 'removed'),
          ]),
          standardGroup([
            standardEntry('x', channel: 'amazon'),
          ], channel: 'amazon'),
          standardGroup([standardEntry('a')]),
        ]);
        expect(shops, hasLength(1));
        expect(shops.single.lines.single.id, 'a');
      },
    );

    test('a manual entry with several lines uses id:index line ids', () {
      final line = buildCartShops([
        manualGroup([
          manualEntry('m1', quantities: [1, 2]),
          manualEntry('m2'),
        ]),
      ]).single.lines;
      expect(line.map((l) => l.id), ['m1:0', 'm1:1', 'm2']);
      expect(line[1].quantity, 2);
      expect(line[0].isManual, isTrue);
      expect(line[0].externalUrl, 'https://item.jd.com/0.html');
    });
  });

  test('manual form edits keep the other fields and lines', () {
    final entry = manualEntry('m1', quantities: [1, 2, 3]);
    final changed = entry.formWithQuantity(1, 7);
    expect(
      [for (final i in changed['items']! as List) (i as Map)['quantity']],
      [1, 7, 3],
    );
    expect(changed['sellerName'], 'JD seller');
    final fewer = entry.formWithout({0, 2});
    expect(
      [for (final i in fewer['items']! as List) (i as Map)['name']],
      ['Speaker 1'],
    );
  });

  test('parseQuantityInput accepts 1 to max digits only', () {
    expect(parseQuantityInput('1', max: 999), 1);
    expect(parseQuantityInput('999', max: 999), 999);
    expect(parseQuantityInput('5', max: 5), 5);
    expect(parseQuantityInput('6', max: 5), isNull);
    for (final text in ['', '0', '00', '1000', '-1', '1.5', 'a', ' 1']) {
      expect(parseQuantityInput(text, max: 999), isNull, reason: '"$text"');
    }
  });
}

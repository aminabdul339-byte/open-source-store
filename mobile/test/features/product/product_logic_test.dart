import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/features/product/data/description_html.dart';
import 'package:jiyun_app_client/features/product/data/product_price.dart';
import 'package:jiyun_app_client/features/product/data/product_request.dart';
import 'package:jiyun_app_client/features/product/data/share_link.dart';
import 'package:jiyun_app_client/features/product/data/sku_catalog.dart';
import 'package:jiyun_app_client/features/product/sku_sheet.dart';

import 'product_test_support.dart';

SkuSelection _initial({int? minOrder = 2, int? multiple}) =>
    SkuSelection.initial(
      SkuCatalog.fromProduct(
        fakeProductDetail(
          json: fakeProductJson(minOrder: minOrder, multiple: multiple),
        ),
      ),
    );

void main() {
  group('product parsing', () {
    test('reads the API shape', () {
      final p = fakeProductDetail();
      expect(p.title, 'Breathable mesh running shoes');
      expect(p.images, hasLength(3));
      expect(p.mainVideo, endsWith('.mp4'));
      expect(p.displayPriceCnyCents, 8900);
      expect(p.specs.first.name, 'Closure');
      expect(p.canOpenShop, isTrue);
    });

    test('shop opens only for 1688 / Weidian with a shop id', () {
      expect(
        fakeProductDetail(json: fakeProductJson(channel: 'taobao')).canOpenShop,
        isFalse,
      );
      expect(
        fakeProductDetail(json: fakeProductJson(channel: 'weidian'))
            .canOpenShop,
        isTrue,
      );
      expect(
        fakeProductDetail(json: fakeProductJson(shopId: null)).canOpenShop,
        isFalse,
      );
    });
  });

  group('SKU selection', () {
    test('defaults to the first in-stock SKU at the minimum quantity', () {
      final s = _initial();
      expect(s.sku!.skuId, 's-or-38');
      expect(s.quantity, 2);
      expect(s.canAdd, isTrue);
    });

    test('sold-out options are disabled given the other choices', () {
      final s = _initial();
      final color = s.catalog.groups[0];
      final size = s.catalog.groups[1];
      // Sunset: 40 is sold out.
      expect(s.catalog.isDisabled(s.options, size, size.options[2]), isTrue);
      expect(s.catalog.isDisabled(s.options, size, size.options[1]), isFalse);
      // Picking Black disables 38 (sold out in Black).
      final black = s
          .select(size, size.options[1])
          .select(color, color.options[1]);
      expect(
        black.catalog.isDisabled(black.options, size, size.options[0]),
        isTrue,
      );
    });

    test('a disabled option is ignored', () {
      final s = _initial();
      final size = s.catalog.groups[1];
      expect(s.select(size, size.options[2]).options, s.options);
    });

    test('quantity: min, stock cap and steps', () {
      var s = _initial();
      final size = s.catalog.groups[1];
      s = s.select(size, size.options[1]); // EU 39, stock 5
      expect(s.quantity, 2);
      expect(s.maxQty, 5);
      for (var i = 0; i < 10; i++) {
        s = s.increment();
      }
      expect(s.quantity, 5);
      expect(s.canIncrement, isFalse);
      s = s
          .decrement()
          .decrement()
          .decrement()
          .decrement()
          .decrement()
          .decrement();
      expect(s.quantity, 0);
      expect(s.canAdd, isFalse);
      expect(s.canDecrement, isFalse);
      // From below the minimum, + jumps to it.
      expect(s.increment().quantity, 2);
    });

    test('order multiple sets the step', () {
      final s = _initial(minOrder: 10, multiple: 5);
      expect(s.quantity, 10);
      expect(s.increment().quantity, 15);
      expect(s.increment().decrement().quantity, 10);
    });

    test('no stock figure caps at 999', () {
      final p = fakeProductDetail(
        json: fakeProductJson(
          variants: [fakeVariant('a', 'X', 'M', stock: null)],
        ),
      );
      final s = SkuSelection.initial(SkuCatalog.fromProduct(p));
      expect(s.maxQty, 999);
      expect(s.stock, isNull);
    });

    test('tier price follows the quantity (website rule)', () {
      final p = fakeProductDetail();
      expect(spuUnitPriceCnyCents(0, p.priceTiers, 1), 8900);
      expect(spuUnitPriceCnyCents(2, p.priceTiers, 1), 8900);
      expect(spuUnitPriceCnyCents(9, p.priceTiers, 1), 8900);
      expect(spuUnitPriceCnyCents(10, p.priceTiers, 1), 8200);
      expect(spuUnitPriceCnyCents(5, const [], 777), 777);
    });

    test('a single-attribute variant list falls back to a SKU group', () {
      final p = fakeProductDetail(
        json: fakeProductJson(
          variants: [
            {
              'skuId': 'k1',
              'stock': 3,
              'image': null,
              'attributes': <Object>[],
            },
            {
              'skuId': 'k2',
              'stock': 3,
              'image': null,
              'attributes': <Object>[],
            },
          ],
        ),
      );
      final c = SkuCatalog.fromProduct(p);
      expect(c.groups.single.name, 'SKU');
      expect(c.groups.single.options.map((o) => o.name), ['k1', 'k2']);
    });
  });

  group('request', () {
    test('id and link', () {
      final id = ProductRequest.fromRoute(
        channel: '1688',
        id: '123',
        language: 'en',
      );
      expect(id.supported && !id.isLink, isTrue);
      final link = ProductRequest.fromRoute(
        channel: 'taobao',
        id: 'https://e.tb.cn/h.x',
        language: 'en',
      );
      expect(link.isLink, isTrue);
      expect(
        ProductRequest.fromRoute(
          channel: 'jd',
          id: '1',
          language: 'en',
        ).supported,
        isFalse,
      );
      expect(
        ProductRequest.fromRoute(
          channel: 'jd',
          id: 'https://a.b',
          language: 'en',
        ).supported,
        isTrue,
      );
    });
  });

  group('share', () {
    test('slug and path match the website', () {
      expect(
        slugifyProductTitle("Men's Running Shoes (2024)!"),
        'mens-running-shoes-2024',
      );
      expect(productPath('1688', '9', 'A b'), '/product/1688/a-b/9');
      expect(productPath('1688', '9', '!!!'), '/product/1688/9');
    });

    test('url carries invite_id only when given', () {
      expect(
        productShareUrl(
          siteOrigin: 'https://shop.example/',
          channel: '1688',
          id: '9',
          title: 'A b',
        ),
        'https://shop.example/product/1688/a-b/9',
      );
      expect(
        productShareUrl(
          siteOrigin: 'https://shop.example',
          channel: '1688',
          id: '9',
          title: 'A b',
          inviteId: 'u1',
        ),
        'https://shop.example/product/1688/a-b/9?invite_id=u1',
      );
    });

    test('text cuts the title to 80 and adds the url', () {
      final t = productShareText('x' * 120, 'https://u');
      expect(t.split('\n').first.length, 81);
      expect(t.endsWith('\nhttps://u'), isTrue);
      expect(productShareText('Short', 'https://u'), 'Short\nhttps://u');
    });

    test('web share urls', () {
      expect(whatsAppShareUri('a b').toString(), 'https://wa.me/?text=a%20b');
      expect(xShareUri(text: 't', url: 'https://u').host, 'x.com');
      expect(facebookShareUri('https://u').queryParameters['u'], 'https://u');
      expect(telegramShareUri(url: 'https://u', text: 't').path, '/share/url');
    });
  });

  test('price text: CNY prefix only for another display currency', () {
    final usd = const CurrencyRate(code: 'USD', unitsPerCnyE8: 14000000);
    final cny = const CurrencyRate(code: 'CNY', unitsPerCnyE8: 100000000);
    expect(ProductPriceText.of(8900, usd).line, 'CNY 89 ≈ \$12.46');
    expect(ProductPriceText.of(8950, usd).prefix, 'CNY 89.50 ≈');
    expect(ProductPriceText.of(8900, cny).prefix, isNull);
    expect(ProductPriceText.of(8900, null).line, '¥89.00');
  });

  test('description html drops executable markup', () {
    final out = sanitizeProductDescription(
      '<p onclick="x()">a</p><script>bad()</script><iframe src="y"></iframe>'
      '<img src="//img.example/a.jpg">',
    );
    expect(out, isNot(contains('script')));
    expect(out, isNot(contains('iframe')));
    expect(out, isNot(contains('onclick')));
    expect(out, contains('src="https://img.example/a.jpg"'));
  });

  test("the 'Purchase Notice' link part exists in every locale", () {
    for (final f in Directory('assets/l10n').listSync().whereType<File>()) {
      final map = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final text = map["I agree 'Purchase Notice'"] as String;
      final parts = splitPurchaseNotice(text);
      expect(parts.join(), text, reason: f.path);
    }
    expect(
      splitPurchaseNotice("I agree 'Purchase Notice'")[1],
      "'Purchase Notice'",
    );
    expect(splitPurchaseNotice('我已阅读并同意《购买须知》')[1], '《购买须知》');
  });
}

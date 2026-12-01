import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/search/data/search_link.dart';

void main() {
  group('parseGoodsExternalUrl', () {
    test('Taobao and Tmall: id or itemId query', () {
      expect(
        parseGoodsExternalUrl('https://item.taobao.com/item.htm?id=7820123456'),
        const ExternalGoods(channel: 'taobao', itemId: '7820123456'),
      );
      expect(
        parseGoodsExternalUrl(
          'https://detail.tmall.com/item.htm?spm=a1z0d.6639537&itemId=612345&skuId=9',
        ),
        const ExternalGoods(channel: 'taobao', itemId: '612345'),
      );
      expect(
        parseGoodsExternalUrl('https://detail.tmall.hk/hk/item.htm?id=55'),
        const ExternalGoods(channel: 'taobao', itemId: '55'),
      );
      expect(
        parseGoodsExternalUrl('item.taobao.com/item.htm?id=99'),
        const ExternalGoods(channel: 'taobao', itemId: '99'),
        reason: 'scheme-less links are read as https',
      );
    });

    test('1688: /offer/<id>.html or offerId', () {
      expect(
        parseGoodsExternalUrl(
          'https://detail.1688.com/offer/764086668614.html',
        ),
        const ExternalGoods(channel: '1688', itemId: '764086668614'),
      );
      expect(
        parseGoodsExternalUrl(
          'https://detail.m.1688.com/page/index.html?offerId=764086668614',
        ),
        const ExternalGoods(channel: '1688', itemId: '764086668614'),
      );
      expect(
        parseGoodsExternalUrl('https://www.1688.com/offer/ab-12_3.HTML'),
        const ExternalGoods(channel: '1688', itemId: 'ab-12_3'),
        reason: 'www. is dropped; the path match is case-insensitive',
      );
    });

    test('Weidian: itemID variants; a link without an id is still Weidian', () {
      for (final param in ['itemID', 'itemId', 'item_id', 'offerId']) {
        expect(
          parseGoodsExternalUrl('https://weidian.com/item.html?$param=1234'),
          ExternalGoods(channel: 'weidian', itemId: '1234'),
        );
      }
      expect(
        parseGoodsExternalUrl('https://shop1.youshop.com/x'),
        const ExternalGoods(channel: 'weidian', itemId: ''),
      );
      expect(
        parseGoodsExternalUrl('https://weidian.com/item.html?itemID=a b'),
        const ExternalGoods(channel: 'weidian', itemId: ''),
      );
    });

    test('rejects links it cannot read', () {
      expect(parseGoodsExternalUrl(''), isNull);
      expect(parseGoodsExternalUrl('   '), isNull);
      expect(parseGoodsExternalUrl('https://example.com/item?id=5'), isNull);
      expect(parseGoodsExternalUrl('https://item.taobao.com/item.htm'), isNull);
      expect(
        parseGoodsExternalUrl('https://item.taobao.com/item.htm?id=a%20b'),
        isNull,
        reason: 'ids are word characters and dashes only',
      );
      expect(parseGoodsExternalUrl('running shoes'), isNull);
    });
  });

  group('isExternalGoods / parserExternalGoodsLink', () {
    test('short links count even without a scheme', () {
      expect(isExternalGoods('https://e.tb.cn/h.abc123'), isTrue);
      expect(isExternalGoods('https://qr.1688.com/s/xyz'), isTrue);
      expect(isExternalGoods('e.tb.cn/h.abc123'), isTrue);
    });

    test('copied share text: the first URL is used, trailing punctuation cut', () {
      const text =
          '【淘宝】Nike running shoes https://item.taobao.com/item.htm?id=5551234 快来看看！';
      expect(isExternalGoods(text), isTrue);
      expect(
        parserExternalGoodsLink(text),
        'https://item.taobao.com/item.htm?id=5551234',
      );
      expect(
        parserExternalGoodsLink(
          'see （https://weidian.com/item.html?itemID=7）。',
        ),
        'https://weidian.com/item.html?itemID=7',
      );
    });

    test('plain keywords and foreign links are not products', () {
      expect(isExternalGoods('running shoes'), isFalse);
      expect(isExternalGoods('https://example.com/a?id=1'), isFalse);
      expect(isExternalGoods(''), isFalse);
      expect(parserExternalGoodsLink('running shoes'), '');
      expect(parserExternalGoodsLink('  '), '');
    });
  });

  group('externalGoodsChannel', () {
    test('readable links use their channel', () {
      expect(
        externalGoodsChannel('https://weidian.com/item.html?itemID=1'),
        'weidian',
      );
    });

    test('short links are told apart by domain, else 1688', () {
      expect(externalGoodsChannel('https://e.tb.cn/h.abc'), 'taobao');
      expect(externalGoodsChannel('https://m.tb.cn/x'), 'taobao');
      expect(externalGoodsChannel('https://qr.1688.com/s/x'), '1688');
      expect(externalGoodsChannel('https://k.youshop.com/x'), 'weidian');
      expect(externalGoodsChannel('https://unknown.example/x'), '1688');
      expect(externalGoodsChannel(''), '1688');
    });
  });

  group('classifySearchInput', () {
    test('empty and blank input is nothing to search', () {
      expect(classifySearchInput(''), isA<EmptySearch>());
      expect(classifySearchInput('   '), isA<EmptySearch>());
    });

    test('a keyword is trimmed', () {
      final intent = classifySearchInput('  running shoes ');
      expect(intent, isA<KeywordSearch>());
      expect((intent as KeywordSearch).keyword, 'running shoes');
    });

    test('a readable product link opens the product', () {
      final intent = classifySearchInput(
        'https://item.taobao.com/item.htm?id=7820123456',
      );
      expect(intent, isA<ProductLinkSearch>());
      intent as ProductLinkSearch;
      expect(intent.channel, 'taobao');
      expect(intent.itemId, '7820123456');
    });

    test('a short link is handed to the product page whole', () {
      final intent = classifySearchInput('https://e.tb.cn/h.abc123');
      expect(intent, isA<ShortProductLinkSearch>());
      intent as ShortProductLinkSearch;
      expect(intent.channel, 'taobao');
      expect(intent.link, 'https://e.tb.cn/h.abc123');
    });

    test('a Weidian link without an id is resolved by the API', () {
      final intent = classifySearchInput('https://weidian.com/?a=1');
      expect(intent, isA<ShortProductLinkSearch>());
      expect((intent as ShortProductLinkSearch).channel, 'weidian');
    });

    test(
      'a short-link phrase without a URL falls back to a keyword search',
      () {
        expect(classifySearchInput('tb.cn 看这个'), isA<KeywordSearch>());
      },
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/currency/display_price.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';

import '../../support/home_fakes.dart';

void main() {
  group('sort mapping', () {
    test('API tokens are the website values', () {
      expect(SearchSort.bestMatch.apiToken, 'best_match');
      expect(SearchSort.priceAsc.apiToken, '_bid2');
      expect(SearchSort.priceDesc.apiToken, 'bid2');
    });

    test('the Price button goes Low to High, then High to low, then back', () {
      var sort = SearchSort.bestMatch;
      sort = sort.nextPriceSort;
      expect(sort, SearchSort.priceAsc);
      sort = sort.nextPriceSort;
      expect(sort, SearchSort.priceDesc);
      expect(sort.nextPriceSort, SearchSort.priceAsc);
    });
  });

  group('filters', () {
    test('groups and values are the website\'s', () {
      expect(
        {
          for (final g in searchFilterGroups)
            g.title: [for (final o in g.options) '${o.label}=${o.value}'],
        },
        {
          'Service Guarantee': [
            'Ships Today=shipInToday',
            'Curated=isQqyx',
            'Selection 1688=1688Selection',
            'Ships in 24 hrs=shipIn24Hours',
            'Ships in 48 hrs=shipIn48Hours',
            '7-Day No Reason Return=noReason7DReturn',
          ],
          'Service Quality': ['Certified Factory=certifiedFactory'],
        },
      );
    });

    test('the badge counts filters only, not sort or price', () {
      const refinements = SearchRefinements(
        sort: SearchSort.priceDesc,
        priceStart: '10',
        priceEnd: '99',
        filters: {'isQqyx', 'certifiedFactory'},
      );
      expect(refinements.filterCount, 2);
      expect(const SearchRefinements(sort: SearchSort.priceAsc).filterCount, 0);
      expect(refinements.isDefault, isFalse);
      expect(SearchRefinements.none.isDefault, isTrue);
    });

    test('refinements compare by value, filters regardless of order', () {
      expect(
        const SearchRefinements(filters: {'a', 'b'}),
        const SearchRefinements(filters: {'b', 'a'}),
      );
      expect(
        const SearchRefinements(filters: {'a'}).hashCode,
        const SearchRefinements(filters: {'a'}).hashCode,
      );
      expect(
        const SearchRefinements(priceStart: '1'),
        isNot(const SearchRefinements(priceStart: '2')),
      );
    });
  });

  group('SearchQuery', () {
    test('equal queries share one provider instance', () {
      const a = SearchQuery(keyword: 'shoes', language: 'en');
      const b = SearchQuery(keyword: 'shoes', language: 'en');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.copyWith(channel: SearchChannel.taobao), isNot(a));
      expect(
        a.copyWith(refinements: const SearchRefinements(filters: {'x'})),
        isNot(a),
      );
      expect(const SearchQuery(keyword: 'shoes', language: 'zh-CN'), isNot(a));
    });

    test('empty, image and URL images', () {
      expect(const SearchQuery(language: 'en').isEmpty, isTrue);
      expect(const SearchQuery(keyword: '  ', language: 'en').isEmpty, isTrue);
      const byId = SearchQuery(img: 'tmp_1.jpg', language: 'en');
      expect(byId.isImage, isTrue);
      expect(byId.isEmpty, isFalse);
      expect(byId.imageIsUrl, isFalse);
      expect(
        const SearchQuery(
          img: 'https://img.example/a.jpg',
          language: 'en',
        ).imageIsUrl,
        isTrue,
      );
    });

    test('channel API values', () {
      expect(
        [for (final c in SearchChannel.values) c.apiValue],
        ['1688', 'taobao', 'weidian'],
      );
    });
  });

  group('price display (CNY reference, display only)', () {
    final usd = fakeRates().byCode('USD');
    final jpy = fakeRates().byCode('JPY');
    final cny = fakeRates().byCode('CNY');

    test('converts fen with the exchange rate, half up', () {
      // 123.45 CNY x 0.14 = 17.283
      expect(formatCnyReferencePrice(12345, usd), '\$17.28');
      // 0.14 x 100.03 = 14.0042 -> 14.00
      expect(formatCnyReferencePrice(10003, usd), '\$14.00');
      // 0.5 CNY x 21 = 10.5 JPY (shown with two decimals like the site)
      expect(formatCnyReferencePrice(50, jpy), '¥10.50');
    });

    test('CNY and unknown rates stay in yuan', () {
      expect(formatCnyReferencePrice(12345, cny), '¥123.45');
      expect(formatCnyReferencePrice(12345, null), '¥123.45');
      expect(formatCnyReferencePrice(5, null), '¥0.05');
    });
  });

  group('localizedText', () {
    test('prefers the translation for the requested language', () {
      expect(
        localizedText({
          'original': '跑鞋',
          'translated': 'Running shoes',
          'language': 'en',
        }, 'en'),
        'Running shoes',
      );
    });

    test(
      'a translation into another language is not shown; the original is',
      () {
        expect(
          localizedText({
            'original': '跑鞋',
            'translated': 'Zapatillas',
            'language': 'es',
          }, 'en'),
          '跑鞋',
        );
      },
    );

    test('legacy locale-keyed maps and metadata-only maps', () {
      expect(localizedText({'en': 'Shoes', 'zh-CN': '鞋'}, 'zh-CN'), '鞋');
      expect(localizedText({'en': 'Shoes'}, 'de'), 'Shoes');
      expect(localizedText({'language': 'en'}, 'en'), '');
      expect(localizedText(null, 'en'), '');
    });
  });

  group('ProductSearchPage.fromResponse (has more)', () {
    ProductSearchPage page(int items, {int page = 1, num? total}) =>
        ProductSearchPage.fromResponse(
          items: [for (var i = 0; i < items; i++) fakeProductItem(i)],
          page: page,
          pageSize: 20,
          total: total,
        );

    test('uses total when known', () {
      expect(page(20, total: 45).hasMore, isTrue);
      expect(page(20, page: 3, total: 45).hasMore, isFalse);
      expect(page(5, page: 3, total: 45).hasMore, isFalse);
    });

    test('without total, a full page means more', () {
      expect(page(20).hasMore, isTrue);
      expect(page(19).hasMore, isFalse);
    });

    test('an empty page and the 400-page cap end the list', () {
      expect(page(0, total: 100).hasMore, isFalse);
      expect(page(20, page: 400, total: 99999).hasMore, isFalse);
    });
  });
}

SearchProduct fakeProductItem(int i) =>
    SearchProduct(id: 'p$i', channel: '1688', title: 't$i');

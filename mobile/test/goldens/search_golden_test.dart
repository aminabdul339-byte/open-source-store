import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';
import 'package:jiyun_app_client/features/search/search_page.dart';
import 'package:jiyun_app_client/features/search/search_results_page.dart';
import 'package:jiyun_app_client/features/search/widgets/search_filter_sheet.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/search/search_test_support.dart';
import '../support/home_fakes.dart';
import 'golden_support.dart';

class _MockPrefs extends Mock implements SharedPreferencesWithCache {}

const _history = [
  'running shoes',
  'phone case',
  'hoodie oversized',
  'https://item.taobao.com/item.htm?id=7820123456789012345',
  'bluetooth earbuds',
  'tote bag',
  'mechanical keyboard',
  'water bottle',
];

const _titles = [
  'Breathable mesh running shoes, lightweight unisex trainers',
  'Cushioned road running shoes with reflective trim',
  'Women’s knit sneakers, soft sole, slip-on',
  'Trail running shoes, non-slip outsole',
  'Kids’ light-up running shoes',
  'Carbon-plate racing flats, breathable upper',
];
const _cents = [8900, 12800, 6900, 15600, 5800, 23900];

ProductSearchPage _page({bool hasMore = false, int count = 6}) =>
    ProductSearchPage(
      items: [
        for (var i = 0; i < count; i++)
          SearchProduct(
            id: 'p$i',
            channel: '1688',
            title: _titles[i % _titles.length],
            priceCnyCents: _cents[i % _cents.length],
          ),
      ],
      hasMore: hasMore,
    );

/// [child] with the providers the search screens read, answered locally. The
/// repository returns [result] for page 1, or never answers when null (the
/// loading skeleton).
Widget _scope(
  Widget child, {
  ProductSearchPage? result,
  SearchQuery? query,
  List<String> history = const [],
}) => Builder(
  builder: (context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final media = MediaQuery.of(context);
    final prefs = _MockPrefs();
    when(() => prefs.getString(any())).thenReturn(null);
    when(() => prefs.getStringList(any())).thenReturn(history);
    final repository = FakeSearchRepository();
    if (result != null && query != null) repository.complete(query, 1, result);
    return MediaQuery(
      // The status bar of the 390 x 844 canvas phone.
      data: media.copyWith(padding: media.padding.copyWith(top: 47)),
      child: ProviderScope(
        overrides: <Override>[
          prefsProvider.overrideWithValue(prefs),
          localeProvider.overrideWithValue(Locale(rtl ? 'ar' : 'en')),
          searchRepositoryProvider.overrideWithValue(repository),
          exchangeRatesProvider.overrideWith(
            (ref) => Future.value(fakeRates()),
          ),
        ],
        child: child,
      ),
    );
  },
);

SearchQuery _kw(BuildContext context) => SearchQuery(
  keyword: 'running shoes',
  language: Directionality.of(context) == TextDirection.rtl ? 'ar' : 'en',
);

SearchQuery _img(BuildContext context, [SearchRefinements? r]) => SearchQuery(
  img: 'tmp_a.jpg',
  refinements: r ?? SearchRefinements.none,
  language: Directionality.of(context) == TextDirection.rtl ? 'ar' : 'en',
);

/// Builds a scope whose repository answers for the query that depends on the
/// text direction.
Widget _results({ProductSearchPage? result, bool image = false}) => Builder(
  builder: (context) {
    final query = image ? _img(context) : _kw(context);
    return _scope(
      image
          ? const SearchResultsPage(img: 'tmp_a.jpg')
          : const SearchResultsPage(keyword: 'running shoes'),
      result: result,
      query: query,
    );
  },
);

const _ltr = {'en': TextDirection.ltr};

void main() {
  for (final (widths, locales) in [
    (const [390.0], goldenLocales),
    (const [320.0], _ltr),
  ]) {
    goldenSuite(
      'search_entry',
      [
        GoldenCase(
          'with history',
          () => _scope(const SearchPage(), history: _history),
        ),
        GoldenCase('no history', () => _scope(const SearchPage())),
      ],
      scenarioHeight: 520,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );

    goldenSuite(
      'search_results',
      [
        GoldenCase('default', () => _results(result: _page(hasMore: true))),
        GoldenCase('loading', () => _results()),
        GoldenCase('empty', () => _results(result: _page(count: 0))),
        GoldenCase('end of list', () => _results(result: _page(count: 2))),
      ],
      scenarioHeight: 760,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );

    goldenSuite(
      'search_image_results',
      [
        GoldenCase(
          'results',
          () => _results(image: true, result: _page(count: 4)),
        ),
        GoldenCase('loading', () => _results(image: true)),
      ],
      scenarioHeight: 760,
      precacheAssetImages: true,
      widths: widths,
      locales: locales,
    );

    goldenSuite(
      'search_filter_sheet',
      [
        GoldenCase(
          'default',
          () => const _Sheet(refinements: SearchRefinements.none),
        ),
        GoldenCase(
          'filled',
          () => const _Sheet(
            refinements: SearchRefinements(
              sort: SearchSort.priceDesc,
              priceStart: '10',
              priceEnd: '99.5',
              filters: {'isQqyx', 'shipIn24Hours', 'certifiedFactory'},
            ),
          ),
        ),
      ],
      scenarioHeight: 640,
      widths: widths,
      locales: locales,
    );
  }
}

/// The sheet on a dimmed page, like `showSearchFilterSheet` presents it.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.refinements});

  final SearchRefinements refinements;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x73000000),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SearchFilterSheet(initial: refinements),
        ),
      ),
    );
  }
}

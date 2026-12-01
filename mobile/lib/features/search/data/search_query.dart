import 'package:flutter/foundation.dart';

/// Marketplace tab: 1688 (the website's default), Taobao, Weidian.
enum SearchChannel {
  alibaba1688('1688', '1688'),
  taobao('taobao', 'Taobao'),
  weidian('weidian', 'Weidian');

  const SearchChannel(this.apiValue, this.label);

  /// `channel` value of the product APIs.
  final String apiValue;

  /// Brand name; not translated.
  final String label;
}

/// Price ordering of image-search results. `apiToken` is the website's sort
/// value: Low to High `_bid2`, High to low `bid2`, comprehensive
/// `best_match`.
enum SearchSort {
  bestMatch('best_match'),
  priceAsc('_bid2'),
  priceDesc('bid2');

  const SearchSort(this.apiToken);

  final String apiToken;

  /// The Price button of the sort row: first tap Low to High, then High to
  /// low, then back (website `sort === '_bid2' ? 'bid2' : '_bid2'`).
  SearchSort get nextPriceSort =>
      this == SearchSort.priceAsc ? SearchSort.priceDesc : SearchSort.priceAsc;
}

/// One option of the Filter sheet: label key and the website's filter value.
class SearchFilterOption {
  const SearchFilterOption(this.label, this.value);

  /// English source text of the label.
  final String label;
  final String value;
}

/// A titled group of options in the Filter sheet.
class SearchFilterGroup {
  const SearchFilterGroup(this.title, this.options);

  final String title;
  final List<SearchFilterOption> options;
}

/// The website's filter groups (`marketplace-product-search.tsx`).
const searchFilterGroups = [
  SearchFilterGroup('Service Guarantee', [
    SearchFilterOption('Ships Today', 'shipInToday'),
    SearchFilterOption('Curated', 'isQqyx'),
    SearchFilterOption('Selection 1688', '1688Selection'),
    SearchFilterOption('Ships in 24 hrs', 'shipIn24Hours'),
    SearchFilterOption('Ships in 48 hrs', 'shipIn48Hours'),
    SearchFilterOption('7-Day No Reason Return', 'noReason7DReturn'),
  ]),
  SearchFilterGroup('Service Quality', [
    SearchFilterOption('Certified Factory', 'certifiedFactory'),
  ]),
];

/// Sort, price range and filter values chosen on the image-search results.
///
/// The website keeps these in the query and refetches when they change, but
/// `POST /api/products/search-by-image` has no such fields (strict schema),
/// so like the website they are not sent (see `SearchRepository`).
@immutable
class SearchRefinements {
  const SearchRefinements({
    this.sort = SearchSort.bestMatch,
    this.priceStart = '',
    this.priceEnd = '',
    this.filters = const {},
  });

  final SearchSort sort;

  /// Raw text of the price inputs (CNY yuan), trimmed.
  final String priceStart;
  final String priceEnd;
  final Set<String> filters;

  static const none = SearchRefinements();

  /// The badge on the Filter button: selected filter values only (price and
  /// sort are not counted, as on the website).
  int get filterCount => filters.length;

  bool get isDefault =>
      sort == SearchSort.bestMatch &&
      priceStart.isEmpty &&
      priceEnd.isEmpty &&
      filters.isEmpty;

  SearchRefinements copyWith({
    SearchSort? sort,
    String? priceStart,
    String? priceEnd,
    Set<String>? filters,
  }) => SearchRefinements(
    sort: sort ?? this.sort,
    priceStart: priceStart ?? this.priceStart,
    priceEnd: priceEnd ?? this.priceEnd,
    filters: filters ?? this.filters,
  );

  @override
  bool operator ==(Object other) =>
      other is SearchRefinements &&
      other.sort == sort &&
      other.priceStart == priceStart &&
      other.priceEnd == priceEnd &&
      setEquals(other.filters, filters);

  @override
  int get hashCode =>
      Object.hash(sort, priceStart, priceEnd, Object.hashAllUnordered(filters));
}

/// What a results screen shows: products for a [keyword], or for an uploaded
/// image ([img], an upload id or an https URL). Equal queries share one
/// results provider instance.
@immutable
class SearchQuery {
  const SearchQuery({
    this.keyword = '',
    this.img = '',
    this.channel = SearchChannel.alibaba1688,
    this.refinements = SearchRefinements.none,
    required this.language,
  });

  final String keyword;
  final String img;
  final SearchChannel channel;
  final SearchRefinements refinements;

  /// Content language tag (`en`, `zh-CN`, ...), for translated titles.
  final String language;

  static const pageSize = 20;

  /// True for an `https://` image URL (sent as `image_url`), false for an
  /// upload id (sent as `uploadId`).
  bool get imageIsUrl =>
      RegExp('^https?://', caseSensitive: false).hasMatch(img);

  bool get isImage => img.isNotEmpty;

  bool get isEmpty => !isImage && keyword.trim().isEmpty;

  SearchQuery copyWith({
    SearchChannel? channel,
    SearchRefinements? refinements,
  }) => SearchQuery(
    keyword: keyword,
    img: img,
    channel: channel ?? this.channel,
    refinements: refinements ?? this.refinements,
    language: language,
  );

  @override
  bool operator ==(Object other) =>
      other is SearchQuery &&
      other.keyword == keyword &&
      other.img == img &&
      other.channel == channel &&
      other.refinements == refinements &&
      other.language == language;

  @override
  int get hashCode => Object.hash(keyword, img, channel, refinements, language);
}

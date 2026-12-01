/// Display text from an API text map (`{ original, translated, language }`
/// or `{ <locale>: text }`), like the website's `localizedText`
/// (`src/lib/procurement/localized-text.ts`).
String localizedText(Map<String, String>? map, String language) {
  if (map == null) return '';
  const metadata = {'language', 'translated', 'original'};
  String base(String value) =>
      value.trim().toLowerCase().split(RegExp('[-_]')).first;
  String clean(String? value) =>
      value != null && value.trim().isNotEmpty ? value : '';
  String keyed(String key) => metadata.contains(key) ? '' : clean(map[key]);

  final requested = base(language);
  final echoed = clean(map['language']);
  final translated = clean(map['translated']);
  if (translated.isNotEmpty && (echoed.isEmpty || base(echoed) == requested)) {
    return translated;
  }
  for (final candidate in [
    keyed(language),
    keyed(requested),
    keyed('en'),
    clean(map['original']),
    translated,
  ]) {
    if (candidate.isNotEmpty) return candidate;
  }
  for (final entry in map.entries) {
    if (!metadata.contains(entry.key) && clean(entry.value).isNotEmpty) {
      return entry.value;
    }
  }
  return '';
}

/// A product in the search results.
class SearchProduct {
  const SearchProduct({
    required this.id,
    required this.channel,
    required this.title,
    this.sourceUrl,
    this.imageUrl,
    this.priceCnyCents,
  });

  final String id;

  /// `1688`, `taobao`, `weidian`, or empty when the API did not say.
  final String channel;
  final String title;
  final String? sourceUrl;

  /// First product image.
  final String? imageUrl;

  /// CNY reference price in fen (display only; the server computes what is
  /// charged). Null when the search result has no price.
  final int? priceCnyCents;
}

/// One page of results; [hasMore] follows the website's rule (page cap 400,
/// `total` when known, else a full page).
class ProductSearchPage {
  const ProductSearchPage({required this.items, required this.hasMore});

  final List<SearchProduct> items;
  final bool hasMore;

  static ProductSearchPage fromResponse({
    required List<SearchProduct> items,
    required int page,
    required int pageSize,
    required num? total,
  }) => ProductSearchPage(
    items: items,
    hasMore:
        page < 400 &&
        items.isNotEmpty &&
        (total == null ? items.length >= pageSize : page * pageSize < total),
  );
}

// Product-link detection for the Search box, ported from the website
// (`src/lib/utils.ts`: parseGoodsExternalUrl, isExternalGoods,
// parserExternalGoodsLink, getExternalGoodsProductPathPlatform) so a pasted
// Taobao / Tmall / 1688 / Weidian link behaves the same in the app.

/// A product recognised in a pasted link.
class ExternalGoods {
  const ExternalGoods({required this.channel, required this.itemId});

  /// `1688`, `taobao` or `weidian`.
  final String channel;

  /// Marketplace item id. Empty for a Weidian link without a readable id (the
  /// website hands those to the API to resolve).
  final String itemId;

  @override
  bool operator ==(Object other) =>
      other is ExternalGoods &&
      other.channel == channel &&
      other.itemId == itemId;

  @override
  int get hashCode => Object.hash(channel, itemId);

  @override
  String toString() => 'ExternalGoods($channel, $itemId)';
}

final _idPattern = RegExp(r'^[\w-]+$');
final _offerPath = RegExp(r'/offer/([\w-]+)\.html', caseSensitive: false);
final _shortLink = RegExp(r'(?:tb\.cn|qr\.1688\.com)', caseSensitive: false);
final _firstHttpUrl = RegExp(
  'https?://[^\\s<>"\'\u{FF09}\\]}]+',
  caseSensitive: false,
);
final _trailingPunctuation = RegExp(
  '[\u{FF0C},\u{3002}.!\u{FF01}?\u{FF1F};:\u{FF1A}]+\$',
);
final _hasHttpScheme = RegExp('^https?://', caseSensitive: false);

String? _query(Uri uri, String name) {
  try {
    return uri.queryParameters[name];
  } on FormatException {
    return null;
  }
}

String? _firstNonEmpty(Iterable<String?> values) {
  for (final value in values) {
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}

Uri? _parseUrl(String raw) {
  final withScheme = _hasHttpScheme.hasMatch(raw) ? raw : 'https://$raw';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
  return uri;
}

/// Item id and channel of a common marketplace detail URL, or null (short
/// links and links that need a redirect cannot be read here).
ExternalGoods? parseGoodsExternalUrl(String detailUrl) {
  final raw = detailUrl.trim();
  if (raw.isEmpty) return null;
  final uri = _parseUrl(raw);
  if (uri == null) return null;
  var host = uri.host.toLowerCase();
  if (host.startsWith('www.')) host = host.substring(4);
  final path = uri.path;

  // 1688: /offer/764086668614.html or ?offerId=
  if (host.contains('1688.com')) {
    final match = _offerPath.firstMatch(path);
    if (match != null) {
      return ExternalGoods(channel: '1688', itemId: match.group(1)!);
    }
    final offerId = _query(uri, 'offerId');
    if (offerId != null && offerId.isNotEmpty && _idPattern.hasMatch(offerId)) {
      return ExternalGoods(channel: '1688', itemId: offerId);
    }
  }

  // Taobao / Tmall
  if (host.contains('taobao.com') ||
      host.contains('tmall.com') ||
      host.contains('tmall.hk') ||
      host.contains('liangxinyao.com')) {
    final id = _firstNonEmpty([_query(uri, 'id'), _query(uri, 'itemId')]);
    if (id != null && _idPattern.hasMatch(id)) {
      return ExternalGoods(channel: 'taobao', itemId: id);
    }
  }

  // Weidian: a link without a readable id is still a Weidian link.
  if (host.contains('weidian.com') ||
      host.contains('koudai.com') ||
      host.contains('youshop')) {
    final id = _firstNonEmpty([
      _query(uri, 'itemID'),
      _query(uri, 'itemId'),
      _query(uri, 'item_id'),
      _query(uri, 'offerId'),
    ]);
    return ExternalGoods(
      channel: 'weidian',
      itemId: id != null && _idPattern.hasMatch(id) ? id : '',
    );
  }
  return null;
}

/// First http(s) URL inside copied text (a title plus a share link), without
/// trailing punctuation.
String? extractFirstHttpUrl(String text) {
  final match = _firstHttpUrl.firstMatch(text.trim());
  if (match == null) return null;
  final url = match.group(0)!.replaceAll(_trailingPunctuation, '');
  return url.isEmpty ? null : url;
}

/// Whether [text] is a marketplace product link: a short link (`tb.cn`,
/// `qr.1688.com`) or a detail URL [parseGoodsExternalUrl] understands, bare or
/// inside copied text.
bool isExternalGoods(String text) {
  final raw = text.trim();
  if (raw.isEmpty) return false;
  if (_shortLink.hasMatch(raw)) return true;
  final embedded = extractFirstHttpUrl(raw);
  if (embedded != null && parseGoodsExternalUrl(embedded) != null) return true;
  return _hasHttpScheme.hasMatch(raw) && parseGoodsExternalUrl(raw) != null;
}

/// The link to open from copied text: its first http(s) URL, else the text
/// itself when it is one, else empty.
String parserExternalGoodsLink(String text) {
  final raw = text.trim();
  if (raw.isEmpty) return '';
  final embedded = extractFirstHttpUrl(raw);
  if (embedded != null) return embedded;
  return _hasHttpScheme.hasMatch(raw) ? raw : '';
}

/// Channel for a link that cannot be read (short links): by domain, else
/// `1688` (the website's historic fallback).
String externalGoodsChannel(String detailUrl) {
  final raw = detailUrl.trim();
  if (raw.isEmpty) return '1688';
  final parsed = parseGoodsExternalUrl(raw);
  if (parsed != null) return parsed.channel;
  final uri = _parseUrl(raw);
  if (uri == null) return '1688';
  final host = uri.host.toLowerCase();
  if (host.contains('tb.cn') ||
      host.contains('taobao.com') ||
      host.contains('tmall') ||
      host.contains('liangxinyao.com')) {
    return 'taobao';
  }
  if (host.contains('1688.com')) return '1688';
  if (host.contains('weidian.com') ||
      host.contains('koudai.com') ||
      host.contains('youshop')) {
    return 'weidian';
  }
  return '1688';
}

/// What the Search box text means.
sealed class SearchIntent {
  const SearchIntent();
}

/// Search products by this keyword.
final class KeywordSearch extends SearchIntent {
  const KeywordSearch(this.keyword);
  final String keyword;
}

/// Open this product: `/product/<channel>/<itemId>`.
final class ProductLinkSearch extends SearchIntent {
  const ProductLinkSearch({required this.channel, required this.itemId});
  final String channel;
  final String itemId;
}

/// A link the app cannot read an id from (short links, Weidian without an
/// id): `/product/<channel>/<link>`, resolved by the product page through the
/// API like the website.
final class ShortProductLinkSearch extends SearchIntent {
  const ShortProductLinkSearch({required this.channel, required this.link});
  final String channel;
  final String link;
}

/// Empty input; nothing to do.
final class EmptySearch extends SearchIntent {
  const EmptySearch();
}

/// Classifies the Search box text like the website's `handleSearch`: trimmed;
/// a product link opens the product, anything else is a keyword.
SearchIntent classifySearchInput(String input) {
  final text = input.trim();
  if (text.isEmpty) return const EmptySearch();
  if (isExternalGoods(text)) {
    final link = parserExternalGoodsLink(text);
    // The website does nothing for a short-link phrase without a URL; the app
    // searches the text instead of ignoring the tap.
    if (link.isEmpty) return KeywordSearch(text);
    final parsed = parseGoodsExternalUrl(link);
    if (parsed != null && parsed.itemId.isNotEmpty) {
      return ProductLinkSearch(channel: parsed.channel, itemId: parsed.itemId);
    }
    return ShortProductLinkSearch(
      channel: externalGoodsChannel(link),
      link: link,
    );
  }
  return KeywordSearch(text);
}

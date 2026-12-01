const productChannels = ['1688', 'taobao', 'weidian'];

/// What a product route asks the API for: the website's
/// `resolveProductRequest` + `getServerProduct` (`src/lib/product-request.ts`,
/// `src/lib/server/product.ts`).
///
/// The route's last segment is a marketplace item id, or a pasted link the
/// website sends to `products/parse` to resolve. The channel segment is only
/// used for ids.
final class ProductRequest {
  const ProductRequest._({
    required this.channel,
    required this.keyword,
    required this.language,
    required this.supported,
  });

  /// [channel] and [id] are the route's `:channel` / `:id`.
  factory ProductRequest.fromRoute({
    required String channel,
    required String id,
    required String language,
  }) {
    final keyword = id.trim();
    final normalized = channel.trim().toLowerCase();
    final known = productChannels.contains(normalized);
    final isUrl = RegExp('^https?://', caseSensitive: false).hasMatch(keyword);
    return ProductRequest._(
      channel: known ? normalized : '',
      keyword: keyword,
      language: language,
      // The website answers 404 (no API call) for an empty id, or an
      // unknown channel with an id that is not a link.
      supported: keyword.isNotEmpty && (isUrl || known),
    );
  }

  /// `1688`, `taobao`, `weidian`; empty when the route's channel is unknown.
  final String channel;

  /// Item id, or the pasted link.
  final String keyword;

  /// Content language tag (`en`, `zh-CN`, ...).
  final String language;

  /// False when the website would not even ask the API (it shows its
  /// "unrecognized product" fallback).
  final bool supported;

  bool get isLink =>
      RegExp('^https?://', caseSensitive: false).hasMatch(keyword);

  @override
  bool operator ==(Object other) =>
      other is ProductRequest &&
      other.channel == channel &&
      other.keyword == keyword &&
      other.language == language;

  @override
  int get hashCode => Object.hash(channel, keyword, language);

  @override
  String toString() => 'ProductRequest($channel, $keyword, $language)';
}

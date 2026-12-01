import '../../search/data/search_product.dart' show localizedText;

/// One SKU of a product (`variants[]` in `POST /api/products/detail`).
class ProductVariant {
  const ProductVariant({
    required this.skuId,
    required this.stock,
    required this.image,
    required this.attributes,
    this.unitPriceCnyCents,
  });

  final String skuId;

  /// Null when the upstream does not report stock (treated as available, as
  /// the website does: only a stock of exactly 0 is "out of stock").
  final int? stock;
  final String? image;

  /// SKU options, each `{name, value, image?, ...}`.
  final List<Map<String, String>> attributes;
  final int? unitPriceCnyCents;

  bool get inStock => stock != 0;
}

/// A quantity break (`priceTiers[]`), CNY fen.
class PriceTier {
  const PriceTier({required this.minQuantity, required this.unitPriceCnyCents});

  final int minQuantity;
  final int unitPriceCnyCents;
}

class ProductShop {
  const ProductShop({this.id, this.name, this.url});

  final String? id;
  final String? name;
  final String? url;
}

/// A product-level spec row (`attributes[]`).
class ProductSpec {
  const ProductSpec({required this.name, required this.value});

  final String name;
  final String value;
}

/// What the app shows of a product. Parsed from the JSON of the generated
/// `products/detail` and `products/parse` responses (same shape).
class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.channel,
    required this.title,
    required this.sourceUrl,
    required this.images,
    required this.mainVideo,
    required this.variants,
    required this.priceTiers,
    required this.shop,
    required this.specs,
    required this.descriptionHtml,
    this.unitPriceCnyCents,
    this.minOrderQuantity,
    this.orderQuantityMultiple,
  });

  factory ProductDetail.fromJson(
    Map<String, Object?> json, {
    required String language,
  }) {
    final id = _text(json['id']) ?? '';
    final title = json['title'];
    final localized = localizedText(
      title is Map ? _stringMap(title) : null,
      language,
    );
    final shop = json['shop'];
    final videos = json['videos'];
    final description = json['description'];
    final price = json['price'];
    return ProductDetail(
      id: id,
      channel: _text(json['channel']) ?? '',
      // The website falls back to the id when there is no title.
      title: localized.trim().isEmpty ? id : localized,
      sourceUrl: _text(json['sourceUrl']),
      images: [
        for (final image in _list(json['images']))
          if (_text(image) case final String url when _fixUrl(url).isNotEmpty)
            _fixUrl(url),
      ],
      mainVideo: videos is Map ? _text(videos['main']) : null,
      variants: [
        for (final item in _list(json['variants']))
          if (item is Map) _variant(item),
      ],
      priceTiers: [
        for (final item in _list(json['priceTiers']))
          if (item is Map && item['unitPriceCents'] is num)
            PriceTier(
              minQuantity: (item['minQuantity'] as num?)?.toInt() ?? 1,
              unitPriceCnyCents: (item['unitPriceCents']! as num).toInt(),
            ),
      ],
      shop: shop is Map
          ? ProductShop(
              id: _text(shop['id']),
              name: _text(shop['name']),
              url: _text(shop['url']),
            )
          : const ProductShop(),
      specs: [
        for (final item in _list(json['attributes']))
          if (item is Map) ?_spec(item),
      ],
      // The website prefers the translated description.
      descriptionHtml: description is Map
          ? (_text(description['translated']) ??
                _text(description['original']) ??
                '')
          : '',
      unitPriceCnyCents: price is Map
          ? (price['unitPriceCents'] as num?)?.toInt()
          : null,
      minOrderQuantity: _positive(json['minOrderQuantity']),
      orderQuantityMultiple: _positive(json['orderQuantityMultiple']),
    );
  }

  final String id;
  final String channel;
  final String title;
  final String? sourceUrl;
  final List<String> images;

  /// `videos.main`, shown as the last gallery slide.
  final String? mainVideo;
  final List<ProductVariant> variants;
  final List<PriceTier> priceTiers;
  final ProductShop shop;
  final List<ProductSpec> specs;

  /// Seller description (HTML), translated when available.
  final String descriptionHtml;

  /// `price.unitPriceCents` (CNY fen, the store's markup applied).
  final int? unitPriceCnyCents;
  final int? minOrderQuantity;
  final int? orderQuantityMultiple;

  /// The website's `purchaseDisplayPrice`: the product price, else the first
  /// tier's.
  int? get displayPriceCnyCents =>
      unitPriceCnyCents ??
      (priceTiers.isEmpty ? null : priceTiers.first.unitPriceCnyCents);

  /// Only 1688 and Weidian shops can be opened (the website's
  /// `procurementShopBrowsable`).
  bool get shopBrowsable => channel == '1688' || channel == 'weidian';

  /// Whether the shop row opens the Shop page: a browsable platform with a
  /// shop id (the website also falls back to an external shop URL, which the
  /// app does not open).
  bool get canOpenShop =>
      shopBrowsable && (shop.id?.trim().isNotEmpty ?? false);
}

String _fixUrl(String url) => url.replaceAll(' ', '%20').trim();

String? _text(Object? value) {
  if (value is! String) return null;
  return value.trim().isEmpty ? null : value;
}

int? _positive(Object? value) =>
    value is num && value == value.toInt() && value > 0 ? value.toInt() : null;

List<Object?> _list(Object? value) => value is List ? value : const [];

Map<String, String> _stringMap(Map<Object?, Object?> map) => {
  for (final entry in map.entries)
    if (entry.key is String && entry.value is String)
      entry.key! as String: entry.value! as String,
};

ProductVariant _variant(Map<Object?, Object?> item) {
  final price = item['price'];
  return ProductVariant(
    skuId: _text(item['skuId']) ?? '',
    stock: (item['stock'] as num?)?.toInt(),
    image: _text(item['image']),
    attributes: [
      for (final attribute in _list(item['attributes']))
        if (attribute is Map) _stringMap(attribute),
    ],
    unitPriceCnyCents: price is Map
        ? (price['unitPriceCents'] as num?)?.toInt()
        : null,
  );
}

/// The website's `specificationItem`: name / value, falling back to the
/// original text; rows missing either are dropped.
ProductSpec? _spec(Map<Object?, Object?> item) {
  final name = _text(item['name']) ?? _text(item['original_name']);
  final value = _text(item['value']) ?? _text(item['original_value']);
  if (name == null || value == null) return null;
  return ProductSpec(name: name.trim(), value: value.trim());
}

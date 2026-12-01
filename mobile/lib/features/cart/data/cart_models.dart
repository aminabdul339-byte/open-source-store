import '../../product/data/product_request.dart' show productChannels;
import '../../search/data/search_product.dart' show localizedText;

/// Cart data as the website's cart page reads it
/// (`src/app/(site)/(storefront)/cart/page-client.tsx`). Parsed from the JSON
/// of the generated `GET /api/cart` response and of the update responses.

/// Hard server limit of one cart line (`quantity` max 999 on
/// `PATCH /api/cart/items/:id` and `PUT /api/cart/manual-items/:id`).
const cartMaxQuantity = 999;

/// One option of a SKU: `label: value`.
typedef CartSpec = ({String label, String value});

/// One cart entry: a standard (catalog) line or a manual Fill & Buy entry.
sealed class CartEntry {
  const CartEntry();

  String get id;

  /// Optimistic-concurrency version sent with every write.
  int get version;
}

final class StandardEntry extends CartEntry {
  const StandardEntry({
    required this.id,
    required this.version,
    required this.channel,
    required this.productId,
    required this.skuId,
    required this.quantity,
    required this.title,
    required this.imageUrl,
    required this.specs,
    required this.stock,
    required this.variantFound,
    required this.unitPriceCents,
    required this.subtotalCents,
  });

  @override
  final String id;
  @override
  final int version;
  final String channel;
  final String productId;
  final String skuId;
  final int quantity;
  final String title;
  final String? imageUrl;
  final List<CartSpec> specs;

  /// Null when the upstream does not report stock.
  final int? stock;
  final bool variantFound;
  final int? unitPriceCents;
  final int? subtotalCents;

  /// The website's `status === 2`: the SKU is gone or out of stock. Such a
  /// line cannot be selected or changed.
  bool get unavailable => !variantFound || stock == 0;
}

/// One product line of a manual entry (`form.items[]`).
final class ManualLine {
  const ManualLine({
    required this.productUrl,
    required this.name,
    required this.specification,
    required this.unitPriceCents,
    required this.quantity,
    required this.imageUrl,
  });

  final String productUrl;
  final String name;
  final String specification;
  final int unitPriceCents;
  final int quantity;
  final String? imageUrl;
}

final class ManualEntry extends CartEntry {
  const ManualEntry({
    required this.id,
    required this.version,
    required this.state,
    required this.sourcePlatform,
    required this.form,
    required this.lines,
  });

  @override
  final String id;
  @override
  final int version;

  /// `draft`, `submitting`, `submitted` or `removed`.
  final String state;
  final String sourcePlatform;

  /// The whole `form` as the API returned it; updates send it back with only
  /// the lines changed.
  final Map<String, Object?> form;
  final List<ManualLine> lines;

  /// The website hides submitted and removed entries.
  bool get visible => state != 'submitted' && state != 'removed';

  /// Line id as the website builds it: the entry id for a single line,
  /// `<id>:<index>` otherwise.
  String lineId(int index) => lines.length == 1 ? id : '$id:$index';

  /// [form] with line [index]'s quantity replaced.
  Map<String, Object?> formWithQuantity(int index, int quantity) =>
      _formWithItems([
        for (var i = 0; i < _items.length; i++)
          i == index ? {..._items[i], 'quantity': quantity} : _items[i],
      ]);

  /// [form] without the lines at [indexes].
  Map<String, Object?> formWithout(Set<int> indexes) => _formWithItems([
    for (var i = 0; i < _items.length; i++)
      if (!indexes.contains(i)) _items[i],
  ]);

  List<Map<String, Object?>> get _items => [
    for (final item in (form['items'] as List<Object?>? ?? const []))
      if (item is Map) item.cast<String, Object?>(),
  ];

  Map<String, Object?> _formWithItems(List<Map<String, Object?>> items) => {
    ...form,
    'items': items,
  };
}

/// One group of the cart response: standard lines of a shop, or manual
/// entries.
final class CartGroup {
  const CartGroup({
    required this.key,
    required this.manual,
    required this.channel,
    required this.shopName,
    required this.entries,
  });

  final String key;
  final bool manual;
  final String channel;
  final String? shopName;
  final List<CartEntry> entries;

  CartGroup withEntries(List<CartEntry> next) => CartGroup(
    key: key,
    manual: manual,
    channel: channel,
    shopName: shopName,
    entries: next,
  );
}

/// One row of the cart screen.
final class CartLine {
  const CartLine({
    required this.id,
    required this.entryId,
    required this.title,
    required this.imageUrl,
    required this.spec,
    required this.unitPriceCents,
    required this.quantity,
    required this.unavailable,
    required this.stock,
    required this.platform,
    this.channel,
    this.productId,
    this.externalUrl,
    this.lineIndex,
  });

  /// Selection / quantity key (the website's sku id).
  final String id;
  final String entryId;
  final String title;
  final String? imageUrl;

  /// The website's `specText` ("-" when there are no options).
  final String spec;
  final int? unitPriceCents;
  final int quantity;
  final bool unavailable;
  final int? stock;

  /// Marketplace for the shop logo (`1688`, `taobao`, `weidian`, or a manual
  /// platform such as `jd`).
  final String platform;

  /// Catalog lines: the product route.
  final String? channel;
  final String? productId;

  /// Manual lines: the seller's product link (opened outside the app).
  final String? externalUrl;

  /// Manual lines: position inside the entry.
  final int? lineIndex;

  bool get isManual => lineIndex != null;
}

/// A shop card: its lines and header.
final class CartShop {
  const CartShop({
    required this.key,
    required this.name,
    required this.platform,
    required this.lines,
  });

  final String key;

  /// Null shows "Unknown Shop".
  final String? name;

  /// The first line's platform: the logo of the header.
  final String platform;
  final List<CartLine> lines;
}

const _platformLabels = {
  '1688': '1688',
  'taobao': 'Taobao',
  'weidian': 'Weidian',
};

/// The website's `SOURCE_TABS` label of a marketplace, or null.
String? platformLabel(String channel) => _platformLabels[channel];

String? _clean(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

/// The website's `fixImageUrl`.
String? fixImageUrl(String? url) {
  if (url == null) return null;
  final fixed = url.replaceAll(' ', '%20').trim();
  return fixed.isEmpty ? null : fixed;
}

const _attributeMetadata = {
  'name',
  'value',
  'original_name',
  'original_value',
  'prop_id',
  'attribute_id',
  'language',
  'translated',
  'image',
};

/// The website's `cartSpecAttributes`.
List<CartSpec> cartSpecAttributes(Iterable<Map<String, Object?>> attributes) {
  final specs = <CartSpec>[];
  for (final attribute in attributes) {
    final name = _clean(attribute['name']);
    final value = _clean(attribute['value']);
    if (name != null && value != null) {
      specs.add((label: name, value: value));
      continue;
    }
    for (final entry in attribute.entries) {
      final option = _clean(entry.value);
      if (option == null || _attributeMetadata.contains(entry.key)) continue;
      specs.add((label: entry.key, value: option));
    }
  }
  return specs;
}

/// The website's `specText`: option values joined by ",", "-" when none.
String cartSpecText(List<CartSpec> specs) =>
    specs.isEmpty ? '-' : specs.map((spec) => spec.value).join(',');

Map<String, Object?> _map(Object? value) =>
    value is Map ? value.cast<String, Object?>() : const {};

List<Object?> _list(Object? value) => value is List ? value : const [];

int? _int(Object? value) => value is num ? value.toInt() : null;

/// `GET /api/cart` `data` -> groups. [language] picks the product titles.
List<CartGroup> parseCartGroups(Map<String, Object?> data, String language) => [
  for (final raw in _list(data['groups']))
    if (raw is Map) parseCartGroup(raw.cast<String, Object?>(), language),
];

CartGroup parseCartGroup(Map<String, Object?> json, String language) {
  final manual = json['type'] == 'manual';
  return CartGroup(
    key: _clean(json['key']) ?? '',
    manual: manual,
    channel: _clean(json['channel']) ?? '',
    shopName: _clean(_map(json['shop'])['name']),
    entries: [
      for (final item in _list(json['items']))
        if (item is Map)
          manual
              ? parseManualEntry(item.cast<String, Object?>())
              : parseStandardEntry(item.cast<String, Object?>(), language),
    ],
  );
}

StandardEntry parseStandardEntry(Map<String, Object?> json, String language) {
  final product = _map(json['product']);
  final title = product['title'];
  final skuId = _clean(json['skuId']) ?? '';
  final variants = [
    for (final variant in _list(product['variants']))
      if (variant is Map) variant.cast<String, Object?>(),
  ];
  final variant = variants.where((v) => v['skuId'] == skuId).firstOrNull;
  final images = [
    for (final image in _list(product['images']))
      if (image is String) image,
  ];
  final productId = _clean(json['productId']) ?? '';
  final localized = localizedText(
    title is Map
        ? {
            for (final entry in title.entries)
              if (entry.key is String && entry.value is String)
                entry.key as String: entry.value as String,
          }
        : null,
    language,
  );
  return StandardEntry(
    id: _clean(json['id']) ?? '',
    version: _int(json['version']) ?? 0,
    channel: _clean(json['channel']) ?? '',
    productId: productId,
    skuId: skuId,
    quantity: _int(json['quantity']) ?? 1,
    // The website falls back to the product id when there is no title.
    title: localized.trim().isEmpty ? productId : localized,
    imageUrl: fixImageUrl(
      _clean(variant?['image']) ?? (images.isEmpty ? null : images.first),
    ),
    specs: cartSpecAttributes([
      if (variant != null)
        for (final attribute in _list(variant['attributes']))
          if (attribute is Map) attribute.cast<String, Object?>(),
    ]),
    stock: _int(variant?['stock']),
    variantFound: variant != null,
    unitPriceCents: _int(json['unitPriceCents']),
    subtotalCents: _int(json['subtotalCents']),
  );
}

ManualEntry parseManualEntry(Map<String, Object?> json) {
  final form = _map(json['form']);
  return ManualEntry(
    id: _clean(json['id']) ?? '',
    version: _int(json['version']) ?? 0,
    state: _clean(json['state']) ?? 'draft',
    sourcePlatform: _clean(form['sourcePlatform']) ?? '',
    form: form,
    lines: [
      for (final item in _list(form['items']))
        if (item is Map)
          ManualLine(
            productUrl: _clean(item['productUrl']) ?? '',
            name: _clean(item['name']) ?? '',
            specification: _clean(item['specification']) ?? '',
            unitPriceCents: _int(item['unitPriceCents']) ?? 0,
            quantity: _int(item['quantity']) ?? 1,
            imageUrl: fixImageUrl(_clean(item['imageUrl'])),
          ),
    ],
  );
}

/// The shop cards of [groups], as the website's `cartData`: submitted /
/// removed manual entries and catalog lines of an unknown marketplace are
/// dropped, and so are groups left without lines.
List<CartShop> buildCartShops(List<CartGroup> groups) {
  final shops = <CartShop>[];
  for (final group in groups) {
    final lines = <CartLine>[];
    for (final entry in group.entries) {
      switch (entry) {
        case ManualEntry():
          if (!entry.visible) continue;
          for (var i = 0; i < entry.lines.length; i++) {
            final line = entry.lines[i];
            lines.add(
              CartLine(
                id: entry.lineId(i),
                entryId: entry.id,
                title: line.name,
                imageUrl: line.imageUrl,
                spec: line.specification.isEmpty ? '-' : line.specification,
                unitPriceCents: line.unitPriceCents,
                quantity: line.quantity,
                unavailable: false,
                stock: null,
                platform: entry.sourcePlatform,
                externalUrl: line.productUrl,
                lineIndex: i,
              ),
            );
          }
        case StandardEntry():
          if (!productChannels.contains(entry.channel)) continue;
          lines.add(
            CartLine(
              id: entry.id,
              entryId: entry.id,
              title: entry.title,
              imageUrl: entry.imageUrl,
              spec: cartSpecText(entry.specs),
              unitPriceCents: entry.unitPriceCents,
              quantity: entry.quantity,
              unavailable: entry.unavailable,
              stock: entry.stock,
              platform: entry.channel,
              channel: entry.channel,
              productId: entry.productId,
            ),
          );
      }
    }
    if (lines.isEmpty) continue;
    shops.add(
      CartShop(
        key: group.key,
        // Shop name, then the marketplace's name (catalog groups only), else
        // null ("Unknown Shop").
        name:
            group.shopName ??
            (group.manual ? null : platformLabel(group.channel)),
        platform: lines.first.platform,
        lines: lines,
      ),
    );
  }
  return shops;
}

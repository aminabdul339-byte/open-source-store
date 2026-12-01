import 'dart:convert';

/// A platform the manual order form accepts, with the link domains it is
/// inferred from (the site's `MANUAL_PLATFORMS`). Labels are product names, so
/// they are not translated (the site's `manualPurchasePlatformLabels`).
typedef ManualPlatform = ({String id, String label, List<String> domains});

const manualPlatforms = <ManualPlatform>[
  (id: 'jd', label: 'JD', domains: ['jd.com']),
  (
    id: 'pinduoduo',
    label: 'Pinduoduo',
    domains: ['pinduoduo.com', 'yangkeduo.com'],
  ),
  (id: 'poizon', label: 'Dewu (POIZON)', domains: ['poizon.com', 'dewu.com']),
];

/// The platform id of a link's [hostname] (the domain itself or a subdomain),
/// or null when it is none of them: the site's `inferManualPlatform`.
String? inferManualPlatform(String hostname) {
  final host = hostname.toLowerCase();
  for (final platform in manualPlatforms) {
    for (final domain in platform.domains) {
      if (host == domain || host.endsWith('.$domain')) return platform.id;
    }
  }
  return null;
}

String? manualPlatformLabel(String? id) {
  for (final platform in manualPlatforms) {
    if (platform.id == id) return platform.label;
  }
  return null;
}

final _amountPattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

/// JavaScript's `Number.MAX_SAFE_INTEGER`, the site's limit for an amount.
final _maxSafeInteger = BigInt.from(9007199254740991);

/// Minor units of a typed amount (at most two decimals), or null when it is
/// not one: the site's `parseProcurementAmount`. Zero is valid only with
/// [allowZero].
int? parseManualAmount(String value, {bool allowZero = false}) {
  final match = _amountPattern.firstMatch(value.trim());
  if (match == null) return null;
  final cents = (match.group(2) ?? '').padRight(2, '0');
  final amount =
      BigInt.parse(match.group(1)!) * BigInt.from(100) + BigInt.parse(cents);
  if (amount > _maxSafeInteger) return null;
  if (amount == BigInt.zero && !allowZero) return null;
  return amount.toInt();
}

/// Largest unit price or domestic shipping the site accepts, in minor units.
const maxManualAmountCents = 99999999;

const maxManualQuantity = 999;
const maxSpecificationLength = 500;
const maxLinkLength = 2048;

/// The site's display sum of what was typed: unit price x quantity plus
/// domestic shipping (the server validates the real amounts).
int manualTotalCents({
  required int? unitPriceCents,
  required int quantity,
  required int? shippingCents,
}) => (unitPriceCents ?? 0) * quantity + (shippingCents ?? 0);

/// The `k: v; …` text of the specification rows, or "—" when none has text.
String joinSpecifications(Iterable<({String key, String value})> rows) {
  final text = rows
      .map(
        (row) => [
          row.key.trim(),
          row.value.trim(),
        ].where((part) => part.isNotEmpty).join(': '),
      )
      .where((line) => line.isNotEmpty)
      .join('; ');
  return text.isEmpty ? '—' : text;
}

/// [raw] as an HTTPS URL without credentials (the site's
/// `safeProcurementPaymentUrl`), or null. An empty path becomes `/`, as the
/// browser's `URL.href` does.
Uri? safeHttpsUrl(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri.path.isEmpty ? uri.replace(path: '/') : uri;
}

class ManualOrderItem {
  const ManualOrderItem({
    required this.productUrl,
    required this.name,
    required this.specification,
    required this.unitPriceCents,
    required this.quantity,
    this.imageUrl,
    this.remark = '',
  });

  final String productUrl;
  final String name;
  final String specification;
  final int unitPriceCents;
  final int quantity;
  final String? imageUrl;
  final String remark;

  ManualOrderItem withRemark(String remark) => ManualOrderItem(
    productUrl: productUrl,
    name: name,
    specification: specification,
    unitPriceCents: unitPriceCents,
    quantity: quantity,
    imageUrl: imageUrl,
    remark: remark,
  );

  Map<String, Object?> toJson() => {
    'productUrl': productUrl,
    'name': name,
    'specification': specification,
    'unitPriceCents': unitPriceCents,
    'quantity': quantity,
    'imageUrl': imageUrl,
    'remark': remark,
  };
}

/// The site's `ProcurementManualOrderForm`: what Add to Cart and the manual
/// order endpoint receive. [id] is the business idempotency key (the cart
/// entry's or the order's ID).
class ManualOrderForm {
  const ManualOrderForm({
    required this.id,
    required this.sourcePlatform,
    required this.sellerName,
    required this.domesticShippingCents,
    required this.remark,
    required this.items,
  });

  final String id;
  final String sourcePlatform;
  final String sellerName;
  final int domesticShippingCents;
  final String remark;
  final List<ManualOrderItem> items;

  int get goodsCents => items.fold(
    0,
    (total, item) => total + item.unitPriceCents * item.quantity,
  );

  int get totalCents => goodsCents + domesticShippingCents;

  ManualOrderForm withId(String id) => ManualOrderForm(
    id: id,
    sourcePlatform: sourcePlatform,
    sellerName: sellerName,
    domesticShippingCents: domesticShippingCents,
    remark: remark,
    items: items,
  );

  /// The note shown for line [index] at checkout: its own remark, else the
  /// order remark of a single-line order.
  String remarkOf(int index) {
    final own = items[index].remark;
    return own.isNotEmpty ? own : (items.length == 1 ? remark : '');
  }

  /// The site's `saveRemark` for a manual draft: a note on a single line
  /// that has no remark of its own edits the order remark when there is one.
  ManualOrderForm withLineRemark(int index, String text) {
    final trimmed = text.trim();
    final editOrderRemark =
        items.length == 1 && items[index].remark.isEmpty && remark.isNotEmpty;
    return ManualOrderForm(
      id: id,
      sourcePlatform: sourcePlatform,
      sellerName: sellerName,
      domesticShippingCents: domesticShippingCents,
      remark: editOrderRemark ? trimmed : remark,
      items: [
        for (final (line, item) in items.indexed)
          line == index && !editOrderRemark ? item.withRemark(trimmed) : item,
      ],
    );
  }

  /// Everything but [id]: two forms with the same body are the same request,
  /// so a retry keeps its idempotency key.
  String get body => jsonEncode({
    'sourcePlatform': sourcePlatform,
    'sellerName': sellerName,
    'domesticShippingCents': domesticShippingCents,
    'remark': remark,
    'items': [for (final item in items) item.toJson()],
  });
}

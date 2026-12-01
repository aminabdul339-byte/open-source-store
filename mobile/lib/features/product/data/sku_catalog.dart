import 'product_detail.dart';

/// One choosable value of a property group (a colour, a size).
class SkuOption {
  const SkuOption({required this.id, required this.name, this.image});

  final int id;
  final String name;

  /// Swatch image; groups where any option has one show image chips.
  final String? image;
}

/// A property of the product (Color, Size) and its options.
class SkuGroup {
  const SkuGroup({required this.id, required this.name, required this.options});

  final int id;
  final String name;
  final List<SkuOption> options;

  bool get hasImages => options.any((o) => o.image?.trim().isNotEmpty ?? false);
}

/// A purchasable SKU: which option it takes in each group.
class SkuEntry {
  const SkuEntry({
    required this.skuId,
    required this.stock,
    required this.image,
    required this.options,
  });

  final String skuId;
  final int? stock;
  final String? image;

  /// group id -> option id.
  final Map<int, int> options;

  bool get inStock => stock != 0;
}

const _attributeMetadata = {
  'name',
  'value',
  'original_name',
  'original_value',
  'prop_id',
  'language',
  'translated',
  'image',
};

typedef _Spec = ({String name, String value, String? image});

/// The website's `specPairs` (product-display-goods.ts): an attribute is one
/// named option, or a map of option names to values.
List<_Spec> _specPairs(List<Map<String, String>> attributes) => [
  for (final attribute in attributes) ..._specsOf(attribute),
];

List<_Spec> _specsOf(Map<String, String> attribute) {
  final name = attribute['name']?.trim() ?? '';
  final value = attribute['value']?.trim() ?? '';
  if (name.isNotEmpty && value.isNotEmpty) {
    final image = attribute['image']?.trim() ?? '';
    return [(name: name, value: value, image: image.isEmpty ? null : image)];
  }
  return [
    for (final entry in attribute.entries)
      if (!_attributeMetadata.contains(entry.key) &&
          entry.value.trim().isNotEmpty)
        (name: entry.key, value: entry.value.trim(), image: null),
  ];
}

/// Property groups and SKUs of a product, built exactly like the website's
/// `productDisplayGoods` adapter so the same SKU is selectable.
class SkuCatalog {
  const SkuCatalog({
    required this.groups,
    required this.skus,
    required this.minQuantity,
    required this.quantityStep,
  });

  factory SkuCatalog.fromProduct(ProductDetail product) {
    final specsBySku = [
      for (final variant in product.variants) _specPairs(variant.attributes),
    ];
    final groupNames = <String>[];
    for (final specs in specsBySku) {
      for (final spec in specs) {
        if (!groupNames.contains(spec.name)) groupNames.add(spec.name);
      }
    }
    String? valueOf(List<_Spec> specs, String name) {
      for (final spec in specs) {
        if (spec.name == name) return spec.value;
      }
      return null;
    }

    final signatures = [
      for (final specs in specsBySku)
        groupNames.map((name) => valueOf(specs, name) ?? '').join('\u0001'),
    ];
    final completeAndDistinct =
        groupNames.isNotEmpty &&
        specsBySku.every(
          (specs) => groupNames.every(
            (name) => (valueOf(specs, name) ?? '').isNotEmpty,
          ),
        ) &&
        signatures.toSet().length == signatures.length;
    final labels = [
      for (final specs in specsBySku) specs.map((s) => s.value).join(' / '),
    ];
    final duplicated = {
      for (var i = 0; i < labels.length; i++)
        if (labels[i].isNotEmpty && labels.indexOf(labels[i]) != i) labels[i],
    };

    final groupOrder = <String>[];
    final optionsByGroup = <String, List<(String, String?)>>{};
    final skus = <SkuEntry>[];
    final chosen = <List<_Spec?>>[];
    for (var i = 0; i < product.variants.length; i++) {
      final variant = product.variants[i];
      final specs = specsBySku[i];
      final label = labels[i];
      final selected =
          completeAndDistinct ||
              (product.variants.length == 1 && specs.isNotEmpty)
          ? <_Spec?>[
              for (final name in groupNames)
                specs.where((s) => s.name == name).firstOrNull,
            ]
          : <_Spec?>[
              (
                name: 'SKU',
                value: label.isEmpty
                    ? variant.skuId
                    : duplicated.contains(label)
                    ? '$label (${variant.skuId})'
                    : label,
                image: null,
              ),
            ];
      chosen.add(selected);
      for (final spec in selected) {
        if (spec == null || spec.value.isEmpty) continue;
        if (!groupOrder.contains(spec.name)) {
          groupOrder.add(spec.name);
          optionsByGroup[spec.name] = [];
        }
        final options = optionsByGroup[spec.name]!;
        final at = options.indexWhere((o) => o.$1 == spec.value);
        if (at < 0) {
          options.add((spec.value, spec.image));
        } else if (options[at].$2 == null && spec.image != null) {
          // The website keeps the first image seen for an option.
          options[at] = (spec.value, spec.image);
        }
      }
    }
    final groups = [
      for (var g = 0; g < groupOrder.length; g++)
        SkuGroup(
          id: g + 1,
          name: groupOrder[g],
          options: [
            for (var o = 0; o < optionsByGroup[groupOrder[g]]!.length; o++)
              SkuOption(
                id: o + 1,
                name: optionsByGroup[groupOrder[g]]![o].$1,
                image: optionsByGroup[groupOrder[g]]![o].$2,
              ),
          ],
        ),
    ];
    for (var i = 0; i < product.variants.length; i++) {
      final options = <int, int>{};
      for (final spec in chosen[i]) {
        if (spec == null || spec.value.isEmpty) continue;
        final group = groups.firstWhere((g) => g.name == spec.name);
        final option = group.options.firstWhere((o) => o.name == spec.value);
        options[group.id] = option.id;
      }
      skus.add(
        SkuEntry(
          skuId: product.variants[i].skuId,
          stock: product.variants[i].stock,
          image: product.variants[i].image,
          options: options,
        ),
      );
    }
    return SkuCatalog(
      groups: groups,
      skus: skus,
      minQuantity: product.minOrderQuantity ?? 1,
      quantityStep: product.orderQuantityMultiple ?? 1,
    );
  }

  final List<SkuGroup> groups;
  final List<SkuEntry> skus;

  /// `minOrderQuantity`, 1 when the upstream does not say.
  final int minQuantity;

  /// `orderQuantityMultiple`: the stepper moves in these steps.
  final int quantityStep;

  /// The website's default: the options of the first SKU that is not out of
  /// stock, else the first SKU.
  Map<int, int> defaultSelection() {
    if (skus.isEmpty) return const {};
    final first = skus.firstWhere((s) => s.inStock, orElse: () => skus.first);
    return Map.of(first.options);
  }

  /// Whether choosing [option] of [group] (keeping the other chosen options)
  /// leaves no SKU in stock: shown disabled.
  bool isDisabled(Map<int, int> selected, SkuGroup group, SkuOption option) {
    if (skus.isEmpty) return false;
    final next = {...selected, group.id: option.id};
    return !skus.any(
      (sku) =>
          sku.inStock &&
          next.entries.every((e) => sku.options[e.key] == e.value),
    );
  }

  /// The SKU the chosen options point at, or null while one is missing.
  SkuEntry? skuFor(Map<int, int> selected) {
    if (skus.isEmpty) return null;
    if (groups.isEmpty) return skus.first;
    if (selected.length != groups.length) return null;
    for (final sku in skus) {
      if (selected.entries.every((e) => sku.options[e.key] == e.value)) {
        return sku;
      }
    }
    return null;
  }

  /// Swatch image of the chosen options (`propsImg`), first match.
  String? swatchFor(Map<int, int> selected) {
    for (final group in groups) {
      final id = selected[group.id];
      if (id == null) continue;
      final option = group.options.where((o) => o.id == id).firstOrNull;
      final image = option?.image?.trim() ?? '';
      if (image.isNotEmpty) return image;
    }
    return null;
  }
}

/// A choice in the SKU sheet: options plus quantity, with the website's rules
/// (`goods-single-sku-selector.tsx`).
class SkuSelection {
  const SkuSelection({
    required this.catalog,
    required this.options,
    required this.quantity,
  });

  /// The initial selection: the default SKU at the minimum quantity.
  factory SkuSelection.initial(SkuCatalog catalog) => SkuSelection(
    catalog: catalog,
    options: catalog.defaultSelection(),
    quantity: catalog.minQuantity,
  );

  static const maxQuantity = 999;

  final SkuCatalog catalog;
  final Map<int, int> options;
  final int quantity;

  SkuEntry? get sku => catalog.skuFor(options);

  /// Stock of the chosen SKU shown as Inventory; null when unknown or no SKU.
  int? get stock => sku?.stock;

  int get maxQty =>
      stock == null || stock! > maxQuantity ? maxQuantity : stock!;

  int get minQty => catalog.minQuantity;

  bool get canAdd =>
      sku != null && quantity >= minQty && quantity <= maxQty && quantity > 0;

  /// Choosing an option resets the quantity to the minimum (as on the site);
  /// out-of-stock options are ignored.
  SkuSelection select(SkuGroup group, SkuOption option) {
    if (catalog.isDisabled(options, group, option)) return this;
    return SkuSelection(
      catalog: catalog,
      options: {...options, group.id: option.id},
      quantity: minQty,
    );
  }

  bool get canDecrement => quantity > 0;

  bool get canIncrement => quantity < maxQty;

  SkuSelection decrement() => SkuSelection(
    catalog: catalog,
    options: options,
    quantity: (quantity - catalog.quantityStep).clamp(0, maxQuantity),
  );

  SkuSelection increment() {
    final next = quantity < minQty ? minQty : quantity + catalog.quantityStep;
    return SkuSelection(
      catalog: catalog,
      options: options,
      quantity: next > maxQty ? maxQty : next,
    );
  }

  /// Image for the sheet header: the SKU's image, else the swatch of a chosen
  /// option, else null (the caller falls back to the first product image).
  String? get image {
    final fromSku = sku?.image?.trim() ?? '';
    if (fromSku.isNotEmpty) return fromSku;
    return catalog.swatchFor(options);
  }
}

/// The website's `getSpuDisplayPrice`: with tiers, the unit price of the
/// highest tier whose start quantity is reached (the first tier for a
/// quantity of 0); without, [fallbackCnyCents].
int? spuUnitPriceCnyCents(
  int quantity,
  List<PriceTier> tiers,
  int? fallbackCnyCents,
) {
  if (tiers.isEmpty) return fallbackCnyCents;
  final sorted = [...tiers]
    ..sort((a, b) => a.minQuantity.compareTo(b.minQuantity));
  var tier = sorted.first;
  if (quantity <= 0) return tier.unitPriceCnyCents;
  for (final candidate in sorted) {
    if (candidate.minQuantity <= quantity) {
      tier = candidate;
    } else {
      break;
    }
  }
  return tier.unitPriceCnyCents;
}

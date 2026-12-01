import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/cart/data/cart_models.dart';
import 'package:jiyun_app_client/features/cart/data/cart_repository.dart';

/// `GET /api/cart` standard item JSON, as the API answers.
Map<String, Object?> standardItemJson(
  String id, {
  String channel = 'taobao',
  String productId = 'p1',
  String skuId = 'sku1',
  int quantity = 1,
  int version = 1,
  int? unitPriceCents = 2490,
  String title = 'Running sneakers',
  int? stock = 10,
  bool variant = true,
  String? image = 'https://img.test/a b.jpg',
  List<Map<String, String>>? attributes,
}) => {
  'type': 'standard',
  'id': id,
  'channel': channel,
  'productId': productId,
  'product': {
    'id': productId,
    'channel': channel,
    'title': {'en': title, 'language': 'en'},
    'sourceUrl': null,
    'images': ['https://img.test/main.jpg'],
    'variants': [
      if (variant)
        {
          'skuId': skuId,
          'stock': stock,
          'image': image,
          'attributes':
              attributes ??
              [
                {'name': 'Size', 'value': 'EU 42'},
                {'name': 'Color', 'value': 'White'},
              ],
        },
    ],
    'pricing': 'preview_required',
  },
  'createdAt': 1,
  'updatedAt': 1,
  'skuId': skuId,
  'quantity': quantity,
  'version': version,
  'shop': {'id': 's1', 'name': 'Fleet Runner Store', 'url': null},
  'currency': 'CNY',
  'displayOnly': true,
  'unitPriceCents': unitPriceCents,
  'subtotalCents': unitPriceCents == null ? null : unitPriceCents * quantity,
  'priceComplete': unitPriceCents != null,
  'snapshotAt': null,
};

Map<String, Object?> standardGroupJson(
  List<Map<String, Object?>> items, {
  String key = 'taobao:s1',
  String channel = 'taobao',
  String? shopName = 'Fleet Runner Store',
}) => {
  'type': 'standard',
  'key': key,
  'channel': channel,
  'shop': {'id': 's1', 'name': shopName, 'url': null},
  'items': items,
  'totalQuantity': items.length,
  'subtotalCents': null,
  'priceComplete': false,
};

Map<String, Object?> manualItemJson(
  String id, {
  int version = 3,
  String state = 'draft',
  List<int> quantities = const [2],
}) => {
  'type': 'manual',
  'id': id,
  'form': {
    'id': '11111111-1111-4111-8111-111111111111',
    'sourcePlatform': 'jd',
    'sellerName': 'JD seller',
    'domesticShippingCents': 0,
    'remark': '',
    'items': [
      for (var i = 0; i < quantities.length; i++)
        {
          'productUrl': 'https://item.jd.com/$i.html',
          'name': 'Speaker $i',
          'specification': 'Black',
          'unitPriceCents': 1580,
          'quantity': quantities[i],
          'imageUrl': null,
          'remark': '',
        },
    ],
  },
  'version': version,
  'state': state,
  'createdAt': 1,
  'updatedAt': 1,
  'quantity': quantities.fold<int>(0, (a, b) => a + b),
  'unitPriceCents': null,
  'subtotalCents': null,
  'priceComplete': false,
};

Map<String, Object?> manualGroupJson(
  List<Map<String, Object?>> items, {
  String? shopName,
}) => {
  'type': 'manual',
  'key': 'manual:jd',
  'channel': 'jd',
  'shop': {'id': null, 'name': shopName, 'url': null},
  'items': items,
  'totalQuantity': 1,
  'subtotalCents': null,
  'priceComplete': false,
};

Map<String, Object?> cartDataJson(List<Map<String, Object?>> groups) => {
  'standardTotal': 1,
  'manualTotal': 0,
  'standardSubtotalCents': null,
  'currency': 'CNY',
  'displayOnly': true,
  'groups': groups,
  'total': 1,
  'totalQuantity': 1,
  'subtotalCents': null,
  'priceComplete': false,
};

StandardEntry standardEntry(
  String id, {
  String channel = 'taobao',
  int quantity = 1,
  int version = 1,
  int? unitPriceCents = 2490,
  String title = 'Running sneakers',
  int? stock = 10,
  bool variant = true,
}) => parseStandardEntry(
  standardItemJson(
    id,
    channel: channel,
    quantity: quantity,
    version: version,
    unitPriceCents: unitPriceCents,
    title: title,
    stock: stock,
    variant: variant,
  ),
  'en',
);

CartGroup standardGroup(
  List<StandardEntry> entries, {
  String key = 'taobao:s1',
  String channel = 'taobao',
  String? shopName = 'Fleet Runner Store',
}) => CartGroup(
  key: key,
  manual: false,
  channel: channel,
  shopName: shopName,
  entries: entries,
);

CartGroup manualGroup(List<ManualEntry> entries, {String? shopName}) =>
    CartGroup(
      key: 'manual:jd',
      manual: true,
      channel: 'jd',
      shopName: shopName,
      entries: entries,
    );

ManualEntry manualEntry(
  String id, {
  int version = 3,
  List<int> quantities = const [2],
  String state = 'draft',
}) => parseManualEntry(
  manualItemJson(id, version: version, quantities: quantities, state: state),
);

/// Answers the cart from memory and records every write.
class FakeCartRepository implements CartRepository {
  FakeCartRepository(this.groups);

  List<CartGroup> groups;

  /// Held until completed, when set (first-load skeleton).
  Completer<void>? gate;
  Object? loadError;
  Object? writeError;

  /// Entry ids whose delete fails.
  final failDeletes = <String>{};
  int loads = 0;
  final calls = <String>[];

  @override
  Future<List<CartGroup>> load(String language) async {
    loads++;
    await gate?.future;
    final error = loadError;
    if (error != null) throw error;
    return groups;
  }

  @override
  Future<StandardEntry> updateQuantity(
    StandardEntry entry,
    int quantity,
    String language,
  ) async {
    calls.add('patch ${entry.id} q=$quantity v=${entry.version}');
    final error = writeError;
    if (error != null) throw error;
    return standardEntry(
      entry.id,
      channel: entry.channel,
      quantity: quantity,
      version: entry.version + 1,
      unitPriceCents: entry.unitPriceCents,
      title: entry.title,
      stock: entry.stock,
    );
  }

  @override
  Future<void> remove(StandardEntry entry) async {
    calls.add('delete ${entry.id}');
    final error =
        writeError ??
        (failDeletes.contains(entry.id) ? const NetworkFailure() : null);
    if (error != null) throw error;
  }

  @override
  Future<ManualEntry> updateManual(
    ManualEntry entry,
    Map<String, Object?> form,
  ) async {
    final quantities = [
      for (final item in form['items']! as List<Object?>)
        ((item! as Map)['quantity'] as num).toInt(),
    ];
    calls.add('put ${entry.id} q=${quantities.join(',')} v=${entry.version}');
    final error = writeError;
    if (error != null) throw error;
    return manualEntry(
      entry.id,
      version: entry.version + 1,
      quantities: quantities,
    );
  }

  @override
  Future<void> removeManual(ManualEntry entry) async {
    calls.add('delete-manual ${entry.id} v=${entry.version}');
    final error = writeError;
    if (error != null) throw error;
  }
}

List<Override> cartOverrides(FakeCartRepository repository) => [
  cartRepositoryProvider.overrideWithValue(repository),
];

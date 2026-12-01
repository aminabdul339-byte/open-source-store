import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:jiyun_app_client/core/ui/external_actions.dart';
import 'package:jiyun_app_client/features/product/data/product_detail.dart';
import 'package:jiyun_app_client/features/product/data/product_repository.dart';
import 'package:jiyun_app_client/features/product/data/product_request.dart';
import 'package:jiyun_app_client/features/product/widgets/product_video.dart';

/// `products/detail` JSON of a two-property product (Color with swatch
/// images, Size) with one sold-out size, tiers and a video.
Map<String, Object?> fakeProductJson({
  String id = '764086668614',
  String channel = '1688',
  String title = 'Breathable mesh running shoes',
  bool video = true,
  int images = 3,
  int? minOrder = 2,
  int? multiple,
  List<Map<String, Object?>>? variants,
  List<Map<String, Object?>>? tiers,
  String? shopId = 'shop-1',
  String? shopName = 'Fleet Runner Factory Store',
  String description = '<p>Seller <b>description</b></p>',
}) => {
  'id': id,
  'channel': channel,
  'title': {'original': '跑鞋', 'translated': title, 'language': 'en'},
  'sourceUrl': 'https://detail.1688.com/offer/$id.html',
  'images': [for (var i = 0; i < images; i++) 'https://img.example/$id/$i.jpg'],
  'videos': {
    'main': video ? 'https://video.example/$id.mp4' : null,
    'detail': null,
  },
  'shop': {
    'id': shopId,
    'name': shopName,
    'url': shopId == null ? null : 'https://shop.example/$shopId',
  },
  'description': {
    'original': null,
    'translated': description,
    'language': 'en',
  },
  'attributes': [
    {
      'attribute_id': 'a1',
      'name': 'Closure',
      'value': 'Lace-up',
      'original_name': null,
      'original_value': null,
    },
    {
      'attribute_id': 'a2',
      'name': 'Season',
      'value': 'Spring',
      'original_name': null,
      'original_value': null,
    },
  ],
  'pricing': 'preview_required',
  'price': {
    'currency': 'CNY',
    'displayOnly': true,
    'unitPriceCents': 8900,
    'promotionPriceCents': null,
  },
  'priceTiers':
      tiers ??
      [
        {'minQuantity': 2, 'unitPriceCents': 8900, 'promotionPriceCents': null},
        {
          'minQuantity': 10,
          'unitPriceCents': 8200,
          'promotionPriceCents': null,
        },
      ],
  'minOrderQuantity': minOrder,
  'orderQuantityMultiple': multiple,
  'variants': variants ?? fakeVariants(),
};

Map<String, Object?> fakeVariant(
  String sku,
  String color,
  String size, {
  int? stock = 100,
  String? image,
  bool swatch = true,
}) => {
  'skuId': sku,
  'stock': stock,
  'image': image,
  'price': {
    'currency': 'CNY',
    'displayOnly': true,
    'unitPriceCents': 8900,
    'promotionPriceCents': null,
  },
  'attributes': [
    {
      'name': 'Color',
      'value': color,
      if (swatch) 'image': 'https://img.example/c/$color.jpg',
    },
    {'name': 'Size', 'value': size},
  ],
};

List<Map<String, Object?>> fakeVariants() => [
  fakeVariant('s-or-38', 'Sunset', 'EU 38', stock: 120),
  fakeVariant('s-or-39', 'Sunset', 'EU 39', stock: 5),
  fakeVariant('s-or-40', 'Sunset', 'EU 40', stock: 0),
  fakeVariant('s-bk-38', 'Black', 'EU 38', stock: 0),
  fakeVariant('s-bk-39', 'Black', 'EU 39', stock: 8),
  fakeVariant('s-bk-40', 'Black', 'EU 40', stock: 0),
];

ProductDetail fakeProductDetail({
  Map<String, Object?>? json,
  String language = 'en',
}) => ProductDetail.fromJson(json ?? fakeProductJson(), language: language);

/// Answers the product module's API calls locally and records them.
class FakeProductRepository implements ProductRepository {
  FakeProductRepository({Map<String, Object?>? product, this.language = 'en'})
    : product = product ?? fakeProductJson();

  Map<String, Object?> product;
  final String language;

  final fetched = <ProductRequest>[];
  Object? fetchError;
  Completer<ProductDetail>? fetchGate;

  final quotes = <({String sku, int quantity})>[];
  ProductQuote? quoteResult = const ProductQuote(
    goodsCnyCents: 17800,
    shippingCnyCents: 800,
  );
  Object? quoteError;
  Completer<ProductQuote?>? quoteGate;

  final added = <({String channel, String id, String sku, int quantity})>[];
  Object? addError;
  Completer<void>? addGate;

  int cartTotal = 0;
  final views = <String>[];

  String? favorite;
  Object? favoriteError;
  Completer<String>? favoriteGate;
  final favoriteCalls = <String>[];

  String warehouse = 'HioBuy Warehouse';

  @override
  Future<ProductDetail> fetch(ProductRequest request) async {
    fetched.add(request);
    final gate = fetchGate;
    if (gate != null) return gate.future;
    final error = fetchError;
    if (error != null) throw error;
    return ProductDetail.fromJson(product, language: language);
  }

  @override
  Future<ProductQuote?> quote({
    required String channel,
    required String productId,
    required String skuId,
    required int quantity,
  }) async {
    quotes.add((sku: skuId, quantity: quantity));
    final gate = quoteGate;
    if (gate != null) return gate.future;
    final error = quoteError;
    if (error != null) throw error;
    return quoteResult;
  }

  @override
  Future<String> warehouseName() async => warehouse;

  @override
  Future<void> addToCart({
    required String channel,
    required String productId,
    required String skuId,
    required int quantity,
  }) async {
    added.add((
      channel: channel,
      id: productId,
      sku: skuId,
      quantity: quantity,
    ));
    final gate = addGate;
    if (gate != null) await gate.future;
    final error = addError;
    if (error != null) throw error;
    cartTotal += 1;
  }

  @override
  Future<int> cartCount() async => cartTotal;

  @override
  Future<String?> favoriteId(String channel, String productId) async =>
      favorite;

  @override
  Future<String> addFavorite(String channel, String productId) async {
    favoriteCalls.add('add $channel:$productId');
    final gate = favoriteGate;
    if (gate != null) return gate.future;
    final error = favoriteError;
    if (error != null) throw error;
    return favorite = 'fav-1';
  }

  @override
  Future<void> removeFavorite(String favoriteId) async {
    favoriteCalls.add('remove $favoriteId');
    final error = favoriteError;
    if (error != null) throw error;
    favorite = null;
  }

  @override
  Future<void> recordView(String channel, String productId) async {
    views.add('$channel:$productId');
  }
}

/// A [ProductVideoPlayer] that never touches the platform plugin.
class FakeProductVideo extends ChangeNotifier implements ProductVideoPlayer {
  FakeProductVideo(this.url);

  final Uri url;
  @override
  bool initialized = false;
  @override
  bool failed = false;
  @override
  bool playing = false;
  bool muted = true;
  @override
  Duration position = const Duration(seconds: 12);
  @override
  Duration duration = const Duration(seconds: 30);
  @override
  double aspectRatio = 1;
  bool disposed = false;
  final calls = <String>[];

  @override
  Future<void> initialize() async {
    calls.add('init');
    initialized = true;
    notifyListeners();
  }

  @override
  Future<void> play() async {
    calls.add('play');
    playing = true;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing = false;
    notifyListeners();
  }

  @override
  Future<void> setMuted({required bool muted}) async {
    calls.add('muted:$muted');
    this.muted = muted;
  }

  @override
  Widget buildView() => const ColoredBox(color: Color(0xFF333333));

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

/// Overrides that make the product screens answer from [repository].
List<Override> productOverrides(
  FakeProductRepository repository, {
  List<FakeProductVideo>? videos,
  List<Uri>? opened,
  List<String>? shared,
  bool openResult = true,
}) => <Override>[
  productRepositoryProvider.overrideWithValue(repository),
  productVideoFactoryProvider.overrideWithValue((url) {
    final video = FakeProductVideo(url);
    videos?.add(video);
    return video;
  }),
  externalUrlOpenerProvider.overrideWithValue((url) async {
    opened?.add(url);
    return openResult;
  }),
  systemShareProvider.overrideWithValue((text, {origin}) async {
    shared?.add(text);
  }),
];

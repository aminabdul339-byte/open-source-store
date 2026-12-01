import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/api.dart';
import 'product_detail.dart';
import 'product_request.dart';

part 'product_repository.g.dart';

/// A CNY reference quote for one product line (display only): what
/// `POST /api/purchase-orders/preview` says about product amount and domestic
/// freight. Nothing here is ever charged.
class ProductQuote {
  const ProductQuote({
    required this.goodsCnyCents,
    required this.shippingCnyCents,
  });

  final int goodsCnyCents;
  final int shippingCnyCents;
}

/// The API calls of the product detail module. Failures are `ApiFailure`s.
class ProductRepository {
  const ProductRepository(this._api);

  final Api _api;

  /// `POST /api/products/detail` for an id, `POST /api/products/parse` for a
  /// pasted link (needs a session, like the website).
  Future<ProductDetail> fetch(ProductRequest request) async {
    final Map<String, Object?> product;
    if (request.isLink) {
      final response = await guardApi(
        () => _api.products.parsePurchaseProduct(
          body: ParsePurchaseProductRequest(
            url: request.keyword,
            language: request.language,
          ),
        ),
      );
      product = response.data.product.toJson();
    } else {
      final response = await guardApi(
        () => _api.products.getPurchaseProduct(
          body: GetPurchaseProductRequest(
            channel: GetPurchaseProductRequestChannel.fromJson(request.channel),
            id: request.keyword,
            language: request.language,
          ),
        ),
      );
      product = response.data.product.toJson();
    }
    return ProductDetail.fromJson(product, language: request.language);
  }

  /// `POST /api/purchase-orders/preview` (server prices from HioBuy and the
  /// store's markup; no order is created). Null when the response has no
  /// usable reference amounts.
  Future<ProductQuote?> quote({
    required String channel,
    required String productId,
    required String skuId,
    required int quantity,
  }) async {
    final data = await previewProductOrder(
      _api,
      channel: channel,
      productId: productId,
      skuId: skuId,
      quantity: quantity,
    );
    final reference = data.referencePrice;
    return ProductQuote(
      goodsCnyCents: reference.goodsCents,
      shippingCnyCents: reference.shippingCents,
    );
  }

  /// `GET /api/warehouse`: the warehouse name, or empty while none is set up.
  Future<String> warehouseName() async {
    final response = await guardApi(() => _api.workspace.getWarehouse());
    final warehouse = response.data;
    return warehouse.available ? warehouse.name : '';
  }

  /// `POST /api/cart/items`. Adding the same SKU again returns the existing
  /// item (the server does not add up quantities), so a retry is harmless.
  Future<void> addToCart({
    required String channel,
    required String productId,
    required String skuId,
    required int quantity,
  }) async {
    await guardApi(
      () => _api.cart.addCartItem(
        body: AddCartItemRequest(
          channel: AddCartItemRequestChannel.fromJson(channel),
          productId: productId,
          skuId: skuId,
          quantity: quantity,
        ),
      ),
    );
  }

  /// `GET /api/cart/count` -> `total` (the cart badge).
  Future<int> cartCount() async {
    final response = await guardApi(() => _api.cart.countCart());
    return response.data.total;
  }

  /// `GET /api/favorites/status`: the favorite's id, or null.
  Future<String?> favoriteId(String channel, String productId) async {
    final response = await guardApi(
      () => _api.favorites.getProductFavoriteStatus(
        channel: GetProductFavoriteStatusChannel.fromJson(channel),
        productId: productId,
      ),
    );
    return response.data.favoriteId;
  }

  /// `POST /api/favorites` (idempotent per product); returns the favorite id.
  Future<String> addFavorite(String channel, String productId) async {
    final response = await guardApi(
      () => _api.favorites.addFavorite(
        body: AddFavoriteRequest(
          channel: AddFavoriteRequestChannel.fromJson(channel),
          productId: productId,
        ),
      ),
    );
    return response.data.id;
  }

  /// `DELETE /api/favorites/{id}`.
  Future<void> removeFavorite(String favoriteId) async {
    await guardApi(() => _api.favorites.removeFavorite(id: favoriteId));
  }

  /// `POST /api/browsing-history`: the website records every product view for
  /// a signed-in customer.
  Future<void> recordView(String channel, String productId) async {
    await guardApi(
      () => _api.browsingHistory.recordBrowsingHistory(
        body: RecordBrowsingHistoryRequest(
          channel: RecordBrowsingHistoryRequestChannel.fromJson(channel),
          productId: productId,
        ),
      ),
    );
  }
}

@Riverpod(keepAlive: true)
ProductRepository productRepository(Ref ref) =>
    ProductRepository(ref.watch(apiProvider));

/// Shared by the SKU sheet's reference quote and the fresh Buy Now quote.
Future<PreviewPurchaseOrderResponse200Data> previewProductOrder(
  Api api, {
  required String channel,
  required String productId,
  required String skuId,
  required int quantity,
}) async {
  final response = await guardApi(
    () => api.purchaseOrders.previewPurchaseOrder(
      body: PreviewPurchaseOrderRequest(
        channel: PreviewPurchaseOrderRequestChannel.fromJson(channel),
        lines: [
          PreviewPurchaseOrderRequestLinesItem(
            id: productId,
            specId: skuId,
            quantity: quantity,
          ),
        ],
      ),
    ),
  );
  return response.data;
}

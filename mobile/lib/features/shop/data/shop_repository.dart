import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/api.dart';
import '../../search/data/search_product.dart';
import 'shop_query.dart';

part 'shop_repository.g.dart';

/// Shop products (`POST /api/products/seller/search`) and the shop
/// subscription (`/api/shop-subscriptions`). Failures are `ApiFailure`s.
class ShopRepository {
  const ShopRepository(this._api);

  final Api _api;

  /// One page of the shop's products, like the website's `fetchShopPage`:
  /// no request, and an empty page, for a shop that cannot be listed. 1688
  /// shops are identified by `seller_open_id`, Weidian shops by `shop_id`.
  Future<ProductSearchPage> products(ShopQuery query, int page) async {
    if (!query.browsable) {
      return const ProductSearchPage(items: [], hasMore: false);
    }
    final is1688 = query.channel == '1688';
    final response = await guardApi(
      () => _api.products.searchSellerProducts(
        body: SearchSellerProductsRequest(
          channel: SearchSellerProductsRequestChannel.fromJson(query.channel),
          sellerOpenId: is1688 ? query.listingShopId : null,
          shopId: is1688 ? null : query.listingShopId,
          keyword: query.keyword.isEmpty ? null : query.keyword,
          page: page,
          pageSize: ShopQuery.pageSize,
          language: query.language,
        ),
      ),
    );
    final data = response.data;
    return ProductSearchPage.fromResponse(
      items: [
        for (final item in data.items)
          SearchProduct(
            id: item.id,
            channel: item.channel,
            title: localizedText(item.title, query.language),
            sourceUrl: item.sourceUrl,
            imageUrl: item.images.isEmpty ? null : item.images.first,
            priceCnyCents: item.price.unitPriceCents,
          ),
      ],
      page: data.page,
      pageSize: data.pageSize,
      total: data.total,
    );
  }

  /// `GET /api/shop-subscriptions/status`: the subscription's id, or null.
  Future<String?> subscriptionId(String channel, String shopId) async {
    final response = await guardApi(
      () => _api.shopSubscriptions.getShopSubscriptionStatus(
        channel: GetShopSubscriptionStatusChannel.fromJson(channel),
        shopId: shopId,
      ),
    );
    return response.data.subscriptionId;
  }

  /// `POST /api/shop-subscriptions` (one per customer and shop, repeats keep
  /// the first one); returns the subscription's id.
  Future<String> subscribe(
    String channel,
    String shopId, {
    String? name,
    String? url,
  }) async {
    final response = await guardApi(
      () => _api.shopSubscriptions.subscribeShop(
        body: SubscribeShopRequest(
          channel: SubscribeShopRequestChannel.fromJson(channel),
          shopId: shopId,
          name: name,
          url: url,
        ),
      ),
    );
    return response.data.id;
  }

  /// `DELETE /api/shop-subscriptions/{id}`.
  Future<void> unsubscribe(String id) async {
    await guardApi(() => _api.shopSubscriptions.unsubscribeShop(id: id));
  }
}

@Riverpod(keepAlive: true)
ShopRepository shopRepository(Ref ref) =>
    ShopRepository(ref.watch(apiProvider));

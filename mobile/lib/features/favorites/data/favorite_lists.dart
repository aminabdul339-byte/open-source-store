import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../../gen/api.dart';
import '../../shop/data/shop_query.dart';
import 'activity_paging.dart';

final favoriteProductsProvider =
    NotifierProvider.autoDispose<
      ActivityPaging<ListFavoritesResponse200DataItemsItem>,
      PagingState<int, ListFavoritesResponse200DataItemsItem>
    >(
      () => ActivityPaging((api, page) async {
        final data = (await api.favorites.listFavorites(
          page: page,
          pageSize: 10,
        )).data;
        return (
          items: data.items,
          page: data.page,
          pageSize: data.pageSize,
          total: data.total,
        );
      }),
    );

final favoriteShopsProvider =
    NotifierProvider.autoDispose<
      ActivityPaging<ListShopSubscriptionsResponse200DataItemsItem>,
      PagingState<int, ListShopSubscriptionsResponse200DataItemsItem>
    >(
      () => ActivityPaging((api, page) async {
        final data = (await api.shopSubscriptions.listShopSubscriptions(
          page: page,
          pageSize: 10,
        )).data;
        return (
          items: data.items,
          page: data.page,
          pageSize: data.pageSize,
          total: data.total,
        );
      }),
    );

String favoriteShopLabel(ListShopSubscriptionsResponse200DataItemsItem item) {
  final name = item.name;
  return name == null || name.isEmpty ? item.shopId : name;
}

/// The stored URL can carry a separate listing ID for the same shop.
ShopKey favoriteShopKey(ListShopSubscriptionsResponse200DataItemsItem item) {
  final url = Uri.tryParse(item.url ?? '');
  String? listingShopId;
  if (url != null &&
      url.hasAuthority &&
      url.path == '/shop' &&
      url.queryParameters['platform'] == item.channel &&
      url.queryParameters['shop_id'] == item.shopId) {
    final listingId = url.queryParameters['listing_shop_id'];
    if (listingId != item.shopId) listingShopId = listingId;
  }
  return ShopKey(
    platform: item.channel,
    shopId: item.shopId,
    name: item.name ?? '',
    listingShopId: listingShopId ?? '',
  );
}

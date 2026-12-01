import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/list/paged_grid_view.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/product_card.dart';
import '../product/data/favorite_provider.dart';
import '../search/data/search_product.dart';
import 'data/shop_products.dart';
import 'data/shop_query.dart';
import 'data/shop_subscription.dart';
import 'widgets/shop_card.dart';
import 'widgets/shop_search_field.dart';
import 'widgets/shop_states.dart';

/// Shop page (canvas ShopDetail, website `/shop`): the shop card with the
/// subscription button ("Add to Favorites" / "Favorited"), the in-shop search
/// and a two-column grid of the shop's products with skeleton, pull to
/// refresh and infinite scroll. Signed-in only (`/shop` is a protected
/// route). Only 1688 and Weidian shops can be listed; for any other platform,
/// as on the website, the grid is the empty state.
class ShopPage extends ConsumerStatefulWidget {
  const ShopPage({
    super.key,
    required this.platform,
    required this.shopId,
    this.shopName,
    this.listingShopId,
  });

  final String platform;
  final String shopId;
  final String? shopName;

  /// The id the listing API takes when it differs from [shopId].
  final String? listingShopId;

  @override
  ConsumerState<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends ConsumerState<ShopPage> {
  final _controller = TextEditingController();
  String _keyword = '';
  int _popCount = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _shopId => widget.shopId.trim();

  /// `listing_shop_id`, else `shop_id` (an empty value counts as missing).
  String get _listingId {
    final listing = widget.listingShopId?.trim() ?? '';
    return listing.isNotEmpty ? listing : _shopId;
  }

  ShopQuery get _query => ShopQuery(
    platform: widget.platform,
    listingShopId: _listingId,
    keyword: _keyword,
    language: ref.read(contentLocaleProvider),
  );

  ShopKey get _key => ShopKey(
    platform: widget.platform,
    shopId: _shopId,
    name: widget.shopName ?? '',
    listingShopId: _listingId,
  );

  void _search() {
    FocusScope.of(context).unfocus();
    setState(() => _keyword = _controller.text.trim());
  }

  Future<void> _refresh(ShopQuery query) async {
    try {
      await ref.read(shopProductsProvider(query).notifier).refresh();
    } on ApiFailure catch (failure) {
      ref.read(toasterProvider).error(failure.message);
    }
  }

  void _openProduct(String channel, String id) =>
      unawaited(ProductRoute(channel: channel, id: id).push<void>(context));

  Future<void> _toggle() async {
    final toaster = ref.read(toasterProvider);
    final router = GoRouter.of(context);
    final outcome = await ref
        .read(shopSubscriptionProvider(_key).notifier)
        .toggle();
    switch (outcome) {
      case FavoriteNeedsSignIn():
        if (mounted) {
          router.go(
            Uri(
              path: '/login',
              queryParameters: {
                'from': GoRouterState.of(context).uri.toString(),
              },
            ).toString(),
          );
        }
      case FavoriteChanged(:final saved):
        if (mounted) setState(() => _popCount++);
        toaster.success(
          saved ? 'Saved successfully'.tr() : 'Deleted successfully'.tr(),
        );
      case FavoriteFailed(:final failure):
        final message = failure.message;
        toaster.error(message.isEmpty ? 'Operation failed'.tr() : message);
      case FavoriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the app language changes (titles are translated by it).
    ref.watch(contentLocaleProvider);
    final query = _query;
    final state = ref.watch(shopProductsProvider(query));
    final notifier = ref.read(shopProductsProvider(query).notifier);
    final rate = ref.watch(displayCurrencyProvider);
    final subscription = ref.watch(shopSubscriptionProvider(_key));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeader(title: 'Shop'.tr(), showDivider: false),
          ShopCard(
            platform: widget.platform,
            shopName: widget.shopName ?? '',
            favorited: subscription.isFavorite,
            popCount: _popCount,
            onToggle: () => unawaited(_toggle()),
          ),
          ShopSearchField(controller: _controller, onSubmit: _search),
          Expanded(
            child: PagedGridView<SearchProduct>(
              // A new key per query restarts the scroll position.
              key: ValueKey(query),
              state: state,
              fetchNextPage: () => unawaited(notifier.fetchNextPage()),
              onRefresh: () => _refresh(query),
              padding: EdgeInsetsDirectional.fromSTEB(12.w, 16.w, 12.w, 12.w),
              endLabel: 'No more products'.tr(),
              firstLoadBuilder: (_) => const ShopGridSkeleton(),
              emptyBuilder: (_) => const ShopEmptyState(),
              itemBuilder: (context, product, index) => ProductCard(
                title: product.title,
                imageUrl: product.imageUrl,
                priceCnyCents: product.priceCnyCents,
                rate: rate,
                onTap: () => _openProduct(
                  product.channel.isEmpty
                      ? (query.channel ?? widget.platform)
                      : product.channel,
                  product.id,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/api.dart';
import '../../shared/list/paged_grid_view.dart';
import '../../shared/list/paged_list_view.dart' hide PagedGridView;
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../product/data/favorite_provider.dart';
import '../product/data/product_repository.dart';
import '../search/data/search_product.dart';
import '../shop/data/shop_query.dart';
import '../shop/data/shop_repository.dart';
import '../shop/data/shop_subscription.dart';
import 'data/favorite_lists.dart';
import 'widgets/favorite_cards.dart';
import 'widgets/favorite_removal_dialog.dart';

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key, this.tab});

  /// `products` (default) or `shops`.
  final String? tab;

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  late bool _showShops = widget.tab == 'shops';
  bool _deleting = false;

  @override
  void didUpdateWidget(FavoritesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tab != oldWidget.tab) _showShops = widget.tab == 'shops';
  }

  Future<void> _refresh(Future<void> Function() refresh) async {
    try {
      await refresh();
    } on ApiFailure catch (failure) {
      if (mounted) ref.read(toasterProvider).error(failure.message);
    }
  }

  Future<bool> _remove(
    Future<void> Function() remove,
    VoidCallback reload,
  ) async {
    if (_deleting) return false;
    setState(() => _deleting = true);
    final session = ref.read(sessionProvider);
    try {
      await remove();
      if (mounted && identical(ref.read(sessionProvider), session)) {
        reload();
        ref.read(toasterProvider).success('Deleted successfully'.tr());
      }
      return true;
    } on ApiFailure catch (failure) {
      if (mounted && identical(ref.read(sessionProvider), session)) {
        ref.read(toasterProvider).error(failure.message);
      }
      return false;
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _deleteProduct(
    ListFavoritesResponse200DataItemsItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrimDialog,
      builder: (_) => FavoriteRemovalDialog(
        message: 'This cannot be undone Continue?'.tr(),
        confirmLabel: 'Delete'.tr(),
      ),
    );
    if (confirmed != true || !mounted) return;
    await _remove(
      () => ref.read(productRepositoryProvider).removeFavorite(item.id),
      () {
        ref.invalidate(
          productFavoriteProvider(FavoriteKey(item.channel, item.productId)),
        );
        ref.invalidate(favoriteProductsProvider);
      },
    );
  }

  Future<void> _unsubscribe(
    ListShopSubscriptionsResponse200DataItemsItem item,
  ) => showDialog<void>(
    context: context,
    barrierColor: AppColors.scrimDialog,
    builder: (_) => FavoriteRemovalDialog(
      message: favoriteShopLabel(item),
      confirmLabel: 'Confirm'.tr(),
      unsubscribe: () => _remove(
        () => ref.read(shopRepositoryProvider).unsubscribe(item.id),
        () {
          // A ShopKey also includes the name and listing ID, which can
          // differ between product links and the saved subscription.
          ref.invalidate(shopSubscriptionProvider);
          ref.invalidate(favoriteShopsProvider);
        },
      ),
    ),
  );

  Widget _products(
    PagingState<int, ListFavoritesResponse200DataItemsItem> state,
  ) {
    final paging = ref.read(favoriteProductsProvider.notifier);
    final language = ref.watch(contentLocaleProvider);
    return PagedGridView<ListFavoritesResponse200DataItemsItem>(
      key: const PageStorageKey('favorite-products'),
      state: state,
      fetchNextPage: () => unawaited(paging.fetchNextPage()),
      onRefresh: () => _refresh(paging.refresh),
      columnSpacing: 12,
      rowSpacing: 12,
      padding: EdgeInsetsDirectional.fromSTEB(8.w, 12.w, 8.w, 28.w),
      firstLoadBuilder: (_) => const FavoriteProductsSkeleton(),
      emptyBuilder: (_) => EmptyState(
        illustration: EmptyIllustration.favorites,
        caption: 'No favorite products'.tr(),
      ),
      itemBuilder: (context, item, _) {
        final channel = shopChannel(item.channel);
        final title = localizedText(item.product.title, language);
        return FavoriteProductCard(
          title: title.isEmpty ? item.productId : title,
          platform: item.channel,
          image: item.product.images.firstOrNull,
          onOpen: channel == null
              ? null
              : () => ProductRoute(
                  channel: channel,
                  id: item.productId,
                ).push<void>(context),
          onDelete: _deleting ? null : () => unawaited(_deleteProduct(item)),
        );
      },
    );
  }

  Widget _shops(
    PagingState<int, ListShopSubscriptionsResponse200DataItemsItem> state,
  ) {
    final paging = ref.read(favoriteShopsProvider.notifier);
    return PagedListView<ListShopSubscriptionsResponse200DataItemsItem>(
      key: const PageStorageKey('favorite-shops'),
      state: state,
      fetchNextPage: () => unawaited(paging.fetchNextPage()),
      onRefresh: () => _refresh(paging.refresh),
      padding: EdgeInsetsDirectional.fromSTEB(8.w, 12.w, 8.w, 28.w),
      separatorBuilder: (_, _) => SizedBox(height: 12.w),
      shrinkWrapFirstPageIndicators: true,
      firstLoadBuilder: (_) => const FavoriteShopsSkeleton(),
      emptyIllustration: EmptyIllustration.shops,
      emptyCaption: 'No favorite shops'.tr(),
      itemBuilder: (context, item, _) {
        final key = favoriteShopKey(item);
        final channel = key.channel;
        return FavoriteShopCard(
          title: favoriteShopLabel(item),
          platform: item.channel,
          onOpen: channel != null && channel != 'taobao'
              ? () => ShopRoute(
                  platform: channel,
                  shopId: key.shopId,
                  shopName: key.name.isEmpty ? null : key.name,
                  listingShopId: key.listingShopId.isEmpty
                      ? null
                      : key.listingShopId,
                ).push<void>(context)
              : null,
          onDelete: _deleting ? null : () => unawaited(_unsubscribe(item)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(sessionProvider) is SignedIn;
    final products = signedIn ? ref.watch(favoriteProductsProvider) : null;
    final shops = signedIn ? ref.watch(favoriteShopsProvider) : null;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'My favorite'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const MeRoute().go(context);
              }
            },
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(
                bottom: BorderSide(color: AppColors.borderHairline),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FavoriteTab(
                      title: 'Product favorites'.tr(),
                      selected: !_showShops,
                      onTap: () => setState(() => _showShops = false),
                    ),
                    _FavoriteTab(
                      title: 'Favorite shops'.tr(),
                      selected: _showShops,
                      onTap: () => setState(() => _showShops = true),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (products != null && shops != null)
            Expanded(
              child: SafeArea(
                top: false,
                child: _showShops ? _shops(shops) : _products(products),
              ),
            ),
        ],
      ),
    );
  }
}

class _FavoriteTab extends StatelessWidget {
  const _FavoriteTab({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: SizedBox(
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: selected ? AppColors.primary : AppColors.inkSoft,
                  fontSize: 14.sp,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              if (selected)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2.w),
                      color: AppColors.primary,
                    ),
                    child: const SizedBox(height: 3),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

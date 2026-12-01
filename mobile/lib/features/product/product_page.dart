import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/env.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../auth/data/me_provider.dart';
import '../cart/cart_badge_provider.dart';
import '../fill_buy/fill_buy_page.dart' show unrecognizedProductNotice;
import 'data/favorite_provider.dart';
import 'data/product_detail.dart';
import 'data/product_price.dart';
import 'data/product_providers.dart';
import 'data/product_request.dart';
import 'data/share_link.dart';
import 'share_sheet.dart';
import 'sku_sheet.dart';
import 'widgets/product_bottom_bar.dart';
import 'widgets/product_description.dart';
import 'widgets/product_gallery.dart';
import 'widgets/product_info.dart';
import 'widgets/product_scroll_view.dart';
import 'widgets/product_skeleton.dart';

/// Product detail (canvas ProductDetail2 / ProductSkeleton), for the route
/// `/product/<channel>/<id>` and `/product/<channel>/<slug>/<id>` (the
/// website's URL with the title slug, ignored). [id] is a marketplace item id
/// or, for a short link the app could not read, the pasted link itself (the
/// website sends those to the API to be resolved).
class ProductPage extends ConsumerStatefulWidget {
  const ProductPage({
    super.key,
    required this.channel,
    required this.id,
    this.slug,
  });

  final String channel;
  final String id;
  final String? slug;

  @override
  ConsumerState<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends ConsumerState<ProductPage> {
  ProductRequest get _request => ProductRequest.fromRoute(
    channel: widget.channel,
    id: widget.id,
    language: ref.read(contentLocaleProvider),
  );

  void _back() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
  }

  String _location() => GoRouterState.of(context).uri.toString();

  @override
  Widget build(BuildContext context) {
    // The content language changes the title, so it refetches.
    ref.watch(contentLocaleProvider);
    final request = _request;
    final state = ref.watch(productDetailProvider(request));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: state.when(
        skipLoadingOnReload: false,
        loading: () => ProductSkeleton(onBack: _back),
        error: (error, _) {
          final failed = _Failed(
            error: error,
            onBack: _back,
            onRetry: () => ref.invalidate(productDetailProvider(request)),
          );
          // As on the site, a product that cannot be recognised opens the
          // manual order form in its place.
          return isProductUnavailable(error)
              ? _OpenFillBuy(child: failed)
              : failed;
        },
        data: (product) => _Loaded(
          request: request,
          product: product,
          onBack: _back,
          location: _location,
        ),
      ),
    );
  }
}

/// Replaces the product page with Fill & Buy (and its notice toast) once.
class _OpenFillBuy extends StatefulWidget {
  const _OpenFillBuy({required this.child});

  final Widget child;

  @override
  State<_OpenFillBuy> createState() => _OpenFillBuyState();
}

class _OpenFillBuyState extends State<_OpenFillBuy> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      const FillAndBuyRoute(notice: unrecognizedProductNotice)
          .pushReplacement(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Failed extends StatelessWidget {
  const _Failed({
    required this.error,
    required this.onBack,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is ApiFailure ? error as ApiFailure : null;
    return Column(
      children: [
        AppHeader(title: 'Product details'.tr(), onBack: onBack),
        Expanded(
          child: isProductUnavailable(error)
              ? Center(
                  child: SingleChildScrollView(
                    child: EmptyState(
                      illustration: EmptyIllustration.shops,
                      caption: 'Unable to recognize this product'.tr(),
                    ),
                  ),
                )
              : ErrorState(failure: failure, onRetry: onRetry),
        ),
      ],
    );
  }
}

class _Loaded extends ConsumerWidget {
  const _Loaded({
    required this.request,
    required this.product,
    required this.onBack,
    required this.location,
  });

  final ProductRequest request;
  final ProductDetail product;
  final VoidCallback onBack;

  /// The product's own location, the `from` of the sign-in gate.
  final String Function() location;

  void _goToLogin(BuildContext context) => context.go(
    Uri(path: '/login', queryParameters: {'from': location()}).toString(),
  );

  Future<void> _toggleFavorite(BuildContext context, WidgetRef ref) async {
    final toaster = ref.read(toasterProvider);
    final key = FavoriteKey(product.channel, product.id);
    final outcome = await ref
        .read(productFavoriteProvider(key).notifier)
        .toggle();
    switch (outcome) {
      case FavoriteNeedsSignIn():
        if (context.mounted) _goToLogin(context);
      case FavoriteChanged(:final saved):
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

  void _share(BuildContext context, WidgetRef ref) {
    final rate = ref.read(displayCurrencyProvider);
    final price = product.displayPriceCnyCents;
    final url = productShareUrl(
      siteOrigin: ref.read(appEnvironmentProvider).siteOrigin,
      channel: product.channel,
      id: product.id,
      title: product.title,
      inviteId: ref.read(meProfileProvider).value?.id,
    );
    unawaited(
      showShareSheet(
        context,
        ProductShare(
          title: product.title,
          url: url,
          channel: product.channel,
          imageUrl: product.images.isEmpty ? null : product.images.first,
          priceLine: price == null
              ? null
              : ProductPriceText.of(price, rate).line,
        ),
      ),
    );
  }

  void _openShop(BuildContext context) {
    final shop = product.shop;
    unawaited(
      ShopRoute(
        platform: product.channel,
        shopId: shop.id!.trim(),
        shopName: shop.name?.trim().isEmpty ?? true ? null : shop.name!.trim(),
      ).push<void>(context),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(displayCurrencyProvider);
    final selection = ref.watch(skuSelectionStateProvider(request));
    final line = quoteLineFor(product, selection);
    final quote = line == null ? null : ref.watch(productQuoteProvider(line));
    final warehouse = ref.watch(productWarehouseNameProvider).value ?? '';
    final favorite = ref.watch(
      productFavoriteProvider(FavoriteKey(product.channel, product.id)),
    );
    // Warms the profile so the share link can carry `invite_id`.
    ref.watch(meProfileProvider);

    return Column(
      children: [
        Expanded(
          child: ProductScrollView(
            title: product.title,
            onBack: onBack,
            onShare: () => _share(context, ref),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProductGallery(
                  images: product.images,
                  videoUrl: product.mainVideo,
                ),
                ProductInfo(
                  product: product,
                  rate: rate,
                  quote: quote?.value,
                  quoteLoading: quote?.isLoading ?? false,
                  warehouseName: warehouse,
                  onEstimate: () => unawaited(
                    const FreightEstimatorRoute().push<void>(context),
                  ),
                  onOpenShop: product.canOpenShop
                      ? () => _openShop(context)
                      : null,
                ),
                ProductDescription(
                  specs: product.specs,
                  descriptionHtml: product.descriptionHtml,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        ProductBottomBar(
          favorite: favorite.isFavorite,
          cartCount: ref.watch(cartBadgeCountProvider),
          onFavorite: () => unawaited(_toggleFavorite(context, ref)),
          onCart: () => context.go('/cart'),
          onAddToCart: () => unawaited(
            showSkuSheet(
              context,
              request: request,
              action: SkuAction.addToCart,
              loginFrom: location(),
            ),
          ),
          onBuyNow: () => unawaited(
            showSkuSheet(
              context,
              request: request,
              action: SkuAction.buyNow,
              loginFrom: location(),
            ),
          ),
        ),
      ],
    );
  }
}

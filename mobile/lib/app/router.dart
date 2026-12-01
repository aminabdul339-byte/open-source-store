import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/session/session_provider.dart';
import '../features/account/account_page.dart';
import '../features/account/change_email_page.dart';
import '../features/account/change_password_page.dart';
import '../features/account/delete_account_page.dart';
import '../features/addresses/address_form_page.dart';
import '../features/addresses/addresses_page.dart';
import '../features/agreements/agreement_page.dart';
import '../features/favorites/favorites_page.dart';
import '../features/fill_buy/fill_buy_page.dart';
import '../features/freight/freight_estimator_page.dart';
import '../features/forwarding/forwarding_page.dart';
import '../features/forwarding/warehouse_parcel_page.dart';
import '../features/help_center/help_article_page.dart';
import '../features/help_center/help_center_page.dart';
import '../features/help_center/help_search_page.dart';
import '../features/history/browsing_history_page.dart';
import '../features/auth/forgot_password_page.dart';
import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';
import '../features/auth/reset_password_page.dart';
import '../features/cart/cart_badge_provider.dart';
import '../features/cart/cart_page.dart';
import '../features/categories/categories_page.dart';
import '../features/checkout/checkout_page.dart';
import '../features/home/home_page.dart';
import '../features/me/me_page.dart';
import '../features/messages/messages_page.dart';
import '../features/payment/purchase_payment_page.dart';
import '../features/payment/purchase_payment_result_page.dart';
import '../features/product/product_page.dart';
import '../features/purchase_orders/purchase_order_detail_page.dart';
import '../features/purchase_orders/purchase_orders_page.dart';
import '../features/shipments/new_shipment_page.dart';
import '../features/shipments/shipment_checkout_page.dart';
import '../features/shipments/shipment_detail_page.dart';
import '../features/shop/shop_page.dart';
import '../features/search/search_image_page.dart';
import '../features/search/search_page.dart';
import '../features/search/search_results_page.dart';
import '../features/wallet/top_up/bank_top_up_page.dart';
import '../features/wallet/top_up/top_up_method_page.dart';
import '../features/wallet/top_up/top_up_navigation.dart';
import '../features/wallet/top_up/top_up_submitted_page.dart';
import '../features/wallet/wallet_transactions_page.dart';
import '../shared/widgets/app_tab_bar.dart';
import 'auth_redirect.dart';

part 'router.g.dart';

@TypedStatefulShellRoute<AppShellRoute>(
  branches: [
    TypedStatefulShellBranch<HomeBranch>(
      routes: [TypedGoRoute<HomeRoute>(path: '/')],
    ),
    TypedStatefulShellBranch<CategoriesBranch>(
      routes: [TypedGoRoute<CategoriesRoute>(path: '/categories')],
    ),
    TypedStatefulShellBranch<CartBranch>(
      routes: [TypedGoRoute<CartRoute>(path: '/cart')],
    ),
    TypedStatefulShellBranch<MeBranch>(
      routes: [TypedGoRoute<MeRoute>(path: '/me')],
    ),
  ],
)
class AppShellRoute extends StatefulShellRouteData {
  const AppShellRoute();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) => AppShell(navigationShell: navigationShell);
}

class HomeBranch extends StatefulShellBranchData {
  const HomeBranch();
}

class CategoriesBranch extends StatefulShellBranchData {
  const CategoriesBranch();
}

class CartBranch extends StatefulShellBranchData {
  const CartBranch();
}

class MeBranch extends StatefulShellBranchData {
  const MeBranch();
}

class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const HomePage();
}

class CategoriesRoute extends GoRouteData with $CategoriesRoute {
  const CategoriesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const CategoriesPage();
}

class CartRoute extends GoRouteData with $CartRoute {
  const CartRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const CartPage();
}

class MeRoute extends GoRouteData with $MeRoute {
  const MeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const MePage();
}

// Full-screen routes (outside the tab shell). Paths match the website, so
// deep links map 1:1 later (`/login?verified=1`, `/auth/reset-password?token=`).

@TypedGoRoute<LoginRoute>(path: '/login')
class LoginRoute extends GoRouteData with $LoginRoute {
  const LoginRoute({this.from, this.verified, this.reset, this.error});

  /// In-app location to return to after signing in (validated by
  /// `safeFromPath`).
  final String? from;

  /// `1` after the email link verified the address.
  final String? verified;

  /// `1` after a password reset.
  final String? reset;

  /// Set by the server when the verification link failed.
  final String? error;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      LoginPage(from: from, verified: verified, reset: reset, error: error);
}

@TypedGoRoute<RegisterRoute>(path: '/register')
class RegisterRoute extends GoRouteData with $RegisterRoute {
  const RegisterRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const RegisterPage();
}

@TypedGoRoute<ForgotPasswordRoute>(path: '/forgot-password')
class ForgotPasswordRoute extends GoRouteData with $ForgotPasswordRoute {
  const ForgotPasswordRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ForgotPasswordPage();
}

@TypedGoRoute<ResetPasswordRoute>(path: '/auth/reset-password')
class ResetPasswordRoute extends GoRouteData with $ResetPasswordRoute {
  const ResetPasswordRoute({this.token, this.error});

  /// One-time token from the reset email link.
  final String? token;

  /// `INVALID_TOKEN` when the server found the link bad or expired.
  final String? error;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ResetPasswordPage(token: token, error: error);
}

@TypedGoRoute<AgreementRoute>(path: '/agreements/:slug')
class AgreementRoute extends GoRouteData with $AgreementRoute {
  const AgreementRoute({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AgreementPage(slug: slug);
}

/// The preview is stored in the local checkout draft, as on the website.
@TypedGoRoute<CheckoutRoute>(path: '/checkout')
class CheckoutRoute extends GoRouteData with $CheckoutRoute {
  const CheckoutRoute({this.draft = ''});

  final String draft;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      CheckoutPage(key: ValueKey(draft), draftId: draft);
}

/// Purchase cashier for the internal order ID returned by checkout.
@TypedGoRoute<PurchasePaymentRoute>(path: '/payment')
class PurchasePaymentRoute extends GoRouteData with $PurchasePaymentRoute {
  const PurchasePaymentRoute({
    @TypedQueryParameter(name: 'id') this.orderId = '',
  });

  final String orderId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      PurchasePaymentPage(orderId: orderId);
}

/// An in-app result carries the server-confirmed outcome. An external
/// location without that outcome opens the cashier to read the order.
@TypedGoRoute<PurchasePaymentResultRoute>(path: '/payment/result')
class PurchasePaymentResultRoute extends GoRouteData
    with $PurchasePaymentResultRoute {
  const PurchasePaymentResultRoute({
    @TypedQueryParameter(name: 'id') this.orderId = '',
    this.$extra,
  });

  final String orderId;
  final bool? $extra;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      $extra == null ? PurchasePaymentRoute(orderId: orderId).location : null;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      PurchasePaymentResultPage(orderId: orderId, paid: $extra!);
}

/// Search page: input, history and product-link detection. [q] prefills the
/// input (the results screens open it with the term being searched).
@TypedGoRoute<SearchRoute>(path: '/search')
class SearchRoute extends GoRouteData with $SearchRoute {
  const SearchRoute({this.q});

  final String? q;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      SearchPage(initialText: q);
}

/// Camera icon on the search bars: image search.
@TypedGoRoute<SearchImageRoute>(path: '/search/image')
class SearchImageRoute extends GoRouteData with $SearchImageRoute {
  const SearchImageRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SearchImagePage();
}

/// Product search results: by [keyword] (with [category], the category name
/// it came from, when opened from a category), or by an uploaded image id
/// ([img]), as the website's `/search?keyword=` and `/search?img=`.
@TypedGoRoute<SearchResultsRoute>(path: '/search/results')
class SearchResultsRoute extends GoRouteData with $SearchResultsRoute {
  const SearchResultsRoute({this.keyword, this.img, this.category});

  final String? keyword;
  final String? img;
  final String? category;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      SearchResultsPage(keyword: keyword, img: img, category: category);
}

/// Product detail, as the website's `/product/<channel>/<id>`. [id] is a
/// marketplace item id, or the pasted link when the app could not read an id
/// from it (the website resolves those through the API).
@TypedGoRoute<ProductRoute>(path: '/product/:channel/:id')
class ProductRoute extends GoRouteData with $ProductRoute {
  const ProductRoute({required this.channel, required this.id});

  final String channel;
  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ProductPage(channel: channel, id: id);
}

/// The website's product URL with the title slug
/// (`/product/<channel>/<slug>/<id>`), kept for deep links.
@TypedGoRoute<ProductSlugRoute>(path: '/product/:channel/:slug/:id')
class ProductSlugRoute extends GoRouteData with $ProductSlugRoute {
  const ProductSlugRoute({
    required this.channel,
    required this.slug,
    required this.id,
  });

  final String channel;
  final String slug;
  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ProductPage(channel: channel, id: id, slug: slug);
}

/// A marketplace shop's products, as the website's
/// `/shop?platform=&shop_id=&shop_name=` (only 1688 and Weidian shops open
/// it). Needs a signed-in customer (the shop listing API does).
@TypedGoRoute<ShopRoute>(path: '/shop')
class ShopRoute extends GoRouteData with $ShopRoute {
  const ShopRoute({
    required this.platform,
    @TypedQueryParameter(name: 'shop_id') required this.shopId,
    @TypedQueryParameter(name: 'shop_name') this.shopName,
    @TypedQueryParameter(name: 'listing_shop_id') this.listingShopId,
  });

  final String platform;
  final String shopId;
  final String? shopName;
  final String? listingShopId;

  @override
  Widget build(BuildContext context, GoRouterState state) => ShopPage(
    platform: platform,
    shopId: shopId,
    shopName: shopName,
    listingShopId: listingShopId,
  );
}

/// Notifications (the Home bell). Needs a signed-in customer.
@TypedGoRoute<MessagesRoute>(path: '/messages')
class MessagesRoute extends GoRouteData with $MessagesRoute {
  const MessagesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const MessagesPage();
}

@TypedGoRoute<WalletTransactionsRoute>(path: '/member-center/wallet')
class WalletTransactionsRoute extends GoRouteData
    with $WalletTransactionsRoute {
  const WalletTransactionsRoute({
    @TypedQueryParameter<bool>(
      name: 'topup',
      encoder: _encodePending,
      decoder: _decodePending,
    )
    this.topUpPending = false,
  });

  // TODO(B6): use this banner for an explicit Stripe success return link.
  final bool topUpPending;

  static String _encodePending(bool pending) => pending ? 'pending' : '';
  static bool _decodePending(String value) => value == 'pending';

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      WalletTransactionsPage(topUpPending: topUpPending);
}

@TypedGoRoute<TopUpMethodRoute>(path: '/member-center/wallet/top-up')
class TopUpMethodRoute extends GoRouteData with $TopUpMethodRoute {
  const TopUpMethodRoute({this.amount = '', this.purchase, this.checkout});

  final String amount;
  final String? purchase;

  /// The shipment checkout the top-up was started from (the site's
  /// `?checkout=`): every exit of the top-up flow returns to it.
  final String? checkout;

  @override
  Widget build(BuildContext context, GoRouterState state) => TopUpSession(
    location: location,
    child: TopUpMethodPage(
      key: ValueKey((amount, purchase, checkout)),
      amount: amount,
      purchase: purchase,
      checkout: checkout,
    ),
  );
}

@TypedGoRoute<BankTopUpRoute>(
  path: '/member-center/wallet/top-up/bank-transfer',
)
class BankTopUpRoute extends GoRouteData with $BankTopUpRoute {
  const BankTopUpRoute({
    this.amount = '',
    this.bankAccountId = '',
    this.purchase,
    this.checkout,
  });

  final String amount;
  final String bankAccountId;
  final String? purchase;
  final String? checkout;

  @override
  Widget build(BuildContext context, GoRouterState state) => TopUpSession(
    location: location,
    child: BankTopUpPage(
      key: ValueKey((amount, bankAccountId, purchase, checkout)),
      amount: amount,
      bankAccountId: bankAccountId,
      purchase: purchase,
      checkout: checkout,
    ),
  );
}

@TypedGoRoute<TopUpSubmittedRoute>(
  path: '/member-center/wallet/top-up/submitted',
)
class TopUpSubmittedRoute extends GoRouteData with $TopUpSubmittedRoute {
  const TopUpSubmittedRoute({this.purchase, this.checkout, this.$extra});

  final String? purchase;
  final String? checkout;
  final String? $extra;

  @override
  String? redirect(BuildContext context, GoRouterState state) => $extra == null
      ? topUpOrigin(purchase: purchase, checkout: checkout)
      : null;

  @override
  Widget build(BuildContext context, GoRouterState state) => TopUpSession(
    location: location,
    child: TopUpSubmittedPage(
      amountLabel: $extra!,
      purchase: purchase,
      checkout: checkout,
    ),
  );
}

/// Me → Services → Addresses. Needs a signed-in customer.
@TypedGoRoute<AddressesRoute>(path: '/member-center/addresses')
class AddressesRoute extends GoRouteData with $AddressesRoute {
  const AddressesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AddressesPage();
}

/// Add (no [id]) or edit the saved address [id].
@TypedGoRoute<AddressFormRoute>(path: '/member-center/addresses/form')
class AddressFormRoute extends GoRouteData with $AddressFormRoute {
  const AddressFormRoute({this.id});

  final String? id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AddressFormPage(key: ValueKey(id), addressId: id);
}

/// Me → Services → Favorites. [tab] is `products` (default) or `shops`.
@TypedGoRoute<FavoritesRoute>(path: '/member-center/favorites')
class FavoritesRoute extends GoRouteData with $FavoritesRoute {
  const FavoritesRoute({this.tab});

  final String? tab;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      FavoritesPage(tab: tab);
}

/// Me → Services → History. Needs a signed-in customer.
@TypedGoRoute<BrowsingHistoryRoute>(path: '/member-center/history')
class BrowsingHistoryRoute extends GoRouteData with $BrowsingHistoryRoute {
  const BrowsingHistoryRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const BrowsingHistoryPage();
}

/// Me → Purchase Orders. [status] is the website's tab (`awaiting_payment`,
/// `stocked`, `awaiting_receipt`, `after`); empty is ALL. Needs a signed-in
/// customer.
@TypedGoRoute<PurchaseOrdersRoute>(path: '/member-center/purchase-orders')
class PurchaseOrdersRoute extends GoRouteData with $PurchaseOrdersRoute {
  const PurchaseOrdersRoute({this.status});

  final String? status;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      PurchaseOrdersPage(status: status);
}

/// A purchase order by the server's internal [id] (not its `PO-` number).
@TypedGoRoute<PurchaseOrderDetailRoute>(
  path: '/member-center/purchase-orders/:id',
)
class PurchaseOrderDetailRoute extends GoRouteData
    with $PurchaseOrderDetailRoute {
  const PurchaseOrderDetailRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      PurchaseOrderDetailPage(key: ValueKey(id), orderId: id);
}

/// Shipping Estimation (the site's `/freight-estimation`), opened from the
/// Home "Freight Estimator" banner. Open to guests: its API is public.
@TypedGoRoute<FreightEstimatorRoute>(path: '/freight-estimation')
class FreightEstimatorRoute extends GoRouteData with $FreightEstimatorRoute {
  const FreightEstimatorRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const FreightEstimatorPage();
}

/// Fill & Buy (the site's `/fill-and-buy`): the manual order form. Open to
/// guests; [notice] is the site's `?notice=` flag.
@TypedGoRoute<FillAndBuyRoute>(path: '/fill-and-buy')
class FillAndBuyRoute extends GoRouteData with $FillAndBuyRoute {
  const FillAndBuyRoute({this.notice});

  final String? notice;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      FillBuyPage(key: ValueKey(notice), notice: notice);
}

/// Me → Services → Help center (local content, open to guests).
@TypedGoRoute<HelpCenterRoute>(path: '/help-center')
class HelpCenterRoute extends GoRouteData with $HelpCenterRoute {
  const HelpCenterRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const HelpCenterPage();
}

@TypedGoRoute<HelpSearchRoute>(path: '/help-center/search')
class HelpSearchRoute extends GoRouteData with $HelpSearchRoute {
  const HelpSearchRoute({this.q});

  final String? q;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      HelpSearchPage(key: ValueKey(q), query: q ?? '');
}

@TypedGoRoute<HelpArticleRoute>(path: '/help-center/article/:slug')
class HelpArticleRoute extends GoRouteData with $HelpArticleRoute {
  const HelpArticleRoute({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      HelpArticlePage(slug: slug);
}

/// Me → settings gear: profile, security and logout. Mirrors the site's
/// `/member-center/profile` (its `?tab=1` is the address list).
@TypedGoRoute<AccountRoute>(path: '/member-center/profile')
class AccountRoute extends GoRouteData with $AccountRoute {
  const AccountRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AccountPage();
}

@TypedGoRoute<ChangePasswordRoute>(path: '/member-center/profile/password')
class ChangePasswordRoute extends GoRouteData with $ChangePasswordRoute {
  const ChangePasswordRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ChangePasswordPage();
}

@TypedGoRoute<ChangeEmailRoute>(path: '/member-center/profile/email')
class ChangeEmailRoute extends GoRouteData with $ChangeEmailRoute {
  const ChangeEmailRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ChangeEmailPage();
}

@TypedGoRoute<DeleteAccountRoute>(path: '/member-center/profile/delete')
class DeleteAccountRoute extends GoRouteData with $DeleteAccountRoute {
  const DeleteAccountRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const DeleteAccountPage();
}

/// Me → Forwarding: the site's Warehouse and Parcel (shipments) pages merged.
/// [tab] is `warehouse` (default), `all`, or the site's shipments status
/// `1`…`5` (Processing … Received).
@TypedGoRoute<ForwardingRoute>(path: '/member-center/forwarding')
class ForwardingRoute extends GoRouteData with $ForwardingRoute {
  const ForwardingRoute({this.tab});

  final String? tab;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ForwardingPage(key: ValueKey(tab), tab: tab);
}

/// The site's `/member-center/warehouse/[id]`.
@TypedGoRoute<WarehouseParcelRoute>(path: '/member-center/warehouse/:id')
class WarehouseParcelRoute extends GoRouteData with $WarehouseParcelRoute {
  const WarehouseParcelRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      WarehouseParcelPage(key: ValueKey(id), packageId: id);
}

/// Combine packages (the site's `/member-center/shipments/new`); [ids] is the
/// comma-separated package IDs selected on the Warehouse tab.
@TypedGoRoute<NewShipmentRoute>(path: '/member-center/shipments/new')
class NewShipmentRoute extends GoRouteData with $NewShipmentRoute {
  const NewShipmentRoute({this.ids = ''});

  final String ids;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      NewShipmentPage(key: ValueKey(ids), packageIds: ids);
}

/// Pay shipping (the site's `/member-center/shipments/checkout/[id]`).
@TypedGoRoute<ShipmentCheckoutRoute>(
  path: '/member-center/shipments/checkout/:id',
)
class ShipmentCheckoutRoute extends GoRouteData with $ShipmentCheckoutRoute {
  const ShipmentCheckoutRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ShipmentCheckoutPage(key: ValueKey(id), checkoutId: id);
}

/// Shipping order details (the site's `/member-center/shipments/[id]`).
/// Declared after `new` and `checkout` so those paths win.
@TypedGoRoute<ShipmentDetailRoute>(path: '/member-center/shipments/:id')
class ShipmentDetailRoute extends GoRouteData with $ShipmentDetailRoute {
  const ShipmentDetailRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ShipmentDetailPage(key: ValueKey(id), shipmentId: id);
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    routes: $appRoutes,
    initialLocation: '/',
    refreshListenable: ref.watch(sessionListenableProvider),
    redirect: (context, state) =>
        authRedirect(session: ref.read(sessionProvider), location: state.uri),
  );
  ref.onDispose(router.dispose);
  return router;
}

/// Shell with the canvas tab bar; each tab keeps its own stack.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppTabBar(
        currentIndex: navigationShell.currentIndex,
        cartBadgeCount: ref.watch(cartBadgeCountProvider),
        onTap: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $appShellRoute,
  $loginRoute,
  $registerRoute,
  $forgotPasswordRoute,
  $resetPasswordRoute,
  $agreementRoute,
  $checkoutRoute,
  $purchasePaymentRoute,
  $purchasePaymentResultRoute,
  $searchRoute,
  $searchImageRoute,
  $searchResultsRoute,
  $productRoute,
  $productSlugRoute,
  $shopRoute,
  $messagesRoute,
  $walletTransactionsRoute,
  $topUpMethodRoute,
  $bankTopUpRoute,
  $topUpSubmittedRoute,
  $addressesRoute,
  $addressFormRoute,
  $favoritesRoute,
  $browsingHistoryRoute,
  $purchaseOrdersRoute,
  $purchaseOrderDetailRoute,
  $freightEstimatorRoute,
  $fillAndBuyRoute,
  $helpCenterRoute,
  $helpSearchRoute,
  $helpArticleRoute,
  $accountRoute,
  $changePasswordRoute,
  $changeEmailRoute,
  $deleteAccountRoute,
  $forwardingRoute,
  $warehouseParcelRoute,
  $newShipmentRoute,
  $shipmentCheckoutRoute,
  $shipmentDetailRoute,
];

RouteBase get $appShellRoute => StatefulShellRouteData.$route(
  factory: $AppShellRouteExtension._fromState,
  branches: [
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/',
          hasOverriddenOnExit: false,
          factory: $HomeRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/categories',
          hasOverriddenOnExit: false,
          factory: $CategoriesRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/cart',
          hasOverriddenOnExit: false,
          factory: $CartRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/me',
          hasOverriddenOnExit: false,
          factory: $MeRoute._fromState,
        ),
      ],
    ),
  ],
);

extension $AppShellRouteExtension on AppShellRoute {
  static AppShellRoute _fromState(GoRouterState state) => const AppShellRoute();
}

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CategoriesRoute on GoRouteData {
  static CategoriesRoute _fromState(GoRouterState state) =>
      const CategoriesRoute();

  @override
  String get location => GoRouteData.$location('/categories');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CartRoute on GoRouteData {
  static CartRoute _fromState(GoRouterState state) => const CartRoute();

  @override
  String get location => GoRouteData.$location('/cart');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $MeRoute on GoRouteData {
  static MeRoute _fromState(GoRouterState state) => const MeRoute();

  @override
  String get location => GoRouteData.$location('/me');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $loginRoute => GoRouteData.$route(
  path: '/login',
  hasOverriddenOnExit: false,
  factory: $LoginRoute._fromState,
);

mixin $LoginRoute on GoRouteData {
  static LoginRoute _fromState(GoRouterState state) => LoginRoute(
    from: state.uri.queryParameters['from'],
    verified: state.uri.queryParameters['verified'],
    reset: state.uri.queryParameters['reset'],
    error: state.uri.queryParameters['error'],
  );

  LoginRoute get _self => this as LoginRoute;

  @override
  String get location => GoRouteData.$location(
    '/login',
    queryParams: {
      if (_self.from != null) 'from': _self.from,
      if (_self.verified != null) 'verified': _self.verified,
      if (_self.reset != null) 'reset': _self.reset,
      if (_self.error != null) 'error': _self.error,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $registerRoute => GoRouteData.$route(
  path: '/register',
  hasOverriddenOnExit: false,
  factory: $RegisterRoute._fromState,
);

mixin $RegisterRoute on GoRouteData {
  static RegisterRoute _fromState(GoRouterState state) => const RegisterRoute();

  @override
  String get location => GoRouteData.$location('/register');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $forgotPasswordRoute => GoRouteData.$route(
  path: '/forgot-password',
  hasOverriddenOnExit: false,
  factory: $ForgotPasswordRoute._fromState,
);

mixin $ForgotPasswordRoute on GoRouteData {
  static ForgotPasswordRoute _fromState(GoRouterState state) =>
      const ForgotPasswordRoute();

  @override
  String get location => GoRouteData.$location('/forgot-password');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $resetPasswordRoute => GoRouteData.$route(
  path: '/auth/reset-password',
  hasOverriddenOnExit: false,
  factory: $ResetPasswordRoute._fromState,
);

mixin $ResetPasswordRoute on GoRouteData {
  static ResetPasswordRoute _fromState(GoRouterState state) =>
      ResetPasswordRoute(
        token: state.uri.queryParameters['token'],
        error: state.uri.queryParameters['error'],
      );

  ResetPasswordRoute get _self => this as ResetPasswordRoute;

  @override
  String get location => GoRouteData.$location(
    '/auth/reset-password',
    queryParams: {
      if (_self.token != null) 'token': _self.token,
      if (_self.error != null) 'error': _self.error,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $agreementRoute => GoRouteData.$route(
  path: '/agreements/:slug',
  hasOverriddenOnExit: false,
  factory: $AgreementRoute._fromState,
);

mixin $AgreementRoute on GoRouteData {
  static AgreementRoute _fromState(GoRouterState state) =>
      AgreementRoute(slug: state.pathParameters['slug']!);

  AgreementRoute get _self => this as AgreementRoute;

  @override
  String get location =>
      GoRouteData.$location('/agreements/${Uri.encodeComponent(_self.slug)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $checkoutRoute => GoRouteData.$route(
  path: '/checkout',
  hasOverriddenOnExit: false,
  factory: $CheckoutRoute._fromState,
);

mixin $CheckoutRoute on GoRouteData {
  static CheckoutRoute _fromState(GoRouterState state) =>
      CheckoutRoute(draft: state.uri.queryParameters['draft'] ?? '');

  CheckoutRoute get _self => this as CheckoutRoute;

  @override
  String get location => GoRouteData.$location(
    '/checkout',
    queryParams: {if (_self.draft != '') 'draft': _self.draft},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $purchasePaymentRoute => GoRouteData.$route(
  path: '/payment',
  hasOverriddenOnExit: false,
  factory: $PurchasePaymentRoute._fromState,
);

mixin $PurchasePaymentRoute on GoRouteData {
  static PurchasePaymentRoute _fromState(GoRouterState state) =>
      PurchasePaymentRoute(orderId: state.uri.queryParameters['id'] ?? '');

  PurchasePaymentRoute get _self => this as PurchasePaymentRoute;

  @override
  String get location => GoRouteData.$location(
    '/payment',
    queryParams: {if (_self.orderId != '') 'id': _self.orderId},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $purchasePaymentResultRoute => GoRouteData.$route(
  path: '/payment/result',
  hasOverriddenOnExit: false,
  factory: $PurchasePaymentResultRoute._fromState,
);

mixin $PurchasePaymentResultRoute on GoRouteData {
  static PurchasePaymentResultRoute _fromState(GoRouterState state) =>
      PurchasePaymentResultRoute(
        orderId: state.uri.queryParameters['id'] ?? '',
        $extra: state.extra as bool?,
      );

  PurchasePaymentResultRoute get _self => this as PurchasePaymentResultRoute;

  @override
  String get location => GoRouteData.$location(
    '/payment/result',
    queryParams: {if (_self.orderId != '') 'id': _self.orderId},
  );

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

RouteBase get $searchRoute => GoRouteData.$route(
  path: '/search',
  hasOverriddenOnExit: false,
  factory: $SearchRoute._fromState,
);

mixin $SearchRoute on GoRouteData {
  static SearchRoute _fromState(GoRouterState state) =>
      SearchRoute(q: state.uri.queryParameters['q']);

  SearchRoute get _self => this as SearchRoute;

  @override
  String get location => GoRouteData.$location(
    '/search',
    queryParams: {if (_self.q != null) 'q': _self.q},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $searchImageRoute => GoRouteData.$route(
  path: '/search/image',
  hasOverriddenOnExit: false,
  factory: $SearchImageRoute._fromState,
);

mixin $SearchImageRoute on GoRouteData {
  static SearchImageRoute _fromState(GoRouterState state) =>
      const SearchImageRoute();

  @override
  String get location => GoRouteData.$location('/search/image');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $searchResultsRoute => GoRouteData.$route(
  path: '/search/results',
  hasOverriddenOnExit: false,
  factory: $SearchResultsRoute._fromState,
);

mixin $SearchResultsRoute on GoRouteData {
  static SearchResultsRoute _fromState(GoRouterState state) =>
      SearchResultsRoute(
        keyword: state.uri.queryParameters['keyword'],
        img: state.uri.queryParameters['img'],
        category: state.uri.queryParameters['category'],
      );

  SearchResultsRoute get _self => this as SearchResultsRoute;

  @override
  String get location => GoRouteData.$location(
    '/search/results',
    queryParams: {
      if (_self.keyword != null) 'keyword': _self.keyword,
      if (_self.img != null) 'img': _self.img,
      if (_self.category != null) 'category': _self.category,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $productRoute => GoRouteData.$route(
  path: '/product/:channel/:id',
  hasOverriddenOnExit: false,
  factory: $ProductRoute._fromState,
);

mixin $ProductRoute on GoRouteData {
  static ProductRoute _fromState(GoRouterState state) => ProductRoute(
    channel: state.pathParameters['channel']!,
    id: state.pathParameters['id']!,
  );

  ProductRoute get _self => this as ProductRoute;

  @override
  String get location => GoRouteData.$location(
    '/product/${Uri.encodeComponent(_self.channel)}/${Uri.encodeComponent(_self.id)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $productSlugRoute => GoRouteData.$route(
  path: '/product/:channel/:slug/:id',
  hasOverriddenOnExit: false,
  factory: $ProductSlugRoute._fromState,
);

mixin $ProductSlugRoute on GoRouteData {
  static ProductSlugRoute _fromState(GoRouterState state) => ProductSlugRoute(
    channel: state.pathParameters['channel']!,
    slug: state.pathParameters['slug']!,
    id: state.pathParameters['id']!,
  );

  ProductSlugRoute get _self => this as ProductSlugRoute;

  @override
  String get location => GoRouteData.$location(
    '/product/${Uri.encodeComponent(_self.channel)}/${Uri.encodeComponent(_self.slug)}/${Uri.encodeComponent(_self.id)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shopRoute => GoRouteData.$route(
  path: '/shop',
  hasOverriddenOnExit: false,
  factory: $ShopRoute._fromState,
);

mixin $ShopRoute on GoRouteData {
  static ShopRoute _fromState(GoRouterState state) => ShopRoute(
    platform: state.uri.queryParameters['platform']!,
    shopId: state.uri.queryParameters['shop_id']!,
    shopName: state.uri.queryParameters['shop_name'],
    listingShopId: state.uri.queryParameters['listing_shop_id'],
  );

  ShopRoute get _self => this as ShopRoute;

  @override
  String get location => GoRouteData.$location(
    '/shop',
    queryParams: {
      'platform': _self.platform,
      'shop_id': _self.shopId,
      if (_self.shopName != null) 'shop_name': _self.shopName,
      if (_self.listingShopId != null) 'listing_shop_id': _self.listingShopId,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $messagesRoute => GoRouteData.$route(
  path: '/messages',
  hasOverriddenOnExit: false,
  factory: $MessagesRoute._fromState,
);

mixin $MessagesRoute on GoRouteData {
  static MessagesRoute _fromState(GoRouterState state) => const MessagesRoute();

  @override
  String get location => GoRouteData.$location('/messages');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $walletTransactionsRoute => GoRouteData.$route(
  path: '/member-center/wallet',
  hasOverriddenOnExit: false,
  factory: $WalletTransactionsRoute._fromState,
);

mixin $WalletTransactionsRoute on GoRouteData {
  static WalletTransactionsRoute _fromState(GoRouterState state) =>
      WalletTransactionsRoute(
        topUpPending:
            (state.uri.queryParameters['topup'] == null
                ? null
                : WalletTransactionsRoute._decodePending(
                    state.uri.queryParameters['topup']!,
                  )) ??
            false,
      );

  WalletTransactionsRoute get _self => this as WalletTransactionsRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/wallet',
    queryParams: {
      if (_self.topUpPending != false)
        'topup': WalletTransactionsRoute._encodePending(_self.topUpPending),
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $topUpMethodRoute => GoRouteData.$route(
  path: '/member-center/wallet/top-up',
  hasOverriddenOnExit: false,
  factory: $TopUpMethodRoute._fromState,
);

mixin $TopUpMethodRoute on GoRouteData {
  static TopUpMethodRoute _fromState(GoRouterState state) => TopUpMethodRoute(
    amount: state.uri.queryParameters['amount'] ?? '',
    purchase: state.uri.queryParameters['purchase'],
    checkout: state.uri.queryParameters['checkout'],
  );

  TopUpMethodRoute get _self => this as TopUpMethodRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/wallet/top-up',
    queryParams: {
      if (_self.amount != '') 'amount': _self.amount,
      if (_self.purchase != null) 'purchase': _self.purchase,
      if (_self.checkout != null) 'checkout': _self.checkout,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $bankTopUpRoute => GoRouteData.$route(
  path: '/member-center/wallet/top-up/bank-transfer',
  hasOverriddenOnExit: false,
  factory: $BankTopUpRoute._fromState,
);

mixin $BankTopUpRoute on GoRouteData {
  static BankTopUpRoute _fromState(GoRouterState state) => BankTopUpRoute(
    amount: state.uri.queryParameters['amount'] ?? '',
    bankAccountId: state.uri.queryParameters['bank-account-id'] ?? '',
    purchase: state.uri.queryParameters['purchase'],
    checkout: state.uri.queryParameters['checkout'],
  );

  BankTopUpRoute get _self => this as BankTopUpRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/wallet/top-up/bank-transfer',
    queryParams: {
      if (_self.amount != '') 'amount': _self.amount,
      if (_self.bankAccountId != '') 'bank-account-id': _self.bankAccountId,
      if (_self.purchase != null) 'purchase': _self.purchase,
      if (_self.checkout != null) 'checkout': _self.checkout,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $topUpSubmittedRoute => GoRouteData.$route(
  path: '/member-center/wallet/top-up/submitted',
  hasOverriddenOnExit: false,
  factory: $TopUpSubmittedRoute._fromState,
);

mixin $TopUpSubmittedRoute on GoRouteData {
  static TopUpSubmittedRoute _fromState(GoRouterState state) =>
      TopUpSubmittedRoute(
        purchase: state.uri.queryParameters['purchase'],
        checkout: state.uri.queryParameters['checkout'],
        $extra: state.extra as String?,
      );

  TopUpSubmittedRoute get _self => this as TopUpSubmittedRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/wallet/top-up/submitted',
    queryParams: {
      if (_self.purchase != null) 'purchase': _self.purchase,
      if (_self.checkout != null) 'checkout': _self.checkout,
    },
  );

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

RouteBase get $addressesRoute => GoRouteData.$route(
  path: '/member-center/addresses',
  hasOverriddenOnExit: false,
  factory: $AddressesRoute._fromState,
);

mixin $AddressesRoute on GoRouteData {
  static AddressesRoute _fromState(GoRouterState state) =>
      const AddressesRoute();

  @override
  String get location => GoRouteData.$location('/member-center/addresses');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addressFormRoute => GoRouteData.$route(
  path: '/member-center/addresses/form',
  hasOverriddenOnExit: false,
  factory: $AddressFormRoute._fromState,
);

mixin $AddressFormRoute on GoRouteData {
  static AddressFormRoute _fromState(GoRouterState state) =>
      AddressFormRoute(id: state.uri.queryParameters['id']);

  AddressFormRoute get _self => this as AddressFormRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/addresses/form',
    queryParams: {if (_self.id != null) 'id': _self.id},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $favoritesRoute => GoRouteData.$route(
  path: '/member-center/favorites',
  hasOverriddenOnExit: false,
  factory: $FavoritesRoute._fromState,
);

mixin $FavoritesRoute on GoRouteData {
  static FavoritesRoute _fromState(GoRouterState state) =>
      FavoritesRoute(tab: state.uri.queryParameters['tab']);

  FavoritesRoute get _self => this as FavoritesRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/favorites',
    queryParams: {if (_self.tab != null) 'tab': _self.tab},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $browsingHistoryRoute => GoRouteData.$route(
  path: '/member-center/history',
  hasOverriddenOnExit: false,
  factory: $BrowsingHistoryRoute._fromState,
);

mixin $BrowsingHistoryRoute on GoRouteData {
  static BrowsingHistoryRoute _fromState(GoRouterState state) =>
      const BrowsingHistoryRoute();

  @override
  String get location => GoRouteData.$location('/member-center/history');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $purchaseOrdersRoute => GoRouteData.$route(
  path: '/member-center/purchase-orders',
  hasOverriddenOnExit: false,
  factory: $PurchaseOrdersRoute._fromState,
);

mixin $PurchaseOrdersRoute on GoRouteData {
  static PurchaseOrdersRoute _fromState(GoRouterState state) =>
      PurchaseOrdersRoute(status: state.uri.queryParameters['status']);

  PurchaseOrdersRoute get _self => this as PurchaseOrdersRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/purchase-orders',
    queryParams: {if (_self.status != null) 'status': _self.status},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $purchaseOrderDetailRoute => GoRouteData.$route(
  path: '/member-center/purchase-orders/:id',
  hasOverriddenOnExit: false,
  factory: $PurchaseOrderDetailRoute._fromState,
);

mixin $PurchaseOrderDetailRoute on GoRouteData {
  static PurchaseOrderDetailRoute _fromState(GoRouterState state) =>
      PurchaseOrderDetailRoute(id: state.pathParameters['id']!);

  PurchaseOrderDetailRoute get _self => this as PurchaseOrderDetailRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/purchase-orders/${Uri.encodeComponent(_self.id)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $freightEstimatorRoute => GoRouteData.$route(
  path: '/freight-estimation',
  hasOverriddenOnExit: false,
  factory: $FreightEstimatorRoute._fromState,
);

mixin $FreightEstimatorRoute on GoRouteData {
  static FreightEstimatorRoute _fromState(GoRouterState state) =>
      const FreightEstimatorRoute();

  @override
  String get location => GoRouteData.$location('/freight-estimation');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $fillAndBuyRoute => GoRouteData.$route(
  path: '/fill-and-buy',
  hasOverriddenOnExit: false,
  factory: $FillAndBuyRoute._fromState,
);

mixin $FillAndBuyRoute on GoRouteData {
  static FillAndBuyRoute _fromState(GoRouterState state) =>
      FillAndBuyRoute(notice: state.uri.queryParameters['notice']);

  FillAndBuyRoute get _self => this as FillAndBuyRoute;

  @override
  String get location => GoRouteData.$location(
    '/fill-and-buy',
    queryParams: {if (_self.notice != null) 'notice': _self.notice},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $helpCenterRoute => GoRouteData.$route(
  path: '/help-center',
  hasOverriddenOnExit: false,
  factory: $HelpCenterRoute._fromState,
);

mixin $HelpCenterRoute on GoRouteData {
  static HelpCenterRoute _fromState(GoRouterState state) =>
      const HelpCenterRoute();

  @override
  String get location => GoRouteData.$location('/help-center');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $helpSearchRoute => GoRouteData.$route(
  path: '/help-center/search',
  hasOverriddenOnExit: false,
  factory: $HelpSearchRoute._fromState,
);

mixin $HelpSearchRoute on GoRouteData {
  static HelpSearchRoute _fromState(GoRouterState state) =>
      HelpSearchRoute(q: state.uri.queryParameters['q']);

  HelpSearchRoute get _self => this as HelpSearchRoute;

  @override
  String get location => GoRouteData.$location(
    '/help-center/search',
    queryParams: {if (_self.q != null) 'q': _self.q},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $helpArticleRoute => GoRouteData.$route(
  path: '/help-center/article/:slug',
  hasOverriddenOnExit: false,
  factory: $HelpArticleRoute._fromState,
);

mixin $HelpArticleRoute on GoRouteData {
  static HelpArticleRoute _fromState(GoRouterState state) =>
      HelpArticleRoute(slug: state.pathParameters['slug']!);

  HelpArticleRoute get _self => this as HelpArticleRoute;

  @override
  String get location => GoRouteData.$location(
    '/help-center/article/${Uri.encodeComponent(_self.slug)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountRoute => GoRouteData.$route(
  path: '/member-center/profile',
  hasOverriddenOnExit: false,
  factory: $AccountRoute._fromState,
);

mixin $AccountRoute on GoRouteData {
  static AccountRoute _fromState(GoRouterState state) => const AccountRoute();

  @override
  String get location => GoRouteData.$location('/member-center/profile');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $changePasswordRoute => GoRouteData.$route(
  path: '/member-center/profile/password',
  hasOverriddenOnExit: false,
  factory: $ChangePasswordRoute._fromState,
);

mixin $ChangePasswordRoute on GoRouteData {
  static ChangePasswordRoute _fromState(GoRouterState state) =>
      const ChangePasswordRoute();

  @override
  String get location =>
      GoRouteData.$location('/member-center/profile/password');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $changeEmailRoute => GoRouteData.$route(
  path: '/member-center/profile/email',
  hasOverriddenOnExit: false,
  factory: $ChangeEmailRoute._fromState,
);

mixin $ChangeEmailRoute on GoRouteData {
  static ChangeEmailRoute _fromState(GoRouterState state) =>
      const ChangeEmailRoute();

  @override
  String get location => GoRouteData.$location('/member-center/profile/email');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $deleteAccountRoute => GoRouteData.$route(
  path: '/member-center/profile/delete',
  hasOverriddenOnExit: false,
  factory: $DeleteAccountRoute._fromState,
);

mixin $DeleteAccountRoute on GoRouteData {
  static DeleteAccountRoute _fromState(GoRouterState state) =>
      const DeleteAccountRoute();

  @override
  String get location => GoRouteData.$location('/member-center/profile/delete');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $forwardingRoute => GoRouteData.$route(
  path: '/member-center/forwarding',
  hasOverriddenOnExit: false,
  factory: $ForwardingRoute._fromState,
);

mixin $ForwardingRoute on GoRouteData {
  static ForwardingRoute _fromState(GoRouterState state) =>
      ForwardingRoute(tab: state.uri.queryParameters['tab']);

  ForwardingRoute get _self => this as ForwardingRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/forwarding',
    queryParams: {if (_self.tab != null) 'tab': _self.tab},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $warehouseParcelRoute => GoRouteData.$route(
  path: '/member-center/warehouse/:id',
  hasOverriddenOnExit: false,
  factory: $WarehouseParcelRoute._fromState,
);

mixin $WarehouseParcelRoute on GoRouteData {
  static WarehouseParcelRoute _fromState(GoRouterState state) =>
      WarehouseParcelRoute(id: state.pathParameters['id']!);

  WarehouseParcelRoute get _self => this as WarehouseParcelRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/warehouse/${Uri.encodeComponent(_self.id)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $newShipmentRoute => GoRouteData.$route(
  path: '/member-center/shipments/new',
  hasOverriddenOnExit: false,
  factory: $NewShipmentRoute._fromState,
);

mixin $NewShipmentRoute on GoRouteData {
  static NewShipmentRoute _fromState(GoRouterState state) =>
      NewShipmentRoute(ids: state.uri.queryParameters['ids'] ?? '');

  NewShipmentRoute get _self => this as NewShipmentRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/shipments/new',
    queryParams: {if (_self.ids != '') 'ids': _self.ids},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shipmentCheckoutRoute => GoRouteData.$route(
  path: '/member-center/shipments/checkout/:id',
  hasOverriddenOnExit: false,
  factory: $ShipmentCheckoutRoute._fromState,
);

mixin $ShipmentCheckoutRoute on GoRouteData {
  static ShipmentCheckoutRoute _fromState(GoRouterState state) =>
      ShipmentCheckoutRoute(id: state.pathParameters['id']!);

  ShipmentCheckoutRoute get _self => this as ShipmentCheckoutRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/shipments/checkout/${Uri.encodeComponent(_self.id)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shipmentDetailRoute => GoRouteData.$route(
  path: '/member-center/shipments/:id',
  hasOverriddenOnExit: false,
  factory: $ShipmentDetailRoute._fromState,
);

mixin $ShipmentDetailRoute on GoRouteData {
  static ShipmentDetailRoute _fromState(GoRouterState state) =>
      ShipmentDetailRoute(id: state.pathParameters['id']!);

  ShipmentDetailRoute get _self => this as ShipmentDetailRoute;

  @override
  String get location => GoRouteData.$location(
    '/member-center/shipments/${Uri.encodeComponent(_self.id)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(router)
final routerProvider = RouterProvider._();

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'd21fc8de0e5ccbd2b4a0bb0884cc75f14ccdab04';

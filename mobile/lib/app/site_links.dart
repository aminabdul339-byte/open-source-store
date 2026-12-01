import 'package:go_router/go_router.dart';

import 'router.dart';

/// The app screen for a website page, or null when the app has none (yet).
///
/// [url] is a path on the website (`/member-center/wallet`, with its query for
/// the pages that read one). Help-center links resolve through this mapping.
GoRouteData? siteRouteForUrl(Uri url) {
  final params = url.queryParameters;
  return switch (url.pathSegments) {
    ['help-center'] => const HelpCenterRoute(),
    ['help-center', 'article', final slug] => HelpArticleRoute(slug: slug),
    ['blog', final slug] => AgreementRoute(slug: slug),
    ['search']
        when params.containsKey('keyword') || params.containsKey('img') =>
      SearchResultsRoute(keyword: params['keyword'], img: params['img']),
    ['search'] => SearchRoute(q: params['q']),
    ['cart'] => const CartRoute(),
    ['fill-and-buy'] => FillAndBuyRoute(notice: params['notice']),
    ['freight-estimation'] => const FreightEstimatorRoute(),
    ['member-center', 'wallet'] => const WalletTransactionsRoute(),
    ['member-center', 'addresses'] => const AddressesRoute(),
    ['member-center', 'purchase-orders'] => const PurchaseOrdersRoute(),
    ['member-center', 'purchase-orders', final id] => PurchaseOrderDetailRoute(
      id: id,
    ),
    ['member-center', 'warehouse'] => const ForwardingRoute(tab: 'warehouse'),
    ['member-center', 'warehouse', final id] => WarehouseParcelRoute(id: id),
    // The shipments page's `status` is its tab (ALL without one).
    ['member-center', 'shipments'] => ForwardingRoute(
      tab: switch (params['status']) {
        '1' || '2' || '3' || '4' || '5' => params['status'],
        _ => 'all',
      },
    ),
    // The site's page reads its parcels from local state, so a link has
    // none: Combine packages opens on its "No parcel data" state.
    ['member-center', 'shipments', 'new'] => const NewShipmentRoute(),
    ['member-center', 'shipments', 'checkout', final id] =>
      ShipmentCheckoutRoute(id: id),
    ['member-center', 'shipments', final id] => ShipmentDetailRoute(id: id),
    ['member-center', 'profile'] when params['tab'] == '1' =>
      const AddressesRoute(),
    ['member-center', 'profile'] => const AccountRoute(),
    ['product', final channel, final id] => ProductRoute(
      channel: channel,
      id: id,
    ),
    ['product', final channel, final slug, final id] => ProductSlugRoute(
      channel: channel,
      slug: slug,
      id: id,
    ),
    _ => null,
  };
}

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/app/site_links.dart';

/// The generated `location` every typed route has.
String? _location(String url) =>
    (siteRouteForUrl(Uri.parse(url)) as dynamic)?.location as String?;

void main() {
  test('member-center pages map to their app screens', () {
    expect(_location('/member-center/wallet'), '/member-center/wallet');
    expect(
      _location('/member-center/purchase-orders/o-1'),
      const PurchaseOrderDetailRoute(id: 'o-1').location,
    );
    expect(
      _location('/member-center/warehouse'),
      const ForwardingRoute(tab: 'warehouse').location,
    );
    expect(
      _location('/member-center/warehouse/pk-7'),
      const WarehouseParcelRoute(id: 'pk-7').location,
    );
    expect(
      _location('/member-center/shipments'),
      const ForwardingRoute(tab: 'all').location,
    );
    expect(
      _location('/member-center/shipments?status=3'),
      const ForwardingRoute(tab: '3').location,
    );
    expect(
      _location('/member-center/shipments?status=9'),
      const ForwardingRoute(tab: 'all').location,
    );
    expect(
      _location('/member-center/shipments/new'),
      const NewShipmentRoute().location,
    );
    expect(
      _location('/member-center/shipments/checkout/c-1'),
      const ShipmentCheckoutRoute(id: 'c-1').location,
    );
    expect(
      _location('/member-center/shipments/s-1'),
      const ShipmentDetailRoute(id: 's-1').location,
    );
    expect(_location('/member-center/profile'), const AccountRoute().location);
    expect(
      _location('/member-center/profile?tab=1'),
      const AddressesRoute().location,
    );
  });

  test('storefront pages map to their app screens', () {
    expect(_location('/cart'), const CartRoute().location);
    expect(
      _location('/freight-estimation'),
      const FreightEstimatorRoute().location,
    );
    expect(const FreightEstimatorRoute().location, '/freight-estimation');
    expect(_location('/search?q=lamp'), const SearchRoute(q: 'lamp').location);
    expect(
      _location('/search?keyword=lamp'),
      const SearchResultsRoute(keyword: 'lamp').location,
    );
    expect(
      _location('/product/1688/42'),
      const ProductRoute(channel: '1688', id: '42').location,
    );
    expect(_location('/help-center'), const HelpCenterRoute().location);
  });

  test('a page the app has no screen for is null', () {
    expect(siteRouteForUrl(Uri.parse('/forwarding#claims')), isNull);
    expect(siteRouteForUrl(Uri.parse('/member-center/unknown')), isNull);
    expect(siteRouteForUrl(Uri.parse('/')), isNull);
  });

  test('fill-and-buy maps to the manual order form and its notice', () {
    expect(_location('/fill-and-buy'), const FillAndBuyRoute().location);
    expect(
      _location('/fill-and-buy?notice=unrecognized-product'),
      const FillAndBuyRoute(notice: 'unrecognized-product').location,
    );
  });
}

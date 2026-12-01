import 'package:easy_localization/easy_localization.dart';

import 'me_summary.dart';

/// "Purchase Orders" card entries. [status] is the website's purchase order
/// tab (`/member-center/purchase-orders`), the list route's `status`.
enum PurchaseEntry {
  pendingPayment('awaiting_payment'),
  awaitingReceipt('awaiting_receipt'),
  stored('stocked'),
  returns('after');

  const PurchaseEntry(this.status);

  final String status;

  String get label => switch (this) {
    pendingPayment => 'Pending Payment'.tr(),
    awaitingReceipt => 'Awaiting receipt'.tr(),
    stored => 'Stored'.tr(),
    returns => 'Returns and Refunds'.tr(),
  };

  bool get hasBadge => this == pendingPayment;

  int? count(MeCounts counts) => hasBadge ? counts.awaitingPaymentOrders : null;
}

/// "Forwarding" card entries. [route] is the website page the entry opens
/// (the shipments page's `status` query is its tab).
enum ForwardingEntry {
  warehouse('/member-center/warehouse'),
  processing('/member-center/shipments?status=1'),
  pendingPayment('/member-center/shipments?status=2'),
  pendingShipment('/member-center/shipments?status=3'),
  onTheWay('/member-center/shipments?status=4'),
  received('/member-center/shipments?status=5');

  const ForwardingEntry(this.route);

  final String route;

  /// The Forwarding page tab of this entry (`ForwardingRoute.tab`): the
  /// Warehouse tab, or the website's shipments `status`.
  String get tab => switch (this) {
    warehouse => 'warehouse',
    processing => '1',
    pendingPayment => '2',
    pendingShipment => '3',
    onTheWay => '4',
    received => '5',
  };

  String get label => switch (this) {
    warehouse => 'Warehouse'.tr(),
    processing => 'Processing'.tr(),
    pendingPayment => 'Pending payment'.tr(),
    pendingShipment => 'Pending Shipment'.tr(),
    onTheWay => 'On the Way'.tr(),
    received => 'Received'.tr(),
  };

  /// The member sidebar badges "Warehouse" (claims) and "Parcel" (unpaid
  /// shipments, which are the "Pending payment" tab).
  int? count(MeCounts counts) => switch (this) {
    warehouse => counts.claims,
    pendingPayment => counts.unpaidShipments,
    _ => null,
  };
}

/// "Services" card entries, with the website page each one opens.
enum ServiceEntry {
  addresses('/member-center/addresses'),
  favorites('/member-center/favorites'),
  history('/member-center/history'),
  helpCenter('/help-center'),
  freightEstimator('/freight-estimation'),
  fillAndBuy('/fill-and-buy');

  const ServiceEntry(this.route);

  final String route;

  String get label => switch (this) {
    addresses => 'Addresses'.tr(),
    favorites => 'Favorites'.tr(),
    history => 'History'.tr(),
    helpCenter => 'Help center'.tr(),
    freightEstimator => 'Freight Estimator'.tr(),
    fillAndBuy => 'Fill&buy'.tr(),
  };
}

/// The website's `formatNavMenuBadgeCount`: empty for 0, "99+" above 99.
String formatBadgeCount(int count) =>
    count <= 0 ? '' : (count > 99 ? '99+' : '$count');

/// Smallest wallet top-up amount [parseTopUpAmount] accepts is 0.01.
final _amountPattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

/// Minor units of a typed top-up amount, or null when it is not a positive
/// amount with at most two decimals: the website's `parseProcurementAmount`.
int? parseTopUpAmount(String text) {
  final match = _amountPattern.firstMatch(text.trim());
  if (match == null) return null;
  final whole = int.tryParse(match.group(1)!);
  if (whole == null || whole > 90071992547409) return null;
  final cents = int.parse((match.group(2) ?? '').padRight(2, '0'));
  final amount = whole * 100 + cents;
  // JavaScript's safe integer limit, as the website checks.
  if (amount <= 0 || amount > 9007199254740991) return null;
  return amount;
}

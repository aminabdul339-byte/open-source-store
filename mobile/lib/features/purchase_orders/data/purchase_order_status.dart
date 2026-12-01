import 'package:easy_localization/easy_localization.dart';

import 'purchase_order_models.dart';

/// The list tabs of the website (`purchase-orders/page-client.tsx`
/// `statusTabs`); [status] is the `status` query of `GET /api/purchase-orders`
/// (empty for ALL).
enum PurchaseOrderTab {
  all(''),
  awaitingPayment('awaiting_payment'),
  stocked('stocked'),
  awaitingReceipt('awaiting_receipt'),
  after('after');

  const PurchaseOrderTab(this.status);

  final String status;

  String get label => switch (this) {
    all => 'ALL'.tr(),
    awaitingPayment => 'Pending Payment'.tr(),
    stocked => 'Stored'.tr(),
    awaitingReceipt => 'Awaiting receipt'.tr(),
    after => 'Returns and Refunds'.tr(),
  };

  /// The website badges these two tabs with the server's counts.
  bool get hasBadge => this == awaitingPayment || this == after;

  /// The tab a `status` query opens; ALL for anything else.
  static PurchaseOrderTab fromStatus(String? status) => values.firstWhere(
    (tab) => tab.status == (status ?? ''),
    orElse: () => all,
  );
}

/// The Filter list of the ALL tab (`statusFilters`), after "All".
List<({String status, String label})> purchaseOrderFilters() => [
  (status: 'awaiting_payment', label: 'Pending Payment'.tr()),
  (status: 'pending', label: 'Pending processing'.tr()),
  (status: 'buying', label: 'Purchasing'.tr()),
  (status: 'awaiting_receipt', label: 'Awaiting receipt'.tr()),
  (status: 'transit', label: 'Merchant Shipped'.tr()),
  (status: 'partial', label: 'Partially received'.tr()),
  (status: 'stocked', label: 'Stored'.tr()),
  (status: 'packed', label: 'Packaged'.tr()),
  (status: 'shipped', label: 'Shipped'.tr()),
  (status: 'exception', label: 'Exceptions'.tr()),
  (status: 'after', label: 'Returns and Refunds'.tr()),
  (status: 'cancelled', label: 'Cancelled'.tr()),
];

/// Whether [status] is one the Filter list offers.
bool isPurchaseOrderFilter(String status) => const {
  'awaiting_payment',
  'pending',
  'buying',
  'awaiting_receipt',
  'transit',
  'partial',
  'stocked',
  'packed',
  'shipped',
  'exception',
  'after',
  'cancelled',
}.contains(status);

/// The status text on a list card (`procurement-purchase-order.tsx`
/// `PurchaseOrderStatus`). Any paid bill reads "Paid", whatever the stage.
String listStatusText(PurchaseOrder order) {
  final bill = order.bill;
  final state = order.fulfillmentState;
  if (state == 'cancelled' || order.status == 'cancelled') {
    return 'Cancelled'.tr();
  }
  if ((order.orderType == 'manual' && order.stage == 'draft' && bill == null) ||
      state == 'review_required' ||
      state == 'cancel_pending' ||
      state == 'unknown') {
    return 'Pending review'.tr();
  }
  if (bill?.status == 'issued') return 'Pending Payment'.tr();
  if (bill?.status == 'paid') return 'Paid'.tr();
  return order.status;
}

/// The order detail's numeric status and sub-status, which the website derives
/// from the stage (`progressStatus`); -1 for a stage it does not map.
({int status, int? sub}) detailStatusCode(String stage) => switch (stage) {
  'awaiting_payment' => (status: 0, sub: null),
  'pending' => (status: 1, sub: null),
  'buying' => (status: 2, sub: null),
  'transit' || 'partial' => (status: 4, sub: null),
  'stocked' => (status: 5, sub: null),
  'packed' => (status: 6, sub: 63),
  'shipped' => (status: 6, sub: 65),
  'cancelled' => (status: 10, sub: null),
  _ => (status: -1, sub: null),
};

/// The status pill of an item on the detail page (`formatOrderStatus`).
String detailStatusText(PurchaseOrder order) {
  if (order.stage == 'draft') return 'Pending review'.tr();
  final code = detailStatusCode(order.stage);
  return switch (code.status) {
    0 => 'Pending Payment'.tr(),
    1 => 'Paid'.tr(),
    2 => 'Purchasing'.tr(),
    4 => 'Pending Storage'.tr(),
    5 => 'Stored'.tr(),
    6 when code.sub == 63 => 'Packaged'.tr(),
    6 when code.sub == 65 => 'Shipped'.tr(),
    10 => 'Cancelled'.tr(),
    _ => order.status,
  };
}

/// The website's `getProgressIndex`: 0 hides the progress, 1-4 is the current
/// step (Purchasing, Warehouse, Dispatch, Transport).
int progressIndex(int status, int? sub) {
  if (const {1, 2, 3, 4, 20}.contains(status)) return 1;
  if (status == 5) return 2;
  if (status == 6 && (sub == 65 || sub == 66)) return 4;
  if (status == 6) return 3;
  return 0;
}

enum ProgressAction { none, goToPacking, tracking, checkParcel }

/// What the progress card of the detail page shows.
class OrderProgress {
  const OrderProgress({
    required this.active,
    this.message,
    this.parcelLabel,
    this.parcelNumbers = const [],
    this.action = ProgressAction.none,
    this.shipment,
  });

  /// Index (0-3) of the current step.
  final int active;
  final String? message;

  /// "Parcel No" / "Package No" and the numbers after it.
  final String? parcelLabel;
  final List<String> parcelNumbers;
  final ProgressAction action;

  /// The shipment the Tracking sheet shows.
  final OrderShipment? shipment;
}

/// The progress card of [order]; null while the order has none (awaiting
/// payment, cancelled, exception, after-sales).
OrderProgress? orderProgress(PurchaseOrder order) {
  final code = detailStatusCode(order.stage);
  final index = progressIndex(code.status, code.sub);
  if (index == 0) return null;
  final active = index - 1;
  final shipments = order.shipments;

  final message = switch (active) {
    0 when const {1, 2, 20}.contains(code.status) =>
      'The order is being processed'.tr(),
    1 =>
      'The goods have been warehoused Please apply for consolidation in a timely manner'
          .tr(),
    2 => 'The warehouse is packing your goods'.tr(),
    3 when code.status == 6 && code.sub == 66 =>
      'Your package has been signed for Wish you a pleasant shopping experience!'
          .tr(),
    3 when code.status == 6 =>
      'Your package has been dispatched from the warehouse The logistics trajectory will be updated according to the tracking number below'
          .tr(),
    _ => null,
  };

  String? parcelLabel;
  var parcelNumbers = const <String>[];
  if (shipments.isNotEmpty) {
    parcelLabel = 'Parcel No'.tr();
    parcelNumbers = [for (final shipment in shipments) shipment.publicId];
  } else if (order.domesticParcels.isNotEmpty) {
    parcelLabel = active > 2 ? 'Package No'.tr() : 'Parcel No'.tr();
    parcelNumbers = [
      for (final parcel in order.domesticParcels) parcel.trackingNumber,
    ];
  }

  final trackable = shipments.firstOrNull;
  final action = active == 1 && code.status == 5
      ? ProgressAction.goToPacking
      : active >= 3
      ? (trackable != null && trackable.publicId.isNotEmpty
            ? ProgressAction.tracking
            : ProgressAction.checkParcel)
      : ProgressAction.none;

  return OrderProgress(
    active: active,
    message: message,
    parcelLabel: parcelLabel,
    parcelNumbers: parcelNumbers,
    action: action,
    shipment: trackable,
  );
}

/// The payment method line of the order summary; "-" until it is settled.
String paymentMethodText(String? method) => switch (method) {
  'wallet' => 'Balance'.tr(),
  'stripe' => 'Stripe',
  'mixed' => '${'Balance'.tr()} + Stripe',
  _ => '-',
};

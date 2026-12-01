import '../../../core/currency/money.dart';
import '../../../gen/api.dart';

/// `GET /api/purchase-orders` pages hold this many orders (the website's
/// `pageSize`).
const purchaseOrderPageSize = 10;

/// `currency 12.34`, the website's `formatPurchaseAmount`: the amount in the
/// currency the server states, never converted.
String formatOrderAmount(int minor, String currency) =>
    '$currency ${formatMinor(minor)}';

/// The bill of an order: one price breakdown, as the server states it.
class OrderBill {
  const OrderBill({
    required this.id,
    required this.status,
    required this.currency,
    required this.goodsCents,
    required this.serviceCents,
    required this.shippingCents,
    required this.totalCents,
    this.paidAt,
    this.paymentMethod,
  });

  final String id;

  /// `issued`, `paid`, `void`, ...
  final String status;
  final String currency;
  final int goodsCents;
  final int serviceCents;
  final int shippingCents;
  final int totalCents;

  /// Epoch milliseconds.
  final int? paidAt;

  /// `wallet`, `stripe` or `mixed` once settled.
  final String? paymentMethod;
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.quantity,
    this.productId,
    this.imageUrl,
    this.sourceUrl,
    this.variantLabel,
    this.remark = '',
    this.attachmentIds = const [],
  });

  final String id;
  final String name;
  final String sku;
  final int quantity;
  final String? productId;
  final String? imageUrl;
  final String? sourceUrl;
  final String? variantLabel;
  final String remark;
  final List<String> attachmentIds;

  /// A remark or photos the customer wrote at checkout.
  bool get hasRemark => remark.trim().isNotEmpty || attachmentIds.isNotEmpty;
}

/// A parcel from the seller to the warehouse (its number shows in the
/// progress bubble).
class DomesticParcel {
  const DomesticParcel({required this.trackingNumber, this.packageId});

  final String trackingNumber;
  final String? packageId;
}

class TrackingEvent {
  const TrackingEvent({required this.at, required this.text});

  /// ISO 8601 as the server sends it.
  final String at;

  /// `title · location`, or just the title.
  final String text;
}

/// An international shipment with the carrier's events, oldest first.
class OrderShipment {
  const OrderShipment({
    required this.shipmentId,
    required this.publicId,
    required this.trackingNumber,
    required this.events,
  });

  final String shipmentId;

  /// The display number (`SHP-...`).
  final String publicId;
  final String? trackingNumber;
  final List<TrackingEvent> events;
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.number,
    required this.platform,
    required this.orderType,
    required this.status,
    required this.stage,
    required this.createdAt,
    required this.items,
    required this.bills,
    this.fulfillmentState,
    this.domesticParcels = const [],
    this.shipments = const [],
  });

  factory PurchaseOrder.fromList(
    ListPurchaseOrdersResponse200DataItemsItem o,
  ) => PurchaseOrder(
    id: o.id,
    number: o.number,
    platform: o.platform,
    orderType: o.orderType.toJson(),
    status: o.status,
    stage: o.stage.toJson(),
    createdAt: o.createdAt,
    fulfillmentState: o.fulfillment?.state,
    items: [
      for (final item in o.items)
        OrderItem(
          id: item.id,
          name: item.name,
          sku: item.sku,
          quantity: item.quantity,
          productId: item.productId,
          imageUrl: item.imageUrl,
          sourceUrl: item.sourceUrl,
          variantLabel: item.variantLabel,
        ),
    ],
    bills: [
      for (final bill in o.bills)
        OrderBill(
          id: bill.id,
          status: bill.status,
          currency: bill.currency,
          goodsCents: bill.goodsCents,
          serviceCents: bill.serviceCents,
          shippingCents: bill.shippingCents,
          totalCents: bill.totalCents,
          paidAt: bill.paidAt,
          paymentMethod: bill.paymentMethod?.toJson(),
        ),
    ],
  );

  factory PurchaseOrder.fromDetail(GetPurchaseOrderResponse200Data o) =>
      PurchaseOrder(
        id: o.id,
        number: o.number,
        platform: o.platform,
        orderType: o.orderType.toJson(),
        status: o.status,
        stage: o.stage.toJson(),
        createdAt: o.createdAt,
        fulfillmentState: o.fulfillment?.state,
        items: [
          for (final item in o.items)
            OrderItem(
              id: item.id,
              name: item.name,
              sku: item.sku,
              quantity: item.quantity,
              productId: item.productId,
              imageUrl: item.imageUrl,
              sourceUrl: item.sourceUrl,
              variantLabel: item.variantLabel,
              remark: item.remark,
              attachmentIds: [
                for (final attachment in item.attachments) attachment.id,
              ],
            ),
        ],
        bills: [
          for (final bill in o.bills)
            OrderBill(
              id: bill.id,
              status: bill.status,
              currency: bill.currency,
              goodsCents: bill.goodsCents,
              serviceCents: bill.serviceCents,
              shippingCents: bill.shippingCents,
              totalCents: bill.totalCents,
              paidAt: bill.paidAt,
              paymentMethod: bill.paymentMethod?.toJson(),
            ),
        ],
        domesticParcels: _domesticParcels(o.logistics),
        shipments: _shipments(o.logistics),
      );

  final String id;

  /// The display number (`PO-...`); never the internal [id].
  final String number;
  final String platform;
  final String orderType;

  /// The server's raw status (`draft`, `cancelled`, ...).
  final String status;

  /// `awaiting_payment`, `buying`, `stocked`, ...: the order's business stage.
  final String stage;

  /// Epoch milliseconds.
  final int createdAt;
  final List<OrderItem> items;
  final List<OrderBill> bills;

  /// The HioBuy fulfillment state (`cancelled`, `review_required`, ...).
  final String? fulfillmentState;
  final List<DomesticParcel> domesticParcels;
  final List<OrderShipment> shipments;

  /// The website's `getPurchaseBill`: the first bill that is not void.
  OrderBill? get bill =>
      bills.where((bill) => bill.status != 'void').firstOrNull;

  /// "Pay now" shows for an order awaiting payment with an issued bill.
  bool get payable => stage == 'awaiting_payment' && bill?.status == 'issued';
}

List<DomesticParcel> _domesticParcels(
  GetPurchaseOrderResponse200DataLogistics logistics,
) => [
  for (final parcel in logistics.domesticParcels)
    if (parcel.trackingNumber.isNotEmpty)
      DomesticParcel(
        trackingNumber: parcel.trackingNumber,
        packageId: parcel.packageId,
      ),
];

List<OrderShipment> _shipments(
  GetPurchaseOrderResponse200DataLogistics logistics,
) => [
  for (final shipment in logistics.internationalShipments)
    OrderShipment(
      shipmentId: shipment.shipmentId,
      publicId: shipment.publicId,
      trackingNumber: shipment.trackingNumber,
      events: _events(shipment.events),
    ),
];

List<TrackingEvent> _events(
  List<
    GetPurchaseOrderResponse200DataLogisticsInternationalShipmentsItemEventsItem
  >
  raw,
) {
  // The website lists them oldest first, then shows the newest on top.
  final events = [...raw]
    ..sort(
      (a, b) => (DateTime.tryParse(a.at)?.millisecondsSinceEpoch ?? 0)
          .compareTo(DateTime.tryParse(b.at)?.millisecondsSinceEpoch ?? 0),
    );
  return [
    for (final event in events)
      TrackingEvent(
        at: event.at,
        text: event.location.isEmpty
            ? event.title
            : '${event.title} · ${event.location}',
      ),
  ];
}

/// One page of `GET /api/purchase-orders`.
class PurchaseOrderPage {
  const PurchaseOrderPage({
    required this.items,
    required this.page,
    required this.hasMore,
  });

  final List<PurchaseOrder> items;
  final int page;
  final bool hasMore;
}

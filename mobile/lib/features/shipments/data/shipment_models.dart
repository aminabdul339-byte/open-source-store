/// One goods line of a parcel (the website's `ItemsParcelDetail`).
class ParcelGoods {
  const ParcelGoods({
    required this.name,
    required this.quantity,
    this.imageUrl,
    this.spec = '',
  });

  final String name;
  final int quantity;
  final String? imageUrl;
  final String spec;
}

/// A warehouse parcel on the Combine packages page (`GET /api/packages/:id`).
/// [id] is the internal ID the quote and the shipment are made with; [number]
/// is the domestic tracking number shown to the customer.
class ShipmentParcel {
  const ShipmentParcel({
    required this.id,
    required this.number,
    required this.eligible,
    this.weightGrams,
    this.lengthMm,
    this.widthMm,
    this.heightMm,
    this.goods = const [],
    this.attributes = const [],
  });

  final String id;
  final String number;
  final bool eligible;
  final int? weightGrams;
  final int? lengthMm;
  final int? widthMm;
  final int? heightMm;
  final List<ParcelGoods> goods;
  final List<String> attributes;
}

/// One shipping route of a server quote. Prices are the server's estimate in
/// [currency] minor units.
class QuoteRoute {
  const QuoteRoute({
    required this.code,
    required this.name,
    required this.currency,
    required this.minFen,
    required this.maxFen,
    this.daysMin,
    this.daysMax,
  });

  final String code;
  final String name;
  final String currency;
  final int minFen;
  final int maxFen;
  final int? daysMin;
  final int? daysMax;
}

/// `POST /api/shipping/quotes`. [quoteId] is null when no route was found;
/// [failureMessage] is the server's reason, shown as returned.
class ShippingQuote {
  const ShippingQuote({
    this.quoteId,
    this.expiresAt,
    this.routes = const [],
    this.failureMessage,
  });

  final String? quoteId;
  final DateTime? expiresAt;
  final List<QuoteRoute> routes;
  final String? failureMessage;
}

/// The route the customer chose, with the quote it came from.
class ChosenRoute {
  const ChosenRoute({
    required this.route,
    required this.quoteId,
    required this.addressId,
    this.expiresAt,
  });

  final QuoteRoute route;
  final String quoteId;
  final String addressId;
  final DateTime? expiresAt;
}

/// A shipping checkout (`/api/checkout/:id`): the server's amounts and wallet
/// balance, in [currency] minor units.
class ShipmentCheckout {
  const ShipmentCheckout({
    required this.id,
    required this.status,
    required this.currency,
    required this.totalFen,
    required this.walletBalanceFen,
    required this.amountNeededFen,
    required this.expiresAt,
    this.items = const [],
  });

  final String id;
  final String status;
  final String currency;
  final int totalFen;
  final int walletBalanceFen;
  final int amountNeededFen;
  final DateTime expiresAt;

  /// `id` is the shipment ID, `label` its `SHP-` number.
  final List<({String id, String label})> items;

  bool get isPaid => status == 'PAID';
  bool get isClosed => status == 'EXPIRED' || status == 'CANCELLED';

  /// The website lets the customer pick a method unless the checkout is paid,
  /// expired or cancelled.
  bool get isPayable => !isPaid && !isClosed;
}

class TrackingEvent {
  const TrackingEvent({
    required this.at,
    required this.title,
    required this.location,
  });

  final String at;
  final String title;
  final String location;
}

class ShipmentBox {
  const ShipmentBox({
    required this.id,
    required this.code,
    this.weightGrams,
    this.lengthMm,
    this.widthMm,
    this.heightMm,
  });

  final String id;
  final String code;
  final int? weightGrams;
  final int? lengthMm;
  final int? widthMm;
  final int? heightMm;
}

/// A parcel inside a shipment.
class ShipmentDetailParcel {
  const ShipmentDetailParcel({
    this.number = '',
    this.weightGrams,
    this.lengthMm,
    this.widthMm,
    this.heightMm,
    this.attributes = const [],
    this.goods = const [],
    this.photoUrls = const [],
  });

  /// The domestic tracking number, else the `PKG-` number.
  final String number;
  final int? weightGrams;
  final int? lengthMm;
  final int? widthMm;
  final int? heightMm;
  final List<String> attributes;

  final List<ParcelGoods> goods;
  final List<String> photoUrls;
}

class ShipmentDestination {
  const ShipmentDestination({
    required this.name,
    required this.phone,
    required this.lines,
  });

  final String name;
  final String phone;
  final List<String> lines;
}

/// Shipping order details (`GET /api/shipments/:id`).
class ShipmentDetailView {
  const ShipmentDetailView({
    required this.id,
    required this.number,
    required this.status,
    required this.createdAt,
    required this.totalFen,
    this.currency,
    this.trackingNumber,
    this.methodName,
    this.weightGrams,
    this.lengthMm,
    this.widthMm,
    this.heightMm,
    this.destination,
    this.parcels = const [],
    this.boxes = const [],
  });

  final String id;
  final String number;
  final String status;
  final DateTime createdAt;
  final int totalFen;
  final String? currency;
  final String? trackingNumber;
  final String? methodName;
  final int? weightGrams;
  final int? lengthMm;
  final int? widthMm;
  final int? heightMm;
  final ShipmentDestination? destination;
  final List<ShipmentDetailParcel> parcels;
  final List<ShipmentBox> boxes;

  /// The website's `payable`.
  bool get payable => status == 'TO_PAY';
}

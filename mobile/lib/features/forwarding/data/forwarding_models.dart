import 'package:easy_localization/easy_localization.dart';

import '../../../core/currency/money.dart';
import '../../../gen/api.dart';

/// Warehouse parcels asked per page: the website's own request size
/// (`warehouse/page-client.tsx`, `pageSize: 50`, the API maximum).
const warehousePageSize = 50;

/// Shipments per page (`shipments/page-client.tsx`, `pageSize = 10`).
const shipmentPageSize = 10;

/// The tabs of the Forwarding page: the website's Warehouse page, then its
/// Parcel (shipments) page tabs. Under Review / Review Rejected stay hidden,
/// as on the website; the website's ALL tab is left out (product decision).
/// Links that still ask for `all` / `0` open Processing.
enum ForwardingTab {
  warehouse('warehouse', null),
  processing('1', 'consolidating'),
  pendingPayment('2', 'to_pay'),
  pendingShipment('3', 'ready_to_ship'),
  onTheWay('4', 'in_transit'),
  received('5', 'completed');

  const ForwardingTab(this.param, this.status);

  /// The route's `tab` value: `warehouse`, or the website's shipments
  /// `status` query `1`…`5`.
  final String param;

  /// The `status` the shipments API takes; null on the Warehouse tab.
  final String? status;

  bool get isWarehouse => this == warehouse;

  String get label => switch (this) {
    warehouse => 'Warehouse'.tr(),
    processing => 'Processing'.tr(),
    pendingPayment => 'Pending payment'.tr(),
    pendingShipment => 'Pending Shipment'.tr(),
    onTheWay => 'On the Way'.tr(),
    received => 'Received'.tr(),
  };

  /// The tab of a route `tab`; the removed ALL tab (`all` / the website's
  /// `0`) opens Processing, anything else unknown the Warehouse tab.
  static ForwardingTab fromParam(String? param) {
    if (param == '0' || param == 'all') return processing;
    for (final tab in values) {
      if (tab.param == param) return tab;
    }
    return warehouse;
  }
}

/// The website's `shipmentStatuses`, in tab order: a shipment's index here is
/// its stage (1 Processing … 5 Received; -1 for any other status).
const _shipmentStatuses = [
  'all',
  'consolidating',
  'to_pay',
  'ready_to_ship',
  'in_transit',
  'completed',
];

/// 1…5 for the five shipment statuses of the tabs, -1 for any other.
int shipmentStage(Shipment$Response shipment) =>
    _shipmentStatuses.indexOf(shipment.status.toLowerCase());

/// The status badge of a shipment card: the tab label of its stage, else the
/// server's own display label (what the website does).
String shipmentStatusLabel(Shipment$Response shipment) {
  final stage = shipmentStage(shipment);
  for (final tab in ForwardingTab.values) {
    if (tab.status != null && tab.param == '$stage') return tab.label;
  }
  return shipment.displayStatus.label;
}

/// One row of a Forwarding list: a warehouse parcel or a shipment.
sealed class ForwardingItem {
  const ForwardingItem();

  String get id;
}

final class ParcelItem extends ForwardingItem {
  const ParcelItem(this.parcel);

  final Package parcel;

  @override
  String get id => parcel.id;
}

final class ShipmentItem extends ForwardingItem {
  const ShipmentItem(this.shipment);

  final Shipment$Response shipment;

  @override
  String get id => shipment.id;
}

/// One loaded page.
class ForwardingBatch {
  const ForwardingBatch({
    required this.items,
    required this.page,
    required this.hasMore,
  });

  final List<ForwardingItem> items;
  final int page;
  final bool hasMore;
}

/// What the server answers for an exception action: the updated package, or
/// the support address to write to (`ACCEPT`…`SUPPORT`).
sealed class ExceptionOutcome {
  const ExceptionOutcome();
}

final class ExceptionResolved extends ExceptionOutcome {
  const ExceptionResolved();
}

final class ExceptionSupport extends ExceptionOutcome {
  const ExceptionSupport({required this.email, required this.context});

  final String email;
  final String context;
}

// --- display helpers (the website's formatting; never a price or a weight
// of the app's own) ---

/// `0.850` for 850 g; null when the server has no weight.
String? formatKg(int? grams) =>
    grams == null ? null : (grams / 1000).toStringAsFixed(3);

/// `32.00*20.00*12.00 CM` for millimetres; null when any side is missing.
String? formatDimensionCm(int? length, int? width, int? height) {
  if (length == null || width == null || height == null) return null;
  String cm(int mm) => (mm / 10).toStringAsFixed(2);
  return '${cm(length)}*${cm(width)}*${cm(height)} CM';
}

/// The detail page's `32 × 20 × 12 cm` (JavaScript number formatting: no
/// trailing zeros); `—` when any side is missing.
String formatDimensionsLong(int? length, int? width, int? height) {
  if (length == null || width == null || height == null) return '—';
  String cm(int mm) {
    final value = mm / 10;
    return value == value.truncateToDouble() ? '${value.toInt()}' : '$value';
  }

  return '${cm(length)} × ${cm(width)} × ${cm(height)} cm';
}

/// `0.850 kg` (detail page), `—` without a weight.
String formatWeightLong(int? grams) =>
    grams == null ? '—' : '${formatKg(grams)} kg';

/// The Total Freight of a shipment card: the server's amount in the currency
/// of its shipping method (or first charge); `—` while Processing or when no
/// currency is known.
String shipmentFreight(Shipment$Response shipment) {
  final charges = shipment.charges;
  final currency =
      shipment.shippingMethod?.currency ??
      (charges == null || charges.isEmpty ? null : charges.first.currency);
  if (currency == null || currency.isEmpty || shipmentStage(shipment) == 1) {
    return '—';
  }
  return '$currency ${formatMinor(shipment.amountFen)}';
}

/// Photo URLs the server gave (a photo without one is a placeholder).
List<String> photoUrls(List<Photo> photos) => [
  for (final photo in photos)
    if (photo.url != null && photo.url!.isNotEmpty)
      photo.url!.replaceAll(' ', '%20').trim(),
];

final _listTime = DateFormat('yyyy-MM-dd HH:mm:ss', 'en');
final _detailTime = DateFormat('MMM d, y, h:mm a', 'en');
final _eventTime = DateFormat('MM/dd/yyyy, HH:mm:ss', 'en');

/// `2026-11-20 14:32:08`, device time zone (the website's dayjs format).
String formatListTime(DateTime time) => _listTime.format(time.toLocal());

/// `Nov 20, 2026, 2:32 PM`.
String formatDetailTime(DateTime time) => _detailTime.format(time.toLocal());

/// `11/24/2026, 09:12:40` for a carrier event; the raw text when it is not a
/// date.
String formatEventTime(String at) {
  final time = DateTime.tryParse(at);
  return time == null ? at : _eventTime.format(time.toLocal());
}

import 'package:intl/intl.dart';

import '../../../core/currency/money.dart';
import 'shipment_models.dart';

/// `850` -> `0.850 KG` (the website's `itemsFormatWeight`).
String formatParcelWeight(int? grams) =>
    grams == null ? '—' : '${(grams / 1000).toStringAsFixed(3)} KG';

/// `850` -> `0.85KG` (the website's `parcelFormatWeight`).
String formatShipmentWeight(int? grams) => grams == null || grams == 0
    ? '—'
    : '${(grams / 1000).toStringAsFixed(2)}KG';

/// Millimetres -> `32.00*20.00*12.00 CM`. [missing] is what the website shows
/// when a side is unknown (`—` on cards, `-` in the summary).
String formatDimensionCm(
  int? lengthMm,
  int? widthMm,
  int? heightMm, {
  String missing = '—',
}) {
  if (lengthMm == null || widthMm == null || heightMm == null) return missing;
  String cm(int mm) => (mm / 10).toStringAsFixed(2);
  return '${cm(lengthMm)}*${cm(widthMm)}*${cm(heightMm)} CM';
}

final _shipmentTime = DateFormat('yyyy-MM-dd HH:mm:ss', 'en');

/// `2026-11-24 10:22:05` in the device's time zone.
String formatShipmentTime(DateTime time) =>
    _shipmentTime.format(time.toLocal());

/// `USD 48.60` or `USD 48.60–52.40` (the website's `shippingPriceLabel`).
String formatRoutePrice(QuoteRoute route) {
  final min = formatMinor(route.minFen);
  return route.minFen == route.maxFen
      ? '${route.currency} $min'
      : '${route.currency} $min–${formatMinor(route.maxFen)}';
}

/// `5–8`, `5` or null (the website's `reference_time`).
String? formatRouteDays(QuoteRoute route) {
  final min = route.daysMin;
  if (min == null) return null;
  final max = route.daysMax;
  return max == null || max == min ? '$min' : '$min–$max';
}

/// A tracking event time in the device's time zone, 24-hour, in [locale]'s
/// date order (the website's `toLocaleString` with `hour12: false`). Falls
/// back to the sortable form when the locale has no date data.
String formatTrackingTime(String value, String locale) {
  final time = DateTime.tryParse(value);
  if (time == null) return value;
  try {
    return DateFormat.yMd(locale).add_Hms().format(time.toLocal());
  } on Object {
    return formatShipmentTime(time);
  }
}

/// `CUR 12.34`: the server's amount in its own currency.
String formatShipmentAmount(int minor, String currency) =>
    '$currency ${formatMinor(minor)}';

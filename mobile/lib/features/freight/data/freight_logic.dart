import 'package:easy_localization/easy_localization.dart';

import '../../../gen/shipping_estimates/models/estimate_quotes_item.dart';
import '../../../gen/shipping_estimates/models/estimate_quotes_item_reference_price.dart';
import '../../../gen/shipping_estimates/models/estimate_quotes_item_reference_price_currency.dart';
import '../../../gen/shipping_estimates/models/estimate_shipping_request.dart';
import '../../../core/currency/money.dart';

/// What is wrong with the estimator form, in the order the canvas checks it.
/// The server validates again; these are only the shapes the API requires.
enum FreightInputIssue {
  destination,
  productType,
  weight,
  dimensionsIncomplete,
  dimensionsInvalid;

  String get message => switch (this) {
    destination => 'Please select a destination country'.tr(),
    productType => 'Select product type'.tr(),
    weight => 'Please enter a valid weight'.tr(),
    dimensionsIncomplete =>
      'Please enter all three dimensions or leave them empty'.tr(),
    dimensionsInvalid => 'Please enter valid dimensions'.tr(),
  };
}

/// Either [issue] or the request to send.
class FreightInput {
  const FreightInput.invalid(FreightInputIssue this.issue) : request = null;
  const FreightInput.valid(EstimateShippingRequest this.request) : issue = null;

  final FreightInputIssue? issue;
  final EstimateShippingRequest? request;
}

/// A positive finite number, or null. A decimal comma counts as a point
/// (decimal keyboards of some locales type one).
double? parsePositiveNumber(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final normalized = trimmed.contains('.')
      ? trimmed
      : trimmed.replaceFirst(',', '.');
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}

/// Validates the form the way the canvas does and builds the request. The
/// three dimensions are sent all together or not at all.
FreightInput parseFreightInput({
  required String countryCode,
  required String attribute,
  required String weight,
  required String length,
  required String width,
  required String height,
}) {
  if (countryCode.isEmpty) {
    return const FreightInput.invalid(FreightInputIssue.destination);
  }
  if (attribute.isEmpty) {
    return const FreightInput.invalid(FreightInputIssue.productType);
  }
  final weightKg = parsePositiveNumber(weight);
  if (weightKg == null) {
    return const FreightInput.invalid(FreightInputIssue.weight);
  }
  final sides = [length, width, height];
  final given = sides.where((side) => side.trim().isNotEmpty).length;
  if (given != 0 && given != 3) {
    return const FreightInput.invalid(FreightInputIssue.dimensionsIncomplete);
  }
  final parsed = [for (final side in sides) parsePositiveNumber(side)];
  if (given == 3 && parsed.any((side) => side == null)) {
    return const FreightInput.invalid(FreightInputIssue.dimensionsInvalid);
  }
  return FreightInput.valid(
    EstimateShippingRequest(
      countryCode: countryCode,
      attribute: attribute,
      weightKg: weightKg,
      lengthCm: given == 3 ? parsed[0] : null,
      widthCm: given == 3 ? parsed[1] : null,
      heightCm: given == 3 ? parsed[2] : null,
    ),
  );
}

/// The quotes ordered by `priceUsdFen` (stable: equal prices keep the
/// server's order). No other arithmetic.
List<EstimateQuotesItem> sortQuotesByPrice(
  List<EstimateQuotesItem> quotes, {
  required bool ascending,
}) {
  final indexed = [for (var i = 0; i < quotes.length; i++) (i, quotes[i])];
  indexed.sort((a, b) {
    final byPrice = ascending
        ? a.$2.priceUsdFen.compareTo(b.$2.priceUsdFen)
        : b.$2.priceUsdFen.compareTo(a.$2.priceUsdFen);
    return byPrice != 0 ? byPrice : a.$1.compareTo(b.$1);
  });
  return [for (final entry in indexed) entry.$2];
}

/// The lowest `priceUsdFen`, or null without quotes. Every quote at that
/// price is "Lowest price" (ties included).
int? lowestPriceUsdFen(List<EstimateQuotesItem> quotes) {
  int? lowest;
  for (final quote in quotes) {
    if (lowest == null || quote.priceUsdFen < lowest) {
      lowest = quote.priceUsdFen;
    }
  }
  return lowest;
}

/// `CNY 231.60`: the server's reference price in its own currency.
String formatReferencePrice(EstimateQuotesItemReferencePrice price) {
  final currency = switch (price.currency) {
    EstimateQuotesItemReferencePriceCurrencyKnown(:final value) =>
      value.value.toString(),
    EstimateQuotesItemReferencePriceCurrencyUnknown(:final rawValue) =>
      rawValue.toString(),
  };
  return '$currency ${formatMinor(price.amountCents)}';
}

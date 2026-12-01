import '../../../core/currency/display_price.dart';
import '../../../core/currency/money.dart';
import '../../../core/currency/exchange_rates.dart';

/// The website's `CNY ${price.toFixed(2).replace(/\.00$/, '')}`: `89`, `89.5`
/// becomes `89.50`.
String formatCnyPlain(int cnyCents) {
  final text = formatMinor(cnyCents);
  return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
}

/// A product price as the website shows it: `CNY 89 ≈` before the converted
/// amount, except when the display currency is CNY or still unknown (then the
/// single `¥` amount).
class ProductPriceText {
  const ProductPriceText({required this.prefix, required this.amount});

  factory ProductPriceText.of(int cnyCents, CurrencyRate? rate) {
    final showReference = rate != null && rate.code != 'CNY';
    return ProductPriceText(
      prefix: showReference ? 'CNY ${formatCnyPlain(cnyCents)} ≈' : null,
      amount: formatCnyReferencePrice(cnyCents, rate),
    );
  }

  /// `CNY 89 ≈`, or null.
  final String? prefix;

  /// The amount in the display currency.
  final String amount;

  /// One line, for the share preview.
  String get line => prefix == null ? amount : '$prefix $amount';
}

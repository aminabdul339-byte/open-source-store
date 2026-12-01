import 'exchange_rates.dart';
import 'money.dart';

/// A CNY reference price (fen) in the display currency, `$12.34`: converted
/// with [rate] (display only, never what is charged). Before the rates are
/// known it stays CNY (`¥12.34`), like the website's default currency.
String formatCnyReferencePrice(int cnyCents, CurrencyRate? rate) {
  if (rate == null) return '¥${formatMinor(cnyCents)}';
  return '${rate.symbol}${formatMinor(rate.fromCnyCents(cnyCents))}';
}

/// A USD amount (minor units; what the freight estimator's server quotes) in
/// the display currency: converted through the CNY rates ([usd] is the USD
/// rate, [display] the chosen one), `€29.80`. Display only, never what is
/// charged. In USD, or while either rate is unknown, it stays `USD 32.40`.
String formatUsdDisplayPrice(
  int usdMinor, {
  required CurrencyRate? display,
  required CurrencyRate? usd,
}) {
  if (display == null || usd == null || display.code == 'USD') {
    return 'USD ${formatMinor(usdMinor)}';
  }
  final minor = convertMinorBetweenCurrencies(
    usdMinor,
    fromUnitsPerCnyE8: usd.unitsPerCnyE8,
    toUnitsPerCnyE8: display.unitsPerCnyE8,
  );
  return '${display.symbol}${formatMinor(minor)}';
}

// Display-only money helpers (plan section 4, Money). Amounts are integer
// minor units; nothing here is ever used to charge.

/// Scale of `unitsPerCnyE8` (`unitsPerCnyScale` in `GET /api/exchange-rates`).
const unitsPerCnyScale = 100000000;

/// `numerator / denominator` rounded half up, symmetric for negatives (the
/// website's `divideRoundHalfUp`, `src/lib/currency.ts`). [denominator] must
/// be positive.
BigInt roundHalfUp(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) {
    throw ArgumentError.value(denominator, 'denominator', 'Must be positive');
  }
  final negative = numerator.isNegative;
  final absolute = negative ? -numerator : numerator;
  final rounded = (absolute + denominator ~/ BigInt.two) ~/ denominator;
  return negative ? -rounded : rounded;
}

/// CNY fen (cents) -> minor units of the display currency:
/// `roundHalfUp(cnyCents * unitsPerCnyE8 / unitsPerCnyScale)`. BigInt, because
/// large amounts times large rates (KRW, IDR) overflow 64 bits.
int convertCnyCentsToDisplayMinor(
  int cnyCents,
  int unitsPerCnyE8, {
  int scale = unitsPerCnyScale,
}) {
  if (unitsPerCnyE8 <= 0) {
    throw ArgumentError.value(unitsPerCnyE8, 'unitsPerCnyE8', 'Must be > 0');
  }
  return roundHalfUp(
    BigInt.from(cnyCents) * BigInt.from(unitsPerCnyE8),
    BigInt.from(scale),
  ).toInt();
}

/// Minor units of one currency -> minor units of another, through the CNY
/// rates (`unitsPerCnyE8` = units of that currency per CNY, scaled):
/// `roundHalfUp(minor * toUnitsPerCnyE8 / fromUnitsPerCnyE8)`. Display only.
int convertMinorBetweenCurrencies(
  int minor, {
  required int fromUnitsPerCnyE8,
  required int toUnitsPerCnyE8,
}) {
  if (fromUnitsPerCnyE8 <= 0 || toUnitsPerCnyE8 <= 0) {
    throw ArgumentError('Rates must be > 0');
  }
  return roundHalfUp(
    BigInt.from(minor) * BigInt.from(toUnitsPerCnyE8),
    BigInt.from(fromUnitsPerCnyE8),
  ).toInt();
}

/// `1234` -> `12.34` (two decimals, like the website's `formatMinor`, for
/// every currency). Integer math only.
String formatMinor(int minor) {
  final negative = minor < 0;
  final absolute = minor.abs();
  final whole = absolute ~/ 100;
  final cents = (absolute % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}$whole.$cents';
}

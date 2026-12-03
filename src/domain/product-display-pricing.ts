import { productSellingUnitCnyCents, type ProductPolicy } from "./product-pricing";
import { record } from "./purchase";

function displayCents(amount: unknown, currency: unknown, policy: ProductPolicy | null) {
  if (!policy || currency !== "CNY" || typeof amount !== "number" || !Number.isFinite(amount) || amount <= 0) return null;
  const cents = Math.round(amount * 100);
  if (!Number.isSafeInteger(cents) || Math.abs(amount * 100 - cents) > 0.00001) return null;
  try { return productSellingUnitCnyCents(cents, policy); } catch { return null; }
}
const MAX_COST_CENTS = 99_999_999;
/** Converts a customer selling-price range (CNY yuan) to the upstream cost range. Returns null when no cost can match. */
export function sellingRangeToCost(range: { start?: number; end?: number }, policy: ProductPolicy): { start?: number; end?: number } | null {
  // Largest cost in cents whose selling price is at most `limit`; markup is monotonic in cost.
  const highestCost = (limit: number) => {
    let low = 0, high = MAX_COST_CENTS;
    while (low < high) {
      const mid = Math.ceil((low + high) / 2);
      let selling = Infinity;
      try { selling = productSellingUnitCnyCents(mid, policy); } catch { /* above the supported amount */ }
      if (selling <= limit) low = mid; else high = mid - 1;
    }
    return low;
  };
  const start = range.start === undefined ? undefined : highestCost(Math.round(range.start * 100) - 1) + 1;
  const end = range.end === undefined ? undefined : highestCost(Math.round(range.end * 100));
  if (end === 0 || (start !== undefined && start > (end ?? MAX_COST_CENTS))) return null;
  return { ...(start === undefined ? {} : { start: start / 100 }), ...(end === undefined ? {} : { end: end / 100 }) };
}
export function productDisplayPrice(value: unknown, policy: ProductPolicy | null) {
  const price = record(value);
  return {
    currency: "CNY" as const, displayOnly: true as const,
    unitPriceCents: displayCents(price.original_amount, price.original_currency, policy),
    promotionPriceCents: displayCents(price.promotion_amount, price.original_currency, policy),
  };
}
export function productDisplayTiers(value: unknown, policy: ProductPolicy | null) {
  if (!Array.isArray(value)) return [];
  return value.map(record)
    .filter(tier => Number.isSafeInteger(tier.min_quantity) && Number(tier.min_quantity) > 0 && tier.currency === "CNY")
    .map(tier => ({ minQuantity: Number(tier.min_quantity), unitPriceCents: displayCents(tier.price, tier.currency, policy), promotionPriceCents: displayCents(tier.promotion_price, tier.currency, policy) }))
    .sort((a, b) => a.minQuantity - b.minQuantity);
}

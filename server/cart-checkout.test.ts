import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from "vitest";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync, readdirSync } from "node:fs";
import { eq, sql } from "drizzle-orm";
import { createDb, type Database } from "./db/client";
import { cartItems, cartPreviews, cartCheckouts, procurementOrders, procurementItems, procurementBills, productPricing, user, warehouseLocations, marketingCoupons, purchaseCouponRedemptions } from "./db/schema";
import { previewCart, checkoutCart, readCartCheckout } from "./cart-checkout";
import { addManualCart, checkoutManualCart } from "./manual-cart";
import { customerPurchase, remotePurchaseView } from "./purchase";
import { readOrderAttachment } from "./purchase-attachments";
import { imageKey, uploadClientImage } from "./client-images";
import { addCartItem, countCart } from "./shopping";
import { listCart } from "./cart-view";
import { saveExchangeRate } from "./exchange-rates";
import { saveProductPolicy } from "./product-billing";
vi.mock("cloudflare:workers", () => ({ env: {} }));
vi.mock("cloudflare:sockets", () => ({ connect: vi.fn() }));

let mf: Miniflare, db: Database, bucket: R2Bucket, actor: { id: string; email: string };
const money = (amount: number) => ({ currency: "CNY", amount });
const selection = (row: { id: string; type: "standard" | "manual"; version: number }) => ({ id: row.id, type: row.type, version: row.version });
function remote(stock = 999) {
  const fetcher = vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
    const path = new URL(String(url)).pathname, body = JSON.parse(String(init?.body));
    if (path.endsWith("/products/detail")) return Response.json({ product: { id: body.id, channel: body.channel, title: "Product", seller: body.id.startsWith("unknown") ? undefined : { id: body.id.split(":")[0], name: "Same name" }, variants: [{ sku_id: "sku", stock }, { sku_id: "second-sku", stock }], images: [] } });
    if (path.endsWith("/orders/preview")) {
      const groups = new Map<string, { offer_id: string; spec_id: string; quantity: number; unit_price: ReturnType<typeof money>; line_total: ReturnType<typeof money> }[]>();
      let merchandise = 0;
      for (const line of body.lines) {
        const key = line.id.split(":")[0];
        const list = groups.get(key) ?? [];
        list.push({ offer_id: line.id, spec_id: line.spec_id, quantity: line.quantity, unit_price: money(100), line_total: money(100 * line.quantity) });
        merchandise += 100 * line.quantity; groups.set(key, list);
      }
      return Response.json({ success: true, channel: body.channel, preview_id: "weidian-preview", monetary_unit: "CNY_minor", unavailable_lines: [], sellers: [...groups].map(([seller_id, lines]) => ({ seller_id, lines })), total: { merchandise: money(merchandise), shipping: money(30), payment: money(merchandise + 30) } });
    }
    throw new Error(`Unexpected upstream write: ${path}`);
  });
  vi.stubGlobal("fetch", fetcher); return fetcher;
}
async function standard(productId = "a:1", channel = "1688", id = crypto.randomUUID()) {
  const row = { id, type: "standard" as const, customerId: actor.id, productId, channel, skuId: "sku", quantity: 2, version: 1, product: "{}", createdAt: Date.now(), updatedAt: Date.now() };
  await db.insert(cartItems).values(row); return selection(row);
}
async function manual(id = crypto.randomUUID()) {
  const form = { id, sourcePlatform: "jd", sellerName: "Same name", domesticShippingCents: 20, remark: "manual note", items: [{ productUrl: "https://item.jd.com/1.html", name: "Manual", specification: "Blue", quantity: 3, unitPriceCents: 100, remark: "SKU note" }] };
  return selection(await addManualCart(db, actor.id, form));
}
const request = (previewId: string) => ({ id: crypto.randomUUID(), previewId, confirm: true });
const photoBytes = new Uint8Array(Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j6V0AAAAASUVORK5CYII=", "base64"));
const uploadPhoto = (ownerId = actor.id) => uploadClientImage(bucket, ownerId, new File([photoBytes], "remark.png", { type: "image/png" }), true);
const remarkFor = (item: ReturnType<typeof selection>, remark: string, attachmentUploadIds: string[] = []) =>
  ({ id: item.id, type: item.type, remark, attachmentUploadIds });
const orders = () => db.select().from(procurementOrders).where(eq(procurementOrders.customerId, actor.id));
beforeAll(async () => {
  mf = new Miniflare(convertV4MiniflareOptions({ workers: [{ name: "cart-checkout", modules: true, script: "export default {fetch(){return new Response('test')}}", d1Databases: ["DB"], r2Buckets: ["PHOTOS"] }] }));
  bucket = await mf.getR2Bucket("PHOTOS") as unknown as R2Bucket;
  const binding = await mf.getD1Database("DB");
  for (const file of readdirSync("drizzle").filter(f => f.endsWith(".sql")).sort()) await binding.batch(readFileSync(`drizzle/${file}`, "utf8").split(";").map(s => s.replaceAll("--> statement-breakpoint", "").trim()).filter(Boolean).map(s => binding.prepare(s)));
  db = createDb(binding as unknown as D1Database);
  await db.insert(warehouseLocations).values({ id: "current", name: "Test", country: "CN", province: "P", city: "C", district: "D", street: "Street", postalCode: "000000", phone: "00000000000", recipient: "Test", hours: "", syncedAt: Date.now() });
  await saveExchangeRate(db, "test", "USD", { cnyPerUnitE4: 10000, enabled: true, version: 0 });
  await saveProductPolicy(db, { id: "test", email: "test@example.invalid" }, { currency: "USD", markupBps: 0, fixedCnyCents: 0, serviceBps: 0, serviceCnyCents: 0, version: 0 });
}, 30000);
beforeEach(async () => {
  actor = { id: crypto.randomUUID(), email: `${crypto.randomUUID()}@example.invalid` };
  await db.insert(user).values({ ...actor, name: "Test", memberCode: actor.id, createdAt: new Date(), updatedAt: new Date() });
});
afterEach(() => vi.unstubAllGlobals());
afterAll(async () => { await mf?.dispose(); });

describe("unified cart checkout", () => {
  it("partitions two Poizon SKUs from the same product and shop into separate standard orders", async () => {
    const fetcher = remote();
    const base = { channel: "poizon", productId: "dewu:shoes" };
    const first = await addCartItem(db, "test", actor.id, { ...base, skuId: "sku", quantity: 5 });
    const second = await addCartItem(db, "test", actor.id, { ...base, skuId: "second-sku", quantity: 1 });
    const manual = await addManualCart(db, actor.id, {
      id: crypto.randomUUID(), sourcePlatform: "poizon", sellerName: "Same name", domesticShippingCents: 20,
      items: [{ productUrl: "https://dewu.com/item", name: "Manual", specification: "Blue", quantity: 6, unitPriceCents: 100 }],
    });
    const { groups } = await listCart(db, actor.id, async () => "test");
    const preview = await previewCart(db, "test", actor.id, { items: [
      { ...selection(first), type: "standard" }, { ...selection(second), type: "standard" }, selection(manual),
    ] });
    const groupKeys = preview.groups.filter(group => group.type === "standard").map(group => group.key);
    expect(new Set(groupKeys).size).toBe(2);
    expect(groupKeys.sort()).toEqual(groups.filter(group => group.type === "standard").map(group => group.key).sort());
    const quotes = fetcher.mock.calls.filter(([url]) => String(url).endsWith("/orders/preview"));
    expect(quotes).toHaveLength(2);
    expect(quotes.map(([, init]) => JSON.parse(String(init?.body)).lines)).toEqual(expect.arrayContaining([
      [{ id: base.productId, spec_id: "sku", quantity: 5 }],
      [{ id: base.productId, spec_id: "second-sku", quantity: 1 }],
    ]));
    const result = await checkoutCart(db, actor, request(preview.id));
    expect(result.orders).toHaveLength(3);
    const savedOrders = await orders();
    expect(savedOrders.filter(order => order.orderType === "standard").map(order => order.platform)).toEqual(["Poizon", "Poizon"]);
    expect(savedOrders.filter(order => order.orderType === "manual").map(order => order.platform)).toEqual(["poizon"]);
    for (const order of result.orders) {
      const detail = await customerPurchase(db, actor.id, order.id);
      expect(detail.items).toHaveLength(1);
      if (order.type === "manual") expect(detail.items[0].quantity).toBe(6);
    }
  });
  it("groups ordinary shops and platforms with manual entries, bills atomically and clears only selections", async () => {
    const calls = remote();
    const items = [await standard("a:1"), await standard("a:2"), await standard("b:1"), await standard("a:1", "weidian"), await manual()];
    const untouched = await standard("untouched:1");
    const preview = await previewCart(db, "test", actor.id, { items });
    expect(preview.orderCount).toBe(4);
    expect(preview.totalCents).toBe(1210); // 800 ordinary + 90 shipping + 300 manual + 20 shipping.
    expect(preview.groups.find(g => g.type === "manual")).toMatchObject({ estimated: true, quote: { totalCents: 320 } });
    expect(JSON.stringify(preview)).not.toMatch(/costCny|markupBps|requestHash|manualInput/);
    expect(calls.mock.calls.filter(([url]) => String(url).endsWith("/orders/preview"))).toHaveLength(3);
    expect(await orders()).toHaveLength(0);
    const input = request(preview.id), result = await checkoutCart(db, actor, input);
    expect(result.orders).toHaveLength(4);
    for (const order of result.orders.filter(order => order.type === "standard")) {
      const purchase = await customerPurchase(db, actor.id, order.id);
      expect(purchase.items.every(item => item.remark === "" && item.attachments.length === 0)).toBe(true);
    }
    expect((await orders()).map(o => o.orderType).filter(t => t === "manual")).toHaveLength(1);
    const bills = await db.select().from(procurementBills).where(eq(procurementBills.customerId, actor.id));
    expect(bills.every(b => b.status === "issued" && b.paidCents === 0)).toBe(true);
    expect(bills.reduce((n, b) => n + b.totalCents, 0)).toBe(preview.totalCents);
    expect(await countCart(db, actor.id)).toEqual({ total: 1, totalQuantity: 2 });
    expect((await db.select().from(cartItems).where(eq(cartItems.id, untouched.id)))[0]).toBeTruthy();
    expect(await checkoutCart(db, actor, input)).toEqual(result);
    expect(await readCartCheckout(db, actor.id, input.id)).toEqual(result);
    await expect(readCartCheckout(db, "other", input.id)).rejects.toMatchObject({ status: 404 });
  });
  it("stores remarks and private photos on the matching items across two shops and replays the original checkout", async () => {
    remote();
    const items = [await standard("a:1"), await standard("a:2"), await standard("b:1")];
    const photos = await Promise.all(items.map(() => uploadPhoto()));
    const notes = ["Check the stitching", "Check the size", "Leave the tags on"];
    const preview = await previewCart(db, "test", actor.id, { items });
    const remarks = items.map((item, index) => remarkFor(item, notes[index], [photos[index].id]));
    const input = { ...request(preview.id), remarks: [...remarks].reverse() };
    const results = await Promise.all([checkoutCart(db, actor, input, bucket), checkoutCart(db, actor, input, bucket)]);
    const [result] = results;
    expect(results[1]).toEqual(result);
    expect(result.orders).toHaveLength(2);
    await bucket.delete(photos.map(photo => imageKey(actor.id, photo.id)));
    await db.update(cartPreviews).set({ expiresAt: 1 }).where(eq(cartPreviews.id, preview.id));
    expect(await checkoutCart(db, actor, input, bucket)).toEqual(result);
    expect(await checkoutCart(db, actor, { ...input, remarks: [remarkFor(items[0], "Changed")] }, bucket)).toEqual(result);
    expect(await orders()).toHaveLength(2);

    for (const order of result.orders) {
      const group = preview.groups.find(group => group.key === order.key)!;
      const detail = await customerPurchase(db, actor.id, order.id);
      expect(detail.attachments).toEqual([]);
      expect(detail.items).toHaveLength(group.items.length);
      for (const [position, item] of detail.items.entries()) {
        const expected = remarks.find(remark => remark.id === group.items[position].id)!;
        expect(item.remark).toBe(expected.remark);
        expect(item.attachments).toMatchObject([{ filename: expected.attachmentUploadIds[0] }]);
        const response = await readOrderAttachment(db, bucket, order.id, item.attachments[0].id, actor.id);
        expect(new Uint8Array(await response.arrayBuffer())).toEqual(photoBytes);
      }
      expect((await bucket.list({ prefix: `purchase-attachments/${order.id}/` })).objects).toHaveLength(group.items.length);
    }
  });
  it("enforces the 20-image limit per shop order", async () => {
    remote();
    const firstShop = await Promise.all(Array.from({ length: 5 }, (_, index) => standard(`a:${index}`)));
    const secondShop = await standard("b:1");
    const photos = await Promise.all(Array.from({ length: 21 }, () => uploadPhoto()));
    const remarks = firstShop.slice(0, 4).map((item, index) => remarkFor(item, "", photos.slice(index * 5, index * 5 + 5).map(photo => photo.id)));
    const preview = await previewCart(db, "test", actor.id, { items: [...firstShop, secondShop] });
    const input = request(preview.id);
    const lastPhoto = [photos[20].id];
    await expect(checkoutCart(db, actor, { ...input, remarks: [...remarks, remarkFor(firstShop[4], "", lastPhoto)] }, bucket))
      .rejects.toMatchObject({ code: "VALIDATION_ERROR", message: "Maximum 20 attachments per order." });
    expect(await orders()).toHaveLength(0);
    const result = await checkoutCart(db, actor, { ...input, remarks: [...remarks, remarkFor(secondShop, "", lastPhoto)] }, bucket);
    const counts = await Promise.all(result.orders.map(async order => {
      const detail = await customerPurchase(db, actor.id, order.id);
      return detail.items.flatMap(item => item.attachments).length;
    }));
    expect(counts.sort((a, b) => a - b)).toEqual([1, 20]);
  });
  it("rejects unselected and duplicate remark entries and preserves manual snapshot remarks", async () => {
    remote();
    const id = crypto.randomUUID();
    const items = [await standard("a:1", "1688", id), await manual(id)];
    const unselected = await standard("a:2");
    const preview = await previewCart(db, "test", actor.id, { items });
    const input = request(preview.id);
    const standardNote = remarkFor(items[0], "Standard note");
    for (const remarks of [[remarkFor(unselected, "Unselected")], [standardNote, standardNote], [remarkFor(items[1], "Override")]]) {
      await expect(checkoutCart(db, actor, { ...input, remarks })).rejects.toMatchObject({ code: "VALIDATION_ERROR" });
    }
    expect(await orders()).toHaveLength(0);
    const result = await checkoutCart(db, actor, { ...input, remarks: [standardNote] });
    const manualOrder = result.orders.find(order => order.type === "manual")!;
    expect((await remotePurchaseView(db, manualOrder.id))?.manual).toMatchObject({
      remark: "manual note", items: [{ remark: "SKU note" }],
    });
    const standardOrder = result.orders.find(order => order.type === "standard")!;
    expect((await customerPurchase(db, actor.id, standardOrder.id)).items[0].remark).toBe("Standard note");
  });
  it("rejects foreign and expired uploads and discards copies prepared for earlier groups", async () => {
    remote();
    const first = await standard("a:1", "1688", "00000000-0000-4000-8000-000000000001");
    const second = await standard("b:1", "1688", "00000000-0000-4000-8000-000000000002");
    const photo = await uploadPhoto();
    const foreign = await uploadPhoto("someone-else");
    const expired = photo.id.replace(/^tmp_\d{8}/, "tmp_20000101");
    await bucket.put(imageKey(actor.id, expired), photoBytes, {
      httpMetadata: { contentType: "image/png" }, customMetadata: { ownerId: actor.id },
    });
    const preview = await previewCart(db, "test", actor.id, { items: [first, second] });
    const input = request(preview.id);
    const countCopies = async () => (await bucket.list({ prefix: "purchase-attachments/" })).objects.length;
    const before = await countCopies();
    for (const uploadId of [foreign.id, expired]) {
      const remarks = [remarkFor(first, "", [photo.id]), remarkFor(second, "", [uploadId])];
      await expect(checkoutCart(db, actor, { ...input, remarks }, bucket)).rejects.toMatchObject({ status: 404 });
      expect(await countCopies()).toBe(before);
    }
    expect(await orders()).toHaveLength(0);
    expect(await countCart(db, actor.id)).toEqual({ total: 2, totalQuantity: 4 });
  });
  it("supports 50 SKUs from one shop in one quote and order, rejecting 51", async () => {
    const calls = remote();
    const items = [];
    for (let i = 0; i < 50; i++) items.push(await standard(`same:${i}`));
    const preview = await previewCart(db, "test", actor.id, { items });
    expect(preview.groups).toHaveLength(1);
    expect(preview.groups[0].quote.lines).toHaveLength(50);
    const result = await checkoutCart(db, actor, request(preview.id));
    expect(await db.select().from(procurementItems).where(eq(procurementItems.orderId, result.orders[0].id))).toHaveLength(50);
    expect(calls.mock.calls.filter(([url]) => String(url).endsWith("/orders/preview"))).toHaveLength(1);
    await expect(previewCart(db, "test", actor.id, { items: [...items, { ...items[0], id: crypto.randomUUID() }] })).rejects.toMatchObject({ status: 400 });
  }, 30000);
  it("supports 50 distinct shops in one atomic checkout", async () => {
    remote(); const items = [];
    for (let i = 0; i < 50; i++) items.push(await standard(`shop${i}:1`));
    const preview = await previewCart(db, "test", actor.id, { items });
    expect(preview.orderCount).toBe(50);
    expect((await checkoutCart(db, actor, request(preview.id))).orders).toHaveLength(50);
    expect(await orders()).toHaveLength(50);
    expect(await countCart(db, actor.id)).toEqual({ total: 0, totalQuantity: 0 });
  }, 30000);
  it("supports 50 complete manual forms with 20 lines each without oversized snapshots or SQL bindings", async () => {
    const items = [];
    for (let i = 0; i < 50; i++) {
      const form = { id: crypto.randomUUID(), sourcePlatform: "jd", sellerName: "Manual seller", domesticShippingCents: 20,
        items: Array.from({ length: 20 }, (_, j) => ({ productUrl: `https://item.jd.com/${j}.html`, name: "商品".repeat(200), specification: "Blue", quantity: 1, unitPriceCents: 100, remark: "备注".repeat(200) })) };
      items.push(selection(await addManualCart(db, actor.id, form)));
    }
    const preview = await previewCart(db, "", actor.id, { items });
    expect(preview.orderCount).toBe(50);
    expect((await checkoutCart(db, actor, request(preview.id))).orders).toHaveLength(50);
    const [count] = await db.select({ count: sql<number>`count(*)`.mapWith(Number) }).from(procurementItems).innerJoin(procurementOrders, eq(procurementItems.orderId, procurementOrders.id)).where(eq(procurementOrders.customerId, actor.id));
    expect(count.count).toBe(1000);
    expect(await countCart(db, actor.id)).toEqual({ total: 0, totalQuantity: 0 });
  }, 60000);
  it("does not require HioBuy for manual-only carts and freezes their quote", async () => {
    const items = [await manual(), await manual()];
    const token = vi.fn(async () => { throw new Error("no integration"); });
    const preview = await previewCart(db, token, actor.id, { items });
    expect(preview.groups).toHaveLength(2); // same-name stores are not reliable identities.
    expect(token).not.toHaveBeenCalled();
    await db.update(productPricing).set({ markupBps: 1000 });
    try {
      await checkoutCart(db, actor, request(preview.id));
      const bills = await db.select().from(procurementBills).where(eq(procurementBills.customerId, actor.id));
      expect(bills.reduce((n, b) => n + b.totalCents, 0)).toBe(preview.totalCents);
      expect(bills.every(b => JSON.parse(b.snapshot).estimated)).toBe(true);
    } finally { await db.update(productPricing).set({ markupBps: 0 }); }
  });
  it("keeps colliding ordinary/manual IDs separate and rejects duplicate composite selections", async () => {
    remote(); const id = crypto.randomUUID(), items = [await standard("a:1", "1688", id), await manual(id)];
    expect((await previewCart(db, "test", actor.id, { items })).orderCount).toBe(2);
    await expect(previewCart(db, "test", actor.id, { items: [items[0], items[0]] })).rejects.toMatchObject({ status: 400 });
    const unknown = [await standard("unknown:1"), await standard("unknown:2")];
    expect((await previewCart(db, "test", actor.id, { items: unknown })).orderCount).toBe(2);
  });
  it("checks ownership, versions, expired previews, and edits between preview and checkout", async () => {
    remote(); const item = await standard();
    await expect(previewCart(db, "test", "other", { items: [item] })).rejects.toMatchObject({ status: 404 });
    await expect(previewCart(db, "test", actor.id, { items: [{ ...item, version: 2 }] })).rejects.toMatchObject({ status: 409 });
    const preview = await previewCart(db, "test", actor.id, { items: [item] });
    await expect(checkoutCart(db, { id: "other", email: "other@example.invalid" }, request(preview.id))).rejects.toMatchObject({ status: 404 });
    await db.update(cartItems).set({ version: 2, quantity: 3 }).where(eq(cartItems.id, item.id));
    await expect(checkoutCart(db, actor, request(preview.id))).rejects.toMatchObject({ code: "CART_CHANGED" });
    const fresh = await previewCart(db, "test", actor.id, { items: [{ ...item, version: 2 }] });
    await db.update(cartPreviews).set({ expiresAt: 1 }).where(eq(cartPreviews.id, fresh.id));
    await expect(checkoutCart(db, actor, request(fresh.id))).rejects.toMatchObject({ code: "CART_PREVIEW_EXPIRED" });
    expect(await orders()).toHaveLength(0);
  });
  it("replays concurrent identical checkout and forbids reusing the id for another preview", async () => {
    remote(); const items = [await standard(), await manual()];
    const preview = await previewCart(db, "test", actor.id, { items }), input = request(preview.id);
    const result = await Promise.all([checkoutCart(db, actor, input), checkoutCart(db, actor, input)]);
    expect(result[0]).toEqual(result[1]); expect(await orders()).toHaveLength(2);
    await db.update(cartPreviews).set({ expiresAt: 1 }).where(eq(cartPreviews.id, preview.id));
    expect(await checkoutCart(db, actor, input)).toEqual(result[0]);
    await expect(checkoutCart(db, actor, { ...input, previewId: crypto.randomUUID() })).rejects.toMatchObject({ code: "CART_CHECKOUT_CONFLICT" });
    await expect(checkoutCart(db, actor, request(preview.id))).rejects.toMatchObject({ status: 409 });
  });
  it("allows only one of two previews for the same selection to commit", async () => {
    remote(); const items = [await standard(), await manual()];
    const previews = await Promise.all([previewCart(db, "test", actor.id, { items }), previewCart(db, "test", actor.id, { items })]);
    const results = await Promise.allSettled(previews.map(p => checkoutCart(db, actor, request(p.id))));
    expect(results.filter(r => r.status === "fulfilled")).toHaveLength(1);
    expect(await orders()).toHaveLength(2);
  });
  it("rolls back orders, bills, cart changes and attachment copies on failure and retries the same request", async () => {
    remote(); const items = [await standard(), await manual()];
    const preview = await previewCart(db, "test", actor.id, { items });
    const photo = await uploadPhoto();
    const input = { ...request(preview.id), remarks: [remarkFor(items[0], "Photo note", [photo.id])] };
    const countCopies = async () => (await bucket.list({ prefix: "purchase-attachments/" })).objects.length;
    const before = await countCopies();
    await db.run(sql`CREATE TRIGGER fail_cart_manual BEFORE INSERT ON procurement_orders WHEN NEW.order_type='manual' BEGIN SELECT RAISE(ABORT,'simulated write failure'); END`);
    try { await expect(checkoutCart(db, actor, input, bucket)).rejects.toThrow(); }
    finally { await db.run(sql`DROP TRIGGER fail_cart_manual`); }
    expect(await orders()).toHaveLength(0);
    expect(await db.select().from(procurementBills).where(eq(procurementBills.customerId, actor.id))).toHaveLength(0);
    expect(await db.select().from(cartCheckouts).where(eq(cartCheckouts.id, input.id))).toHaveLength(0);
    expect(await countCart(db, actor.id)).toEqual({ total: 2, totalQuantity: 5 });
    expect(await countCopies()).toBe(before);
    expect((await checkoutCart(db, actor, input, bucket)).orders).toHaveLength(2);
    expect(await countCopies()).toBe(before + 1);
  });
  it("does not consume stale manual entries already submitted through the legacy endpoint", async () => {
    const item = await manual(), preview = await previewCart(db, "", actor.id, { items: [item] });
    await checkoutManualCart(db, actor, item.id, { version: item.version });
    await expect(checkoutCart(db, actor, request(preview.id))).rejects.toMatchObject({ status: 409 });
    expect(await orders()).toHaveLength(1);
  });
  it("does not create a combined preview when a selected SKU is unavailable", async () => {
    remote(0); const items = [await standard(), await manual()];
    await expect(previewCart(db, "test", actor.id, { items })).rejects.toMatchObject({ code: "OUT_OF_STOCK" });
    expect(await db.select().from(cartPreviews).where(eq(cartPreviews.customerId, actor.id))).toHaveLength(0);
    expect(await orders()).toHaveLength(0);
  });
  it("applies coupons per standard order, excludes manual orders, and atomically reserves uses", async () => {
    remote();
    const id = crypto.randomUUID(), code = `C${id.replaceAll("-", "").slice(0, 12).toUpperCase()}`;
    await db.insert(marketingCoupons).values({ id, name: "Cart coupon", code, enabled: true, from: "2020-01-01", to: "2099-01-01", currency: "USD", kind: "fixed", discountValue: 10, minimumCents: 0, usageLimit: 1, requestHash: id, mutationId: id, createdBy: actor.id, createdAt: Date.now(), updatedAt: Date.now() });
    const items = [await standard("a:1"), await standard("b:1"), await manual()];
    await expect(previewCart(db, "test", actor.id, { items, couponCode: code })).rejects.toMatchObject({ code: "COUPON_UNAVAILABLE" });
    await db.update(marketingCoupons).set({ usageLimit: 2 }).where(eq(marketingCoupons.id, id));
    const preview = await previewCart(db, "test", actor.id, { items, couponCode: code });
    expect(preview.discountCents).toBe(20);
    expect(preview.groups.find(g => g.type === "manual")!.quote.discountCents).toBe(0);
    await db.update(marketingCoupons).set({ usageLimit: 1 }).where(eq(marketingCoupons.id, id));
    const input = request(preview.id);
    await expect(checkoutCart(db, actor, input)).rejects.toMatchObject({ code: "COUPON_UNAVAILABLE" });
    expect(await orders()).toHaveLength(0);
    await db.update(marketingCoupons).set({ usageLimit: 2 }).where(eq(marketingCoupons.id, id));
    await checkoutCart(db, actor, input);
    expect(await db.select().from(purchaseCouponRedemptions).where(eq(purchaseCouponRedemptions.couponId, id))).toHaveLength(2);
    expect((await db.select().from(procurementBills).where(eq(procurementBills.customerId, actor.id))).reduce((n, b) => n + b.totalCents, 0)).toBe(preview.totalCents);
  });
  it("allows only one concurrent checkout to reserve the last coupon use", async () => {
    remote(); const id = crypto.randomUUID(), code = `C${id.replaceAll("-", "").slice(0, 12).toUpperCase()}`;
    await db.insert(marketingCoupons).values({ id, name: "Last use", code, enabled: true, from: "2020-01-01", to: "2099-01-01", currency: "USD", kind: "fixed", discountValue: 10, minimumCents: 0, usageLimit: 1, requestHash: id, mutationId: id, createdBy: actor.id, createdAt: Date.now(), updatedAt: Date.now() });
    const a = await standard("a:1"), b = await standard("b:1");
    const previews = await Promise.all([a, b].map(item => previewCart(db, "test", actor.id, { items: [item], couponCode: code })));
    const results = await Promise.allSettled(previews.map(preview => checkoutCart(db, actor, request(preview.id))));
    expect(results.filter(r => r.status === "fulfilled")).toHaveLength(1);
    expect(await orders()).toHaveLength(1);
    expect(await db.select().from(purchaseCouponRedemptions).where(eq(purchaseCouponRedemptions.couponId, id))).toHaveLength(1);
    expect(await countCart(db, actor.id)).toEqual({ total: 1, totalQuantity: 2 });
  });
});

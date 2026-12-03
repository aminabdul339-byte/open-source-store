import { afterAll, beforeAll, expect, it, vi } from "vitest";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync, readdirSync } from "node:fs";
import { createDb, type Database } from "./db/client";
import { shipments, user } from "./db/schema";
import { customerShipmentDisplay, customerShipmentMatches, type CustomerShipmentStatus } from "../src/domain/status";
import { listShipments } from "./data";
vi.mock("cloudflare:workers", () => ({ env: {} }));
vi.mock("cloudflare:sockets", () => ({ connect: vi.fn() }));
let mf: Miniflare, db: Database;
beforeAll(async () => {
  mf = new Miniflare(convertV4MiniflareOptions({ workers: [{ name: "shipment-list-test", modules: true, script: "export default {fetch(){return new Response('test')}}", d1Databases: ["DB"] }] }));
  const binding = await mf.getD1Database("DB");
  for (const file of readdirSync("drizzle").filter(f => f.endsWith(".sql")).sort()) {
    await binding.batch(readFileSync(`drizzle/${file}`, "utf8").split(";").map(s => s.replaceAll("--> statement-breakpoint", "").trim()).filter(Boolean).map(s => binding.prepare(s)));
  }
  db = createDb(binding as unknown as D1Database);
  await db.insert(user).values(["matrix", "big", "other", "empty"].map(id => ({ id, email: `${id}@example.invalid`, name: id, memberCode: id, createdAt: new Date(0), updatedAt: new Date(0) })));
  for (const row of [...matrix, ...big, shipment("foreign", "other", 1)]) await db.insert(shipments).values(row);
}, 60000);
afterAll(async () => { await mf?.dispose(); });

const statuses: CustomerShipmentStatus[] = ["CONSOLIDATING", "WAITING_FOR_WEIGHT", "TO_PAY", "READY_TO_SHIP", "SHIPPED", "IN_TRANSIT", "DELIVERED", "CANCELLED"];
const upstream = [null, "", "PENDING", "WAIT_PAYMENT", "WAIT_SHIP", "SHIPPED", "SIGNED", "CANCELLED", "UNKNOWN", " wait_ship "];
function shipment(id: string, userId: string, updatedAt: number, extra: Partial<typeof shipments.$inferInsert> = {}) {
  return { id, publicId: `SHP-${id}`, userId, status: "CONSOLIDATING", createdAt: 1, updatedAt, ...extra };
}
const matrix = statuses.flatMap((status, s) => upstream.flatMap((upstreamStatus, u) => [null, "", "remote"].map((remoteId, r) => {
  const n = s * 100 + u * 10 + r;
  return shipment(`m${n}`, "matrix", n, { status, upstreamStatus, hiobuyShipmentId: remoteId && `${remoteId}-${n}` });
})));
// Equal update times exercise the stable tie-breaker.
const big = Array.from({ length: 120 }, (_, i) => shipment(`b${i}`, "big", 5, { trackingNumber: i === 7 ? "Trk_7%X" : null }));
async function readAll(userId: string, filter: string, q = "") {
  const ids: string[] = [];
  for (let page = 1; ; page++) {
    const result = await listShipments(db, userId, filter, q, page, 50);
    ids.push(...result.items.map(item => item.id));
    if (!result.items.length) return { ids, total: result.total };
  }
}

it("filters every stored status combination exactly like the display rules", async () => {
  for (const filter of ["all", "", "consolidating", "to_pay", "ready_to_ship", "in_transit", "completed", "cancelled", "processing", "payment_received", "shipped", "delivered", "waiting_for_weight", "nonsense"]) {
    const expected = matrix.filter(row => customerShipmentMatches(customerShipmentDisplay({
      status: row.status as CustomerShipmentStatus, upstreamStatus: row.hiobuyShipmentId ? row.upstreamStatus ?? null : null, linked: Boolean(row.hiobuyShipmentId),
    }).key, filter)).sort((a, b) => b.updatedAt - a.updatedAt).map(row => row.id);
    expect(await readAll("matrix", filter), filter).toEqual({ ids: expected, total: expected.length });
  }
}, 30000);
it("pages 120 shipments without repeats or gaps", async () => {
  const { ids, total } = await readAll("big", "all");
  expect(total).toBe(120);
  expect(new Set(ids)).toEqual(new Set(big.map(row => row.id)));
  expect(ids).toHaveLength(120);
  expect(await listShipments(db, "big", "all", "", 2, 10)).toMatchObject({ page: 2, pageSize: 10, total: 120 });
  expect((await listShipments(db, "big", "all", "", 1, 100)).items).toHaveLength(100);
});
it("searches number and tracking literally, ignoring case", async () => {
  expect((await readAll("big", "all", " trk_7% ")).ids).toEqual(["b7"]);
  expect((await readAll("big", "all", "shp-b119")).ids).toEqual(["b119"]);
  expect((await readAll("big", "all", "%")).ids).toEqual(["b7"]);
  expect((await readAll("big", "to_pay", "b119")).total).toBe(0);
});
it("stays within the customer and hides internal fields", async () => {
  expect((await readAll("other", "all")).ids).toEqual(["foreign"]);
  expect(await listShipments(db, "empty", "all", "", 1, 10)).toEqual({ items: [], page: 1, pageSize: 10, total: 0 });
  expect((await listShipments(db, "other", "all", "", 1, 10)).items[0]).not.toHaveProperty("updatedAt");
});

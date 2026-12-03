import { afterAll, beforeAll, expect, it, vi } from "vitest";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync, readdirSync } from "node:fs";
import { createDb, type Database } from "./db/client";
import { charges, notifications, packageExceptions, packages, shipments, user, vasRequests, walletTransactions, wallets } from "./db/schema";
import { ADMIN_SHIPMENT_FILTERS, adminShipmentMatches, adminShipmentStatus, type CustomerShipmentStatus } from "../src/domain/status";
import { adminOverview } from "./admin-overview";
import { getDashboard, loadPackageGraph, loadShipments, navCounts } from "./data";
vi.mock("cloudflare:workers", () => ({ env: {} }));
vi.mock("cloudflare:sockets", () => ({ connect: vi.fn() }));
let mf: Miniflare, db: Database;
beforeAll(async () => {
  mf = new Miniflare(convertV4MiniflareOptions({ workers: [{ name: "summary-test", modules: true, script: "export default {fetch(){return new Response('test')}}", d1Databases: ["DB"] }] }));
  const binding = await mf.getD1Database("DB");
  for (const file of readdirSync("drizzle").filter(f => f.endsWith(".sql")).sort()) {
    await binding.batch(readFileSync(`drizzle/${file}`, "utf8").split(";").map(s => s.replaceAll("--> statement-breakpoint", "").trim()).filter(Boolean).map(s => binding.prepare(s)));
  }
  db = createDb(binding as unknown as D1Database);
  await db.insert(user).values(["mix", "big", "other"].map(id => ({ id, email: `${id}@example.invalid`, name: id, memberCode: id, createdAt: new Date(id === "mix" ? now : 0), updatedAt: new Date(0) })));
  for (const id of ["mix", "big", "other"]) await db.insert(wallets).values({ userId: id, balanceFen: 100, currency: "USD" } as typeof wallets.$inferInsert).onConflictDoNothing();
  for (let i = 0; i < 72; i++) await db.insert(packages).values({
    id: `p${i}`, publicId: `PKG-${i}`, userId: i % 9 === 8 ? "other" : "mix", domesticTrackingNumber: `t${i}`, courier: "test",
    packageStatus: ["RECEIVED", "PENDING", "SHIPPED", "RECEIVED", "DELIVERED", "DISCARDED", "CONSOLIDATED"][i % 7], conditionStatus: i % 5 ? "NORMAL" : "EXCEPTION",
    exceptionStatus: i % 11 ? "NONE" : "ACTION_REQUIRED", vasStatus: i % 4 ? "NONE" : "REQUESTED", lockStatus: i % 3 ? "AVAILABLE" : "LOCKED",
    disposition: i % 13 ? "NONE" : "RETURN_REQUESTED", receivedAt: i % 7 === 1 ? null : now, createdAt: now, updatedAt: i,
  });
  for (const [id, packageId, status] of [["e1", "p5", "OPEN"], ["e2", "p5", "OPEN"], ["e3", "p10", "RESOLVED"]]) await db.insert(packageExceptions).values({ id, packageId, type: "DAMAGED", description: "d", message: "m", status, createdAt: now });
  for (const [id, packageId, status] of [["v1", "p3", "COMPLETED"], ["v2", "p20", "COMPLETED"], ["v3", "p4", "REQUESTED"], ["v4", "p4", "PROCESSING"], ["v5", "p8", "REQUESTED"]]) await db.insert(vasRequests).values({ id, packageId, serviceCode: "1", serviceName: "n", status, estimatedFen: 1, paymentState: "UNPAID", createdAt: now });
  const statuses: CustomerShipmentStatus[] = ["TO_PAY", "READY_TO_SHIP", "SHIPPED", "IN_TRANSIT", "DELIVERED", "CANCELLED", "CONSOLIDATING"];
  for (let i = 0; i < 80; i++) {
    await db.insert(shipments).values({
      id: `s${i}`, publicId: `SHP-${i}`, userId: i % 9 === 8 ? "other" : "mix", status: statuses[i % 7],
      upstreamStatus: [null, "PENDING", "WAIT_PAYMENT", "WAIT_SHIP", "SHIPPED", "SIGNED", "CANCELLED", "ODD"][(i >> 1) % 8],
      hiobuyShipmentId: i % 3 ? `r${i}` : null, hiobuyPaymentStatus: i % 4 ? null : "PAID", createdAt: now, updatedAt: i,
    });
    if (i % 2) await db.insert(charges).values({ id: `c${i}`, shipmentId: `s${i}`, type: "FREIGHT", name: "f", amountFen: 100 + i, currency: "USD", status: i % 3 ? "DUE" : "PAID" });
    if (i % 4 === 1) await db.insert(charges).values({ id: `d${i}`, shipmentId: `s${i}`, type: "FREIGHT", name: "f", amountFen: 7, currency: "USD", status: "PAID" });
  }
  for (const [id, type, amountFen, createdAt] of [["w1", "TOP_UP", 500, now - 1000], ["w2", "TOP_UP", 900, now - 40 * 86400000], ["w3", "SHIPMENT_PAYMENT", -120, now - 1000]] as const)
    await db.insert(walletTransactions).values({ id, userId: "mix", type, amountFen, currency: "USD", balanceBefore: 0, balanceAfter: 0, referenceType: "t", referenceId: id, description: "d", createdAt });
  for (const [id, readAt] of [["n1", null], ["n2", now], ["n3", null]] as const) await db.insert(notifications).values({ id, userId: "mix", type: "t", title: "t", body: "b", readAt, createdAt: now });
}, 60000);
afterAll(async () => { await mf?.dispose(); });
const now = Date.now();
const mix = { id: "mix", name: "mix", email: "mix@example.invalid", memberCode: "mix" } as Parameters<typeof getDashboard>[1];

// Reference results are computed the old way, from fully loaded details.
it("menu counts match the detailed rows", async () => {
  const ships = await loadShipments(db, "mix");
  const result = await navCounts(db, "mix");
  expect(result.unpaidShipments).toBe(ships.filter(item => item.status === "TO_PAY").length);
  expect(result.unpaidShipments).toBeGreaterThan(0);
});
it("member dashboard matches the detailed rows", async () => {
  const pkgs = await loadPackageGraph(db, "mix"), ships = await loadShipments(db, "mix");
  const result = await getDashboard(db, mix);
  expect(result.counts).toEqual({
    toClaim: 0, actionRequired: pkgs.filter(item => item.conditionStatus === "EXCEPTION").length, ready: pkgs.filter(item => item.eligible).length,
    toPay: ships.filter(item => item.status === "TO_PAY").length, inTransit: ships.filter(item => item.status === "IN_TRANSIT" || item.status === "SHIPPED").length, totalPackages: pkgs.length,
  });
  expect(result.counts.ready).toBeGreaterThan(0);
  expect(result.recentPackages).toEqual(pkgs.slice(0, 4).map(({ updatedAt: _u, photos: _p, ...item }) => item));
  expect(result.recentShipments).toEqual(ships.slice(0, 4).map(({ updatedAt: _u, ...item }) => item));
  expect(result.attention.filter(item => item.tone === "danger").map(item => item.body)).toEqual(pkgs.filter(item => item.conditionStatus === "EXCEPTION").map(item => `${item.publicId} · ${item.exception?.type ?? "Action required"}`));
  expect(result.attention.filter(item => item.tone === "info").map(item => item.body)).toEqual(["PKG-20 photos are ready to view."]);
  expect(result.unreadNotifications).toBe(2);
});
it("admin overview matches the detailed rows", async () => {
  const pkgs = await loadPackageGraph(db, null), ships = await loadShipments(db, null);
  const view = (item: typeof ships[number]) => adminShipmentStatus({ hiobuyShipmentId: item.hiobuyShipmentId, upstreamStatus: item.hiobuyStatus, localStatus: item.status });
  const result = await adminOverview(db, now);
  expect(result.users).toEqual({ total: 3, newLast7Days: 1 });
  expect(result.packages.total).toBe(pkgs.length);
  for (const item of result.packages.byStatus) expect(item.count, item.key).toBe(pkgs.filter(pkg => pkg.displayStatus.key === item.key).length);
  expect(result.packages.inWarehouse).toBe(pkgs.filter(pkg => pkg.receivedAt && !["shipped", "delivered", "discarded", "archived"].includes(pkg.displayStatus.key)).length);
  expect(result.shipments.byStatus).toEqual(ADMIN_SHIPMENT_FILTERS.filter(item => item.key !== "all").map(item => ({ ...item, count: ships.filter(ship => adminShipmentMatches(view(ship), item.key)).length })));
  expect(result.shipments.toPayFen).toBe(ships.filter(item => item.status === "TO_PAY").reduce((sum, item) => sum + item.amountFen, 0));
  expect(result.shipments.toPayFen).toBeGreaterThan(0);
  expect(result.wallet).toEqual({ balanceFen: 300, topUpsLast30DaysFen: 500, paymentsLast30DaysFen: 120 });
  expect(result.queues).toMatchObject({
    toReceive: pkgs.filter(pkg => pkg.displayStatus.key === "pending").length, servicesOpen: 2, waitingOnCustomer: pkgs.filter(pkg => pkg.conditionStatus === "EXCEPTION").length,
    toPack: ships.filter(item => ["pending", "local"].includes(view(item).key)).length, toDispatch: ships.filter(item => view(item).key === "wait_ship").length, inTransit: ships.filter(item => view(item).key === "shipped").length,
    hiobuyPaymentsPending: ships.filter(item => item.hiobuyShipmentId && item.hiobuyStatus === "WAIT_PAYMENT" && item.hiobuyPaymentStatus !== "PAID" && ["READY_TO_SHIP", "SHIPPED", "IN_TRANSIT", "DELIVERED"].includes(item.status)).length,
  });
  expect(result.queues.hiobuyPaymentsPending).toBeGreaterThan(0);
});
it("all three work with 120 shipments for one customer", async () => {
  for (let i = 0; i < 120; i++) await db.insert(shipments).values({ id: `b${i}`, publicId: `SHP-B${i}`, userId: "big", status: "TO_PAY", createdAt: 1, updatedAt: 1 });
  expect((await navCounts(db, "big")).unpaidShipments).toBe(120);
  expect((await getDashboard(db, { ...mix, id: "big" })).counts.toPay).toBe(120);
  expect((await adminOverview(db, now)).shipments.total).toBe(200);
}, 30000);

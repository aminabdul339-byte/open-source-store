import { afterAll, beforeAll, expect, it, vi } from "vitest";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync, readdirSync } from "node:fs";
import { createDb, type Database } from "./db/client";
import { packages, user } from "./db/schema";
import { listPackages, loadPackageGraph } from "./data";
vi.mock("cloudflare:workers", () => ({ env: {} }));
vi.mock("cloudflare:sockets", () => ({ connect: vi.fn() }));
let mf: Miniflare, db: Database;
beforeAll(async () => {
  mf = new Miniflare(convertV4MiniflareOptions({ workers: [{ name: "package-list-test", modules: true, script: "export default {fetch(){return new Response('test')}}", d1Databases: ["DB"] }] }));
  const binding = await mf.getD1Database("DB");
  for (const file of readdirSync("drizzle").filter(f => f.endsWith(".sql")).sort()) {
    await binding.batch(readFileSync(`drizzle/${file}`, "utf8").split(";").map(s => s.replaceAll("--> statement-breakpoint", "").trim()).filter(Boolean).map(s => binding.prepare(s)));
  }
  db = createDb(binding as unknown as D1Database);
  const now = Date.now();
  await db.insert(user).values(["owner", "other", "empty", "big"].map(id => ({ id, email: `${id}@example.invalid`, name: id, memberCode: id, createdAt: new Date(now), updatedAt: new Date(now) })));
  const row = (id: string, userId: string, packageStatus: "RECEIVED" | "PENDING" | "SHIPPED") => ({
    id, publicId: id, userId, domesticTrackingNumber: id, courier: "test", packageStatus, exceptionStatus: "NONE" as const, vasStatus: "NONE" as const,
    lockStatus: "NONE" as const, disposition: "NONE" as const, receivedAt: packageStatus === "RECEIVED" ? now : null, createdAt: now, updatedAt: now,
  });
  const rows = [
    ...Array.from({ length: 60 }, (_, i) => row(`r${i}`, "owner", "RECEIVED")),
    row("pending", "owner", "PENDING"), row("shipped", "owner", "SHIPPED"), row("foreign", "other", "RECEIVED"),
    ...Array.from({ length: 120 }, (_, i) => row(`b${i}`, "big", "RECEIVED")),
  ];
  for (const value of rows) await db.insert(packages).values(value);
}, 60000);
afterAll(async () => { await mf?.dispose(); });
it("returns every received package of the customer with all", async () => {
  const result = await listPackages(db, "owner", "received", "", 3, 10, true);
  expect(result).toMatchObject({ page: 1, pageSize: 60, total: 60 });
  expect(new Set(result.items.map(item => item.id))).toEqual(new Set(Array.from({ length: 60 }, (_, i) => `r${i}`)));
});
it("keeps pagination without all", async () => {
  const result = await listPackages(db, "owner", "received", "", 2, 50);
  expect(result).toMatchObject({ page: 2, pageSize: 50, total: 60 });
  expect(result.items).toHaveLength(10);
});
it("handles an empty warehouse and rejects other statuses", async () => {
  expect(await listPackages(db, "empty", "received", "", 1, 20, true)).toEqual({ items: [], page: 1, pageSize: 1, total: 0 });
  for (const status of ["all", "", "shipped"]) await expect(listPackages(db, "owner", status, "", 1, 20, true)).rejects.toMatchObject({ code: "VALIDATION_ERROR" });
});
it("supports customers with more packages than the D1 bound-parameter limit", async () => {
  expect((await listPackages(db, "big", "received", "", 1, 20, true)).items).toHaveLength(120);
});
it("reads only received packages from the database, and every status otherwise", async () => {
  const received = await loadPackageGraph(db, "owner", undefined, "RECEIVED");
  expect(received).toHaveLength(60);
  expect(received.every(item => item.packageStatus === "RECEIVED" && item.ownerId === "owner")).toBe(true);
  expect((await listPackages(db, "owner", "all", "", 1, 50)).total).toBe(62);
  expect((await listPackages(db, "owner", "received", "r59", 1, 50)).items.map(item => item.id)).toEqual(["r59"]);
});

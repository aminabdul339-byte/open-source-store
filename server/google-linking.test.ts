import { afterAll, beforeAll, expect, it, vi } from "vitest";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync, readdirSync } from "node:fs";
import { betterAuth } from "better-auth";
import { drizzleAdapter } from "@better-auth/drizzle-adapter";
import { twoFactor } from "better-auth/plugins";
import { and, eq } from "drizzle-orm";
import { createDb, type Database } from "./db/client";
import { account, authSchema, session, staffMembers, user } from "./db/schema";
import { accountLinking, assertGoogleLinkAllowed } from "./google-linking";

vi.mock("cloudflare:workers", () => ({ env: {} }));
vi.mock("cloudflare:sockets", () => ({ connect: vi.fn() }));

let mf: Miniflare, db: Database, auth: ReturnType<typeof makeAuth>;
let profile = { id: "", email: "", emailVerified: true };
const password = "test-password-only-123", origin = "http://localhost:5173";

function makeAuth(database: Database) {
  return betterAuth({
    baseURL: origin, secret: "isolated-google-linking-test-secret-not-production",
    database: drizzleAdapter(database, { provider: "sqlite", schema: authSchema }),
    plugins: [twoFactor()],
    emailAndPassword: { enabled: true },
    socialProviders: { google: { clientId: "test", clientSecret: "test", verifyIdToken: async () => true, getUserInfo: async () => ({ user: { ...profile, name: "Google user" }, data: { sub: profile.id, email: profile.email, email_verified: profile.emailVerified, name: "Google user" } }) as never } },
    account: { accountLinking },
    user: { additionalFields: { memberCode: { type: "string", input: false }, status: { type: "string", input: false, defaultValue: "active" } } },
    databaseHooks: {
      user: { create: { before: async () => ({ data: { memberCode: `TEST-${crypto.randomUUID()}`, status: "active" } }) } },
      account: { create: { before: async record => { await assertGoogleLinkAllowed(database, record); } } },
    },
    rateLimit: { enabled: false },
  });
}
const post = (path: string, body: unknown) => auth.handler(new Request(`${origin}/api/auth${path}`, { method: "POST", headers: { "content-type": "application/json", origin }, body: JSON.stringify(body) }));
async function existing(emailVerified = true) {
  const email = `link-${crypto.randomUUID()}@example.invalid`;
  expect((await post("/sign-up/email", { email, password, name: "Existing" })).status).toBe(200);
  await db.update(user).set({ emailVerified }).where(eq(user.email, email));
  const [row] = await db.select().from(user).where(eq(user.email, email));
  await db.delete(session).where(eq(session.userId, row.id));
  return row;
}
function google(email: string, emailVerified = true) {
  profile = { id: `g-${email}`, email, emailVerified };
  return post("/sign-in/social", { provider: "google", idToken: { token: "test" } });
}
const links = (userId: string) => db.select().from(account).where(and(eq(account.userId, userId), eq(account.providerId, "google")));
const sessions = (userId: string) => db.select().from(session).where(eq(session.userId, userId));

beforeAll(async () => {
  mf = new Miniflare(convertV4MiniflareOptions({ workers: [{ name: "google-linking-test", modules: true, script: "export default { fetch() { return new Response('test'); } }", d1Databases: ["DB"] }] }));
  const binding = await mf.getD1Database("DB");
  for (const file of readdirSync("drizzle").filter(f => f.endsWith(".sql")).sort()) {
    const statements = readFileSync(`drizzle/${file}`, "utf8").split(";").map(s => s.replaceAll("--> statement-breakpoint", "").trim()).filter(Boolean);
    await binding.batch(statements.map(s => binding.prepare(s)));
  }
  db = createDb(binding as unknown as D1Database); auth = makeAuth(db);
}, 30000);
afterAll(async () => { await mf?.dispose(); });

it("links Google once to the verified account, keeping the account and its password", async () => {
  const row = await existing();
  for (let i = 0; i < 2; i++) expect((await google(row.email)).status).toBe(200);
  expect(await links(row.id)).toHaveLength(1);
  const [after] = await db.select().from(user).where(eq(user.email, row.email));
  expect(after).toMatchObject({ id: row.id, memberCode: row.memberCode });
  expect((await post("/sign-in/email", { email: row.email, password })).status).toBe(200);
});
it("creates a new account for an unknown email", async () => {
  const email = `new-${crypto.randomUUID()}@example.invalid`;
  expect((await google(email)).status).toBe(200);
  const [row] = await db.select().from(user).where(eq(user.email, email));
  expect(await links(row.id)).toHaveLength(1);
});
it.each([["local email unverified", false, true], ["Google email unverified", true, false]])("refuses to link when %s", async (_name, local, remote) => {
  const row = await existing(local);
  expect((await google(row.email, remote)).status).toBeGreaterThanOrEqual(400);
  expect(await links(row.id)).toHaveLength(0);
  expect(await sessions(row.id)).toHaveLength(0);
});
it.each(["active", "disabled", "two-factor"])("refuses to link a protected account (%s)", async kind => {
  const row = await existing();
  if (kind === "two-factor") await db.update(user).set({ twoFactorEnabled: true }).where(eq(user.id, row.id));
  else await db.insert(staffMembers).values({ userId: row.id, role: "admin", status: kind, createdAt: 1, updatedAt: 1 });
  const response = await google(row.email);
  expect(response.status).toBe(403);
  expect(await response.json()).toMatchObject({ code: "account_not_linked" });
  expect(await links(row.id)).toHaveLength(0);
  expect(await sessions(row.id)).toHaveLength(0);
});

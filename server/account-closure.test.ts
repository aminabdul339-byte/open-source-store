import { afterAll, beforeAll, describe, expect, it, vi } from "vitest";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync, readdirSync } from "node:fs";
import { betterAuth } from "better-auth";
import { drizzleAdapter } from "@better-auth/drizzle-adapter";
import { twoFactor } from "better-auth/plugins";
import { and, eq } from "drizzle-orm";
import { createDb, type Database } from "./db/client";
import { account, authSchema, emailChangeCodes, session, staffMembers, user, wallets } from "./db/schema";
import { clientAuthPlugins, clientRequest, requireCustomerSession } from "./client-api/access";
import { assertSessionAllowed, closeAccount } from "./account-closure";
import { sendCurrentEmailCode } from "./email-change";
import { sha256 } from "./platform";

vi.mock("cloudflare:workers", () => ({ env: {} }));
vi.mock("cloudflare:sockets", () => ({ connect: vi.fn() }));

const SECRET = "isolated-account-closure-test-secret-not-a-production-key";
const env = { BETTER_AUTH_SECRET: SECRET };
const password = "test-password-only-123";
let mf: Miniflare, db: Database, auth: ReturnType<typeof makeAuth>;

function makeAuth(database: Database) {
  return betterAuth({
    baseURL: "http://localhost:5173", secret: SECRET,
    database: drizzleAdapter(database, { provider: "sqlite", schema: authSchema }),
    plugins: [...clientAuthPlugins(), twoFactor()],
    emailAndPassword: { enabled: true, requireEmailVerification: false },
    user: { additionalFields: { memberCode: { type: "string", input: false }, status: { type: "string", input: false, defaultValue: "active" } } },
    databaseHooks: {
      user: { create: { before: async () => ({ data: { memberCode: `TEST-${crypto.randomUUID()}`, status: "active" } }) } },
      session: { create: { before: async (record) => { await assertSessionAllowed(database, record.userId); } } },
    },
    rateLimit: { enabled: false },
  });
}
async function authRequest(path: string, body: unknown) {
  return auth.handler(clientRequest(new Request(`http://localhost:5173/api/auth${path}`, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) })));
}
let counter = 0;
async function makeUser() {
  const email = `closure-${++counter}@example.invalid`;
  expect((await authRequest("/sign-up/email", { email, password, name: "Closure test" })).status).toBe(200);
  const id = (await db.select().from(user).where(eq(user.email, email)))[0].id;
  return { id, email };
}
async function googleOnly() {
  const made = await makeUser();
  await db.delete(account).where(and(eq(account.userId, made.id), eq(account.providerId, "credential")));
  await db.insert(account).values({ id: crypto.randomUUID(), accountId: `g-${made.id}`, providerId: "google", userId: made.id, createdAt: new Date(), updatedAt: new Date() });
  return made;
}
async function issueCode(userId: string, purpose: "email_change" | "close_account", code: string) {
  await db.insert(emailChangeCodes).values({ id: crypto.randomUUID(), userId, codeHash: await sha256(`${SECRET}:${code}`), purpose, expiresAt: Date.now() + 600000, createdAt: Date.now(), usedAt: null });
}
const status = async (id: string) => (await db.select({ status: user.status, closedAt: user.closedAt }).from(user).where(eq(user.id, id)))[0];
const sessions = async (id: string) => (await db.select().from(session).where(eq(session.userId, id))).length;

beforeAll(async () => {
  mf = new Miniflare(convertV4MiniflareOptions({ workers: [{ name: "closure-test", modules: true, script: "export default { fetch() { return new Response('test'); } }", d1Databases: ["DB"] }] }));
  const binding = await mf.getD1Database("DB");
  for (const file of readdirSync("drizzle").filter(f => f.endsWith(".sql")).sort()) {
    const statements = readFileSync(`drizzle/${file}`, "utf8").split(";").map(s => s.replaceAll("--> statement-breakpoint", "").trim()).filter(Boolean);
    await binding.batch(statements.map(s => binding.prepare(s)));
  }
  db = createDb(binding as unknown as D1Database); auth = makeAuth(db);
}, 30000);
afterAll(async () => { await mf?.dispose(); });

describe("closing a customer account", () => {
  it("closes with the password, deletes sessions, keeps data, and is idempotent", async () => {
    const { id, email } = await makeUser();
    await db.insert(wallets).values({ userId: id, balanceFen: 1234 }).onConflictDoNothing();
    const login = await authRequest("/sign-in/email", { email, password });
    expect(login.status).toBe(200);
    expect(await sessions(id)).toBeGreaterThan(0);
    await expect(closeAccount(db, env, id, { password: "wrong-password-1" })).rejects.toMatchObject({ status: 403 });
    await expect(closeAccount(db, env, id, {})).rejects.toMatchObject({ status: 403 });
    expect((await status(id)).status).toBe("active");
    expect(await sessions(id)).toBeGreaterThan(0);

    await expect(closeAccount(db, env, id, { password })).resolves.toEqual({ ok: true });
    const closed = await status(id);
    expect(closed.status).toBe("closed");
    expect(closed.closedAt).toBeInstanceOf(Date);
    expect(await sessions(id)).toBe(0);
    expect((await db.select().from(wallets).where(eq(wallets.userId, id)))[0].balanceFen).toBe(1234);
    expect((await db.select({ id: user.id }).from(user).where(eq(user.email, email))).length).toBe(1);

    await expect(closeAccount(db, env, id, { password })).resolves.toEqual({ ok: true });
    expect((await status(id)).closedAt?.getTime()).toBe(closed.closedAt?.getTime());
  });

  it("blocks email sign-in afterwards with ACCOUNT_CLOSED and keeps the email taken", async () => {
    const { id, email } = await makeUser();
    await closeAccount(db, env, id, { password });
    const response = await authRequest("/sign-in/email", { email, password });
    expect(response.status).toBeGreaterThanOrEqual(400);
    expect(await response.json()).toMatchObject({ code: "ACCOUNT_CLOSED", message: "This account has been closed" });
    expect(await sessions(id)).toBe(0);
    const again = await authRequest("/sign-up/email", { email, password, name: "Again" });
    expect(again.status).toBeGreaterThanOrEqual(400);
  });

  it("blocks any session creation (social, verification links) through the session hook", async () => {
    const { id } = await makeUser();
    await expect(assertSessionAllowed(db, id)).resolves.toBeUndefined();
    await closeAccount(db, env, id, { password });
    await expect(assertSessionAllowed(db, id)).rejects.toMatchObject({ body: { code: "ACCOUNT_CLOSED", message: "This account has been closed" } });
    await db.update(user).set({ status: "suspended" }).where(eq(user.id, id));
    await expect(assertSessionAllowed(db, id)).rejects.toMatchObject({ body: { code: "ACCOUNT_INACTIVE" } });
  });

  it("rejects an existing session for a closed user in the customer middleware", async () => {
    const { id, email } = await makeUser();
    const login = await authRequest("/sign-in/email", { email, password });
    const token = login.headers.get("set-auth-token")!;
    const headers = clientRequest(new Request("http://localhost:5173/api/me", { headers: { Authorization: `Bearer ${token}` } })).headers;
    expect((await requireCustomerSession(auth, headers)).user.id).toBe(id);
    // Simulate a session that survived (e.g. created before the status change).
    await db.update(user).set({ status: "closed" }).where(eq(user.id, id));
    await expect(requireCustomerSession(auth, headers)).rejects.toMatchObject({ code: "ACCOUNT_CLOSED", status: 403 });
  });

  it("closes a Google-only account with a one-time close_account code", async () => {
    const { id } = await googleOnly();
    await expect(closeAccount(db, env, id, { code: "abc" })).rejects.toMatchObject({ status: 400 });
    await expect(closeAccount(db, env, id, { code: "123456" })).rejects.toMatchObject({ status: 403 });
    await issueCode(id, "email_change", "111111");
    await expect(closeAccount(db, env, id, { code: "111111" })).rejects.toMatchObject({ status: 403 });
    expect((await status(id)).status).toBe("active");
    await issueCode(id, "close_account", "222222");
    await expect(closeAccount(db, env, id, { code: "333333" })).rejects.toMatchObject({ status: 403 });
    await expect(closeAccount(db, env, id, { code: "222222" })).resolves.toEqual({ ok: true });
    expect((await status(id)).status).toBe("closed");
  });

  it("does not let a used close code or a close code for another purpose be replayed", async () => {
    const { id } = await googleOnly();
    await issueCode(id, "close_account", "444444");
    // A close_account code cannot authorise an email change.
    const { assertIdentity } = await import("./email-change");
    await expect(assertIdentity(db, env, id, "", "444444", "email_change")).rejects.toMatchObject({ status: 403 });
    await expect(assertIdentity(db, env, id, "", "444444", "close_account")).resolves.toBeUndefined();
    await expect(assertIdentity(db, env, id, "", "444444", "close_account")).rejects.toMatchObject({ status: 403 });
  });

  it("records the purpose when a challenge is sent", async () => {
    const { id } = await googleOnly();
    await sendCurrentEmailCode(db, env, id, "http://localhost:5173", "close_account");
    const rows = await db.select().from(emailChangeCodes).where(eq(emailChangeCodes.userId, id));
    expect(rows.map(row => row.purpose)).toEqual(["close_account"]);
  });

  it("refuses team accounts with 409", async () => {
    const { id } = await makeUser();
    await db.insert(staffMembers).values({ userId: id, role: "owner", status: "active", createdAt: Date.now(), updatedAt: Date.now() });
    await expect(closeAccount(db, env, id, { password })).rejects.toMatchObject({ status: 409 });
    expect((await status(id)).status).toBe("active");
  });
});

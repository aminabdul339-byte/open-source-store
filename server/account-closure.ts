import { and, eq } from "drizzle-orm";
import { APIError } from "better-auth/api";
import type { Database } from "./db/client";
import { session, staffMembers, user } from "./db/schema";
import { AppError } from "./errors";
import { assertIdentity } from "./email-change";
import type { BusinessEnv } from "../src/domain/business";

type MailEnv = BusinessEnv & { BETTER_AUTH_SECRET: string };

export const ACCOUNT_CLOSED_CODE = "ACCOUNT_CLOSED";
export const ACCOUNT_CLOSED_MESSAGE = "This account has been closed";

/**
 * Customer self-service closure. Only the account row changes: orders, wallet ledger, addresses and every
 * other record stay in place. The status flip and the session purge are one D1 batch, so a closed account
 * can never keep a live session and an open one never loses sessions without the status change.
 */
export async function closeAccount(db: Database, env: MailEnv, userId: string, input: { password?: string; code?: string }) {
  const current = (await db.select({ id: user.id, status: user.status }).from(user).where(eq(user.id, userId)).limit(1))[0];
  if (!current) throw new AppError("NOT_FOUND", "Account not found.", 404);
  if (current.status === "closed") {
    await db.delete(session).where(eq(session.userId, userId));
    return { ok: true as const };
  }
  const staff = (await db.select({ id: staffMembers.userId }).from(staffMembers).where(eq(staffMembers.userId, userId)).limit(1))[0];
  if (staff) throw new AppError("INVALID_STATE", "Team accounts cannot be closed here. Ask an owner to remove your team access first.", 409);
  await assertIdentity(db, env, userId, input.password ?? "", input.code ?? "", "close_account");
  const now = new Date();
  await db.batch([
    db.update(user).set({ status: "closed", closedAt: now, updatedAt: now }).where(and(eq(user.id, userId), eq(user.status, "active"))),
    db.delete(session).where(eq(session.userId, userId)),
  ]);
  return { ok: true as const };
}

/** Better Auth `session.create.before` guard: no sign-in path (password, Google, verification link) may open a session for a non-active user. */
export async function assertSessionAllowed(db: Database, userId: string) {
  const row = (await db.select({ status: user.status }).from(user).where(eq(user.id, userId)).limit(1))[0];
  if (row && row.status !== "active") {
    throw APIError.from("FORBIDDEN", {
      message: row.status === "closed" ? ACCOUNT_CLOSED_MESSAGE : "This account is not active.",
      code: row.status === "closed" ? ACCOUNT_CLOSED_CODE : "ACCOUNT_INACTIVE",
    });
  }
}

import { eq } from "drizzle-orm";
import { APIError } from "better-auth/api";
import type { Database } from "./db/client";
import { staffMembers, user } from "./db/schema";

/** Google links to an existing account only when both sides verified the same email. */
export const accountLinking = { enabled: true, requireLocalEmailVerified: true, allowUnlinkingAll: false } as const;

/**
 * Better Auth `account.create.before` guard. Social sign-in skips the two-factor challenge, so Google
 * must not be attached to team accounts or to accounts that use two-factor authentication.
 */
export async function assertGoogleLinkAllowed(db: Database, record: { providerId: string; userId: string }) {
  if (record.providerId !== "google") return;
  const [row] = await db.select({ twoFactor: user.twoFactorEnabled, staffId: staffMembers.userId }).from(user)
    .leftJoin(staffMembers, eq(staffMembers.userId, user.id)).where(eq(user.id, record.userId)).limit(1);
  if (row?.staffId || row?.twoFactor) {
    throw APIError.from("FORBIDDEN", { message: "Sign in with your email and password.", code: "account_not_linked" });
  }
}

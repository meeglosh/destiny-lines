// Verify Apple-signed transactions and bind access to the authenticated app account.
import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";

import { verifyAppleTransaction } from "../lib/appleTransaction.ts";

export async function verifySubscription(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  let jws: unknown;
  try {
    ({ jws } = await req.json() as Record<string, unknown>);
  } catch {
    return json({ code: "bad_request" }, 400);
  }
  if (typeof jws !== "string") return json({ code: "bad_request" }, 400);

  const transaction = verifyAppleTransaction(jws);
  if (!transaction) return json({ code: "invalid_transaction" }, 422);

  if (typeof transaction.appAccountToken !== "string" || transaction.appAccountToken.toLowerCase() !== user.id.toLowerCase()) {
    return json({ code: "account_mismatch" }, 422);
  }

  const productId = transaction.productId as string | undefined;
  const expiresDate = transaction.expiresDate as number | undefined;
  const originalTransactionId = transaction.originalTransactionId as string | undefined;
  const offerType = transaction.offerType as number | undefined;
  const revocationDate = transaction.revocationDate as number | undefined;

  if (!productId) {
    return json({ code: "unknown_product" }, 422);
  }

  const active = !revocationDate && typeof expiresDate === "number" && expiresDate > Date.now();
  const status = !active ? "expired" : offerType === 1 ? "trial" : "active";
  const expiresAt = expiresDate ? new Date(expiresDate).toISOString() : null;

  const sql = db(env);

  // Keep the subscription claim atomic. The verified appAccountToken above must
  // match this account before any entitlement is updated.
  await sql.transaction([
    sql`
      update profiles
      set original_transaction_id = null,
          subscription_status = 'none',
          subscription_expires_at = null
      where original_transaction_id = ${originalTransactionId ?? null}
        and id <> ${user.id}
    `,
    sql`
      update profiles
      set subscription_status = ${status},
          subscription_expires_at = ${expiresAt},
          original_transaction_id = ${originalTransactionId ?? null}
      where id = ${user.id}
    `,
  ]);

  return json({ status });
}

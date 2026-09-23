// request-upload (CLAUDE.md §6.4): authenticated users get a presigned PUT slot.
// Rate limit: 5 upload URLs per user per hour; moderation cooldown enforced here.
import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";
import { presignR2, r2ConfigFromEnv } from "../lib/r2.ts";

export async function requestUpload(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  const sql = db(env);

  // Moderation cooldown (§6.2 abuse handling).
  const profiles = await sql`
    select cooldown_until from profiles where id = ${user.id}
  ` as { cooldown_until: string | null }[];

  const cooldown = profiles[0]?.cooldown_until;
  if (cooldown && new Date(cooldown) > new Date()) {
    return json(
      { code: "cooldown", message: "The spirits need a rest. Return a little later." },
      429,
    );
  }

  // Rate limit: 5 slots per rolling hour, counted via the 'device' gate markers
  // written at slot issuance.
  //
  // `outcome = 'passed'` is load-bearing. Since 2026-09-23 the client also writes
  // device/*rejected* rows for Gate 1 misses (see routes/gate1Rejected.ts). Counting
  // those here would let five failed framing attempts exhaust the hourly allowance and
  // lock the user out, which is exactly what §6.2 forbids: a rejection must never cost
  // the user anything.
  const counts = await sql`
    select count(*)::int as count
    from moderation_events
    where user_id = ${user.id}
      and gate = 'device'
      and outcome = 'passed'
      and created_at >= now() - interval '1 hour'
  ` as { count: number }[];

  if ((counts[0]?.count ?? 0) >= 5) {
    return json(
      { code: "rate_limited", message: "So many futures, so fast! Give the crystal an hour." },
      429,
    );
  }

  // Record slot issuance (the client already passed Gate 1 on-device to get here).
  await sql`
    insert into moderation_events (user_id, gate, outcome)
    values (${user.id}, 'device', 'passed')
  `;

  const objectKey = `palms/${user.id}/${crypto.randomUUID()}.jpg`;
  const uploadURL = await presignR2(r2ConfigFromEnv(env), "PUT", objectKey, 300);

  return json({ uploadURL, objectKey });
}

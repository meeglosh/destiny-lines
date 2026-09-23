// POST /gate1-rejected — record an on-device Gate 1 miss.
//
// Gate 1 runs on the phone and rejects before anything is uploaded (§6.2), which is the
// point: non-hands never leave the device. The side effect was that Gate 1 was the only
// gate producing no `moderation_events` row at all, so its rejection rate was invisible
// and a user reporting "my palm was rejected" could not be traced to a cause.
//
// This endpoint closes that. It carries no image and no object key — only the verdict and
// the confidence the detector reported, so a rejection's distance from the threshold is
// recoverable (§6.2a). §6.1.4 still holds: nothing here touches an image or a URL.
import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";

// Telemetry must not become a write amplifier. A client looping on a failing camera
// should stop costing rows well before it costs money.
const MAX_PER_HOUR = 30;

export async function gate1Rejected(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  let confidence: number | null = null;
  try {
    const body = await req.json() as { confidence?: unknown };
    if (typeof body.confidence === "number" && Number.isFinite(body.confidence)) {
      confidence = Math.min(1, Math.max(0, body.confidence));
    }
  } catch {
    // A malformed body is not worth failing over; the verdict itself is the signal.
  }

  const sql = db(env);
  const counts = await sql`
    select count(*)::int as count
    from moderation_events
    where user_id = ${user.id}
      and gate = 'device'
      and outcome = 'rejected'
      and created_at >= now() - interval '1 hour'
  ` as { count: number }[];

  // Over the cap, accept and drop. The client is fire-and-forget and must not be given
  // an error to surface — this is instrumentation, never part of the user's flow.
  if ((counts[0]?.count ?? 0) < MAX_PER_HOUR) {
    await sql`
      insert into moderation_events (user_id, gate, outcome, reason, confidence)
      values (${user.id}, 'device', 'rejected', 'no_hand', ${confidence})
    `;
  }

  return json({ status: "recorded" });
}

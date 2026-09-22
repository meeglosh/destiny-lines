// GET /readings — the caller's readings, newest first.
//
// New in the Cloudflare/Neon stack. Under Supabase the iOS client queried the
// `readings` table directly with the anon key and RLS scoped the rows. The client no
// longer holds a database credential, so the filter moves here, to the JWT subject.
import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";

export async function listReadings(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  // `created_at` is formatted in SQL rather than left to the driver's type parsing, so
  // the wire format is ISO-8601 with a Z suffix whatever the driver decides to do with
  // timestamptz. The iOS decoder parses exactly this.
  const rows = await db(env)`
    select id,
           to_char(created_at at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') as created_at,
           tier,
           content
    from readings
    where user_id = ${user.id}
    order by created_at desc
  `;

  return json({ readings: rows });
}

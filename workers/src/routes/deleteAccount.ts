// delete-account: removes the profile row; readings, usage_events and
// moderation_events cascade via foreign keys (§8). Settings -> Delete Account calls this.
//
// Simpler than the Supabase version, which had to delete the `auth.users` row through
// the admin API and let the cascade reach `profiles`. `profiles` is now the root.
import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";

export async function deleteAccount(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  try {
    // Remove jobs first so an in-flight synthesis cannot commit new saved audio.
    // The request is idempotent: an R2 failure can be retried with the same session.
    await db(env)`delete from profiles where id = ${user.id}`;
    if (env.NARRATIONS) {
      let cursor: string | undefined;
      do {
        const page = await env.NARRATIONS.list({ prefix: `narration/${user.id}/`, cursor });
        if (page.objects.length) await env.NARRATIONS.delete(page.objects.map(object => object.key));
        cursor = page.truncated ? page.cursor : undefined;
      } while (cursor);
    }
  } catch (error) {
    console.error("delete-account failed:", error instanceof Error ? error.message : "unknown");
    return json({ code: "server_error" }, 500);
  }

  return json({ status: "deleted" });
}

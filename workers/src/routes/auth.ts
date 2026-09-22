// POST /auth/anonymous  -> mint a new anonymous identity (first launch)
// POST /auth/token      -> exchange {userId, deviceSecret} for a fresh session token
import { createAnonymousUser, tokenForDevice } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export async function anonymous(_req: Request, env: Env): Promise<Response> {
  const identity = await createAnonymousUser(env, db(env));
  return json(identity);
}

export async function token(req: Request, env: Env): Promise<Response> {
  let userId: unknown;
  let deviceSecret: unknown;
  try {
    ({ userId, deviceSecret } = await req.json() as Record<string, unknown>);
  } catch {
    return json({ code: "bad_request" }, 400);
  }

  // Shape-check the id before it reaches Postgres: a non-uuid would raise a type error
  // rather than returning "no such user".
  if (typeof userId !== "string" || !UUID.test(userId) || typeof deviceSecret !== "string") {
    return json({ code: "bad_request" }, 400);
  }

  const issued = await tokenForDevice(env, db(env), userId, deviceSecret);
  // One generic failure for both "no such profile" and "wrong secret" — distinguishing
  // them would confirm which user ids exist.
  if (!issued) return json({ code: "unauthenticated" }, 401);

  return json({ accessToken: issued.token, expiresIn: issued.expiresIn });
}

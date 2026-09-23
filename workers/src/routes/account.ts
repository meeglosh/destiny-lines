// POST /auth/signup   — create an email account
// POST /auth/signin   — sign in to one
// GET  /me            — the caller's tier and remaining free readings
//
// Signup and signin return the same `{userId, deviceSecret, accessToken}` shape as
// /auth/anonymous, so all three share one session model and one token-exchange path
// (/auth/token). The client stores {userId, deviceSecret} in the Keychain either way and
// does not care how the session began.
import { issueToken } from "../lib/auth.ts";
import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";
import { hashPassword, verifyPassword } from "../lib/password.ts";

const MIN_PASSWORD = 8;

/// Deliberately permissive: the server should reject what it cannot deliver mail to, not
/// adjudicate the grammar of addresses. Anything stricter rejects valid addresses.
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const encoder = new TextEncoder();

async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(input));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function newSessionSecret(): string {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

interface Credentials {
  email: string;
  password: string;
}

async function readCredentials(req: Request): Promise<Credentials | null> {
  try {
    const body = await req.json() as Record<string, unknown>;
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const password = typeof body.password === "string" ? body.password : "";
    if (!EMAIL.test(email) || password.length < MIN_PASSWORD) return null;
    return { email, password };
  } catch {
    return null;
  }
}

export async function signUp(req: Request, env: Env): Promise<Response> {
  const credentials = await readCredentials(req);
  if (!credentials) {
    return json({
      code: "bad_request",
      message: `Enter a valid email and a password of at least ${MIN_PASSWORD} characters.`,
    }, 400);
  }

  const sql = db(env);
  const existing = await sql`
    select id from profiles where lower(email) = ${credentials.email}
  ` as { id: string }[];
  if (existing.length > 0) {
    return json({ code: "email_taken", message: "That email already has an account." }, 409);
  }

  const secret = newSessionSecret();
  const rows = await sql`
    insert into profiles (device_secret_hash, email, password_hash)
    values (
      ${await sha256Hex(secret)},
      ${credentials.email},
      ${await hashPassword(credentials.password)}
    )
    returning id
  ` as { id: string }[];

  const userId = rows[0].id;
  const { token, expiresIn } = await issueToken(env, userId);
  return json({ userId, deviceSecret: secret, accessToken: token, expiresIn });
}

export async function signIn(req: Request, env: Env): Promise<Response> {
  const credentials = await readCredentials(req);
  // One generic failure for malformed input and for wrong credentials alike, so this
  // cannot be used to discover which emails have accounts.
  const rejection = json(
    { code: "invalid_credentials", message: "That email and password do not match." },
    401,
  );
  if (!credentials) return rejection;

  const sql = db(env);
  const rows = await sql`
    select id, password_hash from profiles where lower(email) = ${credentials.email}
  ` as { id: string; password_hash: string | null }[];

  const profile = rows[0];
  if (!profile?.password_hash) return rejection;
  if (!await verifyPassword(credentials.password, profile.password_hash)) return rejection;

  // Rotate the session secret on every sign-in, so an old Keychain entry from a device
  // the user has signed out of stops working.
  const secret = newSessionSecret();
  await sql`
    update profiles set device_secret_hash = ${await sha256Hex(secret)} where id = ${profile.id}
  `;

  const { token, expiresIn } = await issueToken(env, profile.id);
  return json({ userId: profile.id, deviceSecret: secret, accessToken: token, expiresIn });
}

/// The home screen's readings meter. Free users see what is left of the free allowance;
/// subscribers are unlimited, subject only to the §7.5 fair-use ceiling, so no count is
/// meaningful for them and the client renders an unlimited state instead.
export async function me(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  const rows = await db(env)`
    select email, free_readings_used, subscription_status, subscription_expires_at
    from profiles where id = ${user.id}
  ` as {
    email: string | null;
    free_readings_used: number;
    subscription_status: string;
    subscription_expires_at: string | null;
  }[];

  const profile = rows[0];
  if (!profile) return json({ code: "no_profile" }, 403);

  const subscribed = (profile.subscription_status === "active" ||
    profile.subscription_status === "trial") &&
    (!profile.subscription_expires_at ||
      new Date(profile.subscription_expires_at) > new Date());

  // Kept in step with analyze-palm's FREE_TIER_CEILING, which is the value actually
  // enforced. A meter that disagrees with the server would be worse than no meter.
  const freeLimit = FREE_TIER_CEILING;

  return json({
    email: profile.email,
    subscribed,
    subscriptionStatus: profile.subscription_status,
    freeReadingsUsed: profile.free_readings_used,
    freeReadingsLimit: freeLimit,
    freeReadingsRemaining: Math.max(0, freeLimit - profile.free_readings_used),
  });
}

// TEMPORARY, TESTFLIGHT BETA ONLY — mirrors analyze-palm's override. Revert both to 1
// before public launch (CLAUDE.md §6.5).
const FREE_TIER_CEILING = 20;

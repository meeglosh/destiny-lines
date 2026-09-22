// Anonymous identity and session tokens (CLAUDE.md §3: anonymous sign-in on first launch).
//
// Replaces Supabase Auth. The model is deliberately the smallest thing that satisfies
// the spec, because anonymous-only is the simplest auth case there is:
//
//   first launch   device calls /auth/anonymous -> server mints a profile row and a
//                  256-bit device secret, returns both plus a session token. The device
//                  stores {userId, deviceSecret} in the iOS Keychain.
//   later launches device calls /auth/token with that pair -> a fresh session token.
//
// Only the SHA-256 of the device secret is stored, so a database leak cannot be replayed
// as a login. Session tokens are short-lived HS256 JWTs; the device secret is the
// long-lived credential and never leaves the Keychain except to mint a token.
import type { Env } from "./env.ts";
import type { Sql } from "./db.ts";

const TOKEN_TTL_SECONDS = 3600;

// ------------------------------------------------------------------ encoding

const encoder = new TextEncoder();

function b64urlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function b64urlDecode(s: string): Uint8Array {
  s = s.replace(/-/g, "+").replace(/_/g, "/");
  while (s.length % 4) s += "=";
  return Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
}

function b64urlEncodeString(s: string): string {
  return b64urlEncode(encoder.encode(s));
}

async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(input));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

/// Length-independent comparison, so a mismatched hash cannot be narrowed by timing.
function constantTimeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// ------------------------------------------------------------------ JWT (HS256)

async function signingKey(secret: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign", "verify"],
  );
}

export async function issueToken(env: Env, userId: string): Promise<{ token: string; expiresIn: number }> {
  const now = Math.floor(Date.now() / 1000);
  const header = b64urlEncodeString(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const payload = b64urlEncodeString(JSON.stringify({
    sub: userId,
    iat: now,
    exp: now + TOKEN_TTL_SECONDS,
  }));
  const body = `${header}.${payload}`;
  const signature = await crypto.subtle.sign("HMAC", await signingKey(env.JWT_SECRET), encoder.encode(body));
  return {
    token: `${body}.${b64urlEncode(new Uint8Array(signature))}`,
    expiresIn: TOKEN_TTL_SECONDS,
  };
}

async function verifyToken(env: Env, token: string): Promise<string | null> {
  const parts = token.split(".");
  if (parts.length !== 3) return null;
  const [header, payload, signature] = parts;

  const valid = await crypto.subtle.verify(
    "HMAC",
    await signingKey(env.JWT_SECRET),
    b64urlDecode(signature),
    encoder.encode(`${header}.${payload}`),
  );
  if (!valid) return null;

  try {
    const claims = JSON.parse(new TextDecoder().decode(b64urlDecode(payload)));
    if (typeof claims.exp !== "number" || claims.exp <= Math.floor(Date.now() / 1000)) return null;
    if (typeof claims.sub !== "string") return null;
    return claims.sub;
  } catch {
    return null;
  }
}

/// Resolve the caller from the Authorization header. Returns null when unauthenticated.
export async function userFromRequest(req: Request, env: Env): Promise<{ id: string } | null> {
  const header = req.headers.get("Authorization");
  if (!header?.startsWith("Bearer ")) return null;
  const id = await verifyToken(env, header.slice(7));
  return id ? { id } : null;
}

// ------------------------------------------------------------------ identity

export interface AnonymousIdentity {
  userId: string;
  deviceSecret: string;
  accessToken: string;
  expiresIn: number;
}

/// Mint a new anonymous profile. The device secret is returned exactly once and is
/// unrecoverable afterwards — only its hash is kept.
export async function createAnonymousUser(env: Env, sql: Sql): Promise<AnonymousIdentity> {
  const secretBytes = new Uint8Array(32);
  crypto.getRandomValues(secretBytes);
  const deviceSecret = b64urlEncode(secretBytes);
  const hash = await sha256Hex(deviceSecret);

  const rows = await sql`
    insert into profiles (device_secret_hash)
    values (${hash})
    returning id
  ` as { id: string }[];

  const userId = rows[0].id;
  const { token, expiresIn } = await issueToken(env, userId);
  return { userId, deviceSecret, accessToken: token, expiresIn };
}

/// Exchange a stored {userId, deviceSecret} pair for a fresh session token.
export async function tokenForDevice(
  env: Env,
  sql: Sql,
  userId: string,
  deviceSecret: string,
): Promise<{ token: string; expiresIn: number } | null> {
  const rows = await sql`
    select device_secret_hash from profiles where id = ${userId}
  ` as { device_secret_hash: string }[];
  if (rows.length === 0) return null;

  const presented = await sha256Hex(deviceSecret);
  if (!constantTimeEqual(presented, rows[0].device_secret_hash)) return null;

  return issueToken(env, userId);
}

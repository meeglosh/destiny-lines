// Password hashing for email accounts.
//
// Workers have no bcrypt, scrypt or argon2 — Web Crypto's PBKDF2 is the strongest KDF
// actually available, so that is what this uses, with a per-password random salt.
//
// **Workers caps PBKDF2 at 100,000 iterations per call** ("iteration counts above 100000
// are not supported"), which is below OWASP's 210,000 guidance for PBKDF2-SHA256. The
// cost is reached by chaining rounds instead: each round runs at the cap and feeds its
// output in as the next round's password, so the total work is the sum. Two rounds gives
// 200,000 effective iterations within the platform's limit.
//
// Stored as `totalIterations:saltHex:hashHex`, and verification reads the count out of
// the stored value rather than assuming today's constant — so the cost can be raised
// later without invalidating existing hashes.

/// The platform ceiling, not a tuning choice.
const MAX_ITERATIONS_PER_CALL = 100_000;
const TOTAL_ITERATIONS = 200_000;
const KEY_LENGTH = 32;

const encoder = new TextEncoder();

function toHex(bytes: Uint8Array): string {
  return [...bytes].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function fromHex(hex: string): Uint8Array {
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  return out;
}

async function deriveRound(
  material: BufferSource,
  salt: Uint8Array,
  iterations: number,
): Promise<ArrayBuffer> {
  const key = await crypto.subtle.importKey("raw", material, { name: "PBKDF2" }, false, ["deriveBits"]);
  return crypto.subtle.deriveBits(
    { name: "PBKDF2", salt: salt as BufferSource, iterations, hash: "SHA-256" },
    key,
    KEY_LENGTH * 8,
  );
}

/// Chain rounds of at most `MAX_ITERATIONS_PER_CALL` until `totalIterations` of work has
/// been done, carrying each round's output into the next.
async function derive(password: string, salt: Uint8Array, totalIterations: number): Promise<string> {
  let material: BufferSource = encoder.encode(password);
  let remaining = totalIterations;
  while (remaining > 0) {
    const step = Math.min(remaining, MAX_ITERATIONS_PER_CALL);
    material = await deriveRound(material, salt, step);
    remaining -= step;
  }
  return toHex(new Uint8Array(material as ArrayBuffer));
}

export async function hashPassword(password: string): Promise<string> {
  const salt = new Uint8Array(16);
  crypto.getRandomValues(salt);
  const hash = await derive(password, salt, TOTAL_ITERATIONS);
  return `${TOTAL_ITERATIONS}:${toHex(salt)}:${hash}`;
}

/// Constant-time within the comparison itself. The work factor makes the derivation
/// dominate anyway, so this leaks nothing useful about the stored hash.
export async function verifyPassword(password: string, stored: string): Promise<boolean> {
  const parts = stored.split(":");
  if (parts.length !== 3) return false;
  const iterations = Number(parts[0]);
  if (!Number.isInteger(iterations) || iterations < 1000) return false;

  const computed = await derive(password, fromHex(parts[1]), iterations);
  const expected = parts[2];
  if (computed.length !== expected.length) return false;
  let diff = 0;
  for (let i = 0; i < computed.length; i++) diff |= computed.charCodeAt(i) ^ expected.charCodeAt(i);
  return diff === 0;
}

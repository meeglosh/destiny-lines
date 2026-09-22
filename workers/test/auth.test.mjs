// Session-token tests: the JWT path is the only thing standing between a request and
// another user's readings, so it is worth testing in isolation. Pure Web Crypto, so it
// runs under plain node with no database, no Worker runtime and no secrets.
//
//   npm test
//
// Covers the forgery routes that matter: a token signed with a different key, a swapped
// payload, a swapped signature, an `alg: "none"` downgrade, and expiry.

import { issueToken, userFromRequest } from "../src/lib/auth.ts";

const env = { JWT_SECRET: "test-secret-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" };
const other = { JWT_SECRET: "different-secret-bbbbbbbbbbbbbbbbbbbbbbbb" };
const uid = "11111111-2222-3333-4444-555555555555";

const bearer = (t) => new Request("https://x/", { headers: { Authorization: `Bearer ${t}` } });
let pass = 0, fail = 0;
const check = (name, cond) => { cond ? (pass++, console.log(`  ok   ${name}`)) : (fail++, console.log(`  FAIL ${name}`)); };

const { token, expiresIn } = await issueToken(env, uid);

check("roundtrip returns the subject", (await userFromRequest(bearer(token), env))?.id === uid);
check("ttl is one hour", expiresIn === 3600);
check("token signed with another secret is rejected", (await userFromRequest(bearer(token), other)) === null);

const [h, p, s] = token.split(".");
const tamperedPayload = btoa(JSON.stringify({ sub: "99999999-9999-9999-9999-999999999999", iat: 0, exp: 9e9 }))
  .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
check("payload tampering is rejected", (await userFromRequest(bearer(`${h}.${tamperedPayload}.${s}`), env)) === null);
check("signature tampering is rejected", (await userFromRequest(bearer(`${h}.${p}.${"A".repeat(s.length)}`), env)) === null);

// alg:none downgrade — the verifier must not trust the header's alg field.
const noneHeader = btoa(JSON.stringify({ alg: "none", typ: "JWT" })).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
check("alg:none is rejected", (await userFromRequest(bearer(`${noneHeader}.${p}.`), env)) === null);

const expired = await issueToken(env, uid);
const expiredPayload = btoa(JSON.stringify({ sub: uid, iat: 0, exp: Math.floor(Date.now()/1000) - 10 }))
  .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
check("expired token is rejected", (await userFromRequest(bearer(`${h}.${expiredPayload}.${expired.token.split(".")[2]}`), env)) === null);

check("missing header is rejected", (await userFromRequest(new Request("https://x/"), env)) === null);
check("non-bearer scheme is rejected", (await userFromRequest(new Request("https://x/", { headers: { Authorization: `Basic ${token}` } }), env)) === null);
check("garbage token is rejected", (await userFromRequest(bearer("not.a.jwt"), env)) === null);

console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);

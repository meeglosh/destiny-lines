# Destiny Lines API — setup

The backend is one Cloudflare Worker (`workers/`) against a Neon Postgres database.
It replaces the four Supabase Edge Functions, Supabase Auth, and Supabase Postgres.

## Deployed (22 September 2026)

| | |
|---|---|
| Worker | <https://destiny-lines-api.dry-base-037d.workers.dev> |
| Cloudflare account | GAPCO, `db5999b71924e19f08ef98de6e57677d` |
| Neon project | `snowy-fog-78994004`, branch `production`, Postgres 18, `aws-us-east-2` |
| R2 bucket | `destiny-lines-palms` (same Cloudflare account) |

All seven secrets are set and the schema is applied. The steps below are the
record of how, and what to repeat for a new environment.

---

## 1. Create the Neon project

1. Sign up at <https://neon.com> and create a project. Region: any US East works
   (us-east-2/Ohio is fine) — it only affects the Worker-to-Neon hop, since Workers
   run at the edge and R2 is not region-pinned.

   **Enable the Postgres database only.** Turn every other service off:

   | Service | Setting | Why |
   |---|---|---|
   | Postgres database | on | The database |
   | Object storage | off | Palm photos go to R2, already bound to the Worker |
   | Functions | off | The backend is the Cloudflare Worker |
   | AI gateway | off | `analyze-palm` calls OpenAI directly; an extra hop adds latency and a failure mode |
   | Neon Auth | off | Managed Better Auth — see the note at the end of this file |

2. From the dashboard, copy the **pooled** connection string. It looks like:
   `postgresql://USER:PASSWORD@ep-xxx-pooler.us-east-1.aws.neon.tech/neondb?sslmode=require`
   Use the pooled one, not the direct one — Workers open a connection per request.

Neon's free tier scales to zero after 5 minutes idle and wakes in ~500ms on the next
query. Unlike Supabase's free tier it never needs a manual restore.

## 2. Apply the schema

```bash
psql "$DATABASE_URL" -f db/schema.sql
```

No psql? Paste `db/schema.sql` into the Neon dashboard's SQL Editor.

Verify:
```sql
select table_name from information_schema.tables where table_schema = 'public';
-- moderation_events, profiles, readings, usage_events
```

## 3. Set the Worker secrets

Generate a signing key for session tokens first:

```bash
openssl rand -base64 32
```

Then, from `workers/`:

```bash
npx wrangler secret put DATABASE_URL          # step 1
npx wrangler secret put JWT_SECRET            # the openssl output
npx wrangler secret put OPENAI_API_KEY
npx wrangler secret put R2_ACCOUNT_ID
npx wrangler secret put R2_ACCESS_KEY_ID
npx wrangler secret put R2_SECRET_ACCESS_KEY
npx wrangler secret put R2_BUCKET
```

The R2 values are the ones the retired Supabase functions used — they are still
needed because presigning a URL for the device's PUT and for OpenAI's GET requires
S3 credentials. The bucket *binding* handles only the delete.

Never commit any of these. `JWT_SECRET` is the one to guard hardest: it signs every
session token, so rotating it logs every device out (they re-authenticate silently
from the Keychain, so this is safe to do — it is not destructive).

## 3a. Point wrangler at the right Cloudflare account

**The Worker and the R2 palm bucket must be in the same Cloudflare account** — a
bucket binding cannot cross accounts. The palm bucket is not in the account
wrangler authenticates to by default on this machine
(`info@silverplatteraudio.com`, which holds the unrelated `spastation`/`spasynth`
buckets).

Do **not** fix this with `wrangler logout && wrangler login`: that replaces the
machine-wide credential in `~/Library/Preferences/.wrangler/config/default.toml`
and breaks the other projects using it. Use a scoped API token instead, which
overrides the stored login per invocation.

1. In the Cloudflare dashboard **of the account that owns the palm bucket**, go to
   My Profile -> API Tokens -> Create Token -> Custom token, and grant:
   - Account | Workers Scripts | Edit
   - Account | Workers R2 Storage | Edit
   - Account | Account Settings | Read
2. Write it to `workers/.cf.env` (gitignored, never committed):

   ```
   export CLOUDFLARE_API_TOKEN=...
   export CLOUDFLARE_ACCOUNT_ID=...
   ```

3. Source it before any wrangler command:

   ```bash
   set -a; . ./.cf.env; set +a
   npx wrangler whoami        # should now show the bucket's account
   npx wrangler r2 bucket list
   ```

## 4. Confirm the R2 bucket and its lifecycle rule

`wrangler.toml` binds `bucket_name = "destiny-lines-palms"`. Check the real name:

```bash
npx wrangler r2 bucket list
```

If it differs, fix `wrangler.toml` — the binding is what `analyze-palm`'s `finally`
delete uses, so a wrong name breaks the §6.1 guarantee.

**The lifecycle backstop needs the REST API, not wrangler.** §6.1.2 requires
`palms/` objects to expire after 1 hour, but `wrangler r2 bucket lifecycle add`
only offers `--expire-days`, whose floor is 1 day — 24x too wide. R2's own API
stores the threshold as `maxAge` in *seconds*, so set it directly:

```bash
curl -X PUT "https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/r2/buckets/destiny-lines-palms/lifecycle" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" -H "Content-Type: application/json" \
  -d '{"rules":[{"id":"expire-palms","enabled":true,"conditions":{"prefix":"palms/"},
       "deleteObjectsTransition":{"condition":{"type":"Age","maxAge":3600}}}]}'
```

This was applied on 22 September 2026; the rule had been sitting at 86400s.
Verify with the same URL and `-X GET`. Note that `wrangler r2 bucket lifecycle
list` prints this as "after 1 days" even when it is 3600s, because it rounds to
its own day-granular vocabulary — trust the API, not that output.

## 5. Deploy

```bash
cd workers
npm install
npm run typecheck
npx wrangler deploy
```

Deploy prints the URL, e.g. `https://destiny-lines-api.<subdomain>.workers.dev`.

## 6. Point the app at it

Put that URL in `DestinyLines/Core/Networking/APIConfig.swift` (`baseURL`), then:

```bash
xcodegen generate
xcodebuild -scheme DestinyLines -destination 'platform=iOS Simulator,name=iPhone 17' build
```

## 7. Smoke-test

```bash
BASE=https://destiny-lines-api.<subdomain>.workers.dev

# Mint an anonymous identity.
curl -s -X POST $BASE/auth/anonymous | tee /tmp/identity.json

# Exchange the stored pair for a fresh token.
USER_ID=$(jq -r .userId /tmp/identity.json)
SECRET=$(jq -r .deviceSecret /tmp/identity.json)
curl -s -X POST $BASE/auth/token \
  -H 'Content-Type: application/json' \
  -d "{\"userId\":\"$USER_ID\",\"deviceSecret\":\"$SECRET\"}"

# Authenticated call.
TOKEN=$(jq -r .accessToken /tmp/identity.json)
curl -s $BASE/readings -H "Authorization: Bearer $TOKEN"   # {"readings":[]}

# Upload slot, then PUT to the presigned URL (exercises SigV4 + R2 credentials).
curl -s -X POST $BASE/request-upload -H "Authorization: Bearer $TOKEN"

# NOTE: to inspect the result, `wrangler r2 object get` needs --remote. Without it
# wrangler reads LOCAL simulated storage and reports "The specified key does not
# exist" for an object that is really there. This looks exactly like a broken
# presigner; it is not.

# Rejects a bad secret.
curl -s -o /dev/null -w '%{http_code}\n' -X POST $BASE/auth/token \
  -H 'Content-Type: application/json' \
  -d "{\"userId\":\"$USER_ID\",\"deviceSecret\":\"wrong\"}"  # 401
```

---

## Endpoints

| Method | Path | Auth | Purpose |
|---|---|---|---|
| POST | `/auth/anonymous` | — | Mint a profile + device secret + token (first launch) |
| POST | `/auth/token` | — | Exchange {userId, deviceSecret} for a session token |
| POST | `/request-upload` | Bearer | Presigned R2 PUT slot (§6.4) |
| POST | `/gate1-rejected` | Bearer | Record an on-device Gate 1 miss (telemetry only) |
| POST | `/analyze-palm` | Bearer | The reading pipeline, gates 2 and 3 (§6.5) |
| GET | `/readings` | Bearer | The caller's readings, newest first |
| POST | `/verify-subscription` | Bearer | Mirror a StoreKit JWS into `profiles` (§7.8) |
| POST | `/delete-account` | Bearer | Delete the profile; all rows cascade |

## How auth works

Supabase Auth is replaced by the smallest thing that satisfies §3's "anonymous
sign-in on first launch":

1. First launch: the app POSTs `/auth/anonymous`. The Worker inserts a `profiles`
   row, generates a 256-bit device secret, stores only its SHA-256, and returns
   `{userId, deviceSecret, accessToken}`.
2. The app writes `{userId, deviceSecret}` to the iOS Keychain
   (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
3. Later launches: the app POSTs that pair to `/auth/token` for a fresh 1-hour
   HS256 JWT. Workers verify it with `JWT_SECRET`.

The device secret is the long-lived credential; the JWT is disposable. Because only
the hash is stored, a database leak cannot be replayed as a login.

**Why not Neon Managed Better Auth** (GA 17 Sep 2026): its docs state standalone
frontend + backend architectures are not yet supported, which is exactly this shape;
the anonymous plugin is not listed as supported or planned; and it targets web
frameworks with HTTP-only cookie sessions, with no Swift client. Re-evaluate if
those three change.

## Local development

```bash
cd workers
npx wrangler dev          # http://localhost:8787
```

`wrangler dev` reads secrets from a `.dev.vars` file (gitignored). Set
`DEV_ACCEPT_UNVERIFIED=1` there to accept locally-signed StoreKit transactions from
the simulator's `Products.storekit` config; never set it in production.

## Free-tier limits worth knowing

| Limit | Free plan | Relevance |
|---|---|---|
| Worker requests | 100,000/day | Far beyond expected volume |
| Worker CPU | 10ms per invocation | Fine: the multi-second waits in `analyze-palm` are I/O on `fetch`, which does not count as CPU. The actual CPU work is SigV4 signing and JSON parsing, both sub-millisecond. |
| Neon storage | 0.5 GB | Readings are small JSON; thousands fit |
| Neon compute | scales to zero after 5 min, ~500ms wake | No manual restore, unlike Supabase |
| R2 | no egress charges | Objects live for seconds |

The binding constraint remains the OpenAI spend limit (CLAUDE.md §7.5), not the
hosting. Set that limit on the OpenAI account if it is not already set.

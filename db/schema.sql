-- Destiny Lines schema for Neon Postgres (CLAUDE.md §8).
--
-- Differences from the retired Supabase schema, and why:
--   * No `auth.users` table and no trigger. Identity is owned by the Worker
--     (`/auth/anonymous`), so `profiles` is the root table and mints its own id.
--   * No Row Level Security. Under Supabase the iOS client held an anon key and read
--     `readings` directly, so RLS was the only thing scoping rows. The client now has
--     no database credential at all — every read goes through an authenticated Worker
--     that filters by the JWT subject. RLS would protect a connection nobody has.
--   * `device_secret_hash` replaces Supabase Auth's session storage. See lib/auth.ts.
--
-- No table stores an image, an image URL, or an object key (§6.1.4).

-- ---------------------------------------------------------------- profiles
create table if not exists profiles (
  id                      uuid primary key default gen_random_uuid(),
  created_at              timestamptz not null default now(),
  -- SHA-256 of the session secret held in the iOS Keychain. The secret itself is
  -- never stored, so a database leak cannot be replayed as a login. Issued by
  -- /auth/anonymous, /auth/signup and /auth/signin alike, so all three produce the same
  -- session shape and share one token-exchange path.
  device_secret_hash      text not null,
  -- Email account, when the profile has one. Null for anonymous profiles, so both kinds
  -- coexist and an anonymous profile could later be upgraded in place.
  email                   text unique,
  -- PBKDF2-SHA256, stored as iterations:salt:hash. Workers have no bcrypt or argon2, and
  -- PBKDF2 is the strong KDF that Web Crypto actually provides.
  password_hash           text,
  free_readings_used      int  not null default 0,
  subscription_status     text not null default 'none'
                            check (subscription_status in ('none','trial','active','expired')),
  subscription_expires_at timestamptz,
  original_transaction_id text unique,
  reading_credits         int  not null default 0,  -- only used if Option B ships (§7.6)
  moderation_strikes      int  not null default 0,
  cooldown_until          timestamptz
);

-- ---------------------------------------------------------------- readings
create table if not exists readings (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  tier       text not null check (tier in ('free','premium')),
  content    jsonb not null
);

create index if not exists readings_user_created
  on readings (user_id, created_at desc);

-- ---------------------------------------------------------------- usage_events
create table if not exists usage_events (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references profiles(id) on delete cascade,
  created_at    timestamptz not null default now(),
  model         text not null,
  tier          text not null,
  input_tokens  int  not null,
  cached_tokens int  not null default 0,
  output_tokens int  not null,
  cost_usd      numeric(10,6) not null
);

create index if not exists usage_events_user_created
  on usage_events (user_id, created_at desc);

-- ---------------------------------------------------------------- moderation_events
-- Never contains the image or its URL (§6.2).
create table if not exists moderation_events (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  gate       text not null check (gate in ('device','safety','classifier')),
  outcome    text not null check (outcome in ('passed','rejected')),
  reason     text,
  -- Raw gate confidence, when the gate produces one. Gate 1 reports the best hand-pose
  -- score it saw, so a rejection's distance from the threshold is recoverable: "Gate 1
  -- rejects 15%" is mildly useful, "and 80% of those score 0.25-0.29" is actionable
  -- (§6.2a). Null for gates that do not expose a score.
  confidence real
);

create index if not exists moderation_events_user_created
  on moderation_events (user_id, created_at desc);

-- request-upload counts recent slot issuances per user; this index serves that probe
-- and the 24h strike window in recordStrike().
create index if not exists moderation_events_user_gate_created
  on moderation_events (user_id, gate, created_at desc);

-- Added 2026-09-23 alongside the Gate 1 telemetry endpoint. Safe to re-run.
alter table moderation_events add column if not exists confidence real;

-- Added 2026-09-23 with email accounts. Safe to re-run.
alter table profiles add column if not exists email text unique;
alter table profiles add column if not exists password_hash text;
create index if not exists profiles_email on profiles (lower(email));

-- Apply before enabling premium narration. Audio is stored in a private R2 bucket.
create table if not exists narration_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  reading_id uuid not null unique references readings(id) on delete cascade,
  voice text not null check (voice in ('marin', 'cedar')),
  created_at timestamptz not null default now(),
  status text not null default 'generating' check (status in ('generating', 'ready')),
  part_count int not null default 0
);
create index if not exists narration_jobs_user_created on narration_jobs(user_id, created_at);

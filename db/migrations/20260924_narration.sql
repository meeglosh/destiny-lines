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

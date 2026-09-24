// Neon over HTTP. The `neon()` driver issues one HTTPS request per statement, which
// suits Workers: no connection pool to keep warm, no socket to leak between isolates.
//
// Consequence worth knowing: there are no interactive transactions in HTTP mode. Every
// read-modify-write in this codebase is therefore expressed as a single atomic
// statement (`set x = x + 1`) rather than a SELECT followed by an UPDATE. The retired
// Supabase functions did the latter and could lose a concurrent increment.
import { neon, type NeonQueryFunction } from "@neondatabase/serverless";
import type { Env } from "./env.ts";

export type Sql = NeonQueryFunction<false, false>;

export function db(env: Env): Sql {
  return neon(env.DATABASE_URL);
}

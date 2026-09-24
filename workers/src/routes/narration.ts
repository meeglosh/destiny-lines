import { userFromRequest } from "../lib/auth.ts";
import { db } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { json } from "../lib/json.ts";
import { isNarrationVoice, narrationText, speechChunks, NARRATION_LIMIT, NARRATION_MODEL } from "../lib/narration.ts";

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const key = (user: string, job: string, part: number) => `narration/${user}/${job}/${part}.mp3`;

export async function narrate(req: Request, env: Env, database: typeof db = db, speech: typeof fetch = fetch): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);
  if (env.NARRATION_ENABLED !== "true" || !env.NARRATIONS) return json({ code: "narration_unavailable" }, 503);
  let body: any;
  try {
    const text = await req.text();
    if (text.length > 1024) return json({ code: "bad_request" }, 400);
    body = JSON.parse(text);
  } catch { return json({ code: "bad_request" }, 400); }
  if (!uuid.test(body?.readingId ?? "") || !isNarrationVoice(body?.voice)) return json({ code: "bad_request" }, 400);
  const sql = database(env);
  const readings = await sql`select content from readings where id = ${body.readingId} and user_id = ${user.id}`;
  if (!readings[0]) return json({ code: "reading_not_found" }, 404);
  const existing = await sql`select voice, part_count from narration_jobs
    where reading_id = ${body.readingId} and user_id = ${user.id} and status = 'ready'`;
  if (existing[0]) return json({ voice: existing[0].voice, parts: existing[0].part_count, cached: true });
  const profiles = await sql`select id from profiles where id = ${user.id}
    and subscription_status in ('active','trial') and subscription_expires_at > now()`;
  if (!profiles[0]) return json({ code: "premium_required" }, 402);

  // Serialize admission per account. Each statement sees the preceding transaction's
  // commit after acquiring the profile lock, preventing simultaneous quota overspend.
  const results = await sql.transaction([
    sql`select id from profiles where id = ${user.id} for update`,
    sql`delete from narration_jobs where user_id = ${user.id} and status = 'generating'
        and created_at < now() - interval '15 minutes' returning id`,
    sql`insert into narration_jobs (user_id, reading_id, voice)
        select ${user.id}, ${body.readingId}, ${body.voice}
        where not exists (select 1 from narration_jobs where reading_id = ${body.readingId})
        and (select count(*) from narration_jobs where user_id = ${user.id}
             and created_at >= date_trunc('month', now() at time zone 'UTC') at time zone 'UTC') < ${NARRATION_LIMIT}
        on conflict (reading_id) do nothing returning id`,
    sql`select id, voice, status, part_count from narration_jobs
        where reading_id = ${body.readingId} and user_id = ${user.id}`,
  ], { isolationLevel: "ReadCommitted" });
  for (const stale of results[1]) {
    const objects = await env.NARRATIONS.list({ prefix: `narration/${user.id}/${stale.id}/` });
    if (objects.objects.length) await env.NARRATIONS.delete(objects.objects.map(object => object.key));
  }
  const job = results[3][0];
  if (!job) return json({ code: "narration_limit", limit: NARRATION_LIMIT }, 429);
  if (job.status === "ready") return json({ voice: job.voice, parts: job.part_count, cached: true });
  if (!results[2].length) return json({ code: "narration_in_progress" }, 409);

  const written: string[] = [];
  try {
    const parts = speechChunks(narrationText(readings[0].content));
    for (let index = 0; index < parts.length; index++) {
      const response = await speech("https://api.openai.com/v1/audio/speech", {
        method: "POST",
        headers: { Authorization: `Bearer ${env.OPENAI_API_KEY}`, "Content-Type": "application/json" },
        body: JSON.stringify({ model: NARRATION_MODEL, voice: job.voice, input: parts[index], response_format: "mp3",
          instructions: "Read warmly and naturally, with a calm conversational rhythm. Be reassuring, not theatrical. Avoid exaggerated pauses. Read the text exactly as supplied." }),
        signal: AbortSignal.timeout(90000),
      });
      if (!response.ok || !response.body) throw new Error("speech_generation_failed");
      const objectKey = key(user.id, job.id, index);
      written.push(objectKey);
      await env.NARRATIONS.put(objectKey, await boundedAudio(response.body), { httpMetadata: { contentType: "audio/mpeg" } });
    }
    const ready = await sql`update narration_jobs set status = 'ready', part_count = ${parts.length}
      where id = ${job.id} and user_id = ${user.id} returning id`;
    if (!ready.length) throw new Error("account_or_job_removed");
    return json({ voice: job.voice, parts: parts.length, cached: false });
  } catch {
    if (written.length) await env.NARRATIONS.delete(written);
    await sql`delete from narration_jobs where id = ${job.id} and user_id = ${user.id} and status = 'generating'`;
    return json({ code: "narration_failed" }, 502);
  }
}

export async function narrationAudio(req: Request, env: Env, database: typeof db = db): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);
  if (env.NARRATION_ENABLED !== "true" || !env.NARRATIONS) return json({ code: "narration_unavailable" }, 503);
  const params = new URL(req.url).searchParams;
  const readingId = params.get("readingId") ?? "";
  const part = Number(params.get("part"));
  if (!uuid.test(readingId) || !params.has("part") || !Number.isInteger(part) || part < 0) return json({ code: "bad_request" }, 400);
  const rows = await database(env)`select id, part_count from narration_jobs where user_id = ${user.id}
    and reading_id = ${readingId} and status = 'ready'`;
  const job = rows[0];
  if (!job || part >= job.part_count) return json({ code: "not_found" }, 404);
  // Replays of previously generated audio remain available to its owner without a new credit.
  const object = await env.NARRATIONS.get(key(user.id, job.id, part));
  if (!object) return json({ code: "not_found" }, 404);
  return new Response(object.body, { headers: { "Content-Type": "audio/mpeg", "Cache-Control": "private, no-store" } });
}


async function boundedAudio(stream: ReadableStream<Uint8Array>): Promise<Uint8Array> {
  const reader = stream.getReader();
  const chunks: Uint8Array[] = [];
  let size = 0;
  try {
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > 8 * 1024 * 1024) throw new Error("audio_too_large");
      chunks.push(value);
    }
  } finally { await reader.cancel(); }
  if (!size) throw new Error("empty_audio");
  const audio = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) { audio.set(chunk, offset); offset += chunk.byteLength; }
  return audio;
}

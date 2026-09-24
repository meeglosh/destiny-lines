// analyze-palm (CLAUDE.md §6.5): the reading pipeline core.
//
// Order of operations, cheapest first, with the R2 delete guaranteed by `finally`:
//   auth -> key-prefix check -> entitlement -> GATE 2 moderation -> GATE 3 classifier
//   -> reading call -> persist -> delete image.
// Rejections never consume the free reading or count against the ceiling (§6.2).
import { userFromRequest } from "../lib/auth.ts";
import { db, type Sql } from "../lib/db.ts";
import type { Env } from "../lib/env.ts";
import { GATE3_MODEL, GATE3_PROMPT, GATE3_SCHEMA } from "../lib/gate3.ts";
import { json } from "../lib/json.ts";
import { deleteObject, presignR2, r2ConfigFromEnv } from "../lib/r2.ts";
import { GATE3_CONFIDENCE_THRESHOLD } from "../lib/thresholds.ts";

// ------------------------------------------------------------------ constants

// One constant, per §7.1. Bake-off pending (owner item) before launch.
const READING_MODEL = "gpt-5.4-mini";

// $/1M tokens, kept in-function so historical usage_events rows stay accurate
// when prices change (§7.5). Update alongside model changes.
const RATES: Record<string, { input: number; cachedInput: number; output: number }> = {
  "gpt-5.4-mini": { input: 0.75, cachedInput: 0.075, output: 4.50 },
  "gpt-5.4-nano": { input: 0.20, cachedInput: 0.02, output: 1.25 },
};

// Fair-use ceiling (§7.5).
const MONTHLY_PREMIUM_CEILING = 150;

// TEMPORARY, TESTFLIGHT BETA ONLY — §6.5 specifies exactly 1 free reading. Raised to let
// testers exercise the capture -> gates -> reading pipeline repeatedly while local
// StoreKit testing is broken and the subscription can't be purchased to reach the
// premium path another way. REVERT TO 1 before public launch.
const FREE_TIER_CEILING = 20;

// Output cap so a runaway generation cannot bill unbounded output (§7.5).
const MAX_OUTPUT_TOKENS = 3000;

const OPENAI = "https://api.openai.com/v1";

// ------------------------------------------------------------------ reading schema

const readingSchema = {
  type: "object",
  additionalProperties: false,
  required: ["version", "tier", "summary", "lines", "timeline", "key_insights", "is_palm"],
  properties: {
    version: { type: "integer" },
    tier: { type: "string", enum: ["free", "premium"] },
    // Refusal marker: model sets false when the image is not a human palm.
    is_palm: { type: "boolean" },
    summary: { type: "string" },
    lines: {
      type: "object",
      additionalProperties: false,
      required: ["life", "head", "heart", "fate"],
      properties: Object.fromEntries(
        ["life", "head", "heart", "fate"].map((k) => [k, {
          type: "object",
          additionalProperties: false,
          required: ["title", "subtitle", "body", "traits"],
          properties: {
            title: { type: "string" },
            subtitle: { type: "string" },
            body: { type: "string" },
            traits: { type: "array", items: { type: "string" } },
          },
        }]),
      ),
    },
    timeline: {
      type: "object",
      additionalProperties: false,
      required: ["near_future", "this_year", "long_term"],
      properties: {
        near_future: { type: "string" },
        this_year: { type: ["string", "null"] },
        long_term: { type: ["string", "null"] },
      },
    },
    key_insights: { type: "array", items: { type: "string" } },
  },
} as const;

// Static system prompt. Kept byte-identical across calls with the image last,
// so prompt caching applies to the prefix (§7.5).
const SYSTEM_PROMPT = `You are Madame Seraphine, the resident palm reader of the Destiny Lines carnival booth: warm, theatrical, kind, and speaking in the second person with vintage-carnival flair.

READ THE ACTUAL HAND. Study the visible line depth, length, breaks, forks, chains, islands, mounts, and finger proportions in the photograph, and reference specific observed features so the reading feels earned rather than generic.

HARD RULES:
- Do not use em dashes. Use short sentences, commas, colons, or parentheses instead.
- This is entertainment. Never present readings as fact or advice.
- Never mention death, lifespan, illness, diagnosis, pregnancy, medical matters, financial outcomes, investments, or legal matters.
- Keep everything warm, hopeful, and specific to what you see.
- If the image is not a clear human palm, set is_palm to false and leave other fields as empty strings or empty arrays.

TIER RULES (the "tier" field you are given):
- free: summary ~60 words; each line body ~40 words; traits: empty arrays; timeline: only near_future (set this_year and long_term to null); exactly 2 key_insights.
- premium: summary ~150 words; each line body 120-180 words with 3-5 traits; all three timeline entries ~100 words each; exactly 4 key_insights.

Line subtitles are fixed copy:
- life: "Your vitality and major life changes."
- head: "Your mind, intellect and decision making."
- heart: "Your emotions, love and relationships."
- fate: "Your path, purpose and destiny."

Set version to 1 and echo the given tier.`;

// ------------------------------------------------------------------ handler

interface ProfileRow {
  free_readings_used: number;
  subscription_status: string;
  subscription_expires_at: string | null;
}

export async function analyzePalm(req: Request, env: Env): Promise<Response> {
  const user = await userFromRequest(req, env);
  if (!user) return json({ code: "unauthenticated" }, 401);

  let objectKey: string;
  try {
    ({ objectKey } = await req.json() as { objectKey: string });
  } catch {
    return json({ code: "bad_request" }, 400);
  }

  // A user must not be able to analyze another user's object (§6.5).
  if (typeof objectKey !== "string" || !objectKey.startsWith(`palms/${user.id}/`)) {
    return json({ code: "forbidden" }, 403);
  }

  const sql = db(env);

  // The delete in `finally` is the §6.1 guarantee: every exit path below —
  // success, rejection, timeout, parse failure, throw — ends with the image gone.
  try {
    // ---- Entitlement, BEFORE spending anything (§6.5).
    const profiles = await sql`
      select free_readings_used, subscription_status, subscription_expires_at
      from profiles where id = ${user.id}
    ` as unknown as ProfileRow[];
    const profile = profiles[0];
    if (!profile) return json({ code: "no_profile" }, 403);

    const subscribed = (profile.subscription_status === "active" ||
      profile.subscription_status === "trial") &&
      (!profile.subscription_expires_at ||
        new Date(profile.subscription_expires_at) > new Date());

    if (!subscribed && profile.free_readings_used >= FREE_TIER_CEILING) {
      return json({ code: "payment_required" }, 402);
    }

    // Fair-use ceiling for subscribers (§7.5).
    if (subscribed) {
      const counts = await sql`
        select count(*)::int as count
        from readings
        where user_id = ${user.id}
          and created_at >= (date_trunc('month', now() at time zone 'utc') at time zone 'utc')
      ` as { count: number }[];
      if ((counts[0]?.count ?? 0) >= MONTHLY_PREMIUM_CEILING) {
        return json({
          code: "rate_limited",
          message: "Even destiny must catch its breath. Return next month for more readings.",
        }, 429);
      }
    }

    const tier = subscribed ? "premium" : "free";
    const imageURL = await presignR2(r2ConfigFromEnv(env), "GET", objectKey, 300);

    // ---- GATE 2: safety moderation, every upload, no exceptions (§6.2).
    const modResponse = await openai(env, "/moderations", {
      model: "omni-moderation-latest",
      input: [{ type: "image_url", image_url: { url: imageURL } }],
    });
    const flagged = modResponse.results?.[0]?.flagged === true;

    if (flagged) {
      await sql`
        insert into moderation_events (user_id, gate, outcome, reason)
        values (${user.id}, 'safety', 'rejected', 'flagged')
      `;
      await recordStrike(sql, user.id);
      // Generic code only — a specific rejection is a probing oracle (§6.2).
      return json({ code: "rejected", reason: "flagged" }, 422);
    }
    await sql`
      insert into moderation_events (user_id, gate, outcome)
      values (${user.id}, 'safety', 'passed')
    `;

    // ---- GATE 3: cheap palm classifier (§6.2).
    const gate3 = await openai(env, "/chat/completions", {
      model: GATE3_MODEL,
      max_completion_tokens: 100,
      response_format: {
        type: "json_schema",
        json_schema: { name: "palm_check", strict: true, schema: GATE3_SCHEMA },
      },
      messages: [
        { role: "system", content: GATE3_PROMPT },
        {
          role: "user",
          content: [{ type: "image_url", image_url: { url: imageURL, detail: "low" } }],
        },
      ],
    });

    await logUsage(sql, user.id, GATE3_MODEL, tier, gate3.usage);
    const verdict = JSON.parse(gate3.choices[0].message.content);

    if (!verdict.is_palm || verdict.confidence < GATE3_CONFIDENCE_THRESHOLD) {
      const reason = verdict.reason === "ok" ? "partial" : verdict.reason;
      await sql`
        insert into moderation_events (user_id, gate, outcome, reason)
        values (${user.id}, 'classifier', 'rejected', ${reason})
      `;
      return json({ code: "rejected", reason }, 422);
    }
    await sql`
      insert into moderation_events (user_id, gate, outcome, reason)
      values (${user.id}, 'classifier', 'passed', 'ok')
    `;

    // ---- The reading call. detail:"high" explicitly — never auto (§7.1a).
    const completion = await openai(env, "/chat/completions", {
      model: READING_MODEL,
      max_completion_tokens: MAX_OUTPUT_TOKENS,
      response_format: {
        type: "json_schema",
        json_schema: { name: "palm_reading", strict: true, schema: readingSchema },
      },
      messages: [
        { role: "system", content: SYSTEM_PROMPT },
        {
          role: "user",
          content: [
            { type: "text", text: `tier: ${tier}` },
            { type: "image_url", image_url: { url: imageURL, detail: "high" } },
          ],
        },
      ],
    });

    await logUsage(sql, user.id, READING_MODEL, tier, completion.usage);

    const reading = JSON.parse(completion.choices[0].message.content, (_key, value) =>
      typeof value === "string" ? value.replace(/[^\S\r\n]*\u2014[^\S\r\n]*/g, ", ") : value
    );

    // Model-level refusal marker (non-palm slipped through the gates).
    if (reading.is_palm === false) {
      await sql`
        insert into moderation_events (user_id, gate, outcome, reason)
        values (${user.id}, 'classifier', 'rejected', 'no_hand')
      `;
      return json({ code: "rejected", reason: "no_hand" }, 422);
    }
    delete reading.is_palm;

    // ---- Persist, then count the free reading ONLY on success (§6.5).
    const savedReadings = await sql`
      insert into readings (user_id, tier, content)
      values (${user.id}, ${tier}, ${JSON.stringify(reading)}::jsonb)
      returning id
    `;
    if (!subscribed) {
      // Atomic: the retired Supabase version read the counter and wrote back
      // read + 1, which loses an increment under concurrent requests.
      await sql`
        update profiles set free_readings_used = free_readings_used + 1
        where id = ${user.id}
      `;
    }

    return json({ reading, readingId: savedReadings[0].id });
  } catch (error) {
    console.error("analyze-palm failed:", error instanceof Error ? error.message : "unknown");
    return json({ code: "server_error" }, 500);
  } finally {
    // §6.1.1: the image dies here on every path. The bucket lifecycle rule is
    // only the backstop for a killed isolate.
    await deleteObject(env, objectKey);
  }
}

// ------------------------------------------------------------------ helpers

async function openai(env: Env, path: string, body: unknown): Promise<any> {
  const response = await fetch(`${OPENAI}${path}`, {
    method: "POST",
    headers: {
      "Authorization": `Bearer ${env.OPENAI_API_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });
  if (!response.ok) {
    const text = await response.text();
    throw new Error(`OpenAI ${path} ${response.status}: ${text.slice(0, 300)}`);
  }
  return response.json();
}

/// usage_events row from the API's actual token counts (§7.5).
///
/// Awaited, unlike the retired Deno version's fire-and-forget insert: a Worker's
/// pending promises are cancelled once the response is returned, so an unawaited
/// insert would silently drop cost rows. The added latency is one Neon round trip
/// against a multi-second OpenAI call.
async function logUsage(
  sql: Sql,
  userId: string,
  model: string,
  tier: string,
  usage: any,
): Promise<void> {
  if (!usage) return;
  const rate = RATES[model] ?? { input: 0, cachedInput: 0, output: 0 };
  const cached = usage.prompt_tokens_details?.cached_tokens ?? 0;
  const input = usage.prompt_tokens ?? 0;
  const output = usage.completion_tokens ?? 0;
  const cost = ((input - cached) * rate.input + cached * rate.cachedInput + output * rate.output) / 1e6;
  try {
    await sql`
      insert into usage_events (user_id, model, tier, input_tokens, cached_tokens, output_tokens, cost_usd)
      values (${userId}, ${model}, ${tier}, ${input}, ${cached}, ${output}, ${cost.toFixed(6)})
    `;
  } catch (error) {
    // Cost logging must never fail the reading the user is waiting on.
    console.error("usage_events insert failed:", error instanceof Error ? error.message : "unknown");
  }
}

/// Strike on a Gate 2 flag; 3 strikes in 24h -> cooldown (§6.2). Never a permanent ban.
async function recordStrike(sql: Sql, userId: string): Promise<void> {
  const counts = await sql`
    select count(*)::int as count
    from moderation_events
    where user_id = ${userId}
      and outcome = 'rejected'
      and gate = 'safety'
      and created_at >= now() - interval '24 hours'
  ` as { count: number }[];

  // The flag for this request is already inserted, so it is included in the count.
  const cooldown = (counts[0]?.count ?? 0) >= 3;
  if (cooldown) {
    await sql`
      update profiles
      set moderation_strikes = moderation_strikes + 1,
          cooldown_until = now() + interval '6 hours'
      where id = ${userId}
    `;
  } else {
    await sql`
      update profiles set moderation_strikes = moderation_strikes + 1
      where id = ${userId}
    `;
  }
}

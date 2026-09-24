// Destiny Lines API — Cloudflare Worker.
//
// Replaces the four Supabase Edge Functions with one Worker and a small router, plus
// two new endpoints that Supabase used to provide as platform features:
//   /auth/*     anonymous identity (was Supabase Auth)
//   /readings   the caller's readings (was a direct RLS-scoped table read)
import type { Env } from "./lib/env.ts";
import { json } from "./lib/json.ts";
import { analyzePalm } from "./routes/analyzePalm.ts";
import { anonymous, token } from "./routes/auth.ts";
import { me, signIn, signUp } from "./routes/account.ts";
import { deleteAccount } from "./routes/deleteAccount.ts";
import { gate1Rejected } from "./routes/gate1Rejected.ts";
import { listReadings } from "./routes/readings.ts";
import { requestUpload } from "./routes/requestUpload.ts";
import { verifySubscription } from "./routes/verifySubscription.ts";
import { policy } from "./routes/policies.ts";
import { narrate, narrationAudio } from "./routes/narration.ts";

type Handler = (req: Request, env: Env) => Promise<Response>;

const ROUTES: Record<string, { method: string; handler: Handler }> = {
  "/narration":           { method: "POST", handler: (req, env) => narrate(req, env) },
  "/narration/audio":     { method: "GET", handler: (req, env) => narrationAudio(req, env) },
  "/privacy":             { method: "GET", handler: policy },
  "/terms":               { method: "GET", handler: policy },
  "/auth/anonymous":      { method: "POST", handler: anonymous },
  "/auth/token":          { method: "POST", handler: token },
  "/auth/signup":         { method: "POST", handler: signUp },
  "/auth/signin":         { method: "POST", handler: signIn },
  "/me":                  { method: "GET",  handler: me },
  "/request-upload":      { method: "POST", handler: requestUpload },
  "/gate1-rejected":      { method: "POST", handler: gate1Rejected },
  "/analyze-palm":        { method: "POST", handler: analyzePalm },
  "/readings":            { method: "GET",  handler: listReadings },
  "/verify-subscription": { method: "POST", handler: verifySubscription },
  "/delete-account":      { method: "POST", handler: deleteAccount },
};

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(req.url);
    const route = ROUTES[pathname];

    if (!route) return json({ code: "not_found" }, 404);
    if (req.method !== route.method) return json({ code: "method_not_allowed" }, 405);

    try {
      return await route.handler(req, env);
    } catch (error) {
      // Last-resort guard: a throw anywhere above must not leak a stack trace, and
      // must never include an image URL (§6.1.4).
      console.error(`${pathname} failed:`, error instanceof Error ? error.message : "unknown");
      return json({ code: "server_error" }, 500);
    }
  },
} satisfies ExportedHandler<Env>;

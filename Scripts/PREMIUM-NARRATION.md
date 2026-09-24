# Premium narration and voice settings

Implemented on `codex/stitch-native-rebuild`. Client included in TestFlight build 11; backend not deployed.

Profile → Settings → Reading Voice offers Marin and Cedar using
`gpt-4o-mini-tts-2025-12-15`. The selected voice is stored per account in local
UserDefaults, defaults to Marin, and is removed with account deletion. It does not
sync across devices. Both choices use the same model and pricing.

The owner approved five new narrated readings per calendar month. The server uses
UTC month boundaries. Replays use stored audio with no new generation or credit;
saved audio keeps its original voice. Replays remain available to their owner after
subscription expiry. A new narration requires verified, unexpired premium access.
Written-reading limits remain unchanged.

The server accepts only an owned reading ID and an allowlisted voice, never arbitrary
client speech text. It serializes quota admission under a profile row lock, reserves
one job per reading, and removes failed reservations. Interrupted jobs can be retried
after 15 minutes. Long readings are split into bounded speech requests, and each
MP3 response is limited to 8 MB. Audio is privately stored and authenticated on access.
Account deletion cascades narration records and deletes that account's stored audio.

The iOS app uses authenticated audio downloads and AVAudioPlayer, with cancellation,
loading/error states, and sequential playback. No robot-voice fallback remains.
The analysis response now includes its persisted reading ID; older app versions still
accept the original `reading` field. Old locally generated IDs need a journal refresh.

## Before enabling

1. Apply `db/migrations/20260924_narration.sql` to the existing Neon database using
   the deployment environment's DATABASE_URL. It is also included in db/schema.sql.
   The local workspace currently has no DATABASE_URL, so this was not applied remotely.
2. Create a separate private R2 bucket (do not use the palm-photo bucket, whose
   lifecycle cleanup would remove saved narrations), and bind it as `NARRATIONS`.
3. Review and publish the updated narration privacy/terms copy in
   workers/src/routes/policies.ts with the feature rollout.
4. Set `NARRATION_ENABLED = "true"` only after the migration and bucket binding are
   ready. Without both configuration values, routes return 503 without calling OpenAI.
5. Verify a real premium account can generate both voices, replay with no new OpenAI
   call, hit the five-per-month limit, and delete its audio with account deletion.
   Exercise concurrent requests against Postgres; current automated route tests use
   a database test double and do not prove real database locking behavior.
6. Sample actual generation cost and voice quality. No real OpenAI speech request has
   been made in this change. The per-narration economics are still estimates.

Do not cut a release build or upload TestFlight until explicitly requested by the user.

## Checks completed

- iOS simulator compilation, AppState/reading decoding tests.
- UI test selects Cedar, restarts the app, verifies persistence, and resets to Marin.
- Worker type checking and dry-run packaging.
- Backend tests cover authentication, voice allowlist, reading ownership, premium
  gating, quota/in-progress responses, replay reuse, failed generation cleanup,
  and narration text/chunk bounds. OpenAI and database calls are mocked.

References: [OpenAI speech guide](https://developers.openai.com/api/docs/guides/text-to-speech),
[Speech API](https://developers.openai.com/api/reference/resources/audio/subresources/speech/methods/create),
[R2 API](https://developers.cloudflare.com/r2/api/workers/workers-api-reference/).

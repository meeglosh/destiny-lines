# Pick up here (December 13, 2026, before a reboot)

- **Working branch: `feature/unslop`**, pushed to `origin`. It contains everything on
  `codex/stitch-native-rebuild` (builds 12 and 14) plus the unslop pass and build 15.
  `codex/stitch-native-rebuild` itself is local only. Nothing is merged into `main`, and
  `main` still lacks the GateThresholds build fix.
- **Live: TestFlight 1.0 (15)**, the unslop look, uploaded December 13. Apple processing
  was not checked after upload. Next number is 16, and no build without an explicit request.
- **Readings work in production** with the new GAPCO-org OpenAI key (fixed December 13; see
  the next entry for the two causes).
- **Release setup:** `build/` is gitignored, so `build/ExportOptions.plist` is not in the repo.
  Recreate it if missing: method `app-store-connect`, destination `upload`, teamID
  `XM2SC5YZ8C`, signingStyle `automatic`. API-key flags are in the TestFlight memory note.
- **Simulators:** iPhone 17 `63229318-CFB0-4586-88EC-EE83125297ED`, iPhone 17e
  `608F62C9-0844-4CF8-9C5A-657C4DCF5C48`. Screens: `SIMCTL_CHILD_DEBUG_ROUTE=<route>`, plus
  `SIMCTL_CHILD_DEBUG_SCROLL_ANCHOR=bottom|center` for long screens.
- **Known test failures** (also on the base commit): camera picker dismissal and the StoreKit
  purchase sheet. Everything else passes.
- **Never commit:** the untracked `DestinyLines/Resources/Assets.xcassets/CelestialMark.imageset/`
  and `designs/stitch/`.
- **Gemini:** the Nano Banana key is still in `~/.config/gemini/.env` with billing on; the
  redesign scripts that used it were deleted.
- **Open items for the owner:** two old test accounts (`native-rebuild-*@example.com`,
  2026-09-24) remain in Neon; the old, empty OpenAI key in the other organization can be revoked.

# December 13: Unslop pass (branch `feature/unslop`, TestFlight build 15)

At the owner's request, ran heydamir/unslop (the most-starred unslop skill on GitHub, ~29.5k
stars) as a full pass over every screen, keeping the existing art and fonts. Branched from
`codex/stitch-native-rebuild` (build 14). Pushed to origin; not merged.

Direction: a palm reader's table at night. Warm near-black neutral ramp (no purple), a single
brass accent (`0xE9C46A`), Playfair Display at regular weight for headlines only, Plus Jakarta
Sans for everything else, sentence case throughout, no sparkles or pill badges. The cut-out
gold hand (`CelestialPalm`) appears at most once per screen. The nebula hero
(`CelestialHero`) is no longer shown. The signature is a short gold "palm line" stroke
(`PalmStroke`) marking the active tab and the selected line or hand; the selected palm
line is drawn in lamplight over a dark groove on the hand.

New shared pieces in `DesignSystem/Components`: `Wordmark`, `PageHeader`, `PalmStroke`,
`HandArtwork`, `StrokeSelector`, `SectionTitle`, `ListRow`, `RowGroup`, `RowDivider`,
`RowButtonStyle`, `SecondaryButtonLabel`, and a DEBUG-only `debugScrollAnchor()`
(`DEBUG_SCROLL_ANCHOR=bottom|center`). Contrast ratios are recorded in `Theme.swift`.

UI tests were updated for the sentence-case labels. Two failures remain, both
also present on the base commit: camera picker dismissal and the StoreKit sheet. The live
account test passed after a wait was added; a leftover test account from the failed
first run was deleted. Two older `native-rebuild-*@example.com` accounts from
2026-09-24 still exist in Neon and were left alone.

Before/after screenshots: `screenshots/unslop/` (`before-after.png`).

Readings were failing in production from December 11. The first cause was OpenAI
`credit_balance_exhausted` on the old key's organization. Then the Worker's `OPENAI_API_KEY`
held the text of the `wrangler secret put` command, not a key, because it had been piped
from a clipboard holding that command. The owner stored the new GAPCO-org key from their own
Terminal on December 13 at 15:26 UTC and confirmed readings work. Note: `!` shell commands in
Claude Code cannot answer an interactive prompt, so run `wrangler secret put` in Terminal.

**Build 15 uploaded December 13, 2026** at the owner's explicit request, from `feature/unslop`
(the unslop pass). Archive `build/DestinyLines-b15.xcarchive`, verified 1.0 (15),
`com.destiny-lines.app`. Apple processing not yet checked. No further builds without a new
explicit request.

# December 9: Redesigns abandoned, build 14 restores the pre-redesign app

The owner tried two Nano Banana 3 (Gemini) redesigns, Ink & Almanac and Tarot Arcana,
and rejected both. Both branches and all their assets (comps, generation scripts,
screenshots) are deleted. Ink & Almanac had briefly shipped as TestFlight 1.0 (13).

1.0 (14) was uploaded on December 9, 2026 at the owner's explicit request, from
`codex/stitch-native-rebuild`, so the newest TestFlight build is the pre-redesign app again.
It is build 12's code plus one fix: `.gitignore`'s `calibration/` rule is anchored to
`/calibration/`, and `DestinyLines/Core/Calibration/GateThresholds.swift` is committed.
Without that fix a fresh checkout doesn't build. `main` still lacks it.
Archive: `build/DestinyLines-b14.xcarchive`. `build/ExportOptions.plist` was recreated:
app-store-connect, destination upload, team XM2SC5YZ8C, automatic signing.
Apple processing not yet checked. No further builds without a new explicit request.

Current simulators: iPhone 17 `63229318-CFB0-4586-88EC-EE83125297ED`,
iPhone 17e `608F62C9-0844-4CF8-9C5A-657C4DCF5C48`.

# September 24: Purchase storefront mismatch, unreleased diagnostics

Device Console captured build 12 requesting Apple's Canadian TestFlight sandbox
catalog (`catalog/ca`, `en-CA`), while both subscriptions are USA-only. Owner chose
US-only sales and a US sandbox account, not Canadian expansion. No sandbox testers
exist yet; the New Tester form is open with United States selected, awaiting owner
credential creation and phone sign-in. Product loading and purchase success remain
unverified. See `Scripts/IAP-DIAGNOSIS.md` for evidence and next steps.

Unreleased code adds copyable in-app purchase diagnostics, clear empty-catalog versus
request-failure messaging, and removes the unusable purchase button when no plans
are returned. Two unit tests and two paywall UI tests passed. Do not upload a new
TestFlight build without a new explicit release request.

# September 24: Build 12 uploaded

User explicitly requested this release. Version **1.0 (12)** archived and uploaded
successfully. Archive: `build/DestinyLines-b12.xcarchive`.
Upload ID: `7f295c01-3324-40ce-b644-adf82f7296c3`.
Apple processing is **VALID**, internal status **IN_BETA_TESTING**. Existing Internal
group membership and saved English testing notes were verified. Notifications enabled.
Includes original halo scan soundtrack and persistent mute control (`9c8e166`),
Life Line default and StoreKit diagnostics (`8a4fc91`). Five focused tests passed.
The extracted soundtrack is present in the signed archive. In-app purchase product
availability remains unresolved; premium narration backend remains disabled.
Future releases still require an explicit request.

# Unreleased scan soundtrack

The user's original analyzing_halo.mp4 audio was extracted losslessly to
`Resources/ScanAudio/palm_scan.m4a` and now loops during scanner processing.
Includes a persistent sound toggle, Silent Mode support, and stops on completion,
failure, leaving the scanner, or backgrounding. See `Scripts/SCAN-AUDIO.md`.
No new TestFlight build requested or uploaded.

# Unreleased Life Line default and purchase diagnosis

Reading results now open on Life (the first segment); focused UI test passed.
StoreKit product loading now logs missing IDs versus thrown errors; paywall test passed.
User's build 11 still cannot load plans on a US account. Bundle, capability, prices,
localizations, screenshots, availability, paid agreement, banking and tax were checked.
No confirmed root cause or purchase fix yet. Existing subscription metadata was re-saved
without changing values. See `Scripts/IAP-DIAGNOSIS.md`. No new release requested/cut.

# Build 11 release requested and uploaded

The user explicitly requested a new TestFlight build on September 24, 2026.
Signed version 1.0 (11), archive `build/DestinyLines-b11.xcarchive`, uploaded successfully.
Upload ID: `7eb20a54-2a0e-4ee7-b548-037a24297394`.
Apple processing is **VALID** and internal status is **IN_BETA_TESTING**.
Membership in the existing Internal group was verified; English testing notes are saved
and automatic beta notifications are enabled. Build ID matches the upload ID.
Includes the latest artwork/animation and voice selection UI. Premium narration backend
is still disabled; do not claim audio playback is ready. See `Scripts/PREMIUM-NARRATION.md`.

# Artwork and processing animation (included in build 11)

Replaced current celestial brand mark and app icon, and added generated gold palm,
celestial hero and journal artwork. Native SwiftUI processing animation uses the
old carnival video's sweeping halo as inspiration, respects Reduce Motion, pauses
outside active scenes and displays actual preparation/analysis status. Capture
controls are hidden while processing. Five targeted simulator UI tests passed.
Visual evidence and motion recording: `screenshots/celestial-refresh/`.
Asset paths and full built-in imagegen prompts: `designs/generated-art/ART-DIRECTION.md`.
No release archive, version bump, deployment or TestFlight upload.

# Voice settings (client included in build 11; backend pending)

Profile → Settings → Reading Voice now offers Marin/Cedar. The user approved five
new premium narrations per month with free saved replays. Client and backend code
are implemented and locally tested. Narration is disabled pending the Neon migration,
private R2 binding, and real audio validation. No release build, deployment, or
TestFlight upload was made for this work. See `Scripts/PREMIUM-NARRATION.md`.

# Release instruction

Do not cut a new build or upload to TestFlight unless the user explicitly asks.
This instruction was given September 24, 2026, after build 10 had already uploaded.
Build 10 contains the em-dash cleanup and was PROCESSING with no upload errors or
warnings at the last check. Do not continue release actions without a new request.
Its upload ID is `16289735-e871-4051-9488-b2aba6297eba`.

# September 24 — Celestial Palmistry rebuild (current release)

Branch `codex/stitch-native-rebuild`. Native SwiftUI build **1.0 (9)** is uploaded to
TestFlight, processed `VALID`, and `IN_BETA_TESTING` in the existing Internal group.
Build ID: `3c09570a-3207-4438-8140-077c5fe1cd36`. English test notes are attached.
This supersedes the historical build 8 notes below.

The owner approved policy publication and US subscription pricing. Published policies:
`https://destiny-lines-api.dry-base-037d.workers.dev/privacy` and `/terms`.
Worker version: `5b11cd3e-4b2e-4b42-9a88-b1dd9d5a277c`.
Monthly Destiny Pass: US$9.99, ID `6815705399`.
Annual Destiny Pass: US$39.99, ID `6815706482`.
Group: `22410545`. Availability is USA only. Review screenshots are complete.

All 11 flow UI tests passed, including live signup/signout/signin/delete. Backend
checks and the post-deploy live smoke test passed. Actual sandbox purchase/restore
and a real photo-to-AI reading remain unverified. Apple subscription legacy state is
still `MISSING_METADATA`, so payment readiness must not be claimed. See
`Scripts/TESTFLIGHT-REBUILD.md` for the full release record and remaining validation.

The app uses the existing auth/Neon/R2/OpenAI pipeline, StoreKit 2, supplied design
assets, Playfair Display, and Plus Jakarta Sans. Previous media is retained but
excluded from the build. Screenshots are in `screenshots/celestial/`.

---

# HANDOFF — Destiny Lines session state

Last updated: 2026-09-23, after TestFlight build 8. Read alongside `CLAUDE.md` (the spec,
which this file does not repeat) and `REDESIGN.md` (the UI direction and its rationale).

---

## Start here

**Live build: TestFlight 1.0 (8)**, uploaded 23 September 2026 and confirmed `VALID` by
App Store Connect. It ships the **Lovable design** — indigo/lime, Space Grotesk, the
intro → onboarding → auth → tabs flow. Screenshots of every screen: `screenshots/lovable/`.

**Branch: `ui/lovable-restore`.** This is the live one.

> **Three UI directions landed on 23 September, in this order. Do not confuse them.**
> 1. `codex/product-redesign` — painted bitmap carnival. Builds 1–6. **Superseded.**
> 2. `ui/native-design-system` — the same carnival redrawn in SwiftUI. Build 7. **Superseded.**
> 3. `ui/lovable-restore` — the Lovable design. **Build 8. Current.**
>
> The owner's "go back to the original UI" meant the *Lovable* app (a separate repo,
> `meeglosh/destiny-lines-app-depricated`), not an earlier carnival variant. Directions 1
> and 2 were built before that was clear. None of the three is merged to `main`.

### Backend (live, verified)

| | |
|---|---|
| Worker | <https://destiny-lines-api.dry-base-037d.workers.dev> |
| Cloudflare | GAPCO account `db5999b71924e19f08ef98de6e57677d` |
| Neon | project `snowy-fog-78994004`, branch `production`, Postgres 18, `aws-us-east-2` |
| R2 | `destiny-lines-palms`, bound natively, `palms/` expires after 1 hour |
| Source | `workers/` — see `workers/SETUP.md` |

Endpoints: `POST /auth/anonymous`, `/auth/signup`, `/auth/signin`, `/auth/token`,
`/request-upload`, `/analyze-palm`, `/gate1-rejected`, `/verify-subscription`,
`/delete-account`, and `GET /me`, `GET /readings`.

### Tests

Full suite green on iPhone 17: 12 tests, 0 failures, 2 skipped. Local StoreKit is **broken
at the toolchain level** on this machine (proven with a from-scratch control project), so
`StoreManagerTests` is disabled with evidence in comments and purchase UI assertions
self-skip. Not fixable locally; needs ASC products and a device.

### What has never been exercised

- **Sign-up and sign-in through the app.** Both are smoke-tested with `curl` only.
- **A real palm through the system camera.** Capture changed from a custom
  `AVCaptureSession` to `UIImagePickerController` in build 8 and has not run on hardware.
- **Any purchase**, anywhere — see the StoreKit note above.

---

## Open items (in rough priority order)

1. **Decide which branch becomes `main`.** Three UI branches exist and none is merged.
   Build 8 ships from `ui/lovable-restore`. Collapsing this is worth doing before more
   work stacks up, because every further change has to pick a branch.
2. **Retire the Supabase project** (owner — needs a login this machine does not have).
   Project `lbcenouizvrsroxpfqxw`, org `ihyskummaqcealakonjh`. Its URL and publishable key
   are in git history; the key is public by design and RLS scoped it, so this is teardown
   rather than a leak — but it still holds real tester rows. **Delete it, do not pause it.**
3. **Create the subscriptions in App Store Connect** (owner). Until they exist, purchases
   cannot be tested anywhere. Product IDs are in `StoreProducts.swift` per CLAUDE.md §7.6.
4. **Device test**: sign-up, sign-in, and a real palm end to end through the system camera.
5. **`FREE_TIER_CEILING = 20`** is a TEMPORARY beta override and now lives in **two**
   places — `workers/src/routes/analyzePalm.ts` (enforced) and `workers/src/routes/account.ts`
   (displayed by the meter). They are deliberately kept in step, because a meter that
   disagrees with the server is worse than no meter. **Revert both to 1 before public
   launch** (CLAUDE.md §6.5).
6. **Accessibility + Dynamic Type pass** (CLAUDE.md §13 step 14) — not started, but now
   *possible*: the painted layouts that made it unreachable are gone, every screen scrolls,
   and the type scale runs through `relativeTo:`. One known pattern to sweep: any view
   rendering a capitalised display title needs an explicit `.accessibilityLabel`, or
   VoiceOver reads the shouted string.
7. **Gate 1 / Gate 3 threshold calibration**, blocked on the owner's 200+ labelled photo
   set (CLAUDE.md §6.2a). Include drawn and rendered hands in the negatives: Gate 3 passed
   the app's own hand artwork at the provisional 0.75 threshold, and only the reading
   model's refusal marker caught it. Gate 1 rejections are now logged with their
   confidence (`moderation_events.confidence`), so real-world distribution is accumulating.
8. **Prune the unused carnival assets.** `bg_*`, `btn_*`, `nav_*` and `hand_guide` are
   still bundled and still guarded by `ArtAssetTests`, but nothing references them. Cuts
   app size; safe once the branch question is settled.

---

## Working conventions (established, follow these)

- **Never edit `project.pbxproj`** — change `project.yml`, then `xcodegen generate` (a
  `postGenCommand` patches the StoreKit config onto the test scheme).
- **Ship flow**: bump `CURRENT_PROJECT_VERSION` in `project.yml` → `xcodegen generate` →
  `xcodebuild archive` → `xcodebuild -exportArchive`. **The export also uploads**
  (`build/ExportOptions.plist` sets `destination: upload`), so do not run `altool`
  afterwards. Pass the GAPCO key: `-authenticationKeyPath
  ~/.appstoreconnect/private_keys/AuthKey_9P25T9UA6L.p8 -authenticationKeyID 9P25T9UA6L
  -authenticationKeyIssuerID b24f8676-542c-4f39-93de-7f011745a5f0`. Team `XM2SC5YZ8C`,
  bundle `com.destiny-lines.app`. Never commit the key. The old Kenzora key `657V374P5H`
  must not be used.
- **Check a build really processed** with the App Store Connect API rather than assuming;
  `Upload succeeded` only means Apple accepted the bytes.
- **Deploying the Worker** needs `workers/.cf.env` (gitignored): the default `wrangler`
  login on this machine points at a *different* Cloudflare account than the one holding
  the R2 bucket. Source it, never `wrangler logout` — that would break other projects.
  `wrangler deploy` also returns before global propagation finishes, so a brand-new route
  can 404 for a few seconds afterwards.
- **`wrangler r2 object get` reads LOCAL storage without `--remote`**, and reports "The
  specified key does not exist" for an object that is really there. This looks exactly
  like a broken presigner.
- **Verify visually**: build, install, launch with `SIMCTL_CHILD_DEBUG_ROUTE=<route>`,
  screenshot with `xcrun simctl io`. Routes: `intro, onboarding, auth, home, history,
  history-empty, profile, reading, privacy, paywall` — see `RootView.applyDebugRoute`.
  Verification sims: iPhone 17 `DB8808FC-92F7-408F-98E6-9FDCDCBDF048`, iPhone 17e
  `6ADFA513-CBC2-4561-BF54-25F7522AAE72`.
- **Simulator state outlives an app uninstall.** The Keychain keeps sessions and
  `UserDefaults` keeps first-run flags, so a fresh install inherits both — which silently
  broke two tests before it was understood. Debug launches reset the flags and skip the
  server refresh for this reason. `xcrun simctl erase` is the only reliable reset, and it
  is also the only way to clear an unanswered permission alert, which SpringBoard
  otherwise re-presents on every launch and bleeds into unrelated screenshots.
- Reference screenshots live in `screenshots/`, refreshed on each UI change. `lovable/` is
  current; `native/`, `carnival/`, `component-ux/`, `motion/`, `redesign/` are historical.

---

# History

Newest first. Entries above the September 22 backend migration describe UI directions that
have since been superseded — see the warning in **Start here**.

## September 23 — the Lovable design, rebuilt in SwiftUI

The carnival is gone entirely. The app now follows the design and flow of
`meeglosh/destiny-lines-app-depricated` — the Expo Router app that preceded this repo,
and the direction the owner had meant all along. Earlier today's "back to the beginning"
work restored an older *carnival* variant, which was not it; this supersedes it.

Branch `ui/lovable-restore`. See `REDESIGN.md` for the palette, the flow, and the full
list of deliberate departures from the original.

**Shape of it.** Indigo `#120D2B` / lime `#B2FF59` / purple `#7928CA`, Space Grotesk
(OFL) for titles, ported verbatim from that app's `styles/commonStyles.ts`. Flow is
intro carousel → onboarding (welcome, disclaimer, mandatory terms) → auth (email) →
tabs (Home / History / Profile) behind a floating pill tab bar, with the paywall modal
and the reading pushed.

**Rebuilt, not adopted.** The original is React Native. Adopting it would have retired
the native app and Gate 1 with it — on-device hand detection runs on Apple's Vision
framework, which Expo has no equivalent for, and §6.2 calls it the most valuable gate.

**Backend additions** (deployed and smoke-tested): `/auth/signup`, `/auth/signin`, and
`GET /me` for the readings meter. `profiles` gains nullable `email` and `password_hash`.

**Capture now uses the system camera** (`UIImagePickerController`), as the original did,
rather than a custom `AVCaptureSession`. That *removes* the WYSIWYG crop problem instead
of solving it again — the picker returns the full frame, so there is no preview crop for
Gate 1 to disagree with — and retires the code path that shipped a black preview in
build 2. `ImageProcessor.crop(_:toAspect:)` stays for any future custom viewfinder.

**A test trap worth knowing.** The iOS Keychain survives app *uninstalls* on a simulator,
so a session from earlier testing is still there on a fresh install. That made History's
server refresh succeed and replace the debug-seeded reading with the real (empty) list,
which looked exactly like the seeding being broken. `refresh()` is suppressed under
`DEBUG_ROUTE` for that reason. `UserDefaults` persists the same way, so debug launches
also reset the first-run flags — otherwise the `intro` route inherits a previous run's
"terms already accepted" and skips straight past onboarding.

## September 23 — TestFlight 1.0 (7), the drawn UI

Version **1.0 (7)** carries the restored drawn UI and route-based flow. Archive verified
as build 7 / `com.destiny-lines.app` before export. Full suite green beforehand: 15 tests,
0 failures, 4 skipped (3 StoreKit toolchain + the paywall product-dependent assertion).

Screenshots of every screen are in `screenshots/native/`. Align is captured with the
camera permission prompt showing, which is unavoidable: the simulator has no camera.

One screenshot trap worth knowing: an unanswered camera permission alert is re-presented
by SpringBoard on every subsequent launch, so it bleeds into screenshots of unrelated
screens and looks exactly like the app requesting the camera on Home. `simctl privacy
grant` does not clear it; `simctl erase` does. Capture Align last.

## September 23 — the painted UI is retired; back to the drawn design system

The owner judged the experience had suffered under the bitmap carnival elements and asked
whether the original UI was still usable. It is: `71af18a` ("Build design system and all
app screens") still compiles and runs unchanged on today's toolchain, and it draws the
full carnival look — arch, marquee bulbs, ribbon banner, hand medallion, ornate plates —
in SwiftUI. The aesthetic and the flexibility were never in tension. `51f2aea` ("Use the
design comps directly as the app UI") replaced that working implementation one commit
later, and the painful parts since all follow from it.

The owner then approved restoring the whole UX and flow, not just the visuals. Done on
`ui/native-design-system`. See `REDESIGN.md` for the full rationale and the keep/drop list.

**Flow change to be aware of:** the global five-tab nav bar is gone. Navigation is
route-based from the Home menu again (MY READINGS / SHARE / SETTINGS), which is the
original design. History keeps the tab bar drawn in its own comp, but scoped to that
screen rather than global.

**INSIGHTS is now hidden.** It still existed in the restored build as a tab whose only
content was a "coming later" placeholder — exactly the dead end §9.7 says to hide rather
than ship. The view and its enum case remain, so restoring it is a one-line change. This
also closes the §14 open question about what INSIGHTS should contain: nothing ships until
there is an answer.

**Kept from the painted era**, because it is correctness rather than styling: the whole
Cloudflare/Neon backend, the Gate 1 telemetry, `ImageProcessor`'s calibration wiring and
`HandDetection` confidence and `crop(_:toAspect:)`, the WYSIWYG capture crop, this
morning's rejection copy, and the camera-guide transparency regression test.

**The WYSIWYG crop still matters.** The drawn viewfinder is `.resizeAspectFill` as well,
so it has the same mismatch the painted one had: the preview shows a centre crop of the
sensor feed while the captured still does not, and Gate 1 would judge pixels the user
never framed. The drawn viewfinder's width is flexible, so its aspect is measured with a
`GeometryReader` rather than hardcoded as it was against the fixed bitmap.

**Removed:** `AmbientArtworkTests` (tested deleted bitmap lighting). The painted assets
(`bg_*`, `btn_*`, `nav_*`, `hand_guide`) are still bundled and still guarded by
`ArtAssetTests`, but nothing references them. Pruning them would cut app size and is a
safe follow-up, deliberately not done here.

**A systemic accessibility gap surfaced while re-greening the tests.** The carnival
lettering means display titles are written in caps, and the drawn components pass that
string straight through as the button's accessibility label — so VoiceOver reads the
shouted form, and some voices spell caps out letter by letter. Fixed on
`PrimaryCTAButton`, the paywall CTA (which also announced nothing at all while
purchasing) and the two share actions, each with an explicit `.accessibilityLabel`. The
same pattern almost certainly remains elsewhere; `ListRow` combines children, so it reads
its caps title too. Worth sweeping as part of the accessibility pass rather than
one-off — the rule is that any view rendering a capitalised display title needs an
explicit label.

**The paywall CTA was lying.** The painted build hardcoded `ctaTitle` to "Subscribe" in
every state, so the button said Subscribe with nothing selected and never showed "Start
Free Trial" — despite the 3-day trial being what §7.6's yearly plan sells on. The drawn
version reflects real state ("Continue" / "Subscribe" / "Start Free Trial"), and
`testPaywallControlsAreSane` was updated: it asserted the hardcoded string, which is why
it had always passed.

**This should unblock the accessibility pass** (open item, CLAUDE.md §13 step 14). It was
never started because fixed painted layouts had nowhere for large text to grow; Rye is
restored with everything routed through `relativeTo:`, and every screen scrolls.

## September 23 — TestFlight 1.0 (6)

Version **1.0 (6)** carries both of today's client-side changes: the rewritten rejection
copy and the Gate 1 telemetry reporting. Yesterday's Gate 3 prompt fix was server-side
and was already live for build 5 testers.

Full suite green before archiving: 16 tests, 0 failures, 13 UI cases, the 3 documented
skips. Archive verified as build 6 / `com.destiny-lines.app` before export.

## September 23 — Gate 1 telemetry, and a rate-limit trap it exposed

Gate 1 was the only gate producing no `moderation_events` row, because the `device` row
is written at slot issuance — i.e. only after Gate 1 *passes*. Its rejection rate was
therefore invisible, which is why the owner's "my palm was rejected" report had to be
diagnosed from the absence of rows rather than from data.

`POST /gate1-rejected` closes that. Authenticated, carries no image and no object key
(§6.1.4), capped at 30 rows per user per hour so a looping client cannot amplify writes,
and over the cap it accepts and drops rather than returning an error — the client is
fire-and-forget and must never surface instrumentation failures to the user.

**It also logs the confidence**, which is the part worth having. `ImageProcessor.detectHand`
already computed the hand-pose scores and discarded them; it now returns the best one.
"Gate 1 rejects 15% of attempts" is mildly interesting; "and 80% of those score 0.25-0.29
against a 0.30 cutoff" says exactly what to do. `moderation_events.confidence` is a new
nullable `real` column, applied to Neon and added to `db/schema.sql` (idempotent).

**The trap:** `request-upload`'s rate limiter counted `gate = 'device'` rows *regardless
of outcome*. Writing device/rejected rows would have made five failed framing attempts
exhaust the 5-per-hour upload allowance and lock the user out for an hour — precisely
what §6.2 forbids, and a far worse bug than the one being fixed. The limiter now filters
`outcome = 'passed'`. Verified live: 8 Gate 1 rejections cost nothing, and the real
allowance is still exactly 5 with the 6th refused.

Endpoint verified live: confidence recorded, out-of-range clamped to 1, a malformed or
absent body degrades to a null confidence rather than failing, 401 unauthenticated,
405 on GET.

Note for future deploys: `wrangler deploy` returns before global propagation finishes.
Requests immediately after a deploy can hit an older version and 404 on a brand-new
route; this looked like a routing bug and was not. Re-test after a few seconds.

## September 23 — first real reading, and the rejection screen rewritten

**The success path is confirmed.** At 12:29 UTC on 23 September a real palm passed all
three gates on build 5 and stored a free-tier reading. That closes the last untested
piece of the pipeline; every path through `analyze-palm` has now run against live
infrastructure.

**A real palm was also rejected, and the message was useless.** Tracing it: none of the
server-side rejections in the log were the owner's — all five were test traffic from
22 September. So the rejection happened at **Gate 1, on-device**, and never reached the
server. Gate 1 maps to `VNDetectHumanHandPoseRequest`, which reads hand *pose*, so it
misses on framing and light far more often than on the absence of a hand. It was
mapping to the same `.noHand` reason the server uses, whose copy was *"The spirits see
no hand before them."* Telling someone who is photographing their own palm that we see
no hand contradicts what they are looking at, so it reads as broken rather than helpful.

Changes:

- **New `.handNotFound` reason**, client-only, so the Gate 1 miss can say something true
  about framing instead of denying the user's reality.
- **Every reason now carries `message` + `guidance`** — what happened, then the single
  most useful next action, as separate properties so the screen can weight them. The fix
  is now the most prominent text on the screen; the flavour line is secondary. Previously
  there was only a `message`, and several gave no actionable instruction at all.
- **Title was "THE MIST CLEARS…"**, which promises a revelation on a screen that exists
  because nothing was revealed. Now "NO READING YET".
- **Reassurance reworded** from "Your free reading has not been used" to "Your free
  reading is still waiting — this didn't use it."
- `rejection-<reason>` debug routes so each variant can be screenshotted without
  reproducing the gate that triggers it. Screenshots in `screenshots/rejection/`.

**Known blind spot: Gate 1 rejections are not logged anywhere.** The `device` row in
`moderation_events` is written at slot issuance, i.e. only *after* Gate 1 passes, so an
on-device rejection leaves no trace on the server. That is why this report could not be
traced from data and had to be inferred from the absence of rows. §6.2 asks for gate
outcomes to be logged; Gate 1 is the one gate that isn't. Closing it needs a small
endpoint the client can post to before upload — not built, since it was outside the ask.

## September 22 — TestFlight 1.0 (5), first build on the new backend

Version **1.0 (5)** uploaded to GAPCO App Store Connect on 22 September 2026. Xcode
reported `Progress 100%: Upload succeeded` and `EXPORT SUCCEEDED`; Apple processing
was pending at upload completion. The archive was verified as build 5,
`com.destiny-lines.app`, before export. This is the first build pointing at the
Cloudflare Worker instead of Supabase.

**What testers should exercise:** capture -> gates -> reading against the live
backend, and History. Existing testers on build 4 will get a **fresh anonymous
identity** (new Keychain entry under `app.destiny-lines.identity`) and will not see
their old readings — that is the intended clean-start, not a bug.

**The reading call is now partly proven.** A test against the app's own stylised hand
artwork passed Gates 1-3, reached `gpt-5.4-mini`, and came back with the
`is_palm: false` refusal marker, which the Worker turned into a 422. So the model
name is valid, OpenAI accepted the JSON schema, the response parsed deterministically,
the refusal path works, and `usage_events` logged it at $0.001687. What remains
unexercised is a *successful* reading being stored and rendered — that needs a real
palm, which is what build 5 is for.

**Gate 3 accepted a stylised illustration, and the fix was the prompt, not the
threshold.** The app's own hand medallion passed Gate 3 and burned a full
`gpt-5.4-mini` call before the reading model's refusal marker caught it. The obvious
response was to raise `GATE3_CONFIDENCE_THRESHOLD`, and a 5-image probe showed why
that is wrong: the same medallion scored **0.86 on one run and 0.97 on the next**, so
no cutoff separates it reliably, and every point of threshold also rejects genuine
palms shot in poor light — which §6.2a says is the expensive failure. Naming the
failure mode in `GATE3_PROMPT` instead ("Drawings, illustrations, paintings, 3D
renders, statues, mannequins, gloves and screenshots of hands are NOT palms") flipped
it to `is_palm: false` and changed no other verdict in the probe.

Verified live after redeploy: the medallion is now rejected at Gate 3, so the run
costs $0.000115 instead of $0.001687 and never reaches the reading model.
`free_readings_used` stays 0. **`GATE3_CONFIDENCE_THRESHOLD` is unchanged at 0.75 and
remains uncalibrated** — this was a 5-image probe, not a calibration.

Probe results under the current prompt (gpt-5.4-nano, `detail: low`):

| image | is_palm | confidence |
|---|---|---|
| align overlay art | 0 | 0.95 |
| analyzing screen art | 0 | 0.95 |
| hand guide art | 0 | 0.95 |
| main-menu medallion | **1** | 0.86 / 0.97 across runs |
| control stripes | 0 | 0.90 |

`Scripts/calibrate/gate3_calibrate.py` had never run successfully: its schema parser
stripped trailing commas only at column zero, so the nested ones in `GATE3_SCHEMA`
made it abort. Fixed, and it now parses the production config.

Total OpenAI spend across all backend verification: **under $0.003**.

## September 22 backend migration — Supabase to Neon + Cloudflare Workers

The owner moved off Supabase because the free tier pauses an idle project after 7 days
and needs a manual restore. The whole backend now runs on Neon Postgres behind a single
Cloudflare Worker; Neon scales to zero after 5 minutes but wakes automatically in ~500ms,
so there is nothing to restore by hand.

**Deployed and verified end-to-end on 22 September 2026.**

| | |
|---|---|
| Worker | <https://destiny-lines-api.dry-base-037d.workers.dev> |
| Cloudflare account | GAPCO, `db5999b71924e19f08ef98de6e57677d` |
| Neon project | `snowy-fog-78994004`, branch `production`, Postgres 18, `aws-us-east-2` |
| R2 bucket | `destiny-lines-palms` |

Verified live: anonymous sign-in, token exchange, a wrong device secret rejected with
401, `GET /readings`, 404/405 routing, a presigned PUT round-tripping a real object
into R2, and the full `analyze-palm` pipeline against a non-palm image — Gate 2
passed, Gate 3 rejected it `no_hand`, HTTP 422, **the R2 object was deleted**, all
three gates logged, `usage_events` recorded the Gate 3 call at $0.000237 (CLAUDE.md
§7.1 predicted ~$0.0002), and `free_readings_used` stayed 0 with no strike. That is
the §6.1.8 deletion test and the §6.2 "rejections are not free reads" rule, both
confirmed against live infrastructure rather than asserted.

The iOS app was clean-installed and reached Home against the live Worker; it created
a profile on first launch and **reused the Keychain identity on relaunch** rather
than minting a second one.

**Still unexercised:** a real palm producing an actual reading. That needs a real
photo, so it is a device test (open item below), not something reproducible here.

Two setup traps are documented in `workers/SETUP.md` and cost real time:
wrangler's default login on this machine points at a **different Cloudflare account**
than the one holding the bucket (use `workers/.cf.env`, never `wrangler logout`), and
`wrangler r2 object get` silently reads **local** storage without `--remote`, which
looks identical to a broken presigner.

What changed:

- `supabase/` is gone. `workers/` holds the entire backend: one Worker, a router, and one
  file per route. `db/schema.sql` replaces the migration.
- **Auth is now ours.** Supabase Auth is replaced by `/auth/anonymous` and `/auth/token`.
  First launch mints a `profiles` row plus a 256-bit device secret; the app keeps
  `{userId, deviceSecret}` in the iOS Keychain and trades it for a 1-hour HS256 JWT.
  Only the SHA-256 of the secret is stored, so a database leak is not replayable.
  `workers/test/auth.test.mjs` (`npm test`) covers forgery, `alg:none`, and expiry.
- **Neon Managed Better Auth was evaluated and rejected.** It went GA on 17 September
  2026, but its docs state standalone frontend + backend architectures are unsupported
  (exactly this shape), the anonymous plugin is not listed as supported or planned, and
  it targets web frameworks with cookie sessions and no Swift client. Revisit only if
  all three change.
- **No RLS, by design.** The client no longer holds a database credential, so there is no
  direct connection for a policy to guard; `GET /readings` replaces the client's direct
  table read and scopes rows to the JWT subject.
- **The §6.1 delete got stronger.** `analyze-palm`'s `finally` now uses the native R2
  binding instead of presigning a DELETE and fetching it, removing the signing and
  network failure modes from the one path that must not fail.
- **Two latent bugs fixed in the port.** The moderation cooldown fired at 2 strikes rather
  than the 3 CLAUDE.md §6.2 specifies (the current event was counted twice), and
  `usage_events` inserts were fire-and-forget, which silently drops cost rows on Workers
  because pending promises are cancelled once a response returns. Both corrected, with
  comments at the sites.
- `free_readings_used` and `moderation_strikes` increments are now single atomic
  statements; the Supabase versions read then wrote back and could lose a concurrent
  increment.
- Swift: `SupabaseService`/`SupabaseConfig` replaced by `APIClient` (an `actor`, since it
  now owns token state), `APIConfig`, and `IdentityStore`. The `supabase-swift` package
  is dropped, so the app ships **no third-party dependencies at all** (CLAUDE.md §4
  updated). All six call sites kept their method names.
- Calibration scripts, `GateThresholds.swift`, `CalibrationTests`, and CLAUDE.md all
  repointed to `workers/src/lib/thresholds.ts`.

Existing TestFlight testers start clean: their Keychain has no entry under the new
service name, so they mint a fresh anonymous identity on next launch and lose saved
readings. That was the owner's explicit choice, and no purchases exist yet to strand.

## September 8 ambient animation pass (after TestFlight build 4)

Added shared `AmbientArtwork` Canvas lighting for `bg_home`, `bg_frame`, `btn_primary`, `btn_ornate`, and `nav_active`. Bulbs use measured normalized coordinates, independent gentle intensity curves, and warm halos. Home's CTA has a slow surrounding glow; its crystal ball has a soft core and five small moving sparks. Reduce Motion disables the new effects; background/offscreen views pause; Low Power Mode reduces refresh frequency. The overlay is noninteractive and excludes live-camera artwork. Three policy/intensity tests and three navigation tests passed; preview recordings are in `screenshots/motion/`. No TestFlight upload yet for this animation pass; uploaded build 4 remains the component-library UX build.

## September 8 component-library UX pass

Source changes after TestFlight build 3 reuse the original exported component library. Capture is now camera-first with readable tips and a privacy link. `CarnivalPage`/`CarnivalSection` provide shared scrollable structure for Capture, Settings, and Insights. Settings has grouped actions and duplicate-request protection; Insights links to its source reading and offers an empty-state CTA. Rejection → Photos opens the picker directly. Shared rows adapt at accessibility sizes, Back uses 44-point targets, and nav honors Reduce Motion. Sharing now distinguishes saving, success, and failure. History includes reading times. See `REDESIGN.md` and `screenshots/component-ux/`.

This UX pass uploaded successfully to TestFlight as version 1.0 (4) on September 8, 2026. The archive metadata was verified as build 4, and Xcode reported `Upload succeeded` / `EXPORT SUCCEEDED`. Apple processing was pending at upload completion. Camera session, mask, and crop behavior are unchanged apart from a clearer capture button label. The standard UI suite passed (11 UI tests plus 3 image/guide tests; physical-camera test skipped on simulator). Final large-text refinements were compiled and visually inspected. The additional Insights-to-source-reading navigation test also passed.

## September 8 camera hotfix — TestFlight 1.0 (3)

Build 3 uploaded successfully after the owner reported a black preview in build 2. `CameraGuideOverlay` now turns the original artwork brightness into alpha instead of using screen blending over AVFoundation's native layer. The preview has an explicit viewfinder frame. Camera startup no longer stops on `.inactive` (including camera permission prompts), and a foreground restart is preserved if an older startup is still in flight.

Validation: simulator and physical-device builds succeeded; all three image/guide regression tests passed. `testCameraStartsAndResumesOnDevice` passed on the owner's iPhone 17 Pro. Both attached device screenshots were inspected and showed a visible live feed through the guide before and after background/foreground. No photo was captured or submitted by the test. Device screenshots remain local in `/tmp/destiny-camera-device-screens/`, not in git. Xcode reported upload success for version 1.0 (3); Apple processing was pending at upload completion.

## September 8 TestFlight upload

Version **1.0 (2)** of the carnival restoration uploaded successfully to GAPCO App Store Connect on September 8, 2026. Xcode reported `Upload succeeded` and `EXPORT SUCCEEDED`; Apple processing was pending at upload completion. The archived binary was verified as build 2. Version fields now resolve from the build settings through `project.yml`.

## September 8 carnival restoration

The owner requested returning to the original carnival references. `codex/product-redesign` now restores those visuals while preserving camera/audio reliability fixes. See `REDESIGN.md` and `screenshots/carnival/` for the current implementation. The journal screenshots are historical. Camera geometry now follows the actual viewfinder interior; the older alignment notes below are superseded.

Last updated: 2026-08-25 (after commit `dec691c`). Read alongside `CLAUDE.md` (the spec, which this file does not repeat).

# Destiny Lines — UI direction

## September 23 — the Lovable design, rebuilt natively

The carnival is retired, painted and drawn alike. The app now follows the design and
flow of `meeglosh/destiny-lines-app-depricated`, the Expo Router app that preceded this
repo — the direction the owner had actually wanted to return to.

**What it looks like.** Deep indigo `#120D2B`, cards `#1E1A36`, lime `#B2FF59` primary,
purple `#7928CA` secondary, cyan `#64FFDA` highlight, on a diagonal
background → secondary → background wash. Space Grotesk (OFL) for titles, the system
face for everything else — ported verbatim from that app's `styles/commonStyles.ts`.

**What it does.** `intro` (4-slide carousel) → `onboarding` (welcome, disclaimer, terms
with a required agreement) → `auth` (email sign in/up) → tabs (Home / History / Profile)
behind a floating pill tab bar, with the paywall presented modally and the reading pushed
over the tabs.

**Rebuilt rather than adopted.** The original is React Native; this is SwiftUI. Adopting
it wholesale would have retired the native app and, more importantly, Gate 1 — on-device
hand detection runs on Apple's Vision framework, and CLAUDE.md §6.2 calls it the most
valuable gate. Rebuilding keeps the Worker/Neon backend, StoreKit 2, the TestFlight
lineage and Gate 1, at the cost of visual fidelity being very high rather than identical.

**Where it deliberately differs from the original**, in each case because the original
made a claim or a promise this app cannot honour:

- **The readings meter.** The original sold monthly reading quotas, so it always had a
  count. This sells unlimited subscriptions (§7.6), so the meter counts down the free
  allowance and becomes an unlimited state once subscribed.
- **The paywall.** Two StoreKit products (monthly/yearly) rather than two RevenueCat
  tiers, with prices read from StoreKit rather than hardcoded.
- **The terms copy.** The original promised palm images are "analyzed in memory, never
  stored". That is one of §6.1's banned phrasings and is false here — the photo transits
  OpenAI. The replacement says what actually happens and names the processor.
- **Gate 1 runs.** The original called `analyze-palm` directly with no on-device check.
  Gate 1 now runs invisibly behind the same two capture buttons, so a non-hand never
  leaves the phone (§6.2) without changing how the screen looks.

**Capture uses the system camera**, as the original did (`ImagePicker.launchCameraAsync`),
rather than a custom `AVCaptureSession` viewfinder. That removes the WYSIWYG crop problem
rather than solving it again: the picker returns the full captured frame, so there is no
preview crop for Gate 1 to disagree with.

---

# Destiny Lines — UI direction (historical)

## September 23 — back to the drawn design system

The painted-bitmap direction is retired. The app is composed from the SwiftUI component
set again: `MarqueeFrame`, `BannerHeader`, `OrnateCard`, `PrimaryCTAButton`, `ListRow`,
`SegmentedTabs`, over `Theme` and `Typography` — which is exactly the list CLAUDE.md §11
specifies and has specified all along.

**Why.** The owner judged that the experience had suffered under the bitmap elements. The
history supports that reading: `51f2aea` ("Use the design comps directly as the app UI")
replaced a working drawn implementation one commit after it was built, and everything
painful since followed from it. Every label had to be positioned by hand-measured
fractions of a fixed-aspect background (`art.rect(0.255, 0.630, …)`), so the layout could
not reflow — Dynamic Type had nowhere to grow, each device aspect needed its margins
re-measured into `ArtInsets`, and re-exported art meant re-measuring again. §11's
accessibility requirements were unreachable by construction, which is why the
accessibility pass never started.

The carnival look was never the problem. `71af18a` proves it: the arch, marquee bulbs,
ribbon banner, hand medallion and ornate plates are all drawn, and that build still
compiles and runs on today's toolchain unchanged. The aesthetic and the flexibility were
never in tension; the bitmaps were one way to reach the aesthetic, and the costly one.

**What came back.** The original screens and flow in full, at the owner's direction —
including route-based navigation from the Home menu rather than the five-tab bar, and
Rye restored as the display face with everything routed through `relativeTo:` so Dynamic
Type scales the custom faces again. The painted build had downgraded that to Baskerville
with scaling only "where layout permits", because the layout did not permit.

**What was kept from the painted era**, because it is correctness rather than styling:

- The Cloudflare Worker / Neon backend in full, and the Gate 1 telemetry reporting.
- `ImageProcessor`: the calibration-harness threshold wiring, `HandDetection` with its
  confidence, and `crop(_:toAspect:)`.
- The WYSIWYG capture crop. The drawn viewfinder is `.resizeAspectFill` too, so it has
  the same mismatch the painted one had — the preview shows a centre crop of the sensor
  feed while the captured still does not. Its width is flexible, so the aspect is
  measured with a `GeometryReader` rather than hardcoded.
- This morning's rejection copy: `message` + `guidance`, `.handNotFound`, and the
  "NO READING YET" title.
- The camera-guide transparency test, rewritten against the drawn `HandGuideOverlay`. The
  original alpha-flattening cause is gone, but the property it protected — the camera
  must show through the guide — is what shipped a black preview in build 2.

**Dropped:** `AmbientArtworkTests`, which tested deleted bitmap lighting. The painted
assets (`bg_*`, `btn_*`, `nav_*`, `hand_guide`) are still bundled and still guarded by
`ArtAssetTests`, though nothing references them now; pruning them would cut app size and
is a safe follow-up.

---

# Destiny Lines — carnival restoration (historical)

The current branch follows the original references in `img/`: illuminated carnival arches, red curtains, engraved gold, parchment banners, illustrated palm medallions, and ornate buttons. The calmer journal direction was superseded at the owner's request.

## Current changes

- Restored original artwork across home, capture, camera alignment, readings, history, sharing, subscriptions, settings, launch, analysis, and rejection.
- Added a complete-art fit mode for fixed screens so the decorative frame and controls stay inside the available safe area. The illustrated navigation bar reserves its own layout space.
- Replaced the distressed live lettering with Baskerville Bold, closer to the serif lettering in the references. Reinstated missing Capture and Your Reading headings and aligned controls with their existing painted wells.
- Camera preview occupies the measured interior of the original viewfinder (raw x108, y496, width648, height842 on the 863×1822 asset). The original luminous guide uses a brightness-to-alpha mask over the feed in the same coordinate space. The photo crop uses that same aspect ratio. The old crop extended into the banner and stopped short of the wrist.
- Retained camera lifecycle serialization, duplicate capture protection, stale callback rejection, explicit error/retry handling, and permission recovery.
- Retained off-main-thread audio initialization and muted-by-default ambience for new installs.
- Insights still uses the latest saved reading. Prices still come from StoreKit; unavailable plans cannot be purchased. No hard-coded trial or savings promises.
- Restored the analyzing video without making completion depend on the video ending.

## Verification and limits

The restored build compiled successfully and the first regression pass passed all 10 UI tests plus available unit/crop tests. The nine navigation/layout tests passed again after the reference refinements, followed by a passing three-test check of the final Capture, History navigation, and Share controls. Screenshots in `screenshots/carnival/` replace `screenshots/redesign/` as current visual references; the latter are historical.

Purchase tests remain unavailable on this StoreKit toolchain. Build 3 camera startup and foreground recovery passed on the owner’s iPhone 17 Pro; both live-feed screenshots were inspected. Fixed painted layouts do not yet provide the journal design's complete large-text adaptation.

Before public release, verify App Store Connect subscriptions and server entitlement, complete labeled-photo threshold calibration, review the beta free-reading ceiling (20 versus intended public value 1), verify the deployed pipeline and photo deletion, and run a full VoiceOver/device pass. See the older account notes in `HANDOFF.md` for TestFlight upload requirements.


## Component-library UX pass (September 8)

This pass reuses the existing `btn_primary`, `btn_tertiary`, `bg_frame`, and navigation assets exported from `img/edits/Components`. It keeps the carnival home, reading, camera, and share compositions.

- Capture is composed from component plates with the camera first, the photo library second, visible photo tips, and a direct privacy explanation link. Loading blocks duplicate actions and covers the whole screen.
- The new `CarnivalPage` and `CarnivalSection` standardize headers, dividers, content margins, and scrolling. Settings and Insights use these alongside Capture.
- Settings separates subscriptions, privacy/support, and account actions; restore/delete requests cannot be repeated while running. Version/build information helps beta feedback.
- Shared row labels have a readable minimum size; accessibility text switches to a full-width wrapping card. Back controls have 44-point targets. Navigation respects Reduce Motion.
- Rejected-photo library actions open PhotosPicker directly. Canceling leaves a usable Capture screen. Insights gives empty users a first-reading action and returning users a link to the source reading. History includes times to distinguish readings on the same day.
- The camera action says “Capture Palm.” Empty-history Home offers privacy help instead of a share icon that unexpectedly starts Capture. Share saving has a pending state and accurate success/failure alert titles.
- Photo-upload errors explain the next action in plain language.

This component-library UX pass was uploaded successfully to TestFlight as version 1.0 (4) on September 8, 2026; Apple processing was pending at upload completion. Current UX previews live in `screenshots/component-ux/`. It is not a claim of complete accessibility or purchase-flow certification.


## Ambient carnival lighting (after build 4)

`AmbientArtwork` adds a lightweight Canvas overlay registered to pixel-measured bulb centers in the original assets. Home's arch, palm medallion, and New Reading marquee have independently phased warm light; the CTA emits a slow halo around its edge, with its face excluded to protect lettering. The existing crystal ball has a breathing glow and five tiny drifting sparks confined to its glass. Shared primary/ornate buttons, reusable page frames, and the selected navigation plate use the same lighting language at lower intensity where appropriate.

The layer never changes layout or accepts touches. Reduce Motion removes all new ambient effects, disabled buttons do not animate, hidden/background views pause, and Low Power Mode lowers the target refresh rate from 20 to 8 fps. The camera artwork is explicitly excluded. Three motion-policy/intensity tests and three navigation/control tests passed. Home and Read-tab recordings are in `screenshots/motion/`; no new raster assets or dependencies were introduced. This pass is not yet uploaded to TestFlight.

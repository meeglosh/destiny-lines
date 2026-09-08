# Destiny Lines — journal redesign

Branch: `codex/product-redesign`

## Product direction

A calm palm-reading journal: dark green, warm parchment, restrained gold, serif headings, humanist body type, and a native celestial palm seal. Artwork is decoration; layout and interaction belong to SwiftUI. No new dependencies.

## Changes

- Replaced fixed-coordinate painted screens across home, capture, camera, readings, history, insights, settings/privacy, subscriptions, sharing, launch, analysis, and rejection.
- Content grows and scrolls with Dynamic Type; the reading selector switches to a vertical layout when necessary. Navigation reserves its own space. Controls have distinct accessibility labels and minimum target sizes.
- Camera uses one 3:4 viewfinder/crop ratio, matching portrait orientation for the still and preview. Capture stays above the bottom safe area. Startup waits for the session, operations are serialized, duplicate capture is blocked, stale callbacks are ignored, and failures can be retried.
- Optional audio defaults to off for new installations. Audio initialization runs on a dedicated queue: sampling the previous implementation proved `AVAudioPlayer.prepareToPlay` was blocking the UI during simulator launch.
- Insights now displays the latest saved reading. Shared cards use the actual summary and insights, with the same rendered image used for preview and export.
- Subscription prices come only from StoreKit. Missing products produce a retry state and disabled purchase action. Removed invented fallback prices, savings, and unconditional trial claims. Legal links and renewal disclosure are visible in the subscription screen.
- Analysis no longer waits for a ten-second decorative video before returning a result.

## Verification

Build and UI tests use the iPhone 17 Pro / iOS 26.4 simulator. Screenshots in `screenshots/redesign/` were reviewed on iPhone 17e, including an accessibility text size. Crop tests cover a centered portrait crop and an orientation-tagged source. The full regression run passed all non-purchase tests except a modal-overlap assertion that included hidden controls; after correcting that assertion, the focused paywall rerun passed. Existing StoreKit tests remain explicitly skipped where this toolchain cannot supply products; those are not purchase validation.

## Before release

1. On an actual iPhone, compare visible preview edges with the submitted photo crop; test left and right hands, camera permission denial/recovery, background/foreground, rapid capture taps, and interrupted uploads.
2. Create/verify App Store Connect subscription products and test purchase, cancellation, renewal, restoration, and server entitlement in sandbox.
3. Complete the labeled-photo threshold calibration and review the beta free-reading ceiling in the backend (currently 20; intended public value 1).
4. Validate the deployed backend end to end and photo deletion. This redesign does not certify those external services.
5. Run a full VoiceOver pass, refresh store screenshots/icon as needed, then distribute a hardware-tested build through TestFlight. The existing handoff records an App Store Connect issuer-ID requirement for upload.

Legacy raster art remains bundled for now; active screens no longer depend on its pixel-coordinate calibration.

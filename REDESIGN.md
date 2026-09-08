# Destiny Lines — carnival restoration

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

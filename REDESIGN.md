# Destiny Lines — carnival restoration

The current branch follows the original references in `img/`: illuminated carnival arches, red curtains, engraved gold, parchment banners, illustrated palm medallions, and ornate buttons. The calmer journal direction was superseded at the owner's request.

## Current changes

- Restored original artwork across home, capture, camera alignment, readings, history, sharing, subscriptions, settings, launch, analysis, and rejection.
- Added a complete-art fit mode for fixed screens so the decorative frame and controls stay inside the available safe area. The illustrated navigation bar reserves its own layout space.
- Replaced the distressed live lettering with Baskerville Bold, closer to the serif lettering in the references. Reinstated missing Capture and Your Reading headings and aligned controls with their existing painted wells.
- Camera preview occupies the measured interior of the original viewfinder (raw x108, y496, width648, height842 on the 863×1822 asset). The original luminous guide is blended over the feed in the same coordinate space. The photo crop uses that same aspect ratio. The old crop extended into the banner and stopped short of the wrist.
- Retained camera lifecycle serialization, duplicate capture protection, stale callback rejection, explicit error/retry handling, and permission recovery.
- Retained off-main-thread audio initialization and muted-by-default ambience for new installs.
- Insights still uses the latest saved reading. Prices still come from StoreKit; unavailable plans cannot be purchased. No hard-coded trial or savings promises.
- Restored the analyzing video without making completion depend on the video ending.

## Verification and limits

The restored build compiled successfully and the first regression pass passed all 10 UI tests plus available unit/crop tests. The nine navigation/layout tests passed again after the reference refinements, followed by a passing three-test check of the final Capture, History navigation, and Share controls. Screenshots in `screenshots/carnival/` replace `screenshots/redesign/` as current visual references; the latter are historical.

Purchase tests remain unavailable on this StoreKit toolchain. Live camera registration must be checked on a physical iPhone; simulator screenshots cover the layout and denied-permission state, not live sensor output. Fixed painted layouts do not yet provide the journal design's complete large-text adaptation.

Before public release, verify App Store Connect subscriptions and server entitlement, complete labeled-photo threshold calibration, review the beta free-reading ceiling (20 versus intended public value 1), verify the deployed pipeline and photo deletion, and run a full VoiceOver/device pass. See the older account notes in `HANDOFF.md` for TestFlight upload requirements.

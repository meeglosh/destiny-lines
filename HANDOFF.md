# HANDOFF — Destiny Lines session state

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

## Where things stand

- **App is feature-complete for beta**: full pipeline (capture → gates → reading), history, share card, paywall UI, settings, global nav. Backend (Supabase Edge Functions + R2 + OpenAI) is deployed and verified end-to-end.
- **App Store account**: migrated to **GAPCO Limited Liability Company** — team `XM2SC5YZ8C`, bundle `com.destiny-lines.app` (commit `548a4ea`). Build numbering restarted at **1** on the new app record; build 1 was uploaded to TestFlight under GAPCO. The earlier Kenzora Games identifiers (`7K9WY5T49S`, `com.kenzoragames.Destiny-Lines`, builds 1–16) are historical.
- **UI consistency overhaul landed** (`dec691c`): all screens share one layout rule (per-asset baked-margin registry `ArtInsets.measured` in `ArtScreen.swift`; content width-fill, top-pinned via `ArtLayout.standardFrame`), nav bar flush to the physical bottom on all 5 tabs, READ is a resting Capture tab, back/close buttons at one fixed position via `ArtChrome`, Share/Reading-overview/Capture scroll instead of clipping, share insight rows re-paired to their icon wells, paywall full-bleeds its foot, and camera captures now crop to the viewfinder region (WYSIWYG) before Gate 1.
- **Tests**: full suite green (iPhone 17 destination). Local StoreKit testing is **broken at the toolchain level** on this machine (proven with a from-scratch control project) — `StoreManagerTests` is `.disabled` with evidence in comments; purchase UI tests self-skip. Not fixable locally.

## Open items (in rough priority order)

1. **TestFlight authentication resolved.** GAPCO API key `AuthKey_9P25T9UA6L.p8` is in `~/.appstoreconnect/private_keys/`; the owner supplied issuer ID `b24f8676-542c-4f39-93de-7f011745a5f0`. Use these with `xcodebuild -exportArchive -allowProvisioningUpdates` and the `-authenticationKeyPath`, `-authenticationKeyID`, and `-authenticationKeyIssuerID` arguments. ExportOptions destination `upload` both exports and uploads, so do not upload again with altool. Xcode account-based export failed; API-key authentication refreshed signing and succeeded. Never commit the private key. Do not use old Kenzora key `657V374P5H`.
2. **Subscriptions not yet created in App Store Connect** (owner task). Until then, purchases can't be tested anywhere (local StoreKit is broken, sandbox needs ASC products). Product IDs are in the constants file per CLAUDE.md §7.6.
3. **Art re-exports needed (owner/Photoshop)**: `bg_capture`, `bg_reading`, `bg_share`, `bg_paywall` have circular button wells baked in that now show as faint ghost rings near the standardized chrome. `bg_history`, `bg_list`, `bg_message` imagesets are unreferenced (delete or repurpose). After any re-export, re-measure margins and update `ArtInsets.measured` (method documented at the registry).
4. **Device test of the camera flow**: the viewfinder WYSIWYG crop fix (`ImageProcessor.crop(_:toAspect:)`, `PalmSubmission.submit(_:croppedToAspect:)`) can't be exercised in the simulator (no live camera). Verify on hardware once a GAPCO build is on TestFlight.
5. **`FREE_TIER_CEILING = 20`** in `supabase/functions/analyze-palm/index.ts` is a TEMPORARY beta override — **revert to 1 before public launch** (CLAUDE.md §6.5).
6. **Accessibility + Dynamic Type pass** (CLAUDE.md §13 step 14) — not started.
7. **Gate 1/Gate 3 threshold calibration** blocked on the owner's 200+ labeled photo set (CLAUDE.md §6.2a).

## Working conventions (established, follow these)

- **Never edit `project.pbxproj`** — change `project.yml`, run `xcodegen generate` (a `postGenCommand` patches the StoreKit config onto the test scheme).
- **Verify visually**: build, install to simulator, launch with `SIMCTL_CHILD_DEBUG_ROUTE=<route>` (routes incl. `home, read, capture, align, analyzing, rejection, reading, reading-indepth, reading-lines, share, history, history-empty, insights, settings, paywall` — see `RootView.applyDebugRoute`), screenshot via `xcrun simctl io ... screenshot`. Two verification sims: iPhone 17 `DB8808FC-92F7-408F-98E6-9FDCDCBDF048`, iPhone 17e `6ADFA513-CBC2-4561-BF54-25F7522AAE72`.
- **Overlay calibration** is done by pixel-measuring the art PNGs with python3/PIL/numpy (luminance scans + gridline crops), not by eye. `art.rect(...)` fractions are always relative to the **full raw image**, regardless of how the screen crops it.
- **Ship flow**: bump `CURRENT_PROJECT_VERSION` in `project.yml` → `xcodegen generate` → `xcodebuild archive` → `-exportArchive` (ExportOptions: `app-store-connect`, team `XM2SC5YZ8C`) → `xcrun altool --upload-app` with the GAPCO key.
- Reference screenshots for every screen live in `screenshots/` and are refreshed on each UI change.

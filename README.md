# Destiny Lines

Native SwiftUI palm-reading app for iOS 17+. Celestial Palmistry redesign on
`codex/stitch-native-rebuild`, using the references in `designs/`.

- SwiftUI, Vision, PhotosUI, StoreKit 2, and on-device speech.
- Cloudflare Workers API; Neon account/reading storage; temporary R2 photo uploads.
- OpenAI palm readings are generated on the server. No service keys ship in the app.

Generate the project with `xcodegen generate`, then open `DestinyLines.xcodeproj`.
`project.yml` is the source of truth; do not edit `project.pbxproj` by hand.

Run the iOS tests using the DestinyLines scheme. Backend checks: `npm run typecheck`
and `npm test` in `workers/`.

See [current release status](Scripts/TESTFLIGHT-REBUILD.md) and [handoff](HANDOFF.md).
Build 9 is prepared but not uploaded; subscription pricing and policy publication
are awaiting the explicit approvals requested by automatic approval review.

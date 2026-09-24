# Celestial Palmistry rebuild

Branch: `codex/stitch-native-rebuild`.
Reference: `designs/stitch_ai_palm_reading_app.zip` and its extracted `celestial_palmistry/DESIGN.md`.

The app is native SwiftUI, targeting iOS 17 and later. The original email auth, Neon database, temporary R2 image upload, Vision hand detection, and OpenAI reading pipeline are retained. The interface is rebuilt around the new celestial design with the supplied icon, Playfair Display, and Plus Jakarta Sans.

Implemented: welcome/consent, email sign-up/sign-in, home, camera/photo import, guarded reading progress and retry states, four-line reading report, on-device speech, journal/search, native sharing, profile/account deletion, StoreKit 2 purchase/restore UI. Reference-only claims such as real-time confidence percentages, measured planetary mounts, live astrology, compatibility, and PDF export are not presented as working features. The system camera captures photos; the drawn palm is explicitly illustrative.

No secrets are bundled. The previous artwork/media remains in the repository but is excluded from the new build by `project.yml`.

## External approvals still pending

Automatic approval review rejected creating persistent subscription products without explicit price authorization. Proposed products from the new design:

- `com.destinylines.premium.monthly`: US$9.99 per month.
- `com.destinylines.premium.yearly`: US$39.99 per year.

No free trial is advertised or assumed. The server's existing fair-use ceiling is 150 premium readings/month. The existing TestFlight complimentary allowance remains 20; the app reads it from `/me`.

Automatic approval review also rejected publishing new privacy/terms statements without review. The exact draft is `workers/src/routes/policies.ts`. Existing `destinylines.app/privacy` and `/terms` return a parked-domain redirect. The new app links to `/privacy` and `/terms` on the Worker; publish those pages before distributing this archive.

Payment verification, including certificate-purpose validation, was deployed as Worker version `385da6b6-e223-4e7a-be3a-9a7db6bbf21a`. The draft policy handler is intentionally not registered in `workers/src/index.ts` while publication approval is pending. After approval, import `policy` and register GET `/privacy` and GET `/terms`, then deploy. No subscriptions have been created yet.

## Release

Final signed archive: `build/DestinyLines-b9-final.xcarchive` (archive succeeded; not uploaded).

## Verification

The complete simulator suite passed, including all 11 navigation/account UI tests and the live sign-up, sign-out, sign-in, and account-deletion flow. Existing StoreKit-dependent tests remain skipped; real purchases cannot be verified until App Store Connect products are configured. Backend type checking, automated auth/transaction checks, deployment dry run, and live authentication/forged-transaction smoke checks passed. A real palm-photo-to-OpenAI reading has not been exercised during this rebuild.

Every redesigned screen was visually reviewed on the smaller iPhone 17e simulator. Large accessibility text was checked separately, including the persistent navigation labels. Screenshots are in `screenshots/celestial/`.

## Remaining release steps

Build number 9, bundle `com.destiny-lines.app`, team `XM2SC5YZ8C`.

1. Resolve the two explicit approval requests in this task.
2. Configure the products and their localization/pricing/availability in App Store Connect.
3. Run `npm run typecheck`, `npm test`, and Wrangler dry run under `workers/`; deploy using its existing ignored `.cf.env` credentials.
4. Verify public policy responses and the authenticated backend smoke test.
5. Regenerate using `xcodegen generate`, test, and archive the final source.
6. Export using `build/ExportOptions.plist`. It sets `destination=upload`, so export uploads to TestFlight.
7. Use the existing GAPCO App Store Connect key specified in HANDOFF.md; check processing becomes `VALID` and assign existing beta groups if needed.

Do not claim TestFlight delivery from an archive alone. Upload and Apple processing must be verified.

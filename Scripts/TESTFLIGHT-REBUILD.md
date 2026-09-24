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

# September 24: Build 11 release

The user explicitly requested a new TestFlight build after approving the artwork refresh.
Version **1.0 (11)** was archived successfully and uploaded with Xcode on September 24.
Archive: `build/DestinyLines-b11.xcarchive`.
Upload ID: `7eb20a54-2a0e-4ee7-b548-037a24297394`.
Apple processing is **VALID** and internal status is **IN_BETA_TESTING**.
Membership in the existing Internal group was verified; English testing notes are saved
and automatic beta notifications are enabled. Build ID matches the upload ID.
Source includes artwork/animation commit `68074e4` and voice settings commit `3f865bb`.
Five focused artwork/navigation/processing UI checks passed before release.

Includes regenerated app icon, brand mark, gold palm, hero and journal illustrations;
native sweeping-halo processing animation with Reduce Motion support; and Marin/Cedar
voice settings. Premium narration backend remains disabled pending migration, private
R2 storage and real audio validation. This limitation is included in beta testing notes.
Actual device purchase/restore validation remains outstanding.

Only this release was authorized. Future builds still require an explicit request.

# Current release rule

Only cut a build or upload to TestFlight when the user explicitly requests it.
Build 10 (em-dash cleanup, commit `b5aec14`) uploaded before this instruction arrived.
Last verified state: PROCESSING, no errors or warnings. Release actions stopped.
The matching punctuation changes are live in Worker version
`6ba0a7eb-9bd9-456a-9188-de544d3547b5`. Reading decoding and backend checks passed.

# Celestial Palmistry rebuild

Branch: `codex/stitch-native-rebuild`.
Reference: `designs/stitch_ai_palm_reading_app.zip` and its extracted `celestial_palmistry/DESIGN.md`.

The app is native SwiftUI, targeting iOS 17 and later. The original email auth, Neon database, temporary R2 image upload, Vision hand detection, and OpenAI reading pipeline are retained. The interface is rebuilt around the new celestial design with the supplied icon, Playfair Display, and Plus Jakarta Sans.

Implemented: welcome/consent, email sign-up/sign-in, home, camera/photo import, guarded reading progress and retry states, four-line reading report, on-device speech, journal/search, native sharing, profile/account deletion, StoreKit 2 purchase/restore UI. Reference-only claims such as real-time confidence percentages, measured planetary mounts, live astrology, compatibility, and PDF export are not presented as working features. The system camera captures photos; the drawn palm is explicitly illustrative.

No secrets are bundled. The previous artwork/media remains in the repository but is excluded from the new build by `project.yml`.

## Approved configuration

The owner approved subscription pricing and policy publication on September 24, 2026.

- Group `22410545`: Destiny Pass.
- `com.destinylines.premium.monthly` (`6815705399`): US$9.99 per month.
- `com.destinylines.premium.yearly` (`6815706482`): US$39.99 per year.

Both are standard auto-renewable subscriptions billed in full per period (`UPFRONT` in Apple's current API). No introductory trial is configured. Availability is USA only; automatic approval review rejected adding Canada as outside the explicit US pricing approval. No other territory was enabled.

The existing premium fair-use ceiling is 150 readings per calendar month. The existing TestFlight complimentary allowance remains 20; the app reads it from `/me`.

Privacy and terms are published at `/privacy` and `/terms` on `https://destiny-lines-api.dry-base-037d.workers.dev`, with both returning HTTP 200. The App Store Connect privacy URL points to the published policy. The deployed Worker version is `5b11cd3e-4b2e-4b42-9a88-b1dd9d5a277c`, including Apple transaction certificate-chain/purpose verification and account binding. Live account/forged-purchase checks pass and the smoke-test account was deleted.

## Release

Final signed archive: `build/DestinyLines-b9-final.xcarchive` (archive and TestFlight upload succeeded).

## Verification

The complete simulator suite passed, including all 11 navigation/account UI tests and the live sign-up, sign-out, sign-in, and account-deletion flow. Existing StoreKit-dependent tests remain skipped; real purchase/restore transactions have not been verified on a signed-in physical device. Apple sandbox metadata may take time to propagate. Backend type checking, automated auth/transaction checks, deployment dry run, and live authentication/forged-transaction smoke checks passed. A real palm-photo-to-OpenAI reading has not been exercised during this rebuild.

Every redesigned screen was visually reviewed on the smaller iPhone 17e simulator. Large accessibility text was checked separately, including the persistent navigation labels. Screenshots are in `screenshots/celestial/`.

## Delivery status

Build number 9, version 1.0, bundle `com.destiny-lines.app`, team `XM2SC5YZ8C`.

`xcodebuild -exportArchive` uploaded the archive successfully on September 24, 2026. Apple processing is `VALID`, internal status is `IN_BETA_TESTING`, and membership in the existing Internal group (`b424b878-d272-4daa-b379-8c9990a96961`) was verified. Build ID: `3c09570a-3207-4438-8140-077c5fe1cd36`. English beta test notes were added; automatic beta notifications are enabled. This is internal TestFlight delivery, not a public App Store release.

## Payment validation limitation

Prices, periods, US availability, English product/group localizations, review notes, and review screenshots are saved. Apple reports both review screenshots as `COMPLETE`. The legacy subscription endpoint still reports `MISSING_METADATA`; the subscription-version endpoint reports `PREPARE_FOR_SUBMISSION`. No public App Store review was submitted. The simulator still returned no live StoreKit products immediately after configuration, so do not claim that purchases or restores have passed. Confirm sandbox product retrieval and a complete signed-in purchase/server-entitlement/restore flow before a public release.

Apple references: [pricing API workflow](https://developer.apple.com/documentation/appstoreconnectapi/configuring-subscription-prices-across-territories), [subscription setup and sandbox propagation](https://developer.apple.com/help/app-store-connect/manage-subscriptions/offer-auto-renewable-subscriptions).

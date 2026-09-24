# In-app purchase diagnosis, September 24, 2026

## Build 12 device evidence and next step

The installed app was verified as 1.0 (12). During the owner's paywall retry,
iPhone Console logs showed StoreKit requesting both expected product IDs from
`https://amp-api.sandbox.apple.com/v1/catalog/ca/in-app-purchasables`
with `en-CA`. The app then logged that both products were absent. Both subscriptions
are USA-only, so the actual TestFlight storefront does not match their availability.
The owner's normal App Store account region is not sufficient evidence of the
TestFlight sandbox storefront.

The owner explicitly chose to keep US-only sales and switch sandbox testing to US.
No Canadian availability or prices were applied. App Store Connect has no sandbox
testers yet; its New Tester form is prepared with United States selected. Account
credential creation and phone sign-in are pending owner action.

Apple's TestFlight instructions require signing out of Media & Purchases, then
signing into the team-created Sandbox Apple Account under Settings > Developer.
Do not sign out of iCloud. Verify the next request uses the US catalog and returns
both plans, then verify a sandbox purchase; neither is confirmed yet.
Reference: https://developer.apple.com/help/app-store-connect/test-a-beta-version/testing-subscriptions-and-in-app-purchases-in-testflight/

Unreleased support improvements add a copyable purchase diagnostics sheet with
app/build, storefront, requested/returned IDs, and sanitized error domain/code chains.
Empty catalog responses are distinguished from thrown requests. Two focused unit
tests and two paywall UI tests passed. No new build or upload was made for these changes.

## Earlier configuration checks

User reports build 11 shows “Plans are temporarily unavailable” on a US App Store account.
This is product loading, before purchase or server receipt verification.

Verified via the App Store Connect API:
- App bundle ID `com.destiny-lines.app` matches the signed app.
- Registered bundle `WDD5A4XB4W` has `IN_APP_PURCHASE` enabled.
- Both StoreProducts IDs exactly match the subscriptions in group `22410545`.
- Monthly product has current US pricing of $9.99; annual product $39.99.
- Both are available in USA and have English names/descriptions.
- Both review screenshots have COMPLETE delivery state.

Verified in the authenticated App Store Connect Business UI:
- Paid Apps Agreement Active.
- Banking Active.
- US tax form Active.

Verified in the current subscription UI:
- Both products show Prepare for Submission and have their required fields populated.
- Monthly pricing panel explicitly lists the current US $9.99 price.
- The older subscription API still reports MISSING_METADATA; the newer version API and UI report PREPARE_FOR_SUBMISSION. Do not treat this mismatch as a proven root cause.
- An initial page load failed to load pricing/availability; one reload recovered.

Re-saved existing names, descriptions, and review notes through the public API without
changing their contents, prices, or territories. Legacy state remains MISSING_METADATA.
No App Store review submission or new TestFlight upload was performed.

Local code now logs missing product IDs separately from thrown StoreKit errors
(domain and code only, no user data or receipts). Simulator paywall UI test passed.
The default reading line was changed to Life and its selection/switching UI test passed.

Purchase failure is NOT confirmed fixed. Device product retrieval and a complete
purchase still need verification. Apple says sandbox metadata changes can take up to
one hour; this is a possible delay, not a proven diagnosis.

Reference: https://developer.apple.com/documentation/technotes/tn3186-troubleshooting-in-app-purchases-availability-in-the-sandbox

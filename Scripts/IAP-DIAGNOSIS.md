# In-app purchase diagnosis, September 24, 2026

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

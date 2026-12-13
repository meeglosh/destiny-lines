import XCTest

final class FlowTests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }
    private func launch(_ route: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["DEBUG_ROUTE"] = route
        app.launch()
        return app
    }
    func testProcessingShowsStatusWithoutCaptureControls() {
        let app = XCUIApplication()
        app.launchEnvironment["DEBUG_ROUTE"] = "processing"
        app.launch()
        XCTAssertTrue(app.staticTexts["processingStatus"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["processingStatus"].label, "Creating your reading…")
        XCTAssertFalse(app.buttons["Take photo"].exists)
        XCTAssertFalse(app.buttons["Choose from photos"].exists)
        XCTAssertFalse(app.buttons["Close scanner"].isEnabled)
    }

    func testScanSoundMutePersists() {
        let app = launch("processing")
        let toggle = app.buttons["scanSoundToggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        if toggle.label == "Unmute scan sound" { toggle.tap() }
        XCTAssertEqual(toggle.label, "Mute scan sound")
        toggle.tap()
        XCTAssertEqual(toggle.label, "Unmute scan sound")
        app.terminate()
        app.launch()
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.label, "Unmute scan sound")
        toggle.tap()
        XCTAssertEqual(toggle.label, "Mute scan sound")
    }

    func testReadingVoiceChoicePersists() {
        let app = launch("profile")
        let settings = app.buttons["readingVoiceSettings"]
        if !settings.isHittable { app.swipeUp() }
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let cedar = app.buttons["Cedar"]
        XCTAssertTrue(cedar.waitForExistence(timeout: 5))
        cedar.tap()
        XCTAssertTrue(cedar.isSelected)
        app.buttons["Done"].tap()
        app.terminate()
        app.launch()
        if !settings.isHittable { app.swipeUp() }
        settings.tap()
        XCTAssertTrue(cedar.waitForExistence(timeout: 5))
        XCTAssertTrue(cedar.isSelected)
        app.buttons["Marin"].tap()
        app.buttons["Done"].tap()
    }

    func testWelcomeReachesConsent() {
        let app = launch("intro")
        let begin = app.buttons["Get started"]
        if !begin.isHittable { app.swipeUp() }
        XCTAssertTrue(begin.waitForExistence(timeout: 5))
        begin.tap()
        XCTAssertTrue(app.switches["consentToggle"].waitForExistence(timeout: 5))
    }
    func testConsentIsRequiredBeforeAuth() {
        let app = launch("onboarding")
        app.swipeUp()
        let proceed = app.buttons["consentContinue"]
        XCTAssertFalse(proceed.isEnabled)
        app.switches["consentToggle"].tap()
        XCTAssertTrue(proceed.isEnabled)
        proceed.tap()
        XCTAssertTrue(app.textFields["authEmail"].waitForExistence(timeout: 5))
    }
    func testAuthValidationAndModeSwitch() {
        let app = launch("auth")
        XCTAssertTrue(app.textFields["authEmail"].waitForExistence(timeout: 5))
        app.buttons["Sign in"].tap()
        XCTAssertTrue(app.staticTexts["Please enter email and password"].exists)
        app.buttons["Don't have an account? Sign up"].tap()
        XCTAssertTrue(app.staticTexts["Create an account"].exists)
    }
    func testEveryTabAndScannerCanBeReached() {
        let app = launch("home")
        app.buttons["Journal"].tap()
        XCTAssertTrue(app.staticTexts["Your story starts here"].waitForExistence(timeout: 5))
        app.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["Your account"].waitForExistence(timeout: 5))
        app.buttons["Home"].tap()
        app.buttons["Scan palm"].tap()
        XCTAssertTrue(app.staticTexts["Scan your palm"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Take photo"].exists)
        XCTAssertTrue(app.buttons["Choose from photos"].exists)
        app.buttons["Close scanner"].tap()
        XCTAssertTrue(app.buttons["Journal"].waitForExistence(timeout: 5))
    }
    func testScannerOpensCameraOrOffersFallback() {
        let app = launch("scanner")
        app.swipeUp()
        app.buttons["Take photo"].tap()
        if app.buttons["PhotoCapture"].waitForExistence(timeout: 5) {
            app.buttons["DismissImagePickerButton"].tap()
        } else {
            XCTAssertTrue(app.staticTexts["scannerError"].waitForExistence(timeout: 5))
        }
        XCTAssertTrue(app.buttons["Choose from photos"].isEnabled)
    }
    func testJournalOpensReadingAndChangesSelectedLine() {
        let app = launch("history")
        let row = app.buttons.containing(.staticText, identifier: "A palm of rare warmth and steady purpose.").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["Overall reading"].waitForExistence(timeout: 5))
        app.swipeUp()
        let life = app.buttons["Life"]
        XCTAssertTrue(life.waitForExistence(timeout: 5))
        XCTAssertTrue(life.isSelected, "Readings should open on the first segment, Life.")
        let head = app.buttons["Head"]
        XCTAssertTrue(head.waitForExistence(timeout: 5))
        head.tap()
        XCTAssertTrue(head.isSelected)
        XCTAssertTrue(app.buttons["Share reading"].exists)
    }
    func testEmptyJournalStartsScanner() {
        let app = launch("history-empty")
        app.buttons["Start a reading"].tap()
        XCTAssertTrue(app.staticTexts["Scan your palm"].waitForExistence(timeout: 5))
    }
    func testPaywallCanBeClosedAndRestored() {
        let app = launch("paywall")
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 5))
        for _ in 0..<3 { app.swipeUp() }
        XCTAssertTrue(app.buttons["Restore purchases"].exists)
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 5))
    }
    func testPurchaseDiagnosticsAreAccessibleWithoutDeviceLogs() {
        let app = launch("paywall")
        let diagnostics = app.buttons["purchaseDiagnostics"]
        for _ in 0..<5 where !diagnostics.isHittable { app.swipeUp() }
        XCTAssertTrue(diagnostics.waitForExistence(timeout: 5))
        diagnostics.tap()
        let report = app.staticTexts["purchaseDiagnosticReport"]
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        XCTAssertTrue(report.label.contains("Requested IDs:"))
        XCTAssertTrue(report.label.contains("Storefront:"))
        let copy = app.buttons["copyPurchaseDiagnostics"]
        if !copy.isHittable { app.swipeUp() }
        copy.tap()
        XCTAssertEqual(copy.label, "Copied")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Close"].exists)
    }

    func testPrivacyExplainsProcessing() {
        let app = launch("profile")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Your privacy")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your photo is removed after processing"].waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "OpenAI")).firstMatch.exists)
    }
    func testAccountDeletionRequiresConfirmation() {
        let app = launch("profile")
        app.swipeUp()
        app.buttons["Delete account"].tap()
        XCTAssertTrue(app.alerts["Delete your account?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Profile"].exists)
    }
    func testLiveAccountSignUpSignOutSignInAndDelete() {
        let app = launch("auth")
        let email = "native-rebuild-" + UUID().uuidString.lowercased() + "@example.com"
        let password = "NativeTest-" + UUID().uuidString
        app.buttons["Don't have an account? Sign up"].tap()
        let emailField = app.textFields["authEmail"]
        emailField.tap(); emailField.typeText(email)
        let passwordField = app.secureTextFields["authPassword"]
        passwordField.tap()
        passwordField.typeText(String(password.prefix(1)))
        if app.buttons["Fill Strong Password"].waitForExistence(timeout: 2) {
            app.buttons["Close"].tap()
        }
        passwordField.tap()
        passwordField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 60))
        passwordField.typeText(password)
        app.swipeUp()
        XCTAssertEqual(emailField.value as? String, email)
        app.buttons["Sign up"].tap()
        XCTAssertTrue(app.buttons["Profile"].waitForExistence(timeout: 30))
        app.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts[email].waitForExistence(timeout: 15))
        app.swipeUp()
        app.buttons["Sign out"].tap()
        XCTAssertTrue(app.textFields["authEmail"].waitForExistence(timeout: 10))
        app.textFields["authEmail"].tap(); app.textFields["authEmail"].typeText(email)
        app.secureTextFields["authPassword"].tap(); app.secureTextFields["authPassword"].typeText(password)
        app.swipeUp()
        XCTAssertEqual(app.textFields["authEmail"].value as? String, email)
        app.buttons["Sign in"].tap()
        XCTAssertTrue(app.buttons["Profile"].waitForExistence(timeout: 30))
        app.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts[email].waitForExistence(timeout: 15))
        app.swipeUp()
        let delete = app.buttons["Delete account"]
        XCTAssertTrue(delete.waitForExistence(timeout: 10))
        delete.tap()
        let confirmation = app.alerts["Delete your account?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Delete"].press(forDuration: 0.2)
        XCTAssertTrue(app.textFields["authEmail"].waitForExistence(timeout: 20))
    }

}

import XCTest

/// Navigation and layout cover for the painted-background screens.
///
/// Two shipped regressions shaped these assertions: build 1 placed every control with
/// `.position`, which made them all full-screen and untappable; build 4's aspect-fill
/// pushed controls off the right edge. Controls must therefore have distinct frames, sit
/// on screen, and actually navigate.
final class ArtHotspotTests: XCTestCase {

    private func launch(_ route: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["DEBUG_ROUTE"] = route
        app.launch()
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        return app
    }

    private func element(containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", text))
            .firstMatch
    }

    /// A tappable control whose accessibility label contains `text`.
    private func button(containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    private func assertControlsAreSane(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let screen = app.windows.firstMatch.frame
        var seen: [CGRect] = []
        for button in app.buttons.allElementsBoundByIndex {
            // XCTest includes controls from the screen underneath a full-screen cover.
            // Only visible, interactive controls participate in overlap checks.
            guard button.isHittable else { continue }
            let frame = button.frame
            guard frame.width > 0, frame.height > 0 else { continue }

            XCTAssertFalse(
                frame.width >= screen.width && frame.height >= screen.height * 0.9,
                "Control '\(button.label)' fills the screen — .position regression",
                file: file, line: line
            )
            XCTAssertFalse(
                seen.contains(frame),
                "Control '\(button.label)' shares a frame with another",
                file: file, line: line
            )
            seen.append(frame)
        }
    }

    /// Run on a physical iPhone: permission dialogs must not strand camera startup,
    /// and returning from the home screen must resume the session.
    func testCameraStartsAndResumesOnDevice() throws {
        #if targetEnvironment(simulator)
        throw XCTSkip("Requires a physical camera")
        #else
        let app = XCUIApplication()
        app.launchEnvironment["DEBUG_ROUTE"] = "align"
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        if app.staticTexts["No camera available."].waitForExistence(timeout: 2) {
            throw XCTSkip("Requires a physical camera")
        }
        let capture = app.buttons["Capture Palm"]
        let running = NSPredicate(format: "enabled == true")
        expectation(for: running, evaluatedWith: capture)
        waitForExpectations(timeout: 15)
        let initial = XCTAttachment(screenshot: app.screenshot())
        initial.name = "Live camera with transparent guide"
        initial.lifetime = .keepAlways
        add(initial)
        XCUIDevice.shared.press(.home)
        app.activate()
        expectation(for: running, evaluatedWith: capture)
        waitForExpectations(timeout: 15)
        let resumed = XCTAttachment(screenshot: app.screenshot())
        resumed.name = "Camera after foreground resume"
        resumed.lifetime = .keepAlways
        add(resumed)
        #endif
    }

    // MARK: - Global navigation

    /// Home's menu reaches every top-level screen.
    ///
    /// Replaces the nav-bar walk: navigation is route-based from the Home menu again, so
    /// there is no tab bar and no INSIGHTS destination.
    func testHomeMenuReachesEveryTopLevelScreen() throws {
        let app = launch("home")
        assertControlsAreSane(app)

        button(containing: "MY READINGS", in: app).tap()
        XCTAssertTrue(element(containing: "NEW READING", in: app).waitForExistence(timeout: 5),
                      "MY READINGS did not open History")

        // History carries the comp's own tab bar rather than a back button; HOME pops
        // the stack.
        app.buttons["Home"].tap()
        XCTAssertTrue(button(containing: "MY READINGS", in: app).waitForExistence(timeout: 5),
                      "History's HOME tab did not return to the menu")

        button(containing: "SETTINGS", in: app).tap()
        XCTAssertTrue(element(containing: "RESTORE PURCHASES", in: app).waitForExistence(timeout: 5),
                      "SETTINGS did not open Settings")
    }

    // MARK: - Screens

    func testHomeNewReadingNavigates() throws {
        let app = launch("home")
        let newReading = app.buttons["New Reading"]
        XCTAssertTrue(newReading.waitForExistence(timeout: 5))
        XCTAssertTrue(newReading.isHittable, "New Reading is not hittable")
        newReading.tap()

        XCTAssertTrue(element(containing: "CHOOSE FROM PHOTOS", in: app).waitForExistence(timeout: 5),
                      "New Reading did not navigate to Capture")
    }

    func testCaptureControlsAreSane() throws {
        let app = launch("capture")
        assertControlsAreSane(app)
        let takePhoto = button(containing: "TAKE PHOTO", in: app)
        XCTAssertTrue(takePhoto.waitForExistence(timeout: 5), "Take Photo control missing")
        XCTAssertTrue(takePhoto.isHittable, "Take Photo is not hittable")
        XCTAssertTrue(app.buttons["Back"].isHittable)
    }

    /// Capture reaches the camera, and the §6.1 privacy explainer is reachable.
    ///
    /// The explainer moved: the painted Capture screen linked to it directly, while this
    /// flow reaches it from Settings -> YOUR PRIVACY, which is where §9.10 puts it. The
    /// capture control is "CONTINUE" here rather than "Capture Palm".
    func testCaptureReachesTheCameraAndPrivacyIsReachable() throws {
        let app = launch("capture")
        button(containing: "TAKE PHOTO", in: app).tap()
        XCTAssertTrue(button(containing: "CONTINUE", in: app).waitForExistence(timeout: 5),
                      "Align screen's capture control missing")
        app.buttons["Back"].tap()

        let settings = launch("settings")
        button(containing: "YOUR PRIVACY", in: settings).tap()
        XCTAssertTrue(element(containing: "deleted immediately", in: settings).waitForExistence(timeout: 5),
                      "Privacy explainer did not open")
    }

    /// A rejection offers both capture routes again.
    ///
    /// This flow returns to Capture's source picker rather than opening PhotosPicker
    /// directly, which is one more tap than the painted build but is the original
    /// design's own behaviour.
    func testRejectedPhotoOffersBothCaptureRoutes() throws {
        let app = launch("rejection")
        XCTAssertTrue(button(containing: "CHOOSE FROM PHOTOS", in: app).waitForExistence(timeout: 5))
        button(containing: "CHOOSE FROM PHOTOS", in: app).tap()
        XCTAssertTrue(button(containing: "TAKE PHOTO", in: app).waitForExistence(timeout: 5),
                      "Rejection did not return to a usable capture screen")
    }

    func testReadingTabsSwitch() throws {
        let app = launch("reading")
        assertControlsAreSane(app)

        app.buttons["IN-DEPTH"].tap()
        XCTAssertTrue(element(containing: "THE NEAR FUTURE", in: app).waitForExistence(timeout: 5),
                      "IN-DEPTH did not show timeline content")

        app.buttons["LINES"].tap()
        XCTAssertTrue(element(containing: "sweeps wide around the mount", in: app).waitForExistence(timeout: 5),
                      "LINES did not show line bodies")
    }

    /// §9.7: INSIGHTS must not ship as a dead end while it has no content.
    func testInsightsTabIsHiddenWhileItHasNoContent() throws {
        let app = launch("history")
        XCTAssertTrue(app.buttons["History"].waitForExistence(timeout: 5),
                      "History tab bar missing")
        XCTAssertFalse(app.buttons["Insights"].exists,
                       "INSIGHTS is a placeholder and must stay hidden (§9.7)")
    }

    func testHistoryRowOpensReading() throws {
        let app = launch("history")
        assertControlsAreSane(app)

        let row = element(containing: "In-Depth Reading", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Seeded reading row missing")
        row.tap()
        XCTAssertTrue(app.buttons["OVERVIEW"].waitForExistence(timeout: 5),
                      "Tapping a history row did not open the reading")
    }

    func testSettingsReachesPrivacyExplainer() throws {
        let app = launch("settings")
        assertControlsAreSane(app)

        button(containing: "YOUR PRIVACY", in: app).tap()
        XCTAssertTrue(element(containing: "deleted immediately", in: app).waitForExistence(timeout: 5),
                      "Your Privacy row did not open the explainer")
    }

    func testShareShowsActions() throws {
        let app = launch("share")
        assertControlsAreSane(app)
        XCTAssertTrue(app.buttons["Save to Photos"].waitForExistence(timeout: 5))
    }

    func testPaywallControlsAreSane() throws {
        let app = launch("paywall")
        assertControlsAreSane(app)
        XCTAssertTrue(app.buttons["Close"].isHittable, "Paywall close is not hittable")

        // The CTA reflects what it will actually do: "Continue" with nothing selected,
        // then "Subscribe" or "Start Free Trial" once a product is chosen. The painted
        // build hardcoded it to "Subscribe" in every state, which made this assertion
        // pass while the button misdescribed itself.
        //
        // Local StoreKit is broken on this toolchain (see StoreManagerTests), so no
        // products load and only the resting label is reachable here. Skip rather than
        // assert a state this environment cannot produce.
        let resting = app.buttons["Continue"]
        XCTAssertTrue(resting.waitForExistence(timeout: 5), "Paywall CTA missing")

        guard app.buttons["Subscribe"].exists || app.buttons["Start Free Trial"].exists else {
            throw XCTSkip("Local StoreKit configuration supplied no products — broken toolchain environment")
        }
    }
}

/// The sound toggle on Home.
final class MuteButtonTests: XCTestCase {

    func testMuteButtonTogglesAndPersists() throws {
        let app = XCUIApplication()
        app.launchEnvironment["DEBUG_ROUTE"] = "home"
        app.launch()
        RunLoop.current.run(until: Date().addingTimeInterval(3))

        // The preference persists, so assert on the transition, not a presumed start.
        let soundOn = app.buttons["Sound on"]
        let soundOff = app.buttons["Sound off"]
        XCTAssertTrue(
            soundOn.waitForExistence(timeout: 5) || soundOff.waitForExistence(timeout: 1),
            "Sound toggle missing from Home"
        )
        let startsMuted = soundOff.exists
        let initial = startsMuted ? soundOff : soundOn
        let flipped = startsMuted ? soundOn : soundOff

        initial.tap()
        XCTAssertTrue(flipped.waitForExistence(timeout: 3),
                      "Tapping the toggle did not flip the sound state")

        app.terminate()
        app.launch()
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        XCTAssertTrue(flipped.waitForExistence(timeout: 5),
                      "Sound preference did not persist across launches")

        flipped.tap()
    }
}

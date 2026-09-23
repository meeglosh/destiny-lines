import XCTest

/// Navigation and layout cover for the restored flow: intro → onboarding → auth → tabs.
///
/// The layout assertions are inherited from the painted build's regressions and still
/// earn their place: build 1 placed every control with `.position`, making them all
/// full-screen and untappable, and build 4's aspect-fill pushed controls off the right
/// edge. Controls must have distinct frames, sit on screen, and actually navigate.
final class FlowTests: XCTestCase {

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

    private func button(containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    private func assertControlsAreSane(
        _ app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let screen = app.windows.firstMatch.frame
        var seen: [CGRect] = []
        for control in app.buttons.allElementsBoundByIndex {
            guard control.isHittable else { continue }
            let frame = control.frame
            guard frame.width > 0, frame.height > 0 else { continue }

            XCTAssertFalse(
                frame.width >= screen.width && frame.height >= screen.height * 0.9,
                "Control '\(control.label)' fills the screen — .position regression",
                file: file, line: line
            )
            // Horizontal only. Build 4's aspect-fill pushed controls off the right edge,
            // which is what this catches; vertical overflow is just a scrollable screen
            // with content below the fold, which every screen here has.
            XCTAssertTrue(
                frame.minX >= screen.minX - 1 && frame.maxX <= screen.maxX + 1,
                "Control '\(control.label)' sits outside the screen horizontally",
                file: file, line: line
            )
            XCTAssertFalse(
                seen.contains(frame),
                "Control '\(control.label)' shares a frame with another",
                file: file, line: line
            )
            seen.append(frame)
        }
    }

    // MARK: - First run

    func testIntroAdvancesToOnboarding() throws {
        let app = launch("intro")
        assertControlsAreSane(app)
        XCTAssertTrue(element(containing: "Welcome to", in: app).waitForExistence(timeout: 5))

        // Skip is the fast path through the carousel.
        button(containing: "Skip", in: app).tap()
        XCTAssertTrue(element(containing: "Discover the secrets hidden", in: app).waitForExistence(timeout: 5),
                      "Intro did not reach onboarding")
    }

    /// §9.7 of the original flow: the terms step is mandatory. Skip jumps to it rather
    /// than past it, and Get Started stays disabled until the box is ticked.
    func testOnboardingCannotBypassTheTermsAgreement() throws {
        let app = launch("onboarding")
        assertControlsAreSane(app)

        button(containing: "Skip", in: app).tap()
        XCTAssertTrue(element(containing: "Terms of", in: app).waitForExistence(timeout: 5),
                      "Skip did not land on the terms step")

        let getStarted = button(containing: "Get Started", in: app)
        XCTAssertTrue(getStarted.waitForExistence(timeout: 5))
        XCTAssertFalse(getStarted.isEnabled, "Get Started must stay disabled until the terms are agreed")

        button(containing: "I agree", in: app).tap()
        XCTAssertTrue(getStarted.isEnabled, "Agreeing did not enable Get Started")
    }

    func testAuthOffersBothModes() throws {
        let app = launch("auth")
        assertControlsAreSane(app)
        XCTAssertTrue(element(containing: "Welcome Back", in: app).waitForExistence(timeout: 5))

        button(containing: "Don't have an account", in: app).tap()
        XCTAssertTrue(element(containing: "Create Account", in: app).waitForExistence(timeout: 5),
                      "Could not switch to sign-up")
    }

    // MARK: - Tabs

    func testTabBarReachesEveryTab() throws {
        let app = launch("home")
        assertControlsAreSane(app)
        XCTAssertTrue(element(containing: "Ready for Your Reading", in: app).waitForExistence(timeout: 5))

        app.buttons["History"].tap()
        XCTAssertTrue(element(containing: "Your Readings", in: app).waitForExistence(timeout: 5),
                      "History tab did not appear")

        app.buttons["Profile"].tap()
        XCTAssertTrue(element(containing: "Sign Out", in: app).waitForExistence(timeout: 5),
                      "Profile tab did not appear")

        app.buttons["Home"].tap()
        XCTAssertTrue(element(containing: "Ready for Your Reading", in: app).waitForExistence(timeout: 5),
                      "Home tab did not return")
    }

    func testHomeOffersBothCaptureRoutes() throws {
        let app = launch("home")
        XCTAssertTrue(button(containing: "Take Photo", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(button(containing: "Upload Photo", in: app).waitForExistence(timeout: 5))
    }

    func testHistoryRowOpensTheReading() throws {
        let app = launch("history")
        assertControlsAreSane(app)
        let row = element(containing: "rare warmth", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Seeded reading row missing")
        row.tap()
        XCTAssertTrue(element(containing: "Life Line", in: app).waitForExistence(timeout: 5),
                      "Row did not open the reading")
    }

    func testEmptyHistoryOffersAWayToStart() throws {
        let app = launch("history-empty")
        XCTAssertTrue(element(containing: "No readings yet", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(button(containing: "Start a Reading", in: app).isHittable)
    }

    func testReadingShowsEveryLineAndCanBeShared() throws {
        let app = launch("reading")
        assertControlsAreSane(app)
        for line in ["Life Line", "Head Line", "Heart Line", "Fate Line", "Overall Reading"] {
            XCTAssertTrue(element(containing: line, in: app).waitForExistence(timeout: 5),
                          "\(line) missing from the reading")
        }
        XCTAssertTrue(app.buttons["Share reading"].isHittable)
        XCTAssertTrue(app.buttons["Close"].isHittable)
    }

    /// §6.1/§9.10: the processor disclosure must be reachable inside the app.
    func testProfileReachesThePrivacyExplainer() throws {
        let app = launch("profile")
        assertControlsAreSane(app)
        button(containing: "Your Privacy", in: app).tap()
        XCTAssertTrue(element(containing: "deleted immediately", in: app).waitForExistence(timeout: 5),
                      "Privacy explainer did not open")
        XCTAssertTrue(element(containing: "OpenAI", in: app).exists,
                      "The explainer must name the processor")
    }

    func testPaywallControlsAreSane() throws {
        let app = launch("paywall")
        assertControlsAreSane(app)
        XCTAssertTrue(app.buttons["Close"].isHittable, "Paywall close is not hittable")
        XCTAssertTrue(button(containing: "Restore Purchases", in: app).waitForExistence(timeout: 5))

        // Local StoreKit is broken on this toolchain (see StoreManagerTests), so no
        // products load and only the resting CTA is reachable.
        let resting = button(containing: "Choose a Plan", in: app)
        let subscribe = button(containing: "Subscribe", in: app)
        let trial = button(containing: "Start Free Trial", in: app)
        XCTAssertTrue(resting.exists || subscribe.exists || trial.exists, "Paywall CTA missing")
    }
}

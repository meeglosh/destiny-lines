import Foundation
import Testing
@testable import DestinyLines

@MainActor
struct AppStateTests {
    @Test func launchesInLaunchingPhaseWithEmptyPath() {
        let state = AppState()
        #expect(state.phase == .launching)
        #expect(state.path.isEmpty)
        #expect(state.showPaywall == false)
    }

    @Test func entryPhaseFollowsStoredProgress() {
        let state = AppState()
        state.hasSeenIntro = false
        state.hasAcceptedTerms = false
        #expect(state.entryPhase(isSignedIn: false) == .intro)

        state.hasSeenIntro = true
        #expect(state.entryPhase(isSignedIn: false) == .onboarding)

        state.hasAcceptedTerms = true
        #expect(state.entryPhase(isSignedIn: false) == .auth)
        #expect(state.entryPhase(isSignedIn: true) == .tabs)
    }

    /// Signing out must not strand a pushed screen or a presented paywall behind the
    /// auth screen.
    @Test func signingOutClearsNavigation() {
        let state = AppState()
        state.hasSeenIntro = true
        state.hasAcceptedTerms = true
        state.enterApp()
        state.navigate(.privacyExplainer)
        state.showPaywall = true

        state.signedOut()

        #expect(state.phase == .auth)
        #expect(state.path.isEmpty)
        #expect(state.showPaywall == false)
    }

    @Test func enteringTheAppLandsOnHomeWithNothingPushed() {
        let state = AppState()
        state.navigate(.privacyExplainer)
        state.enterApp()
        #expect(state.phase == .tabs)
        #expect(state.tab == .home)
        #expect(state.path.isEmpty)
    }
}

/// The §6 reading JSON decodes into the app model, including snake_case keys and
/// free-tier omissions.
struct ReadingDecodingTests {
    @Test func decodesServerReadingJSON() throws {
        let json = """
        {
          "version": 1,
          "tier": "free",
          "summary": "A summary.",
          "lines": {
            "life":  { "title": "Life Line",  "subtitle": "Your vitality and major life changes.", "body": "Body.", "traits": [] },
            "head":  { "title": "Head Line",  "subtitle": "Your mind, intellect and decision making.", "body": "Body.", "traits": [] },
            "heart": { "title": "Heart Line", "subtitle": "Your emotions, love and relationships.", "body": "Body.", "traits": [] },
            "fate":  { "title": "Fate Line",  "subtitle": "Your path, purpose and destiny.", "body": "Body.", "traits": [] }
          },
          "timeline": { "near_future": "Soon.", "this_year": null, "long_term": null },
          "key_insights": ["One.", "Two."]
        }
        """.data(using: .utf8)!

        let content = try JSONDecoder().decode(ReadingContent.self, from: json)
        #expect(content.tier == .free)
        #expect(content.timeline.nearFuture == "Soon.")
        #expect(content.timeline.thisYear == nil)
        #expect(content.keyInsights.count == 2)
        #expect(content.lines.ordered.map(\.kind) == [.life, .head, .heart, .fate])
    }
}

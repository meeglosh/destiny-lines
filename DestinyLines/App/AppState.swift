import Foundation
import Observation
import SwiftUI

/// App-wide session and navigation state.
///
/// The flow mirrors the original expo-router app: `intro → onboarding → auth → tabs`,
/// with the paywall presented modally and the reading result pushed over the tabs.
/// `index.tsx` decided the entry point from stored progress and session; `entryPhase`
/// does the same job here.
@Observable
@MainActor
final class AppState {

    enum Phase {
        /// Deciding where to send the user; the root shows nothing yet.
        case launching
        /// First run: the four-slide carousel.
        case intro
        /// Disclaimer + terms agreement.
        case onboarding
        /// Sign in or sign up.
        case auth
        /// Signed in, inside the tab shell.
        case tabs
    }

    enum Tab: Hashable {
        case home, history, profile
    }

    enum Route: Hashable {
        case readingResult(Reading)
        case privacyExplainer
    }

    var phase: Phase = .launching
    var tab: Tab = .home
    var path: [Route] = []
    var showPaywall = false
    var showScanner = false

    // MARK: - First-run progress
    //
    // The original stored these in AsyncStorage and read them in `index.tsx`. The
    // Keychain holds the session itself (see IdentityStore); these two are plain
    // preferences and belong in UserDefaults.

    private enum Keys {
        static let seenIntro = "seenIntro"
        static let acceptedTerms = "acceptedTerms"
    }

    var hasSeenIntro: Bool {
        get { UserDefaults.standard.bool(forKey: Keys.seenIntro) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.seenIntro) }
    }

    var hasAcceptedTerms: Bool {
        get { UserDefaults.standard.bool(forKey: Keys.acceptedTerms) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.acceptedTerms) }
    }

    /// Where a launch should land, given stored progress and whether a session exists.
    func entryPhase(isSignedIn: Bool) -> Phase {
        if !hasSeenIntro { return .intro }
        if !hasAcceptedTerms { return .onboarding }
        return isSignedIn ? .tabs : .auth
    }

    // MARK: - Navigation

    func navigate(_ route: Route) {
        path.append(route)
    }

    func popToRoot() {
        path.removeAll()
    }

    /// Called after a successful sign-in or sign-up.
    func enterApp() {
        path.removeAll()
        tab = .home
        phase = .tabs
    }

    /// Called on sign-out or account deletion: back to auth, keeping intro/terms done.
    func signedOut() {
        path.removeAll()
        showPaywall = false
        showScanner = false
        phase = .auth
    }
}

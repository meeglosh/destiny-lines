import SwiftUI

/// The app shell. `app/index.tsx` chose an entry point from stored progress and session;
/// this does the same, then hosts either a full-screen flow step or the tab shell.
struct RootView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore

    var body: some View {
        @Bindable var appState = appState

        Group {
            switch appState.phase {
            case .launching:
                Color.clear.appBackground()
            case .intro:
                IntroView()
            case .onboarding:
                OnboardingView()
            case .auth:
                AuthView()
            case .tabs:
                TabShell()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: appState.phase)
        .fullScreenCover(isPresented: $appState.showPaywall) {
            PaywallView()
        }
        .fullScreenCover(isPresented: $appState.showScanner) { ScannerView() }
        .task { await decideEntry() }
    }

    /// Resolve the stored session before choosing a destination, so a signed-in launch
    /// goes straight to the tabs rather than flashing the auth screen first.
    private func decideEntry() async {
        if applyDebugRoute() { return }

        var signedIn = false
        if APIClient.shared.hasStoredIdentity {
            signedIn = ((try? await APIClient.shared.ensureSession()) != nil)
        }
        appState.phase = appState.entryPhase(isSignedIn: signedIn)
    }

    /// Returns true when a debug route took over, so the normal entry logic is skipped.
    private func applyDebugRoute() -> Bool {
        #if DEBUG
        guard let route = ProcessInfo.processInfo.environment["DEBUG_ROUTE"] else { return false }

        // First-run progress lives in UserDefaults, which survives app launches on a
        // simulator — so without this a debug launch inherits whatever an earlier test
        // left behind, and "intro" would jump straight past onboarding.
        appState.hasSeenIntro = false
        appState.hasAcceptedTerms = false

        readingStore.removeAll()
        let sample = Reading(
            id: UUID(),
            createdAt: .now,
            tier: .premium,
            content: ReadingContent(
                version: 1,
                tier: .premium,
                summary: "A palm of rare warmth and steady purpose.",
                lines: PalmLines(
                    life: PalmLine(title: "Life Line", subtitle: "Your vitality and major life changes.",
                                   body: "Deep and unbroken, your life line sweeps wide around the mount of Venus, a sign of stamina and appetite for the world.",
                                   traits: ["Resilient", "Warm", "Steady"]),
                    head: PalmLine(title: "Head Line", subtitle: "Your mind, intellect and decision making.",
                                   body: "Long and gently sloped, your head line shows a mind that weighs before it leaps, then commits without looking back.",
                                   traits: ["Curious", "Deliberate"]),
                    heart: PalmLine(title: "Heart Line", subtitle: "Your emotions, love and relationships.",
                                    body: "Rising toward the first finger, your heart line marks a romantic who chooses carefully and holds on long.",
                                    traits: ["Loyal", "Devoted"]),
                    fate: PalmLine(title: "Fate Line", subtitle: "Your path, purpose and destiny.",
                                   body: "A clear fate line climbing from the wrist speaks of a path chosen early and walked with conviction.",
                                   traits: ["Driven", "Purposeful"])
                ),
                timeline: Timeline(
                    nearFuture: "A door you knocked on months ago finally opens; enter without apology.",
                    thisYear: "The year rewards patient building over quick wins. The lines favor foundations.",
                    longTerm: "The long road bends toward work that carries your name and a table full of friends."
                ),
                keyInsights: [
                    "Strong intuition guides your decisions and your path.",
                    "A loyal heart and deep connections define you.",
                    "Creative thinking brings success in unique ways.",
                    "Bright opportunities lie ahead; stay open to new paths.",
                ]
            )
        )

        switch route {
        case "intro":
            appState.phase = .intro
        case "onboarding":
            appState.phase = .onboarding
        case "auth":
            appState.phase = .auth
        case "home":
            appState.phase = .tabs
            appState.tab = .home
        case "history":
            readingStore.add(sample)
            appState.phase = .tabs
            appState.tab = .history
        case "history-empty":
            appState.phase = .tabs
            appState.tab = .history
        case "profile":
            appState.phase = .tabs
            appState.tab = .profile
        case "reading":
            appState.phase = .tabs
            appState.navigate(.readingResult(sample))
        case "privacy":
            appState.phase = .tabs
            appState.navigate(.privacyExplainer)
        case "scanner", "processing":
            appState.phase = .tabs
            appState.showScanner = true
        case "paywall":
            appState.phase = .tabs
            appState.showPaywall = true
        default:
            return false
        }
        return true
        #else
        return false
        #endif
    }
}

/// The tab shell: the selected screen with the floating bar over it, and flow screens
/// pushed on top.
private struct TabShell: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        NavigationStack(path: $appState.path) {
            VStack(spacing: 0) {
                Group {
                    switch appState.tab {
                    case .home:    HomeView()
                    case .history: HistoryView()
                    case .profile: ProfileView()
                    }
                }

                FloatingTabBar(selection: $appState.tab)
                    .padding(.vertical, 8)
            }
            .appBackground()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: AppState.Route.self) { route in
                switch route {
                case .readingResult(let reading):
                    ReadingResultView(reading: reading)
                case .privacyExplainer:
                    PrivacyExplainerView()
                }
            }
        }
        .tint(Theme.primary)
    }
}

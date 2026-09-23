import SwiftUI

/// The four-slide welcome carousel, ported from `app/intro.tsx`.
///
/// Slide copy and icons are the original's verbatim. Paging uses a `TabView` in page
/// style, which gives the same swipe-and-dots behaviour the ScrollView plus pagination
/// dots provided there, and a light haptic fires on each page change as it did.
struct IntroView: View {
    @Environment(AppState.self) private var appState

    @State private var index = 0

    private struct Slide: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let subtitle: String
        let description: String
    }

    private let slides: [Slide] = [
        Slide(icon: "hand.raised.fill",
              title: "Welcome to\nDestiny Lines",
              subtitle: "The Magical AI Palm Reader",
              description: "Discover the ancient art of palmistry powered by cutting-edge AI technology. Your destiny awaits in the lines of your palm."),
        Slide(icon: "sparkles",
              title: "AI-Powered\nInsights",
              subtitle: "Advanced Palm Analysis",
              description: "Advanced AI vision analyzes the lines of your palm, revealing insights about your personality, relationships, and life path."),
        Slide(icon: "party.popper.fill",
              title: "Be the Life\nof the Party",
              subtitle: "Share the Magic",
              description: "Amaze your friends and family with AI palm readings! Perfect for gatherings, parties, and creating unforgettable moments together."),
        Slide(icon: "chart.line.uptrend.xyaxis",
              title: "Detailed\nReadings",
              subtitle: "Comprehensive Analysis",
              description: "Get in-depth readings of your Heart, Head, Life, and Fate lines, plus special marks and personalized guidance for your journey."),
    ]

    private var isLast: Bool { index == slides.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                LinkButton(title: "Skip") { finish() }
            }
            .padding(.horizontal, Theme.screenPadding)

            TabView(selection: $index) {
                ForEach(Array(slides.enumerated()), id: \.element.id) { position, slide in
                    slideView(slide).tag(position)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))
            .onChange(of: index) { _, _ in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }

            PrimaryButton(title: isLast ? "Get Started" : "Next") {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if isLast {
                    finish()
                } else {
                    withAnimation { index += 1 }
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
        }
        .appBackground(gradient: true)
    }

    private func slideView(_ slide: Slide) -> some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)

            Image(systemName: slide.icon)
                .font(.system(size: 88, weight: .regular))
                .foregroundStyle(Theme.primary)
                .shadow(color: Theme.primary.opacity(0.4), radius: 24)
                .accessibilityHidden(true)

            VStack(spacing: 10) {
                Text(slide.title)
                    .font(Typography.title)
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.center)

                Text(slide.subtitle)
                    .font(Typography.subtitle)
                    .foregroundStyle(Theme.primary)
                    .multilineTextAlignment(.center)
            }

            Text(slide.description)
                .font(Typography.body)
                .lineSpacing(Typography.bodyLineSpacing)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.screenPadding)
        .accessibilityElement(children: .combine)
    }

    private func finish() {
        appState.hasSeenIntro = true
        appState.phase = appState.hasAcceptedTerms ? .auth : .onboarding
    }
}

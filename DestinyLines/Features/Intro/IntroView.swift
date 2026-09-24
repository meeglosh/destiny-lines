import SwiftUI

struct IntroView: View {
    @Environment(AppState.self) private var appState
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                CelestialHeader(subtitle: "A moment of wonder")
                Spacer(minLength: 20)
                Image("CelestialMark").resizable().scaledToFit().frame(width: 180, height: 180)
                    .shadow(color: Theme.primary.opacity(0.18), radius: 30)
                CelestialBadge(title: "WELCOME TO DESTINY LINES")
                Text("The universe is vast.\nStart with your hands.").font(Typography.title).multilineTextAlignment(.center)
                Text("Explore the ancient art of palmistry through a new lens. A personal AI reading, a quiet moment, a different perspective.")
                    .font(Typography.body).lineSpacing(5).multilineTextAlignment(.center).foregroundStyle(Theme.textSecondary)
                GlassCard {
                    VStack(alignment: .leading, spacing: 18) {
                        Label("Photograph your palm", systemImage: "camera")
                        Label("Discover your four major lines", systemImage: "sparkles")
                        Label("Keep your reflections in a journal", systemImage: "book.closed")
                    }.font(Typography.body)
                }
                PrimaryButton(title: "Begin Your Journey") {
                    appState.hasSeenIntro = true
                    appState.phase = .onboarding
                }
                Text("For entertainment. Your future is yours to shape.").font(Typography.caption).foregroundStyle(Theme.textSecondary)
            }.padding(24)
        }.foregroundStyle(Theme.text).appBackground(gradient: true)
    }
}

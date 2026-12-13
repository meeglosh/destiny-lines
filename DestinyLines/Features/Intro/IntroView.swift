import SwiftUI

struct IntroView: View {
    @Environment(AppState.self) private var appState
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Wordmark()
                HandArtwork()
                    .frame(height: 280)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Read what the lines of your palm say")
                        .font(Typography.title)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("A written reading of your heart, head, life and fate lines, kept in a journal you can return to.")
                        .font(Typography.body).lineSpacing(Typography.bodyLineSpacing)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 24)
                VStack(alignment: .leading, spacing: 0) {
                    step(1, "Photograph your palm")
                    step(2, "Read your four major lines")
                    step(3, "Keep each reading in your journal")
                }
                .padding(.top, 24)
                PrimaryButton(title: "Get started") {
                    appState.hasSeenIntro = true
                    appState.phase = .onboarding
                }
                .padding(.top, 32)
                Text("For entertainment. Your future is yours to shape.")
                    .font(Typography.caption).foregroundStyle(Theme.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)
            }
            .padding(Theme.screenPadding)
        }
        .foregroundStyle(Theme.text).appBackground()
    }
    private func step(_ number: Int, _ text: String) -> some View {
        HStack(spacing: 12) {
            Text("\(number)").font(Typography.caption).monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 24, height: 24)
                .overlay(Circle().strokeBorder(Theme.hairlineStrong, lineWidth: 1))
            Text(text).font(Typography.body)
        }
        .frame(minHeight: 40)
    }
}

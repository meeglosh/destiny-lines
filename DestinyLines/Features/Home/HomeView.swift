import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore
    @Environment(AudioPlayer.self) private var audio
    var body: some View {
        JournalScreen {
            HStack {
                Text("DESTINY LINES").font(Typography.caption).tracking(3)
                Spacer()
                Button { audio.toggleMute() } label: {
                    Image(systemName: audio.isMuted ? "speaker.slash" : "speaker.wave.2")
                        .frame(width: 44, height: 44)
                }.accessibilityLabel(audio.isMuted ? "Sound off" : "Sound on")
            }.foregroundStyle(Theme.gold)
            VStack(spacing: 8) {
                PalmSeal()
                Text("A little wonder.\nIn the palm of your hand.")
                    .font(.custom("Georgia", size: 32, relativeTo: .largeTitle))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text("Explore your lines. Find a new perspective.")
                    .font(Typography.bodyText).foregroundStyle(Theme.goldLight.opacity(0.65)).padding(.top, 8)
            }.frame(maxWidth: .infinity)
            JournalButton(title: "New Reading", icon: "sparkles") { appState.tab = .read }
            HStack {
                Label("One photo", systemImage: "camera")
                Spacer()
                Label("Made for reflection", systemImage: "sparkle")
            }.font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.6))
            if let latest = readingStore.readings.first {
                JournalRow(icon: "book.closed", title: "Your latest reading", subtitle: latest.createdAt.formatted(date: .abbreviated, time: .omitted)) {
                    appState.navigate(.reading(latest))
                }
            }
            Text("A moment of curiosity, for entertainment only.").font(Typography.fine).foregroundStyle(Theme.goldLight.opacity(0.5)).frame(maxWidth: .infinity)
        }
    }
}

struct InsightsView: View {
    @Environment(ReadingStore.self) private var readingStore
    var body: some View {
        JournalScreen {
            JournalHeader(eyebrow: "A moment to reflect", title: "Your insights", subtitle: "Thoughts to carry with you from your latest reading.")
            if let reading = readingStore.readings.first {
                ForEach(reading.content.keyInsights, id: \.self) { insight in
                    ReadingCard { Text(insight).font(Typography.bodyText).frame(maxWidth: .infinity, alignment: .leading) }
                }
            } else {
                PalmSeal().frame(maxWidth: .infinity)
                Text("Your story starts with a reading.").font(Typography.heading)
                Text("When you’re ready, your personal reflections will appear here.").font(Typography.bodyText)
            }
        }
    }
}

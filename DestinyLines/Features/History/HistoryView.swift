import SwiftUI

struct HistoryView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore
    var body: some View {
        JournalScreen {
            JournalHeader(eyebrow: "Your personal collection", title: "The reading room.", subtitle: "A place to return to. A new perspective each time.")
            if readingStore.readings.isEmpty {
                PalmSeal().frame(maxWidth: .infinity)
                Text("Your first chapter awaits.").font(Typography.heading)
                Text("Your readings will be saved here, ready whenever you want to revisit them.").font(Typography.bodyText)
            } else {
                ForEach(readingStore.readings) { reading in
                    JournalRow(icon: "book.closed", title: reading.createdAt.formatted(date: .abbreviated, time: .omitted), subtitle: reading.tier == .premium ? "In-Depth Reading" : "Overview") {
                        appState.navigate(.reading(reading))
                    }
                }
            }
            JournalButton(title: "New Reading", icon: "plus") { appState.tab = .read }
        }
    }
}

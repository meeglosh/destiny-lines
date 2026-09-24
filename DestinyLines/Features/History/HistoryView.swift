import SwiftUI

struct HistoryView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var store
    @State private var error: String?
    @State private var search = ""
    private var filtered: [Reading] {
        search.isEmpty ? store.readings : store.readings.filter { $0.content.summary.localizedCaseInsensitiveContains(search) }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                CelestialHeader(subtitle: "Your personal journal")
                Text("Your readings,\ncollected in the stars.").font(Typography.title)
                Text("Return to a moment. Discover a new perspective.").font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                if let error {
                    Text(error).font(Typography.caption).foregroundStyle(Theme.warning)
                    Button("Try again") { Task { await refresh() } }.foregroundStyle(Theme.primary)
                }
                if store.readings.isEmpty {
                    GlassCard {
                        VStack(spacing: 20) {
                            Image("CelestialJournal").resizable().scaledToFit().frame(height: 160).accessibilityHidden(true)
                            Text("Your story starts here").font(Typography.titleSmall)
                            Text("Your saved readings will appear here after your first palm scan.")
                                .font(Typography.body).multilineTextAlignment(.center).foregroundStyle(Theme.textSecondary)
                            PrimaryButton(title: "Start a Reading") { appState.showScanner = true }
                        }.frame(maxWidth: .infinity).padding(.vertical, 16)
                    }
                } else {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.highlight)
                        TextField("Search your readings", text: $search).font(Typography.body)
                    }.padding(16).background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
                    Text("\(store.readings.count) SAVED REVELATIONS").font(Typography.caption).tracking(1.4).foregroundStyle(Theme.highlight)
                    ForEach(filtered) { reading in
                        Button { appState.navigate(.readingResult(reading)) } label: {
                            GlassCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "hand.raised").foregroundStyle(Theme.primary)
                                        Text(reading.createdAt.formatted(date: .abbreviated, time: .shortened)).font(Typography.caption).foregroundStyle(Theme.highlight)
                                        Spacer()
                                        Image(systemName: "chevron.right").foregroundStyle(Theme.primary)
                                    }
                                    Text(reading.content.summary).font(Typography.subtitle).lineLimit(3).multilineTextAlignment(.leading)
                                    Text(reading.tier == .premium ? "DESTINY PASS · IN-DEPTH" : "PALM READING · OVERVIEW").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                                }
                            }
                        }.buttonStyle(.plain)
                    }
                    if filtered.isEmpty { Text("No readings match your search.").font(Typography.body) }
                }
            }.padding(20)
        }.foregroundStyle(Theme.text).appBackground().task { await refresh() }.refreshable { await refresh() }
    }
    private func refresh() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["DEBUG_ROUTE"] != nil { return }
        #endif
        do { store.replaceAll(try await APIClient.shared.fetchReadings()); error = nil }
        catch { self.error = "We couldn't refresh your journal. Saved readings are still available." }
    }
}

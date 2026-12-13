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
                PageHeader(title: "Journal",
                           detail: store.readings.isEmpty ? nil : "\(store.readings.count) saved \(store.readings.count == 1 ? "reading" : "readings")")
                if let error {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(error).font(Typography.secondary).foregroundStyle(Theme.warning)
                        Button("Try again") { Task { await refresh() } }
                            .font(Typography.label).foregroundStyle(Theme.primary)
                    }
                }
                if store.readings.isEmpty {
                    AppCard(padding: 24) {
                        VStack(spacing: 16) {
                            Image("CelestialJournal").resizable().scaledToFit().frame(height: 144).accessibilityHidden(true)
                            VStack(spacing: 8) {
                                Text("Your story starts here").font(Typography.titleSmall)
                                Text("Your saved readings will appear here after your first palm scan.")
                                    .font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                                    .multilineTextAlignment(.center).lineSpacing(Typography.secondaryLineSpacing)
                            }
                            PrimaryButton(title: "Start a reading") { appState.showScanner = true }
                                .padding(.top, 8)
                        }.frame(maxWidth: .infinity)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.system(size: 16)).foregroundStyle(Theme.textMuted)
                        TextField("Search", text: $search, prompt: Text("Search").foregroundStyle(Theme.textMuted))
                            .font(Typography.body)
                    }
                    .padding(.horizontal, 16).frame(minHeight: 48)
                    .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: Theme.buttonRadius).strokeBorder(Theme.hairline, lineWidth: 1))
                    VStack(spacing: 12) {
                        ForEach(filtered) { reading in
                            Button { appState.navigate(.readingResult(reading)) } label: {
                                AppCard {
                                    HStack(alignment: .top, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Text(reading.createdAt.formatted(date: .abbreviated, time: .shortened))
                                                .font(Typography.caption).foregroundStyle(Theme.textMuted)
                                            Text(reading.content.summary).font(Typography.body).lineLimit(3)
                                                .multilineTextAlignment(.leading)
                                            Text(reading.tier == .premium ? "In-depth reading" : "Overview reading")
                                                .font(Typography.caption).foregroundStyle(Theme.textSecondary)
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(Theme.textMuted).padding(.top, 2)
                                    }
                                }
                            }.buttonStyle(PressableButtonStyle())
                        }
                    }
                    if filtered.isEmpty {
                        Text("No readings match \u{201C}\(search)\u{201D}").font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                    }
                }
            }.padding(Theme.screenPadding)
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

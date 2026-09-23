import SwiftUI

/// Reading history, ported from `app/(tabs)/history.tsx`: a title, then one glass card
/// per reading showing its date and a summary excerpt, with an empty state before the
/// first reading exists.
struct HistoryView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text("Your Readings")
                        .font(Typography.title)
                        .foregroundStyle(Theme.text)
                    Text("Every palm you've had read")
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)

                if readingStore.readings.isEmpty {
                    emptyState
                } else {
                    ForEach(readingStore.readings) { reading in
                        Button {
                            appState.navigate(.readingResult(reading))
                        } label: {
                            row(reading)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 100) // clears the floating tab bar
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 20)
        }
        .appBackground()
        .task { await refresh() }
        .refreshable { await refresh() }
    }

    private func row(_ reading: Reading) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(reading.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(Typography.label)
                        .foregroundStyle(Theme.primary)
                    Spacer()
                    Text(reading.tier == .premium ? "In-Depth" : "Overview")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.background)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Theme.highlight))
                }

                Text(reading.content.summary)
                    .font(Typography.body)
                    .lineSpacing(Typography.bodyLineSpacing)
                    .foregroundStyle(Theme.text)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        GlassCard {
            VStack(spacing: 14) {
                Image(systemName: "clock.badge.questionmark")
                    .font(.system(size: 52))
                    .foregroundStyle(Theme.primary)
                    .accessibilityHidden(true)
                Text("No readings yet")
                    .font(Typography.subtitle)
                    .foregroundStyle(Theme.text)
                Text("Your destiny awaits its first telling. Take a photo of your palm to begin.")
                    .font(Typography.secondary)
                    .lineSpacing(Typography.secondaryLineSpacing)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Start a Reading") {
                    appState.tab = .home
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func refresh() async {
        // A DEBUG_ROUTE launch seeds a sample reading locally to exercise this screen.
        // The server is the source of truth otherwise, so a successful fetch would
        // replace that seed with the real (empty) list and leave nothing to look at —
        // and a stale Keychain identity from earlier testing is enough to make the fetch
        // succeed, since the simulator keeps the Keychain across installs.
        #if DEBUG
        if ProcessInfo.processInfo.environment["DEBUG_ROUTE"] != nil { return }
        #endif
        if let server = try? await APIClient.shared.fetchReadings() {
            readingStore.replaceAll(server)
        }
    }
}

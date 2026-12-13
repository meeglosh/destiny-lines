import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readings
    @State private var account: APIClient.Account?
    @State private var accountError = false
    @State private var selectedLine: PalmLine.Kind = .heart

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Wordmark()
                VStack(alignment: .leading, spacing: 8) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        .font(Typography.secondary).foregroundStyle(Theme.textMuted)
                    Text("Read the lines of your palm").font(Typography.title)
                        .fixedSize(horizontal: false, vertical: true)
                }
                allowance
                AppCard(padding: 24) {
                    VStack(spacing: 20) {
                        PalmMap(selected: selectedLine).frame(height: 240)
                        StrokeSelector(options: PalmLine.Kind.allCases.map { ($0, $0.rawValue.capitalized) },
                                       selection: $selectedLine)
                        Text(lineDescription)
                            .font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                            .lineSpacing(Typography.secondaryLineSpacing)
                            .frame(maxWidth: .infinity, minHeight: 60, alignment: .topLeading)
                        VStack(spacing: 12) {
                            PrimaryButton(title: "Scan your palm") { appState.showScanner = true }
                            Text("Hold your palm flat in natural light")
                                .font(Typography.caption).foregroundStyle(Theme.textMuted)
                        }
                    }.frame(maxWidth: .infinity)
                }
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(title: "Latest reading", trailing: ("See all", { appState.tab = .history }))
                    if let reading = readings.readings.first {
                        Button { appState.navigate(.readingResult(reading)) } label: {
                            AppCard {
                                HStack(alignment: .top, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(reading.createdAt.formatted(date: .abbreviated, time: .omitted))
                                            .font(Typography.caption).foregroundStyle(Theme.textMuted)
                                        Text(reading.content.summary).font(Typography.body).lineLimit(3)
                                            .multilineTextAlignment(.leading)
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Theme.textMuted).padding(.top, 2)
                                }
                            }
                        }.buttonStyle(PressableButtonStyle())
                    } else {
                        Text("Your first reading starts your journal.")
                            .font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                    }
                }
                Text("For entertainment. Your future is yours to shape.")
                    .font(Typography.caption).foregroundStyle(Theme.textMuted)
                    .frame(maxWidth: .infinity)
            }.padding(Theme.screenPadding)
        }
        .foregroundStyle(Theme.text).debugScrollAnchor().appBackground()
        .task { await refresh() }.refreshable { await refresh() }
    }
    @ViewBuilder private var allowance: some View {
        Button {
            if accountError { Task { await refresh() } } else { appState.showPaywall = true }
        } label: {
            AppCard(padding: 16) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let account {
                            Text(account.subscribed ? "Destiny Pass is active" : "\(account.freeReadingsRemaining) free \(account.freeReadingsRemaining == 1 ? "reading" : "readings") left")
                                .font(Typography.label)
                            Text(account.subscribed ? "In-depth readings and narration" : "Destiny Pass adds in-depth readings")
                                .font(Typography.caption).foregroundStyle(Theme.textSecondary)
                        } else if accountError {
                            Text("Reconnect to see your readings").font(Typography.label)
                            Text("Tap to try again").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                        } else {
                            ProgressView("Loading your account").font(Typography.caption).tint(Theme.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: accountError ? "arrow.clockwise" : "chevron.right")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.textMuted)
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityHint(accountError ? "Reconnects your account" : "Opens Destiny Pass")
    }
    private var lineDescription: String {
        switch selectedLine {
        case .heart: return "The heart line is traditionally associated with connection, affection, and the way you relate to others."
        case .head: return "The head line invites reflection on curiosity, imagination, and how you approach a decision."
        case .life: return "The life line is a symbol of energy and experience. It does not predict lifespan or health."
        case .fate: return "The fate line offers a symbolic lens on purpose, change, and the paths you choose."
        }
    }
    private func refresh() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["DEBUG_ROUTE"] != nil {
            account = APIClient.Account(email: "preview@example.com", subscribed: false, subscriptionStatus: "none", freeReadingsUsed: 1, freeReadingsLimit: 3, freeReadingsRemaining: 2)
            return
        }
        #endif
        do { account = try await APIClient.shared.account(); accountError = false }
        catch { accountError = true }
        if let latest = try? await APIClient.shared.fetchReadings() { readings.replaceAll(latest) }
    }
}

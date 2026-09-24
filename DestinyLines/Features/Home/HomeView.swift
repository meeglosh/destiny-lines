import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readings
    @State private var account: APIClient.Account?
    @State private var accountError = false
    @State private var selectedLine: PalmLine.Kind = .heart

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                CelestialHeader(subtitle: "Your daily oracle")
                VStack(alignment: .leading, spacing: 8) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                        .font(Typography.caption).tracking(1.3).foregroundStyle(Theme.highlight)
                    Text("A little wonder.\nA new perspective.").font(Typography.title).foregroundStyle(Theme.text)
                    Text("Discover the stories held in your hands.").font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                }
                allowance
                GlassCard {
                    VStack(spacing: 16) {
                        CelestialBadge(title: "AI PALM READING")
                        Text("Your story, written\nin your palm").font(Typography.title).multilineTextAlignment(.center)
                        PalmMap().frame(height: 230)
                        PrimaryButton(title: "Scan Your Palm") { appState.showScanner = true }
                        Text("Hold your palm flat · Natural light recommended")
                            .font(Typography.caption).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                    }.frame(maxWidth: .infinity)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("The language of your lines").font(Typography.titleSmall)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(PalmLine.Kind.allCases) { kind in
                                Button { selectedLine = kind } label: {
                                    Text(kind.rawValue.capitalized + " Line").font(Typography.caption)
                                        .padding(.horizontal, 14).padding(.vertical, 12)
                                        .background(Capsule().fill(selectedLine == kind ? Theme.secondary : Theme.card))
                                }.buttonStyle(.plain).accessibilityAddTraits(selectedLine == kind ? .isSelected : [])
                            }
                        }
                    }
                    Text(lineDescription).font(Typography.secondary).foregroundStyle(Theme.textSecondary).lineSpacing(4)
                }
                HStack {
                    Text("Recent revelations").font(Typography.titleSmall)
                    Spacer()
                    Button("View journal") { appState.tab = .history }.font(Typography.caption).foregroundStyle(Theme.highlight)
                }
                if let reading = readings.readings.first {
                    Button { appState.navigate(.readingResult(reading)) } label: {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(reading.createdAt.formatted(date: .abbreviated, time: .omitted)).font(Typography.caption).foregroundStyle(Theme.highlight)
                                Text(reading.content.summary).font(Typography.body).lineLimit(3)
                                Label("Open reading", systemImage: "arrow.up.right").font(Typography.caption).foregroundStyle(Theme.primary)
                            }
                        }
                    }.buttonStyle(.plain)
                } else {
                    Text("Your first reading begins a journal that is uniquely yours.")
                        .font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                }
                Text("A moment of reflection, for entertainment. Your future is yours to shape.")
                    .font(Typography.subtitle).italic().multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
            }.padding(Theme.screenPadding)
        }
        .foregroundStyle(Theme.text).appBackground()
        .task { await refresh() }.refreshable { await refresh() }
    }
    @ViewBuilder private var allowance: some View {
        GlassCard(padding: 16) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles").foregroundStyle(Theme.primary)
                VStack(alignment: .leading, spacing: 5) {
                    if let account {
                        Text(account.subscribed ? "Destiny Pass is active" : "\(account.freeReadingsRemaining) complimentary readings left").font(Typography.label)
                        Text(account.subscribed ? "Explore your full reading" : "Go deeper with Destiny Pass").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                    } else if accountError {
                        Button("Reconnect to see your readings") { Task { await refresh() } }.font(Typography.label)
                    } else {
                        ProgressView("Loading your account").font(Typography.caption)
                    }
                }
                Spacer(minLength: 0)
                Button { appState.showPaywall = true } label: {
                    Image(systemName: "star.circle").font(.title2).frame(width: 44, height: 44)
                }.accessibilityLabel("Destiny Pass")
            }
        }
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

import PhotosUI
import SwiftUI

/// Home, ported from `app/(tabs)/(home)/index.tsx`: title, the readings meter in a glass
/// card, then the capture card with Take Photo / Upload Photo.
///
/// The meter reads differently here because the plans differ. The original sold monthly
/// reading quotas, so it always had a count to show. This app sells unlimited
/// subscriptions (CLAUDE.md §7.6), so the meter counts down the free allowance and
/// becomes an unlimited state once subscribed — the same component, telling the truth
/// about a different product.
///
/// Gate 1 runs behind the capture buttons even though the original had no such gate. It
/// is free, instant, and keeps non-hands off the network entirely (§6.2); a rejection
/// surfaces here rather than costing a round trip.
struct HomeView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore

    @State private var account: APIClient.Account?
    @State private var submission = PalmSubmission()
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var rejection: RejectionReason?
    @State private var errorMessage: String?

    private var remaining: Int { account?.freeReadingsRemaining ?? 0 }
    private var limit: Int { max(account?.freeReadingsLimit ?? 1, 1) }
    private var subscribed: Bool { account?.subscribed ?? false }
    private var isAnalyzing: Bool { submission.state != .idle }
    private var isOutOfReadings: Bool { !subscribed && remaining == 0 }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                meterCard
                captureCard
                Spacer(minLength: 100) // clears the floating tab bar
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 20)
        }
        .appBackground(gradient: true)
        .task { await loadAccount() }
        .refreshable { await loadAccount() }
        .sheet(isPresented: $showCamera) {
            CameraPicker { image in
                if let image { Task { await analyze(image) } }
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await analyze(image)
                }
                pickerItem = nil
            }
        }
        .alert(
            rejection?.message ?? "",
            isPresented: Binding(get: { rejection != nil }, set: { if !$0 { rejection = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            if let rejection {
                Text("\(rejection.guidance)\n\nYour free reading is still waiting — this didn't use it.")
            }
        }
        .alert("Something went wrong", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            Text("Destiny Lines")
                .font(Typography.title)
                .foregroundStyle(Theme.text)
            Text("Discover the secrets in your palm")
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Readings meter

    private var meterCard: some View {
        GlassCard {
            VStack(spacing: 16) {
                HStack {
                    Text(subscribed ? "Your Plan" : "Free Readings")
                        .font(Typography.subtitle)
                        .foregroundStyle(Theme.text)
                    Spacer()
                    Text(subscribed ? "Unlimited" : "\(remaining) / \(limit)")
                        .font(Typography.label)
                        .foregroundStyle(Theme.primary)
                }

                progressRing

                if !subscribed {
                    progressBar

                    if remaining <= 2 && remaining > 0 {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            appState.showPaywall = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 16))
                                Text("Running low on readings! Tap to see plans.")
                                    .font(Typography.secondary)
                                Spacer()
                            }
                            .foregroundStyle(Theme.warning)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var progressRing: some View {
        ZStack {
            Circle()
                .stroke(Theme.primary.opacity(0.15), lineWidth: 8)
            Circle()
                .trim(from: 0, to: subscribed ? 1 : CGFloat(remaining) / CGFloat(limit))
                .stroke(meterColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: remaining)

            VStack(spacing: 0) {
                if subscribed {
                    Image(systemName: "infinity")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(Theme.primary)
                } else {
                    Text("\(remaining)")
                        .font(Typography.meterValue)
                        .foregroundStyle(Theme.text)
                    Text("left")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .frame(width: 120, height: 120)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(subscribed
                            ? "Unlimited readings"
                            : "\(remaining) of \(limit) free readings left")
    }

    /// Lime while comfortable, amber under half, red near empty — the original's
    /// thresholds.
    private var meterColor: Color {
        let fraction = Double(remaining) / Double(limit)
        if subscribed || fraction > 0.5 { return Theme.primary }
        return fraction > 0.2 ? Theme.warning : Theme.error
    }

    private var progressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.primary.opacity(0.15))
                Capsule()
                    .fill(meterColor)
                    .frame(width: proxy.size.width * CGFloat(remaining) / CGFloat(limit))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    // MARK: - Capture

    private var captureCard: some View {
        GlassCard {
            VStack(spacing: 16) {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Theme.primary)
                    .accessibilityHidden(true)

                Text("Ready for Your Reading?")
                    .font(Typography.subtitle)
                    .foregroundStyle(Theme.text)

                Text("Capture a clear photo of your palm in good lighting for the most accurate reading.")
                    .font(Typography.secondary)
                    .lineSpacing(Typography.secondaryLineSpacing)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if isAnalyzing {
                    analyzingState
                } else if isOutOfReadings {
                    outOfReadings
                } else {
                    captureButtons
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var analyzingState: some View {
        VStack(spacing: 10) {
            ProgressView()
                .controlSize(.large)
                .tint(Theme.primary)
            Text(submission.state == .checking ? "Checking your photo..." : "Analyzing your palm...")
                .font(Typography.body)
                .foregroundStyle(Theme.primary)
            Text("Reading the lines of your destiny")
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.top, 8)
    }

    private var captureButtons: some View {
        VStack(spacing: 12) {
            PrimaryButton(title: "Take Photo") {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                showCamera = true
            }

            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                Text("Upload Photo")
                    .font(Typography.button)
                    .foregroundStyle(Theme.primary)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 32)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.secondary)
                    )
            }
        }
        .padding(.top, 8)
    }

    private var outOfReadings: some View {
        VStack(spacing: 10) {
            Text("You've used all your free readings.")
                .font(Typography.body)
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.center)
            LinkButton(title: "Subscribe for More →") {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                appState.showPaywall = true
            }
        }
        .padding(.top, 8)
    }

    // MARK: - Actions

    private func loadAccount() async {
        account = try? await APIClient.shared.account()
    }

    private func analyze(_ image: UIImage) async {
        showCamera = false
        guard let route = await submission.submit(image) else {
            if case .failed(let message) = submission.state { errorMessage = message }
            return
        }

        switch route {
        case .rejection(let reason):
            rejection = reason
        case .analyzing(let objectKey):
            await runReading(objectKey: objectKey)
        }
    }

    private func runReading(objectKey: String) async {
        do {
            let content = try await APIClient.shared.analyzePalm(objectKey: objectKey)
            let reading = Reading(id: UUID(), createdAt: .now, tier: content.tier, content: content)
            readingStore.add(reading)
            await loadAccount()
            appState.navigate(.readingResult(reading))
        } catch PipelineError.rejected(let reason) {
            rejection = reason
        } catch PipelineError.paywallRequired {
            appState.showPaywall = true
        } catch PipelineError.rateLimited {
            errorMessage = "You've reached this month's reading limit. Try again next month."
        } catch {
            errorMessage = "Your reading could not be completed. Check your connection and try again."
        }
    }
}

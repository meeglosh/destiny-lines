import SwiftUI

/// Progress follows the network request; decorative media can never delay a result.
struct AnalyzingView: View {
    let objectKey: String

    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore
    @State private var outcome: Outcome?
    @State private var failureMessage = ""
    @State private var showFailure = false

    private enum Outcome {
        case reading(Reading)
        case rejected(RejectionReason)
        case paywall
        case failed(String)
    }

    var body: some View {
        JournalScreen {
            JournalHeader(eyebrow: "02 / Discover", title: "Following your lines.", subtitle: "A moment to pause. Your reading is on its way.")
            PalmSeal().frame(maxWidth: .infinity).padding(.vertical, 32)
            ProgressView().tint(Theme.gold).frame(maxWidth: .infinity)
            Text("We’re looking at the patterns that make your palm unique.").font(Typography.bodyText).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            Label("Your photo is deleted from our servers when processing finishes.", systemImage: "lock.shield").font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.65))
        }
        .navigationBarBackButtonHidden()
        .task {
            await analyze()
        }
        .alert("The Vision Faded", isPresented: $showFailure) {
            Button("Try Again") {
                appState.popToRoot()
                appState.navigate(.capture)
            }
            Button("Not Now", role: .cancel) {
                appState.popToRoot()
            }
        } message: {
            Text(failureMessage)
        }
    }

    // MARK: - Pipeline

    private func analyze() async {
        do {
            let content = try await withTimeout(seconds: 60) {
                try await SupabaseService.shared.analyzePalm(objectKey: objectKey)
            }
            let reading = Reading(id: UUID(), createdAt: .now, tier: content.tier, content: content)
            readingStore.add(reading)
            outcome = .reading(reading)
        } catch PipelineError.rejected(let reason) {
            outcome = .rejected(reason)
        } catch PipelineError.paywallRequired {
            outcome = .paywall
        } catch PipelineError.rateLimited {
            outcome = .failed("The spirits need a moment to rest. Try again shortly.")
        } catch {
            outcome = .failed("The vision would not come into focus. Your free reading has not been used — try again.")
        }
        advanceIfReady()
    }

    private func advanceIfReady() {
        guard let outcome else { return }

        switch outcome {
        case .reading(let reading):
            appState.showReading(reading)
        case .rejected(let reason):
            appState.popToRoot()
            appState.navigate(.rejection(reason))
        case .paywall:
            appState.popToRoot()
            appState.showPaywall = true
        case .failed(let message):
            failureMessage = message
            showFailure = true
        }
    }
}

/// Race a task against a timeout.
func withTimeout<T: Sendable>(
    seconds: Double,
    _ work: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await work() }
        group.addTask {
            try await Task.sleep(for: .seconds(seconds))
            throw PipelineError.timeout
        }
        guard let first = try await group.next() else { throw PipelineError.timeout }
        group.cancelAll()
        return first
    }
}

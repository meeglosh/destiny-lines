import SwiftUI

/// A brief welcome while anonymous sign-in starts.
struct SplashView: View {
    let onFinished: () -> Void

    @State private var progress: CGFloat = 0.05

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                PalmSeal()
                Text("Destiny Lines").font(Typography.wordmark)
                Text("A little wonder awaits.").font(Typography.bodyText)
                ProgressView().tint(Theme.gold).padding(.top, 24)
            }.foregroundStyle(Theme.goldLight)
        }
        .task { await start() }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4)) { progress = 0.9 }
        }
    }

    /// Minimum time on screen — long enough to read the booth and hear the music start.
    private static let minimumDisplay: Duration = .milliseconds(500)

    private func start() async {
        // Sign-in runs alongside the floor, so a slow network can extend the splash but
        // a fast one can never cut it short.
        async let floor: Void = { try? await Task.sleep(for: Self.minimumDisplay) }()
        async let session: Void = { try? await SupabaseService.shared.ensureSession() }()
        _ = await (floor, session)

        withAnimation(.easeOut(duration: 0.2)) { progress = 1 }
        try? await Task.sleep(for: .milliseconds(180))
        onFinished()
    }
}

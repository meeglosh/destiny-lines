import PhotosUI
import SwiftUI

/// Capture over the painted camera background. The ribbon title, preview frame, two row
/// plates and the tip plate are painted; this supplies the live labels, icons and the
/// §6.1 privacy line.
struct CaptureView: View {
    /// True when this view is the READ tab's resting content rather than a pushed flow
    /// screen — no back button, and the global nav bar is visible beneath it.
    var isTabRoot = false

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var submission = PalmSubmission()
    @State private var photosItem: PhotosPickerItem?
    @State private var showLibraryPicker = false
    @State private var photoError: String?

    var body: some View {
        JournalScreen {
            if !isTabRoot { JournalBack() }
            JournalHeader(eyebrow: "Your reading begins here", title: "Meet your palm.", subtitle: "A clear photo is all you need. We’ll take it from there.")
            PalmSeal().frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 12) {
                Label("Open your hand, palm facing the camera", systemImage: "hand.raised")
                Label("Find soft, even light", systemImage: "sun.max")
                Label("Include your fingers and wrist", systemImage: "viewfinder")
            }.font(Typography.bodyText).foregroundStyle(Theme.goldLight.opacity(0.8))
            VStack(spacing: 12) {
                JournalButton(title: "Take Photo", icon: "camera") { appState.navigate(.align(source: .camera)) }
                JournalButton(title: "Choose from Photos", icon: "photo", secondary: true) { showLibraryPicker = true }
            }
            Label("We delete your photo from our servers once your reading is ready. Photos are processed by AI.", systemImage: "lock.shield")
                .font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.6))
        }
        .overlay {
            if submission.state == .checking || submission.state == .uploading {
                WorkingVeil(text: submission.state == .checking ? "Checking your photo…" : "Preparing your reading…")
            }
        }
        .photosPicker(isPresented: $showLibraryPicker, selection: $photosItem, matching: .images)
        .onChange(of: photosItem) { _, item in
            guard let item else { photoError = "This photo could not be opened. Please choose another image."; return }
            Task { await handlePicked(item) }
        }
        .alert(
            "Try Again",
            isPresented: Binding(
                get: { if case .failed = submission.state { true } else { photoError != nil } },
                set: { _ in submission = PalmSubmission(); photoError = nil }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            if case .failed(let message) = submission.state { Text(message) }
            else { Text(photoError ?? "") }
        }
    }

    private func handlePicked(_ item: PhotosPickerItem) async {
        defer { photosItem = nil }
        guard
            let data = try? await item.loadTransferable(type: Data.self),
            let image = UIImage(data: data)
        else { photoError = "This photo could not be opened. Please choose another image."; return }

        if let route = await submission.submit(image) {
            appState.navigate(route)
        }
    }
}

/// Dimmed working overlay shared by capture and align.
struct WorkingVeil: View {
    let text: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                    .tint(Theme.gold)
                Text(text)
                    .font(Typography.bodyText)
                    .foregroundStyle(Theme.goldLight)
            }
        }
    }
}

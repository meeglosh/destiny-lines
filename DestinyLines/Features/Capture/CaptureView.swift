import PhotosUI
import SwiftUI

/// A camera-first capture flow composed from the supplied carnival component plates.
struct CaptureView: View {
    /// True when this view is the READ tab's resting content rather than a pushed flow
    /// screen — no back button, and the global nav bar is visible beneath it.
    var isTabRoot = false
    var opensLibraryOnAppear = false
    @State private var didOpenLibrary = false

    @Environment(AppState.self) private var appState

    @State private var submission = PalmSubmission()
    @State private var photosItem: PhotosPickerItem?
    @State private var showLibraryPicker = false
    @State private var photoError: String?
    @State private var isLoadingPhoto = false

    var body: some View {
        CarnivalPage(title: "READ YOUR PALM", subtitle: "A little curiosity. A new perspective.", showsBack: !isTabRoot) {
            IconMedallion(systemName: "hand.raised.fill", diameter: 84)
                .padding(.top, 4)
            Text("Begin with a clear photo")
                .font(Typography.heading).foregroundStyle(Theme.goldLight)
            Text("Open your hand, face your palm toward the camera, and let the lines tell their story.")
                .font(Typography.bodyText).foregroundStyle(Theme.goldLight)
                .multilineTextAlignment(.center)

            VStack(spacing: 10) {
                ArtButton(style: .primary, title: "TAKE PHOTO", enabled: !isBusy) {
                    appState.navigate(.align(source: .camera))
                }
                .accessibilityLabel("TAKE PHOTO. Use your camera")
                ArtRow(icon: "photo.on.rectangle", title: "CHOOSE FROM PHOTOS",
                       subtitle: "Use an existing palm photo", enabled: !isBusy) {
                    showLibraryPicker = true
                }
            }

            CarnivalSection(title: "For a clearer reading") {
                tip("sun.max", "Use soft, even light")
                tip("hand.raised", "Include your whole palm and fingers")
                tip("viewfinder", "Keep your hand steady and in focus")
            }
            Button {
                appState.navigate(.privacyExplainer)
            } label: {
                Label("Your photo & privacy", systemImage: "lock.shield")
                    .font(Typography.caption).foregroundStyle(Theme.gold)
                    .frame(minHeight: 44)
            }
            Text("We delete your photo from our servers after processing. Learn how our providers handle it above.")
                .font(Typography.fine).foregroundStyle(Theme.goldLight)
                .multilineTextAlignment(.center)
        }
        .overlay {
            if isBusy {
                WorkingVeil(text: isLoadingPhoto ? "Opening your photo…" :
                    submission.state == .checking ? "Checking your palm…" : "Preparing your reading…")
            }
        }
        .task {
            if opensLibraryOnAppear, !didOpenLibrary {
                didOpenLibrary = true
                showLibraryPicker = true
            }
        }
        .photosPicker(isPresented: $showLibraryPicker, selection: $photosItem, matching: .images)
        .onChange(of: photosItem) { _, item in
            guard let item else { return }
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

    private var isBusy: Bool {
        isLoadingPhoto || submission.state == .checking || submission.state == .uploading
    }

    private func tip(_ icon: String, _ title: String) -> some View {
        Label(title, systemImage: icon)
            .font(Typography.caption).foregroundStyle(Theme.goldLight)
            .padding(.vertical, 3)
    }

    private func handlePicked(_ item: PhotosPickerItem) async {
        guard !isBusy else { return }
        isLoadingPhoto = true
        defer { photosItem = nil; isLoadingPhoto = false }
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

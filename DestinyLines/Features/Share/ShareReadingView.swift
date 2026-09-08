import Photos
import SwiftUI

/// Share over the painted card background. The wordmark, ribbon, hand and KEY INSIGHTS
/// header are painted; the insights themselves and both action plates are live.
struct ShareReadingView: View {
    let reading: Reading

    @Environment(\.dismiss) private var dismiss

    @State private var cardImage: UIImage?
    @State private var saveMessage: String?

    var body: some View {
        JournalScreen {
            JournalBack()
            JournalHeader(eyebrow: "A thought worth keeping", title: "Share your story.")
            if let cardImage {
                Image(uiImage: cardImage).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 18))
                ShareLink(item: Image(uiImage: cardImage), preview: SharePreview("My Palm Reading", image: Image(uiImage: cardImage))) {
                    Label("Share Now", systemImage: "square.and.arrow.up")
                        .font(Typography.bodyStrong).frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(Theme.background).background(Theme.gold, in: RoundedRectangle(cornerRadius: 16))
                }
            } else { ProgressView("Preparing your card…") }
            JournalButton(title: "Save to Photos", icon: "arrow.down.to.line", secondary: true) { Task { await saveToPhotos() } }
                .disabled(cardImage == nil)
        }
        .task { renderCard() }
        .alert("Photo Library", isPresented: Binding(get: { saveMessage != nil }, set: { _ in saveMessage = nil })) {
            Button("OK", role: .cancel) {}
        } message: { Text(saveMessage ?? "") }
    }

    // MARK: - Card rendering

    /// The shared image: the painted share background with the real insights typeset in,
    /// rendered at full artwork resolution.
    @MainActor
    private func renderCard() {
        let renderer = ImageRenderer(content: ShareCardComposite(reading: reading))
        renderer.scale = 2
        cardImage = renderer.uiImage
    }

    private func saveToPhotos() async {
        guard let cardImage else { return }
        // Add-only access; never full library (§10).
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            saveMessage = "Photo access is off. Allow adding photos in Settings to save your card."
            return
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: cardImage)
            }
            saveMessage = "Your reading card is in your photo library."
        } catch {
            saveMessage = "The card could not be saved. Try again."
        }
    }
}

/// The exported card and the on-screen preview are the same rendered view.
struct ShareCardComposite: View {
    let reading: Reading
    var body: some View {
        VStack(spacing: 24) {
            Text("DESTINY LINES").font(Typography.caption).tracking(4)
            PalmSeal()
            Text(reading.content.summary).font(.system(size: 30, weight: .regular, design: .serif)).multilineTextAlignment(.center)
            Rectangle().fill(Theme.gold.opacity(0.3)).frame(height: 1)
            ForEach(reading.content.keyInsights.prefix(4), id: \.self) { insight in
                Text(insight).font(Typography.bodyText).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            Text("The future is in your hands.").font(Typography.heading).padding(.top, 12)
            Text("destinylines.app · For entertainment only").font(Typography.fine).foregroundStyle(Theme.goldLight.opacity(0.6))
        }
        .padding(36).frame(width: 440)
        .foregroundStyle(Theme.goldLight).background(Theme.background)
        .overlay { Rectangle().strokeBorder(Theme.gold.opacity(0.4), lineWidth: 1).padding(12) }
        .environment(\.sizeCategory, .large)
    }
}

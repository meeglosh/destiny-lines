import AVFoundation
import SwiftUI
import UIKit

struct AlignHandView: View {
    let source: AppState.CaptureSource
    @Environment(AppState.self) private var appState
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var camera = CameraController()
    @State private var submission = PalmSubmission()
    @State private var isCapturing = false
    @State private var isVisible = false
    @State private var errorMessage: String?
    // The preview and submitted image always use the same portrait crop.
    private let viewfinderAspect: CGFloat = 3.0 / 4.0

    var body: some View {
        JournalScreen {
            JournalBack()
            JournalHeader(eyebrow: "01 / Capture", title: "Find your light.", subtitle: "Center your open palm inside the frame.")
            ZStack {
                Color.black
                if camera.isRunning, let session = camera.session {
                    CameraPreview(session: session)
                    Image(systemName: "hand.raised")
                        .resizable().scaledToFit().padding(48)
                        .foregroundStyle(.white.opacity(0.35)).accessibilityHidden(true)
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "camera").font(.system(size: 36, weight: .light))
                        Text(camera.isDenied ? "Allow camera access to photograph your palm." : camera.isUnavailable ? "A camera isn’t available on this device. Choose a photo from your library instead." : "Opening camera…")
                            .multilineTextAlignment(.center).font(Typography.bodyText)
                        if camera.isDenied {
                            Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }.tint(Theme.gold)
                        }
                    }.padding(28)
                }
            }
            .aspectRatio(viewfinderAspect, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Theme.gold.opacity(0.6), lineWidth: 1))
            Label("Keep your fingers and wrist in view.", systemImage: "sun.max")
                .font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.7))
        }
        .safeAreaInset(edge: .bottom) {
            JournalButton(title: "Capture Palm", icon: "camera") {
                Task { await captureAndSubmit() }
            }
            .disabled(!camera.isRunning || isCapturing)
            .opacity(camera.isRunning ? 1 : 0.4)
            .padding(.horizontal, 24).padding(.vertical, 12)
            .background(Theme.background)
        }
        .overlay {
            if isCapturing { WorkingVeil(text: submission.state == .uploading ? "Preparing your reading…" : "Checking your photo…") }
        }
        .task { isVisible = true; await camera.start() }
        .onDisappear { isVisible = false; camera.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, isVisible { Task { await camera.start() } }
            else { camera.stop() }
        }
        .alert("Couldn’t capture your palm", isPresented: Binding(get: { errorMessage != nil }, set: { _ in errorMessage = nil })) {
            Button("Try Again", role: .cancel) {}
        } message: { Text(errorMessage ?? "") }
    }

    private func captureAndSubmit() async {
        guard !isCapturing else { return }
        isCapturing = true
        defer { isCapturing = false }
        guard let image = await camera.capturePhoto() else {
            errorMessage = "The camera could not take a photo. Please try again."
            return
        }
        if let route = await submission.submit(image, croppedToAspect: viewfinderAspect) {
            appState.navigate(route)
        } else if case .failed(let message) = submission.state { errorMessage = message }
    }
}

// MARK: - Camera plumbing

@Observable
@MainActor
final class CameraController: NSObject {
    private(set) var isRunning = false
    private(set) var isDenied = false
    private(set) var isUnavailable = false
    private var isStarting = false
    private var generation = 0
    private let sessionQueue = DispatchQueue(label: "app.destinylines.camera")
    private(set) var session: AVCaptureSession?

    private let output = AVCapturePhotoOutput()
    private var continuation: CheckedContinuation<UIImage?, Never>?
    private var captureID: Int64?

    func start() async {
        guard !isRunning, !isStarting else { return }
        isStarting = true
        generation += 1
        let currentGeneration = generation
        defer { isStarting = false }
        isDenied = false
        isUnavailable = false
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            guard await AVCaptureDevice.requestAccess(for: .video) else {
                isDenied = true
                return
            }
        } else if status != .authorized {
            isDenied = true
            return
        }

        guard currentGeneration == generation else { return }
        if let session {
            await withCheckedContinuation { continuation in
                sessionQueue.async { session.startRunning(); continuation.resume() }
            }
            guard currentGeneration == generation else { return }
            isRunning = session.isRunning
            isUnavailable = !isRunning
            return
        }
        let session = AVCaptureSession()
        session.sessionPreset = .photo
        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input),
            session.canAddOutput(output)
        else {
            isUnavailable = true
            return
        }
        session.addInput(input)
        session.addOutput(output)

        if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        self.session = session
        await withCheckedContinuation { continuation in
            sessionQueue.async { session.startRunning(); continuation.resume() }
        }
        guard currentGeneration == generation else { return }
        isRunning = session.isRunning
        isUnavailable = !isRunning
    }

    func stop() {
        generation += 1
        let session = session
        sessionQueue.async { session?.stopRunning() }
        isRunning = false
        continuation?.resume(returning: nil)
        continuation = nil
        captureID = nil
    }

    func capturePhoto() async -> UIImage? {
        guard isRunning, continuation == nil else { return nil }
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            let settings = AVCapturePhotoSettings()
            captureID = settings.uniqueID
            output.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        let image = error == nil ? photo.fileDataRepresentation().flatMap(UIImage.init(data:)) : nil
        let identifier = photo.resolvedSettings.uniqueID
        Task { @MainActor in
            guard captureID == identifier else { return }
            continuation?.resume(returning: image)
            continuation = nil
            captureID = nil
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.videoPreviewLayer.session = session
    }

    final class PreviewView: UIView {
        override func layoutSubviews() {
            super.layoutSubviews()
            if let connection = videoPreviewLayer.connection, connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        }
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

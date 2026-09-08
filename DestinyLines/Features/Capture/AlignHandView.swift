import AVFoundation
import SwiftUI
import UIKit

struct AlignHandView: View {
    let source: AppState.CaptureSource
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var camera = CameraController()
    @State private var submission = PalmSubmission()
    @State private var isCapturing = false
    @State private var isVisible = false
    @State private var errorMessage: String?
    // Measured interior of the original 863 × 1822 painted viewfinder.
    // Using the same rectangle for live preview and guide also defines the submitted crop.
    private let viewfinder = CGRect(x: 108.0 / 863, y: 496.0 / 1822, width: 648.0 / 863, height: 842.0 / 1822)
    private var viewfinderAspect: CGFloat {
        let raw = ArtLayout.artSize("bg_align")
        return viewfinder.width * raw.width / (viewfinder.height * raw.height)
    }

    var body: some View {
        ArtScreen(image: "bg_align", fit: true) { art in
            let hole = art.rect(viewfinder.minX, viewfinder.minY, viewfinder.width, viewfinder.height)
            if camera.isRunning, let session = camera.session {
                CameraPreview(session: session)
                    .frame(width: hole.width, height: hole.height)
                    .overlay(alignment: .topLeading) {
                        // Produce actual alpha inside SwiftUI. Blend modes cannot reliably
                        // composite against the separately rendered AVFoundation layer.
                        CameraGuideOverlay()
                            .frame(width: art.frame.width, height: art.frame.height)
                            .offset(x: -viewfinder.minX * art.frame.width,
                                    y: -viewfinder.minY * art.frame.height)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .clipped()
                    .offset(x: hole.minX, y: hole.minY)
            }
            BackButton { dismiss() }.artFrame(ArtChrome.backFrame())
            if camera.isDenied || camera.isUnavailable {
                VStack(spacing: 12) {
                    Text(camera.isDenied ? "Camera access is off." : "No camera available.")
                        .font(Typography.bodyStrong)
                    Text(camera.isDenied ? "Enable access in Settings to photograph your palm." : "Return to Capture and choose a photo from your library.")
                        .font(Typography.caption)
                    if camera.isDenied {
                        Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }.frame(minHeight: 44)
                    }
                }
                .multilineTextAlignment(.center).foregroundStyle(Theme.goldLight)
                .padding(16).background(.black.opacity(0.88), in: RoundedRectangle(cornerRadius: 12))
                .artFrame(art.rect(0.18, 0.42, 0.64, 0.20))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("TIPS FOR BEST RESULTS").font(.custom("Baskerville-Bold", size: art.fontSize(0.012)))
                Text("Use good lighting and show your full palm.").font(.custom("AlegreyaSans-Regular", size: art.fontSize(0.014)))
            }
            .foregroundStyle(Theme.goldLight)
            .artFrame(art.rect(0.27, 0.785, 0.56, 0.045), alignment: .leading)
            Text("CAPTURE PALM")
                .font(.custom("Baskerville-Bold", size: art.fontSize(0.025)))
                .foregroundStyle(Theme.goldBevel)
                .artFrame(art.rect(0.19, 0.87, 0.62, 0.06))
                .allowsHitTesting(false)
            ArtHotspot(rect: art.rect(0.12, 0.855, 0.76, 0.09), label: "Capture Palm", enabled: camera.isRunning && !isCapturing) {
                Task { await captureAndSubmit() }
            }
        }
        .overlay {
            if isCapturing { WorkingVeil(text: submission.state == .uploading ? "Preparing your reading…" : "Checking your photo…") }
        }
        .task { isVisible = true; await camera.start() }
        .onDisappear { isVisible = false; camera.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, isVisible { Task { await camera.start() } }
            else if phase == .background { camera.stop() }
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

/// The painted guide has a dark, opaque background. Convert brightness to alpha
/// before placing it over the native video layer; never blend against that layer.
struct CameraGuideOverlay: View {
    var body: some View {
        Color(red: 1, green: 0.77, blue: 0.40)
            .mask { Image("bg_align").resizable().luminanceToAlpha() }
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
    private var wantsRunning = false
    private var generation = 0
    private let sessionQueue = DispatchQueue(label: "app.destinylines.camera")
    private(set) var session: AVCaptureSession?

    private let output = AVCapturePhotoOutput()
    private var continuation: CheckedContinuation<UIImage?, Never>?
    private var captureID: Int64?

    func start() async {
        wantsRunning = true
        guard !isRunning, !isStarting else { return }
        isStarting = true
        generation += 1
        let currentGeneration = generation
        defer {
            isStarting = false
            // A foreground return can arrive while an older start is still awaiting
            // authorization or the session queue. Do not lose that restart request.
            if currentGeneration != generation, wantsRunning {
                Task { await start() }
            }
        }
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
        wantsRunning = false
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

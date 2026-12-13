import PhotosUI
import SwiftUI
import AVFoundation

struct ScannerView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("scanSoundMuted") private var soundMuted = false
    @State private var scanSound = ScanSound()
    @State private var submission = PalmSubmission()
    @State private var pickerItem: PhotosPickerItem?
    @State private var camera = false
    @State private var busy = false
    @State private var processing = false
    @State private var error: String?
    @State private var tips = false
    @State private var hand = "Right"
    @State private var result: Reading?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button { dismiss() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Close scanner").disabled(busy)
                Text("Scan your palm").font(Typography.subtitle)
                Spacer()
                Button { tips = true } label: { Image(systemName: "questionmark.circle").frame(width: 44, height: 44) }.accessibilityLabel("Photo tips")
            }.padding(.horizontal, 12)
            ScrollView {
                VStack(spacing: 24) {
                    if !busy {
                        VStack(spacing: 12) {
                            StrokeSelector(options: [("Left", "Left hand"), ("Right", "Right hand")], selection: $hand)
                            Text("Position your **\(hand.lowercased()) palm** flat in the photo. Keep your fingers gently spread under soft light.")
                                .font(Typography.secondary).lineSpacing(Typography.secondaryLineSpacing)
                                .foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                        }
                    }
                    VStack(spacing: 12) {
                        PalmProcessingArtwork(isActive: busy).frame(height: 300)
                        if busy {
                            Text(processing ? "Creating your reading…" : "Preparing your photo…").font(Typography.subtitle).accessibilityIdentifier("processingStatus")
                            Text("This can take a minute. Keep the app open.").font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                            Button {
                                soundMuted.toggle()
                            } label: {
                                Label(soundMuted ? "Sound off" : "Sound on", systemImage: soundMuted ? "speaker.slash" : "speaker.wave.2")
                                    .font(Typography.caption).foregroundStyle(Theme.textMuted)
                                    .frame(minHeight: 44).padding(.horizontal, 12)
                            }
                            .accessibilityLabel(soundMuted ? "Unmute scan sound" : "Mute scan sound")
                            .accessibilityIdentifier("scanSoundToggle")
                        }
                    }
                    if let error {
                        Text(error).font(Typography.secondary).foregroundStyle(Theme.error).multilineTextAlignment(.center).accessibilityLabel("Photo error: \(error)").accessibilityIdentifier("scannerError")
                    }
                    if !busy {
                        VStack(spacing: 12) {
                            PrimaryButton(title: "Take photo", isEnabled: !busy, isBusy: busy) { Task { await openCamera() } }
                            PhotosPicker(selection: $pickerItem, matching: .images) {
                                SecondaryButtonLabel(title: "Choose from photos", icon: "photo.on.rectangle")
                            }.buttonStyle(PressableButtonStyle()).disabled(busy)
                        }
                    }
                    VStack(spacing: 8) {
                        Label("Your photo is sent to OpenAI for analysis and deleted from our storage after processing.", systemImage: "lock")
                            .font(Typography.caption).foregroundStyle(Theme.textMuted).multilineTextAlignment(.center)
                        Text("For entertainment and reflection only.").font(Typography.caption).foregroundStyle(Theme.textMuted)
                    }
                }.padding(Theme.screenPadding)
            }
        }
        .foregroundStyle(Theme.text).appBackground()
        .interactiveDismissDisabled(busy)
        .task(id: busy && !soundMuted && scenePhase == .active) {
            scanSound.setPlaying(busy && !soundMuted && scenePhase == .active)
        }
        .onDisappear { scanSound.setPlaying(false) }
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.environment["DEBUG_ROUTE"] == "processing" { busy = true; processing = true }
            #endif
        }
        .sheet(isPresented: $camera) {
            CameraPicker { image in
                camera = false
                if let image { Task { await analyze(image) } }
            }.ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                do {
                    guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                        error = "That photo could not be opened. Please choose another."; pickerItem = nil; return
                    }
                    await analyze(image)
                } catch { self.error = "That photo could not be opened. Please try again." }
                pickerItem = nil
            }
        }
        .sheet(isPresented: $tips) {
            VStack(alignment: .leading, spacing: 24) {
                Text("A clear palm makes\na better reading").font(Typography.title)
                Label("Use natural light without harsh shadows.", systemImage: "sun.max")
                Label("Show your entire palm and all five fingers.", systemImage: "hand.raised")
                Label("Keep the camera steady and the lines in focus.", systemImage: "camera.viewfinder")
                PrimaryButton(title: "Got it") { tips = false }
            }.padding(24).foregroundStyle(Theme.text).appBackground().presentationDetents([.medium, .large])
        }
        .fullScreenCover(item: $result) { reading in
            NavigationStack { ReadingResultView(reading: reading) }
        }
    }
    private func openCamera() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            error = "A camera is not available on this device. Import a palm photo instead."; return
        }
        let allowed: Bool
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: allowed = true
        case .notDetermined: allowed = await AVCaptureDevice.requestAccess(for: .video)
        default: allowed = false
        }
        if allowed { error = nil; camera = true }
        else { error = "Camera access is off. Enable it in Settings → Destiny Lines, or import a photo." }
    }
    private func analyze(_ image: UIImage) async {
        guard !busy else { return }
        busy = true; error = nil
        defer { busy = false; processing = false }
        guard let outcome = await submission.submit(image) else {
            if case .failed(let message) = submission.state { error = message }
            return
        }
        switch outcome {
        case .rejection(let reason): error = reason.guidance + " This did not use a reading."
        case .analyzing(let key):
            processing = true
            do {
                let reading = try await APIClient.shared.analyzePalm(objectKey: key)
                readings.add(reading)
                result = reading
            } catch PipelineError.paywallRequired {
                error = "Your complimentary readings are used. Open Destiny Pass from Home to continue."
            } catch PipelineError.rejected(let reason) {
                error = reason.guidance + " This did not use a reading."
            } catch PipelineError.rateLimited {
                error = "You've reached the reading limit. Please try again later."
            } catch {
                self.error = "We couldn't complete your reading. Check your connection and try again."
            }
        }
    }
}

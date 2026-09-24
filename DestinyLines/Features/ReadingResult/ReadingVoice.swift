import AVFoundation
import SwiftUI

@Observable
@MainActor
final class ReadingVoice: NSObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private var task: Task<Void, Never>?
    private var generation = UUID()
    private var readingID: UUID?
    private var nextPart = 0
    private var partCount = 0
    var isSpeaking = false
    var isLoading = false
    var errorMessage: String?
    var needsPremium = false
    var voiceName: String?

    func play(readingID: UUID, voice: NarrationVoice) {
        stop()
        self.readingID = readingID
        errorMessage = nil
        needsPremium = false
        isLoading = true
        let operation = generation
        task = Task {
            do {
                let manifest = try await APIClient.shared.narration(readingID: readingID, voice: voice)
                try Task.checkCancellation()
                guard operation == generation else { return }
                voiceName = manifest.voice.capitalized
                nextPart = 0
                partCount = manifest.parts
                try await playNext(operation: operation)
            } catch {
                guard operation == generation else { return }
                show(error)
            }
        }
    }

    private func playNext(operation: UUID) async throws {
        guard let readingID, nextPart < partCount else { stop(); return }
        isLoading = true
        let data = try await APIClient.shared.narrationAudio(readingID: readingID, part: nextPart)
        try Task.checkCancellation()
        guard operation == generation else { return }
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try AVAudioSession.sharedInstance().setActive(true)
        let audio = try AVAudioPlayer(data: data)
        audio.delegate = self
        guard audio.play() else { throw NarrationError.message("Audio couldn't start. Please try again.") }
        player = audio
        nextPart += 1
        isLoading = false
        isSpeaking = true
    }

    func stop() {
        generation = UUID()
        task?.cancel()
        task = nil
        player?.stop()
        player = nil
        isSpeaking = false
        isLoading = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func show(_ error: Error) {
        stop()
        if case NarrationError.premiumRequired = error { needsPremium = true }
        else if let error = error as? NarrationError { errorMessage = error.localizedDescription }
        else if !(error is CancellationError) { errorMessage = "Narration couldn't load. Check your connection and try again." }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            guard self.player === player else { return }
            guard flag else { show(NarrationError.message("Audio was interrupted. Please try again.")); return }
            let operation = generation
            task = Task {
                do { try await playNext(operation: operation) }
                catch { if operation == generation { show(error) } }
            }
        }
    }
}

import AVFoundation
import OSLog

/// The original halo soundtrack. Audio setup stays off the UI thread.
final class ScanSound: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.destiny-lines.scan-sound", qos: .userInitiated)
    private var player: AVAudioPlayer?
    private let logger = Logger(subsystem: "com.destiny-lines.app", category: "ScanSound")

    func setPlaying(_ playing: Bool) {
        queue.async { [self] in
            guard playing else {
                guard let player else { return }
                player.stop()
                self.player = nil
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                return
            }
            guard player == nil else { return }
            guard let url = Bundle.main.url(forResource: "palm_scan", withExtension: "m4a") else {
                logger.error("Bundled scan soundtrack is missing")
                return
            }
            do {
                // Ambient audio respects Silent Mode and mixes with the user's music.
                try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
                try AVAudioSession.sharedInstance().setActive(true)
                let audio = try AVAudioPlayer(contentsOf: url)
                audio.numberOfLoops = -1
                audio.volume = 0
                guard audio.play() else {
                    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                    return
                }
                audio.setVolume(0.65, fadeDuration: 0.4)
                player = audio
            } catch {
                logger.error("Scan soundtrack could not start")
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }
}

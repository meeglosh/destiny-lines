import AVFoundation
import Observation
import SwiftUI

/// Optional ambience. Audio hardware startup must never block the UI thread.
@Observable
@MainActor
final class AudioPlayer {
    private static let mutedKey = "audio.muted"
    private let playback = AmbientPlayback()
    private var suspendedForVideo = false
    private(set) var isMuted: Bool {
        didSet { UserDefaults.standard.set(isMuted, forKey: Self.mutedKey) }
    }
    init() { isMuted = UserDefaults.standard.object(forKey: Self.mutedKey) as? Bool ?? true }
    func start() {
        guard !isMuted, !suspendedForVideo else { return }
        playback.setPlaying(true)
    }
    func toggleMute() {
        isMuted.toggle()
        if isMuted { playback.setPlaying(false) } else { start() }
    }
    func pauseForVideo() { suspendedForVideo = true; playback.setPlaying(false) }
    func resumeAfterVideo() { suspendedForVideo = false; start() }
    func handleScenePhase(_ phase: ScenePhase) {
        if phase == .active { start() } else { playback.setPlaying(false) }
    }
}

/// All player access is confined to one queue, including slow system audio calls.
private final class AmbientPlayback: @unchecked Sendable {
    private let queue = DispatchQueue(label: "app.destinylines.ambience", qos: .utility)
    private var player: AVAudioPlayer?
    func setPlaying(_ playing: Bool) {
        queue.async { [self] in
            guard playing else { player?.pause(); return }
            if player == nil {
                guard let url = Bundle.main.url(forResource: "Glass-Palm-Carousel", withExtension: "mp3") else { return }
                do {
                    try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
                    try AVAudioSession.sharedInstance().setActive(true)
                    let audio = try AVAudioPlayer(contentsOf: url)
                    audio.numberOfLoops = -1
                    audio.volume = 0.3
                    player = audio
                } catch { return }
            }
            player?.play()
        }
    }
}

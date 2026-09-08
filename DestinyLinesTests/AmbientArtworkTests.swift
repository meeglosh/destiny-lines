import Testing
import SwiftUI
@testable import DestinyLines

@MainActor
struct AmbientArtworkTests {
    @Test func bulbChangesStayGentleAndNeverBlackOut() {
        for index in 0..<60 {
            var previous = AmbientLightPhase.bulb(at: 0, index: index)
            for frame in 1...1200 {
                let value = AmbientLightPhase.bulb(at: Double(frame) / 20, index: index)
                #expect(value >= 0.1 && value <= 0.6)
                #expect(abs(value - previous) < 0.025)
                previous = value
            }
        }
    }

    @Test func motionDoesNotDecorateTheLiveCamera() {
        #expect(!AmbientArtwork.supports("bg_align"))
    }

    @Test func reduceMotionAndDisabledControlsStopAmbientAnimation() {
        #expect(!AmbientArtwork.shouldAnimate(asset: "bg_home", enabled: true, reduceMotion: true))
        #expect(!AmbientArtwork.shouldAnimate(asset: "btn_primary", enabled: false, reduceMotion: false))
        #expect(AmbientArtwork.shouldAnimate(asset: "bg_home", enabled: true, reduceMotion: false))
    }
}

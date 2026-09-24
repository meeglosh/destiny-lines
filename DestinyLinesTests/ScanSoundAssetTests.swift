import AVFoundation
import XCTest

final class ScanSoundAssetTests: XCTestCase {
    func testExtractedSoundtrackIsBundledAndDecodable() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "palm_scan", withExtension: "m4a"))
        let audio = try AVAudioFile(forReading: url)
        let duration = Double(audio.length) / audio.processingFormat.sampleRate
        XCTAssertEqual(audio.processingFormat.channelCount, 2)
        XCTAssertEqual(duration, 10, accuracy: 0.1)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: 4096))
        try audio.read(into: buffer)
        XCTAssertGreaterThan(buffer.frameLength, 0)
    }
}

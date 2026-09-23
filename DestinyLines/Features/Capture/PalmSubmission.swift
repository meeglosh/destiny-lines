import SwiftUI
import UIKit

/// Orchestrates the client half of the pipeline for one photo:
/// Gate 1 → downscale/EXIF-strip → request-upload → presigned PUT.
/// The image lives only in memory and is released when this finishes (§6.1.5).
@Observable
@MainActor
final class PalmSubmission {
    enum State: Equatable {
        case idle
        case checking       // Gate 1
        case uploading
        case failed(String)
    }

    private(set) var state: State = .idle

    /// Runs the client pipeline. Returns the route to push next.
    ///
    /// - Parameter croppedToAspect: when non-nil, the captured still is cropped to this
    ///   width:height ratio (centered, matching `resizeAspectFill`'s crop) before Gate 1
    ///   or upload sees it. Callers whose capture UI showed the live feed through an
    ///   aspect-filled hole must pass that hole's aspect so the judged/submitted pixels
    ///   match what the user actually aligned — otherwise Gate 1 and the reading model
    ///   see content the user never saw framed in the viewfinder.
    func submit(_ image: UIImage, croppedToAspect aspect: CGFloat? = nil) async -> AppState.Route? {
        state = .checking

        let image = aspect.map { ImageProcessor.crop(image, toAspect: $0) } ?? image

        // GATE 1 — on-device. A miss here never leaves the phone (§6.2).
        // `.handNotFound`, not `.noHand`: this gate reads hand *pose*, so it misses on
        // framing and light far more often than on the absence of a hand.
        let detection = (try? await ImageProcessor.detectHand(in: image))
            ?? ImageProcessor.HandDetection(detected: false, bestConfidence: 0)
        guard detection.detected else {
            state = .idle
            // Fire-and-forget: Gate 1 was the only gate leaving no `moderation_events`
            // row, so its rejection rate was invisible and a "my palm was rejected"
            // report could not be traced. Detached so the rejection screen never waits
            // on the network, and `try?` so instrumentation can never surface an error
            // to the user. No image or key is sent — only the verdict (§6.1.4).
            Task.detached {
                try? await APIClient.shared.reportGate1Rejection(
                    confidence: detection.bestConfidence
                )
            }
            return .rejection(.handNotFound)
        }

        guard let jpeg = ImageProcessor.prepareForUpload(image) else {
            state = .failed("Could not process that photo. Try another.")
            return nil
        }

        state = .uploading
        do {
            let slot = try await APIClient.shared.requestUploadSlot()
            try await APIClient.shared.upload(jpegData: jpeg, to: slot.uploadURL)
            state = .idle
            return .analyzing(objectKey: slot.objectKey)
        } catch PipelineError.rateLimited {
            state = .failed("Please wait a moment before starting another reading.")
            return nil
        } catch {
            state = .failed("Your photo could not be uploaded. Check your connection and try again.")
            return nil
        }
    }
}
